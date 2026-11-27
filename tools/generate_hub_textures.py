#!/usr/bin/env python3
"""Texturas procedurais do lobby "Bastião Órion" (assets/textures/hub/).

Tudo original, gerado por ruído (numpy), sem fontes externas:
  - planet_albedo.png  (1024x512, equirretangular): planeta oceânico azul-violeta com
    continentes claros e faixas de nuvens; o shader do céu o desenha e ilumina;
  - sky_nebula.png     (1024x512, equirretangular): nebulosa e faixa galáctica em
    azul/violeta (as estrelas nítidas vêm do shader);
  - puddle_mask.png    (512x512, repetível): manchas de água do piso molhado;
  - banner_nova.png    (256x512): estandarte vermelho com o emblema ORIGINAL do NOVA
    (estrela de quatro pontas do logotipo, órbita e losango), borda e franja.

Uso (qualquer Python 3 com numpy; aqui, o do Blender headless):
    /tmp/claude-0/tools/blenv/bin/python -I tools/generate_hub_textures.py
Texturas ≤ 1024 px (regra mobile; o pacote HD pode trazer versões maiores).
"""
import math
import struct
import zlib
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/textures/hub"
RNG_SEED = 20261127


def write_png(path: Path, rgb: np.ndarray) -> None:
    """PNG RGB/RGBA de 8 bits sem dependências (zlib + struct)."""
    data = np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8)
    h, w, c = data.shape
    color_type = 6 if c == 4 else 2
    raw = b"".join(b"\x00" + data[y].tobytes() for y in range(h))

    def chunk(tag: bytes, payload: bytes) -> bytes:
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, color_type, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)
    print(f"  {path.relative_to(ROOT)} {w}x{h}")


# --- Ruído 3D por valor (amostrado na esfera: sem emenda na longitude) ----------------

class ValueNoise3D:
    def __init__(self, seed: int, size: int = 64) -> None:
        rng = np.random.default_rng(seed)
        self.size = size
        self.grid = rng.random((size, size, size)).astype(np.float32)

    def sample(self, p: np.ndarray) -> np.ndarray:
        s = self.size
        f = np.floor(p)
        t = p - f
        t = t * t * (3 - 2 * t)
        i = f.astype(np.int64)
        out = 0.0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = (t[..., 0] if dx else 1 - t[..., 0]) * (t[..., 1] if dy else 1 - t[..., 1]) * (t[..., 2] if dz else 1 - t[..., 2])
                    out = out + w * self.grid[(i[..., 0] + dx) % s, (i[..., 1] + dy) % s, (i[..., 2] + dz) % s]
        return out

    def fbm(self, p: np.ndarray, octaves: int, lacunarity: float = 2.0, gain: float = 0.5) -> np.ndarray:
        total = np.zeros(p.shape[:-1], np.float32)
        amp, norm = 1.0, 0.0
        q = p.copy()
        for k in range(octaves):
            total += amp * self.sample(q + k * 17.31)
            norm += amp
            amp *= gain
            q = q * lacunarity
        return total / norm


def sphere_dirs(w: int, h: int) -> np.ndarray:
    """Direções unitárias de uma imagem equirretangular (y = cima)."""
    u = (np.arange(w) + 0.5) / w
    v = (np.arange(h) + 0.5) / h
    lon = (u - 0.5) * 2 * math.pi
    lat = (0.5 - v) * math.pi
    lon, lat = np.meshgrid(lon, lat)
    return np.stack([np.cos(lat) * np.sin(lon), np.sin(lat), -np.cos(lat) * np.cos(lon)], axis=-1).astype(np.float32)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t[..., None]


def planet(w=1024, h=512) -> np.ndarray:
    noise = ValueNoise3D(RNG_SEED)
    d = sphere_dirs(w, h)
    warp = noise.fbm(d * 2.2 + 5.0, 4)
    land = noise.fbm(d * 3.0 + warp[..., None] * 1.4, 6)
    lat = d[..., 1]
    ocean_deep = np.array([0.05, 0.10, 0.30], np.float32)
    ocean_light = np.array([0.16, 0.32, 0.62], np.float32)
    shore = np.array([0.38, 0.52, 0.66], np.float32)
    land_col = np.array([0.30, 0.34, 0.40], np.float32)
    land_hi = np.array([0.62, 0.60, 0.62], np.float32)
    col = mix(ocean_deep, ocean_light, smoothstep(0.3, 0.55, land))
    is_land = smoothstep(0.55, 0.585, land)
    lc = mix(land_col, land_hi, smoothstep(0.45, 0.75, noise.fbm(d * 14.0, 5) * 0.6 + land * 0.4))
    lc = mix(shore, lc, smoothstep(0.57, 0.63, land))
    col = mix(col, lc, is_land)
    # Calotas polares.
    ice = smoothstep(0.91, 0.97, np.abs(lat) + (noise.fbm(d * 6.0, 3) - 0.5) * 0.12)
    col = mix(col, np.array([0.9, 0.93, 0.98], np.float32), ice)
    # Nuvens em faixas torcidas.
    swirl = noise.fbm(d * np.array([2.0, 7.0, 2.0], np.float32) + warp[..., None] * 2.5, 6)
    clouds = smoothstep(0.5, 0.72, swirl) * 0.9 + smoothstep(0.62, 0.8, noise.fbm(d * 12.0 + 2.0, 4)) * 0.3
    col = mix(col, np.array([0.92, 0.94, 1.0], np.float32), clouds)
    return np.clip(col, 0, 1)


def nebula(w=1024, h=512) -> np.ndarray:
    noise = ValueNoise3D(RNG_SEED + 7)
    d = sphere_dirs(w, h)
    # Faixa galáctica inclinada.
    axis = np.array([0.35, 0.82, 0.45], np.float32)
    axis /= np.linalg.norm(axis)
    band = 1.0 - np.abs(d @ axis)
    band = smoothstep(0.55, 1.0, band) ** 2
    n1 = noise.fbm(d * 3.0, 6)
    n2 = noise.fbm(d * 7.0 + 3.0, 5)
    dust = smoothstep(0.45, 0.8, n1) * band
    glow = smoothstep(0.35, 0.9, n2) * (0.35 + band)
    base = np.array([0.012, 0.016, 0.05], np.float32)
    violet = np.array([0.28, 0.12, 0.42], np.float32)
    blue = np.array([0.10, 0.22, 0.55], np.float32)
    col = base + violet[None, None] * (glow * 0.55)[..., None] + blue[None, None] * (dust * 0.9)[..., None]
    # Poeira escura cortando a faixa.
    dark = smoothstep(0.55, 0.7, noise.fbm(d * 11.0 + 9.0, 4)) * band
    col *= (1.0 - 0.55 * dark)[..., None]
    # Horizonte (embaixo) com o brilho da cidade.
    horizon = smoothstep(0.25, -0.05, d[..., 1])
    col += np.array([0.10, 0.12, 0.26], np.float32) * horizon[..., None]
    return np.clip(col, 0, 1)


def puddles(size=512) -> np.ndarray:
    noise = ValueNoise3D(RNG_SEED + 3, size=32)
    u = (np.arange(size) + 0.5) / size
    a, b = np.meshgrid(u * 2 * math.pi, u * 2 * math.pi)
    # Toro em 4D projetado em 3D: repetível nas duas direções.
    p = np.stack([np.cos(a) * 3.0, np.sin(a) * 3.0 + np.cos(b) * 3.0, np.sin(b) * 3.0], axis=-1).astype(np.float32)
    n = noise.fbm(p + 4.0, 5)
    fine = noise.fbm(p * 4.0 + 1.0, 3)
    m = smoothstep(0.48, 0.6, n * 0.85 + fine * 0.15)
    return np.repeat(m[..., None], 3, axis=-1)


def _star_polygon(points=4, outer=1.0, inner=0.16, minor=0.42, stretch=1.35):
    """Mesmo contorno de `nova_bpy.star_outline` (estrela do logotipo NOVA)."""
    out = []
    for i in range(points * 2):
        a = math.pi / 2 + math.pi * i / points
        r = outer if i % 2 == 0 else minor
        if i % 2 == 0 and i % 4 == 0:
            r *= stretch
        out.append((math.cos(a) * r, math.sin(a) * r))
        a2 = a + math.pi / (points * 2)
        out.append((math.cos(a2) * inner, math.sin(a2) * inner))
    return np.array(out, np.float32)


def _inside(poly: np.ndarray, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    inside = np.zeros(x.shape, bool)
    n = len(poly)
    for i in range(n):
        x0, y0 = poly[i]
        x1, y1 = poly[(i + 1) % n]
        cond = ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0 + 1e-9) + x0)
        inside ^= cond
    return inside


def banner(w=256, h=512) -> np.ndarray:
    """Estandarte: vermelho profundo com gradiente, borda dourada, emblema do NOVA
    (estrela + órbita elíptica inclinada + losango) e ponta em V com franja."""
    ss = 3  # superamostragem (bordas suaves)
    W, H = w * ss, h * ss
    x = (np.arange(W) + 0.5) / W
    y = (np.arange(H) + 0.5) / H
    X, Y = np.meshgrid(x, y)
    noise = ValueNoise3D(RNG_SEED + 11, size=32)
    weave = noise.fbm(np.stack([X * 40, Y * 80, np.zeros_like(X)], -1), 2)
    red_top = np.array([0.42, 0.03, 0.04], np.float32)
    red_bot = np.array([0.22, 0.015, 0.025], np.float32)
    col = mix(red_top, red_bot, Y.astype(np.float32))
    col *= (0.88 + 0.24 * weave)[..., None]
    alpha = np.ones_like(X)
    # Ponta em V embaixo.
    tip = 0.86 + 0.1 * (1 - np.abs(X - 0.5) * 2)
    alpha = np.where(Y > tip, 0.0, alpha)
    gold = np.array([0.95, 0.68, 0.28], np.float32)
    # Borda dourada (lados e topo) e linha seguindo a ponta.
    border = (X < 0.05) | (X > 0.95) | (Y < 0.035) | ((Y > tip - 0.03) & (Y <= tip))
    inner = ((X > 0.075) & (X < 0.085)) | ((X > 0.915) & (X < 0.925))
    col = np.where(border[..., None] | inner[..., None], gold * 0.85, col)
    # Emblema: estrela + órbita + losango.
    cx, cy, scale = 0.5, 0.40, 0.2
    ex = (X - cx) / scale
    ey = (cy - Y) / scale * (H / W) * (w / h) * 2.0
    star = _inside(_star_polygon(inner=0.24, minor=0.5, stretch=1.3), ex, ey)
    ang = math.radians(-18)
    rx = ex * math.cos(ang) - ey * math.sin(ang)
    ry = ex * math.sin(ang) + ey * math.cos(ang)
    orbit_r = np.sqrt((rx / 1.75) ** 2 + (ry / 0.62) ** 2)
    orbit = np.abs(orbit_r - 1.0) < 0.045
    # A órbita passa "atrás" da estrela no quadrante de cima.
    orbit &= ~(star & (ry > 0))
    diamond = (np.abs(ex) + np.abs(ey + 2.15)) < 0.22
    line = (np.abs(ey + 2.15) < 0.025) & (np.abs(ex) < 1.6) & ~diamond
    emblem = star | orbit | diamond | line
    halo = np.exp(-((ex ** 2 + ey ** 2) / 2.2)) * 0.25
    col = col + np.array([0.5, 0.12, 0.06], np.float32) * halo[..., None]
    col = np.where(emblem[..., None], np.array([0.98, 0.93, 0.86], np.float32), col)
    col = np.where((star & (ey > 0.1) & (ex < 0))[..., None], np.array([1.0, 0.98, 0.95], np.float32), col)
    rgba = np.concatenate([col, alpha[..., None]], axis=-1)
    rgba = rgba.reshape(h, ss, w, ss, 4).mean(axis=(1, 3))
    return np.clip(rgba, 0, 1)


def main() -> None:
    write_png(OUT / "planet_albedo.png", planet())
    write_png(OUT / "sky_nebula.png", nebula())
    write_png(OUT / "puddle_mask.png", puddles())
    write_png(OUT / "banner_nova.png", banner())


if __name__ == "__main__":
    main()
