#!/usr/bin/env python3
"""Gera as texturas PBR, os materiais e os modelos 3D ORIGINAIS do Projeto NOVA.

Nada aqui vem de jogos ou de bibliotecas de terceiros: texturas e malhas são
construídas por fórmulas (ruído, chanfros, placas, parafusos, ventilações), com
semente fixa. Ver `ASSET_CREDITS.md`.

Direção de arte (identidade própria): "hard-surface" sci-fi escuro, metal
gunmetal frio com chanfros, parafusos e ventilações, e acentos luminosos em ciano
e violeta, com detalhes de perigo em âmbar nas coberturas.

Saídas:
  assets/textures/pbr/<conjunto>_albedo.png | _normal.png | _orm.png | _emit.png
  assets/textures/pbr/*.png.import        (compressão VRAM no Android)
  assets/materials/nova_*.tres            (StandardMaterial3D triplanar)
  assets/models/arena/*.obj, assets/models/weapons/*.obj, assets/models/enemies/*.obj

Uso:  python3 tools/generate_visuals.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
TEX = ROOT / "assets/textures/pbr"
MAT = ROOT / "assets/materials"
MODELS = ROOT / "assets/models"
N = 512
SEED = 20260121


# ---------------------------------------------------------------------------
# Texturas
# ---------------------------------------------------------------------------
def fbm(rng, beta=1.6, size=N):
    """Ruído fractal que repete nas bordas (filtro 1/f no domínio da frequência)."""
    white = rng.standard_normal((size, size))
    freq = np.fft.fftfreq(size)
    radius = np.sqrt(freq[:, None] ** 2 + freq[None, :] ** 2)
    radius[0, 0] = 1.0
    spectrum = np.fft.fft2(white) / (radius ** (beta / 2.0))
    out = np.real(np.fft.ifft2(spectrum))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def grid(size=N):
    y, x = np.mgrid[0:size, 0:size].astype(np.float64)
    return x, y


def edge_distance(x, y, x0, y0, x1, y1):
    return np.minimum(np.minimum(x - x0, x1 - 1 - x), np.minimum(y - y0, y1 - 1 - y))


def inside(x, y, x0, y0, x1, y1):
    return (x >= x0) & (x < x1) & (y >= y0) & (y < y1)


def disc(x, y, cx, cy, r):
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def wrap_disc(x, y, cx, cy, r, size=N):
    mask = np.zeros_like(x, dtype=bool)
    for ox in (-size, 0, size):
        for oy in (-size, 0, size):
            mask |= disc(x, y, cx + ox, cy + oy, r)
    return mask


def normal_from_height(h, strength):
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5
    nx, ny, nz = -dx * strength, dy * strength, np.ones_like(h)
    length = np.sqrt(nx * nx + ny * ny + nz * nz)
    out = np.stack([nx / length, ny / length, nz / length], axis=-1)
    return np.clip((out * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)


def save_rgb(name, array):
    TEX.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(array, 0, 255).astype(np.uint8), "RGB").save(TEX / name, optimize=True)


def save_set(name, albedo, height, rough, metal, ao, emit, normal_strength=3.0):
    """Grava albedo, normal, ORM (R=AO, G=rugosidade, B=metal) e emissão."""
    albedo = albedo * (0.55 + 0.45 * ao[..., None])
    save_rgb(f"{name}_albedo.png", albedo * 255.0)
    save_rgb(f"{name}_normal.png", normal_from_height(height, normal_strength))
    orm = np.stack([ao, rough, metal], axis=-1) * 255.0
    save_rgb(f"{name}_orm.png", orm)
    save_rgb(f"{name}_emit.png", np.clip(emit, 0, 1)[..., :3] * 255.0)


def plate_height(x, y, x0, y0, x1, y1, gap=5, bevel=12):
    """Altura de uma placa: borda chanfrada e sulco ao redor."""
    d = edge_distance(x, y, x0, y0, x1, y1)
    h = np.where(d < gap, 0.0, np.clip((d - gap) / bevel, 0.0, 1.0) ** 0.6)
    return np.where(inside(x, y, x0, y0, x1, y1), h, 0.0)


def bolts(x, y, centers, r=7):
    mask = np.zeros_like(x, dtype=bool)
    for cx, cy in centers:
        mask |= wrap_disc(x, y, cx, cy, r)
    return mask


def finish(rng, base_rgb, h, groove, bolt_mask, bevel_wear, emit, base_rough=0.5, metal=0.85, tint_noise=0.06):
    """Combina altura e máscaras em albedo, rugosidade, metal e oclusão."""
    large = fbm(rng, 1.8)
    fine = fbm(rng, 0.9)
    scratch = fbm(rng, 0.2)
    base = np.array(base_rgb)[None, None, :] * (1.0 + (large[..., None] - 0.5) * tint_noise * 4.0)
    albedo = base * (1.0 + (fine[..., None] - 0.5) * 0.18)
    albedo = np.where(bevel_wear[..., None], albedo * 1.35 + 0.025, albedo)
    albedo = np.where(bolt_mask[..., None], albedo * 1.5 + 0.04, albedo)
    albedo = np.where(groove[..., None], albedo * 0.45, albedo)
    rough = np.clip(base_rough + (large - 0.5) * 0.35 + (scratch - 0.5) * 0.2, 0.15, 0.95)
    rough = np.where(bevel_wear, rough * 0.7, rough)
    rough = np.where(groove, 0.92, rough)
    metallic = np.where(groove, 0.1, metal * (0.9 + 0.1 * fine))
    ao = np.where(groove, 0.35, 0.85 + 0.15 * (1.0 - np.clip(h, 0, 1)) * 0.0 + 0.1 * (fine - 0.5))
    ao = np.clip(ao - 0.25 * (1.0 - np.clip(h * 3.0, 0, 1)) * (~groove), 0.3, 1.0)
    return albedo, rough, metallic, ao


def make_floor(rng):
    x, y = grid()
    plate = N // 2
    h = np.zeros((N, N))
    emit = np.zeros((N, N, 3))
    groove = np.zeros((N, N), dtype=bool)
    centers = []
    wear = np.zeros((N, N), dtype=bool)
    for px in range(2):
        for py in range(2):
            x0, y0 = px * plate, py * plate
            ph = plate_height(x, y, x0, y0, x0 + plate, y0 + plate, gap=6, bevel=14)
            inner = inside(x, y, x0 + 40, y0 + 40, x0 + plate - 40, y0 + plate - 40)
            ph = np.where(inner, ph - 0.22 + 0.1 * plate_height(x, y, x0 + 40, y0 + 40, x0 + plate - 40, y0 + plate - 40, 2, 8), ph)
            h = np.maximum(h, ph)
            for cx, cy in ((x0 + 22, y0 + 22), (x0 + plate - 22, y0 + 22), (x0 + 22, y0 + plate - 22), (x0 + plate - 22, y0 + plate - 22)):
                centers.append((cx, cy))
            if (px + py) % 2 == 1:  # placas ventiladas
                for k in range(7):
                    sy = y0 + 70 + k * 18
                    slot = inside(x, y, x0 + 70, sy, x0 + plate - 70, sy + 7)
                    h = np.where(slot, -0.4, h)
                    emit[..., 2] += 0.0
                    emit[slot, 0] += 0.0
            groove |= (h <= 0.0) & inside(x, y, x0, y0, x0 + plate, y0 + plate)
            wear |= (edge_distance(x, y, x0, y0, x0 + plate, y0 + plate) < 16) & (edge_distance(x, y, x0, y0, x0 + plate, y0 + plate) >= 6)
    # Linhas de energia ciano dentro dos sulcos, em trechos que se repetem sem emenda.
    for seam in (0, plate):
        line_x = np.minimum(np.abs(x - seam), np.abs(x - seam - N)) < 2.2
        line_y = np.minimum(np.abs(y - seam), np.abs(y - seam - N)) < 2.2
        dash_x = (y % 128) < 88
        dash_y = (x % 128) < 88
        glow = (line_x & dash_x) | (line_y & dash_y)
        emit[glow] = (0.12, 0.62, 0.95)
    bolt_mask = bolts(x, y, centers)
    h = np.where(bolt_mask, np.maximum(h, 1.1), h)
    base = (0.21, 0.245, 0.31)
    albedo, rough, metallic, ao = finish(rng, base, h, groove, bolt_mask, wear, emit, base_rough=0.55, metal=0.55)
    save_set("nova_floor", albedo, h, rough, metallic, ao, emit, normal_strength=5.0)


def make_wall(rng):
    x, y = grid()
    h = np.zeros((N, N))
    emit = np.zeros((N, N, 3))
    groove = np.zeros((N, N), dtype=bool)
    wear = np.zeros((N, N), dtype=bool)
    centers = []
    band = N // 4
    for row in range(4):
        y0 = row * band
        cols = 2 if row % 2 == 0 else 1
        width = N // cols
        for col in range(cols):
            x0 = col * width
            ph = plate_height(x, y, x0, y0, x0 + width, y0 + band, gap=5, bevel=10)
            h = np.maximum(h, ph)
            wear |= (edge_distance(x, y, x0, y0, x0 + width, y0 + band) < 13) & (edge_distance(x, y, x0, y0, x0 + width, y0 + band) >= 5)
            groove |= (ph <= 0.0) & inside(x, y, x0, y0, x0 + width, y0 + band)
            for cx, cy in ((x0 + 16, y0 + 16), (x0 + width - 16, y0 + 16), (x0 + 16, y0 + band - 16), (x0 + width - 16, y0 + band - 16)):
                centers.append((cx, cy))
    # Faixa de ventilação na segunda fileira.
    for k in range(9):
        sx = 60 + k * 24
        slot = inside(x, y, sx, band + 28, sx + 10, band + band - 28)
        h = np.where(slot, -0.5, h)
        groove |= slot
    # Faixa luminosa na fileira superior e marcações em chevron na terceira.
    glow = inside(x, y, 24, 56, N - 24, 64)
    emit[glow] = (0.14, 0.7, 1.0)
    h = np.where(glow, h - 0.15, h)
    for k in range(10):
        cx = 30 + k * 50
        chevron = (np.abs((y - (2 * band + 64)) - np.abs(x - cx) * 0.9) < 5) & (np.abs(x - cx) < 22) & (y > 2 * band + 36) & (y < 2 * band + 98)
        h = np.where(chevron, h - 0.2, h)
        emit[chevron] = np.maximum(emit[chevron], (0.45, 0.22, 0.85))
    bolt_mask = bolts(x, y, centers, r=6)
    h = np.where(bolt_mask, np.maximum(h, 1.1), h)
    base = (0.25, 0.29, 0.36)
    albedo, rough, metallic, ao = finish(rng, base, h, groove, bolt_mask, wear, emit, base_rough=0.55, metal=0.5)
    save_set("nova_wall", albedo, h, rough, metallic, ao, emit, normal_strength=5.0)


def make_crate(rng):
    x, y = grid()
    frame = 56
    h = plate_height(x, y, 0, 0, N, N, gap=4, bevel=16)
    inner = inside(x, y, frame, frame, N - frame, N - frame)
    h = np.where(inner, h * 0.6 - 0.25, h)
    groove = (h <= 0.0)
    wear = (edge_distance(x, y, 0, 0, N, N) < 20) & (edge_distance(x, y, 0, 0, N, N) >= 4)
    emit = np.zeros((N, N, 3))
    centers = [(30, 30), (N - 30, 30), (30, N - 30), (N - 30, N - 30)]
    bolt_mask = bolts(x, y, centers, r=8)
    base = (0.19, 0.22, 0.28)
    albedo, rough, metallic, ao = finish(rng, base, h, groove, bolt_mask, wear, emit, base_rough=0.6, metal=0.5)
    # Faixas de perigo em âmbar na moldura.
    border = ~inner & (edge_distance(x, y, 0, 0, N, N) > 10) & (edge_distance(x, y, 0, 0, N, N) < frame - 10)
    stripes = (((x + y) // 22) % 2 == 0) & border & ~bolt_mask
    albedo = np.where(stripes[..., None], np.array([0.78, 0.46, 0.06])[None, None, :] * (0.85 + 0.15 * fbm(rng, 1.2)[..., None]), albedo)
    albedo = np.where((border & ~stripes & ~bolt_mask)[..., None], albedo * 0.7, albedo)
    rough = np.where(stripes, 0.6, rough)
    metallic = np.where(stripes, 0.25, metallic)
    # Luz de estado ciano no centro.
    led = inside(x, y, N // 2 - 70, N // 2 - 5, N // 2 + 70, N // 2 + 5)
    emit[led] = (0.12, 0.7, 1.0)
    save_set("nova_crate", albedo, h, rough, metallic, ao, emit, normal_strength=5.0)


def make_metal(rng):
    """Metal escovado escuro para armas e inimigos."""
    x, y = grid()
    brushed = fbm(rng, 0.3)
    streak = np.repeat(fbm(rng, 2.2, N)[:, :1], N, axis=1) * 0.5 + brushed * 0.5
    h = (streak - 0.5) * 0.25
    groove = np.zeros((N, N), dtype=bool)
    for k in range(0, N, 128):
        groove |= (np.abs(y - k) < 2) | (np.abs(x - k) < 2)
    h = np.where(groove, -0.8, h)
    centers = [(cx, cy) for cx in range(64, N, 128) for cy in range(64, N, 128)]
    bolt_mask = bolts(x, y, centers, r=5)
    h = np.where(bolt_mask, np.maximum(h, 0.9), h)
    wear = (np.abs(np.minimum(x % 128, 128 - x % 128)) < 14) & ~groove
    emit = np.zeros((N, N, 3))
    base = (0.17, 0.19, 0.24)
    albedo, rough, metallic, ao = finish(rng, base, h, groove, bolt_mask, wear, emit, base_rough=0.4, metal=0.85, tint_noise=0.04)
    save_set("nova_metal", albedo, h, rough, metallic, ao, emit, normal_strength=3.0)


IMPORT_TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://{path}"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map={normal}
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""


def write_imports():
    for png in sorted(TEX.glob("*.png")):
        normal = 1 if png.name.endswith("_normal.png") else 0
        rel = png.relative_to(ROOT).as_posix()
        (png.parent / (png.name + ".import")).write_text(IMPORT_TEMPLATE.format(path=rel, normal=normal))


# ---------------------------------------------------------------------------
# Materiais (.tres)
# ---------------------------------------------------------------------------
def write_material(name, tex, scale, emission_energy=0.0, triplanar_world=True, emissive_only=False):
    lines = ['[gd_resource type="StandardMaterial3D" load_steps=5 format=3]', ""]
    ids = {}
    n = 0
    for suffix in ("albedo", "normal", "orm", "emit"):
        if suffix == "emit" and emission_energy <= 0.0:
            continue
        n += 1
        ids[suffix] = f"{n}_{suffix}"
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/textures/pbr/{tex}_{suffix}.png" id="{ids[suffix]}"]')
    lines += ["", "[resource]",
              f'albedo_texture = ExtResource("{ids["albedo"]}")',
              "metallic = 1.0",
              f'metallic_texture = ExtResource("{ids["orm"]}")',
              "metallic_texture_channel = 2",
              "roughness = 1.0",
              f'roughness_texture = ExtResource("{ids["orm"]}")',
              "roughness_texture_channel = 1",
              "normal_enabled = true",
              f'normal_texture = ExtResource("{ids["normal"]}")',
              "normal_scale = 1.0"]
    if emission_energy > 0.0:
        lines += ["emission_enabled = true", "emission = Color(1, 1, 1, 1)",
                  f"emission_energy_multiplier = {emission_energy:g}",
                  f'emission_texture = ExtResource("{ids["emit"]}")']
    lines += ["uv1_scale = Vector3(%g, %g, %g)" % (scale, scale, scale), "uv1_triplanar = true",
              "uv1_triplanar_sharpness = 4.0"]
    if triplanar_world:
        lines.append("uv1_world_triplanar = true")
    lines.append("texture_filter = 5")
    MAT.mkdir(parents=True, exist_ok=True)
    (MAT / f"{name}.tres").write_text("\n".join(lines) + "\n")


def write_materials():
    write_material("nova_floor", "nova_floor", 0.5, emission_energy=1.6)
    write_material("nova_wall", "nova_wall", 0.5, emission_energy=1.4)
    write_material("nova_crate", "nova_crate", 0.5, emission_energy=1.5, triplanar_world=False)
    write_material("nova_metal", "nova_metal", 3.0, triplanar_world=False)
    for name, color, energy in (("nova_glow_cyan", (0.208, 0.839, 1.0), 3.2), ("nova_glow_violet", (0.62, 0.36, 1.0), 3.0),
                                ("nova_glow_red", (1.0, 0.25, 0.35), 3.4)):
        (MAT / f"{name}.tres").write_text(
            '[gd_resource type="StandardMaterial3D" format=3]\n\n[resource]\n'
            f"albedo_color = Color({color[0] * 0.15:.3f}, {color[1] * 0.15:.3f}, {color[2] * 0.15:.3f}, 1)\n"
            "roughness = 0.35\nemission_enabled = true\n"
            f"emission = Color({color[0]}, {color[1]}, {color[2]}, 1)\nemission_energy_multiplier = {energy}\n")


# ---------------------------------------------------------------------------
# Malhas (.obj)
# ---------------------------------------------------------------------------
class Mesh:
    def __init__(self):
        self.v = []
        self.faces = []  # (indices, normal)

    def add_quad(self, a, b, c, d):
        self.add_poly([a, b, c, d])

    def add_poly(self, pts):
        pts = [np.array(p, dtype=float) for p in pts]
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        length = np.linalg.norm(n)
        if length < 1e-12:
            return
        n = n / length
        base = len(self.v)
        self.v.extend(pts)
        self.faces.append((list(range(base, base + len(pts))), n))

    def transformed(self, position=(0, 0, 0), rotation_deg=(0, 0, 0)):
        rx, ry, rz = [math.radians(a) for a in rotation_deg]
        cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
        mx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
        my = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
        mz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
        m = my @ mx @ mz
        out = Mesh()
        out.v = [m @ p + np.array(position) for p in self.v]
        out.faces = [(idx, m @ n) for idx, n in self.faces]
        return out

    def merge(self, other):
        base = len(self.v)
        self.v.extend(other.v)
        self.faces.extend([([i + base for i in idx], n) for idx, n in other.faces])
        return self

    def triangle_count(self):
        return sum(len(idx) - 2 for idx, _ in self.faces)

    def write_obj(self, path, name):
        path.parent.mkdir(parents=True, exist_ok=True)
        lines = [f"# Projeto NOVA - modelo original gerado por tools/generate_visuals.py", f"o {name}"]
        vt_lines, vn_lines, f_lines = [], [], []
        for k, p in enumerate(self.v):
            lines.append("v %.5f %.5f %.5f" % tuple(p))
        for idx, n in self.faces:
            vn_lines.append("vn %.5f %.5f %.5f" % tuple(n))
            ni = len(vn_lines)
            axis = int(np.argmax(np.abs(n)))
            uv = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[axis]
            corners = []
            for i in idx:
                vt_lines.append("vt %.5f %.5f" % (self.v[i][uv[0]] * 0.5, self.v[i][uv[1]] * 0.5))
                corners.append(f"{i + 1}/{len(vt_lines)}/{ni}")
            for t in range(1, len(corners) - 1):
                f_lines.append("f %s %s %s" % (corners[0], corners[t], corners[t + 1]))
        path.write_text("\n".join(lines + vt_lines + vn_lines + f_lines) + "\n")


def chamfer_box(w, h, d, c, center=(0, 0, 0)):
    """Caixa com as 12 arestas chanfradas (visual 'hard-surface')."""
    c = min(c, w / 2.1, h / 2.1, d / 2.1)
    hx, hy, hz = w / 2, h / 2, d / 2
    ix, iy, iz = hx - c, hy - c, hz - c
    m = Mesh()
    sx = (-1, 1)
    # Faces principais.
    for s in sx:
        m.add_quad((s * hx, -iy, -iz), (s * hx, iy, -iz), (s * hx, iy, iz), (s * hx, -iy, iz)) if s > 0 else m.add_quad((s * hx, -iy, iz), (s * hx, iy, iz), (s * hx, iy, -iz), (s * hx, -iy, -iz))
        m.add_quad((-ix, s * hy, -iz), (ix, s * hy, -iz), (ix, s * hy, iz), (-ix, s * hy, iz)) if s < 0 else m.add_quad((-ix, s * hy, iz), (ix, s * hy, iz), (ix, s * hy, -iz), (-ix, s * hy, -iz))
        m.add_quad((-ix, -iy, s * hz), (ix, -iy, s * hz), (ix, iy, s * hz), (-ix, iy, s * hz)) if s > 0 else m.add_quad((-ix, iy, s * hz), (ix, iy, s * hz), (ix, -iy, s * hz), (-ix, -iy, s * hz))
    # Chanfros das arestas (12) e cantos (8): fecho convexo simples por faces triangulares.
    corners = [(a, b, e) for a in sx for b in sx for e in sx]
    verts = {}
    for a, b, e in corners:
        verts[(a, b, e, 0)] = (a * hx, b * iy, e * iz)   # na face X
        verts[(a, b, e, 1)] = (a * ix, b * hy, e * iz)   # na face Y
        verts[(a, b, e, 2)] = (a * ix, b * iy, e * hz)   # na face Z
    def orient(poly):
        # Garante que a normal aponte para fora do centro.
        pts = [np.array(p) for p in poly]
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        centroid = sum(pts) / len(pts)
        return poly if np.dot(n, centroid) > 0 else list(reversed(poly))
    for a, b, e in corners:  # cantos
        m.add_poly(orient([verts[(a, b, e, 0)], verts[(a, b, e, 1)], verts[(a, b, e, 2)]]))
    for a in sx:  # arestas paralelas a X (entre faces Y e Z)
        for b in sx:
            for e in sx:
                pass
    edges = []
    for b in sx:
        for e in sx:  # aresta ao longo de X, entre a=-1 e a=+1
            edges.append(((-1, b, e, 1), (1, b, e, 1), (1, b, e, 2), (-1, b, e, 2)))
    for a in sx:
        for e in sx:  # ao longo de Y
            edges.append(((a, -1, e, 0), (a, 1, e, 0), (a, 1, e, 2), (a, -1, e, 2)))
    for a in sx:
        for b in sx:  # ao longo de Z
            edges.append(((a, b, -1, 0), (a, b, 1, 0), (a, b, 1, 1), (a, b, -1, 1)))
    for quad in edges:
        m.add_poly(orient([verts[k] for k in quad]))
    return m.transformed(center)


def prism(radius, length, sides=8, axis="z", cap_radius=None, center=(0, 0, 0)):
    """Prisma poligonal (cano, anel) ao longo de um eixo; a tampa pode ser menor (chanfro)."""
    cap_radius = radius * 0.85 if cap_radius is None else cap_radius
    m = Mesh()
    half = length / 2
    ring = lambda r, z: [(r * math.cos(2 * math.pi * i / sides + math.pi / sides), r * math.sin(2 * math.pi * i / sides + math.pi / sides), z) for i in range(sides)]
    mid, front, back = ring(radius, 0), ring(cap_radius, half), ring(cap_radius, -half)
    mid_f, mid_b = ring(radius, half - length * 0.12), ring(radius, -half + length * 0.12)
    for i in range(sides):
        j = (i + 1) % sides
        m.add_quad(mid_f[i], mid_f[j], mid_b[j], mid_b[i])
        m.add_quad(front[i], front[j], mid_f[j], mid_f[i])
        m.add_quad(mid_b[i], mid_b[j], back[j], back[i])
    m.add_poly(list(reversed(front)))
    m.add_poly(back)
    # orienta para fora
    fixed = Mesh()
    for idx, n in m.faces:
        pts = [m.v[i] for i in idx]
        centroid = sum(pts) / len(pts)
        normal = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        fixed.add_poly(pts if np.dot(normal, centroid) > 0 or abs(centroid[2]) > half * 0.99 and np.dot(normal, np.array([0, 0, 1 if centroid[2] > 0 else -1])) > 0 else list(reversed(pts)))
    rot = {"z": (0, 0, 0), "x": (0, 90, 0), "y": (90, 0, 0)}[axis]
    return fixed.transformed(center, rot)


def part(mesh, position=(0, 0, 0), rotation=(0, 0, 0)):
    return mesh.transformed(position, rotation)


def build_weapon():
    """Pulso Zéfiro: fuzil de pulso compacto. Frente = -Z, o mesmo encaixe do modelo antigo."""
    body = Mesh()
    body.merge(chamfer_box(0.075, 0.112, 0.38, 0.014))
    body.merge(chamfer_box(0.05, 0.016, 0.30, 0.005, (0, 0.062, -0.02)))                 # trilho superior
    body.merge(chamfer_box(0.082, 0.05, 0.14, 0.01, (0, -0.02, 0.07)))                   # câmara de energia
    for k in range(3):                                                                    # ventilações
        body.merge(chamfer_box(0.0785, 0.012, 0.03, 0.002, (0, 0.01, -0.12 + k * 0.045)))
    barrel = Mesh()
    barrel.merge(chamfer_box(0.058, 0.064, 0.17, 0.012, (0, 0.02, -0.27)))                # protetor
    barrel.merge(prism(0.016, 0.20, 8, "z", 0.014, (0, 0.022, -0.40)))                    # cano
    barrel.merge(prism(0.026, 0.05, 8, "z", 0.022, (0, 0.022, -0.47)))                    # freio de boca
    barrel.merge(chamfer_box(0.05, 0.012, 0.05, 0.003, (0, 0.022, -0.43)))
    barrel.merge(chamfer_box(0.012, 0.05, 0.05, 0.003, (0, 0.022, -0.43)))
    stock = Mesh()
    stock.merge(chamfer_box(0.05, 0.088, 0.16, 0.014, (0, -0.012, 0.0)))
    stock.merge(chamfer_box(0.058, 0.11, 0.03, 0.008, (0, -0.012, 0.09)))                # placa de ombro
    stock.merge(chamfer_box(0.036, 0.03, 0.10, 0.008, (0, 0.045, -0.02)))                # apoio da bochecha
    grip = chamfer_box(0.042, 0.11, 0.052, 0.01)
    magazine = Mesh()
    magazine.merge(chamfer_box(0.046, 0.12, 0.066, 0.01))
    magazine.merge(chamfer_box(0.05, 0.016, 0.074, 0.004, (0, -0.062, 0)))
    sight = Mesh()
    sight.merge(chamfer_box(0.03, 0.016, 0.09, 0.004))
    sight.merge(chamfer_box(0.01, 0.034, 0.012, 0.002, (0, 0.02, -0.03)))
    sight.merge(chamfer_box(0.044, 0.026, 0.012, 0.003, (0, 0.012, 0.03)))
    accent = Mesh()   # peças luminosas, em coordenadas do modelo (nó na origem)
    for side in (-1, 1):
        accent.merge(chamfer_box(0.004, 0.012, 0.20, 0.001, (side * 0.0385, 0.012, -0.03)))
        accent.merge(chamfer_box(0.004, 0.012, 0.10, 0.001, (side * 0.0305, 0.026, -0.28)))
    accent.merge(chamfer_box(0.02, 0.008, 0.16, 0.002, (0, 0.074, -0.02)))
    for side in (-1, 1):                                                                  # janelas do cartucho de energia
        accent.merge(chamfer_box(0.005, 0.075, 0.04, 0.001, (side * 0.0238, -0.105, -0.07)))
    out = MODELS / "weapons"
    for name, mesh in [("zephyr_body", body), ("zephyr_barrel", barrel), ("zephyr_stock", stock), ("zephyr_grip", grip),
                       ("zephyr_magazine", magazine), ("zephyr_sight", sight), ("zephyr_accent", accent)]:
        mesh.write_obj(out / f"{name}.obj", name)
    return {"body": body, "barrel": barrel, "stock": stock, "grip": grip, "magazine": magazine, "sight": sight, "accent": accent}


def build_enemy():
    """Rastreador: predador bípede encurvado, com lâminas nos antebraços. Frente = -Z, altura ~1,8 m."""
    body = Mesh()
    body.merge(part(chamfer_box(0.50, 0.62, 0.36, 0.07), (0, 1.12, 0.02), (12, 0, 0)))                  # tronco
    body.merge(part(chamfer_box(0.40, 0.22, 0.30, 0.05), (0, 0.72, 0.06), (6, 0, 0)))                    # pelve
    body.merge(part(chamfer_box(0.30, 0.22, 0.30, 0.05), (0, 1.60, -0.14), (-6, 0, 0)))                  # cabeça
    body.merge(part(chamfer_box(0.20, 0.14, 0.34, 0.04), (-0.34, 1.40, 0.0), (0, 0, 18)))                # ombro E
    body.merge(part(chamfer_box(0.20, 0.14, 0.34, 0.04), (0.34, 1.40, 0.0), (0, 0, -18)))                # ombro D
    for side in (-1, 1):
        body.merge(part(chamfer_box(0.14, 0.46, 0.17, 0.035), (side * 0.19, 0.46, 0.10), (-22, 0, side * 4)))   # coxa
        body.merge(part(chamfer_box(0.11, 0.46, 0.13, 0.03), (side * 0.2, 0.17, 0.0), (18, 0, 0)))              # canela
        body.merge(part(chamfer_box(0.15, 0.07, 0.30, 0.025), (side * 0.2, 0.04, -0.10)))                       # pé
        body.merge(part(chamfer_box(0.10, 0.34, 0.10, 0.025), (side * 0.40, 1.08, -0.04), (-28, 0, side * 10))) # braço
        body.merge(part(chamfer_box(0.08, 0.10, 0.62, 0.02), (side * 0.43, 0.82, -0.34), (-8, 0, 0)))           # lâmina
    body.merge(part(prism(0.10, 0.34, 8, "y", 0.085, (0, 1.20, 0.30))))                                       # reator nas costas
    for k in range(3):
        body.merge(part(chamfer_box(0.30, 0.025, 0.10, 0.006), (0, 1.02 + k * 0.12, 0.32)))
    eye = chamfer_box(0.52, 0.10, 0.10, 0.025)
    out = MODELS / "enemies"
    body.write_obj(out / "stalker_body.obj", "stalker_body")
    eye.write_obj(out / "stalker_eye.obj", "stalker_eye")
    return {"body": body, "eye": eye}


def build_arena_props():
    """Coberturas chanfradas, nos tamanhos usados pela arena."""
    sizes = {}
    return sizes


def chamfer_for(size):
    return min(0.18, min(size) * 0.12)


def write_chamfer_obj(size):
    w, h, d = size
    name = "chamfer_%gx%gx%g" % (w, h, d)
    mesh = chamfer_box(w, h, d, chamfer_for(size))
    mesh.write_obj(MODELS / "arena" / f"{name}.obj", name)
    return f"res://assets/models/arena/{name}.obj"


def main():
    rng = np.random.default_rng(SEED)
    make_floor(rng)
    make_wall(rng)
    make_crate(rng)
    make_metal(rng)
    write_imports()
    write_materials()
    parts = build_weapon()
    enemy = build_enemy()
    print("Triângulos: arma %d, inimigo %d" % (sum(m.triangle_count() for m in parts.values()), sum(m.triangle_count() for m in enemy.values())))


if __name__ == "__main__":
    main()
