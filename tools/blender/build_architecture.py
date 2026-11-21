"""Peças de arquitetura da Arena Zênite, modeladas no Blender por script.

Cada peça tem o mesmo volume da colisão em caixa usada pelo jogo (a colisão não
muda), mas com forma de verdade: base e capitel, chanfros, rasgos, nichos,
painéis rebaixados e suportes. As faixas luminosas saem em uma malha separada
(`*_glow.obj`), com material emissivo próprio.
"""
from pathlib import Path

import nova_bpy as nb

OUT = Path(__file__).resolve().parents[2] / "assets/models/arena"


def _save(name, parts, glow_parts=None, smooth=35.0):
    report = {}
    obj = nb.join(name, parts)
    nb.delete_cutters()
    nb.finish(obj, smooth)
    report[name] = nb.export_obj(obj, OUT / f"{name}.obj")
    if glow_parts:
        glow = nb.join(f"{name}_glow", glow_parts)
        nb.finish(glow, 10.0)
        report[f"{name}_glow"] = nb.export_obj(glow, OUT / f"{name}_glow.obj")
    return report


def pillar(w=1.6, h=6.0, d=1.6):
    """Coluna: plinto, fuste chanfrado com canaletas, anel central e capitel."""
    z0 = -h / 2
    parts = [
        nb.box("plinth", (w, d, 0.5), (0, 0, z0 + 0.25), bevel=0.05, segments=2),
        nb.box("plinth_step", (w * 0.9, d * 0.9, 0.2), (0, 0, z0 + 0.6), bevel=0.03),
    ]
    shaft = nb.box("shaft", (w * 0.72, d * 0.72, h - 1.4), (0, 0, 0.05), bevel=0.08, segments=2)
    for axis in (0, 1):
        size = (0.12, d, h - 2.2) if axis == 0 else (w, 0.12, h - 2.2)
        offset = (w * 0.36, 0, 0.05) if axis == 0 else (0, d * 0.36, 0.05)
        for sign in (-1, 1):
            groove = nb.box(f"groove{axis}{sign}", size, (offset[0] * sign, offset[1] * sign, offset[2]))
            groove.scale = (0.5 if axis == 0 else 1, 1 if axis == 0 else 0.5, 1)
            nb.cut(shaft, groove)
    parts.append(shaft)
    parts.append(nb.box("ring", (w * 0.86, d * 0.86, 0.22), (0, 0, 0.4), bevel=0.04))
    parts.append(nb.box("capital", (w, d, 0.4), (0, 0, h / 2 - 0.2), bevel=0.05))
    parts.append(nb.box("capital_under", (w * 0.88, d * 0.88, 0.2), (0, 0, h / 2 - 0.5), bevel=0.03))
    glow = [nb.box(f"glow{k}", (0.05, 0.05, h - 2.6), (x, y, 0.05)) for k, (x, y) in
            enumerate(((w * 0.36 - 0.02, 0), (-w * 0.36 + 0.02, 0), (0, d * 0.36 - 0.02), (0, -d * 0.36 + 0.02)))]
    return _save("arch_pillar", parts, glow)


def buttress(w=1.6, h=7.0, d=0.9):
    """Contraforte encostado na parede (parede em +Y local): degraus, painel e mão-francesa."""
    z0 = -h / 2
    parts = [
        nb.box("foot", (w, d, 0.6), (0, 0, z0 + 0.3), bevel=0.05),
        nb.box("body", (w * 0.8, d * 0.75, h - 1.4), (0, d * 0.12, 0.1), bevel=0.06),
        nb.box("panel", (w * 0.55, 0.06, h - 2.6), (0, -d * 0.27, 0.0), bevel=0.02),
        nb.box("cap", (w, d, 0.3), (0, 0, h / 2 - 0.15), bevel=0.04),
    ]
    bracket = nb.wedge("bracket", (w * 0.7, d * 0.9, 0.7), (0, 0.0, h / 2 - 0.65), (0, 0, 180), taper=0.6, bevel=0.03)
    parts.append(bracket)
    vent = nb.box("vent", (w * 0.4, 0.3, 0.06), (0, -d * 0.3, z0 + 1.2))
    nb.array(vent, 4, (0, 0, 0.14))
    nb.cut(parts[1], vent)
    glow = [nb.box("glow", (0.08, 0.04, h - 3.2), (0, -d * 0.31, 0.1))]
    return _save("arch_buttress", parts, glow)


def gate(w=10.0, h=5.5, d=1.0):
    """Portal: dois montantes com nichos e uma verga com emissores; vão livre de 8 m."""
    parts = []
    for sign in (-1, 1):
        post = nb.box(f"post{sign}", (1.0, d, h - 0.5), (sign * 4.5, 0, -0.25), bevel=0.06)
        niche = nb.box(f"niche{sign}", (0.6, 0.3, h - 1.8), (sign * 4.5, -d * 0.5, -0.4))
        nb.cut(post, niche)
        parts.append(post)
        parts.append(nb.box(f"post_base{sign}", (1.3, d * 1.25, 0.5), (sign * 4.5, 0, -h / 2 + 0.25), bevel=0.05))
    lintel = nb.box("lintel", (w, d, 0.5), (0, 0, h / 2 - 0.25), bevel=0.06)
    for k in range(5):
        nb.cut(lintel, nb.box(f"lintel_slot{k}", (0.9, 0.3, 0.16), (-3.6 + k * 1.8, -d * 0.5, h / 2 - 0.25)))
    parts.append(lintel)
    parts.append(nb.box("lintel_top", (w * 0.96, d * 0.8, 0.18), (0, 0, h / 2 + 0.05), bevel=0.03))
    glow = [nb.box(f"emit{k}", (0.8, 0.05, 0.1), (-3.6 + k * 1.8, -d * 0.36, h / 2 - 0.25)) for k in range(5)]
    for sign in (-1, 1):
        glow.append(nb.box(f"niche_glow{sign}", (0.08, 0.05, h - 2.2), (sign * 4.5, -d * 0.36, -0.4)))
    return _save("arch_gate", parts, glow)


def barrier(name, w, h, d):
    """Barreira de cobertura: pé largo, corpo com painéis rebaixados e topo inclinado."""
    long_axis_x = w >= d
    length, depth = (w, d) if long_axis_x else (d, w)
    z0 = -h / 2

    def sz(lx, dy, hz):
        return (lx, dy, hz) if long_axis_x else (dy, lx, hz)

    def loc(x, y, z):
        return (x, y, z) if long_axis_x else (y, x, z)

    body = nb.box("body", sz(length, depth * 0.78, h * 0.8), loc(0, 0, z0 + h * 0.4), bevel=0.05)
    panels = max(2, int(length // 1.5))
    step = length / panels
    for k in range(panels):
        for side in (-1, 1):
            nb.cut(body, nb.box(f"inset{k}{side}", sz(step * 0.72, 0.08, h * 0.45),
                                loc(-length / 2 + step * (k + 0.5), side * depth * 0.39, z0 + h * 0.42)))
    parts = [
        nb.box("foot", sz(length, depth, 0.16), loc(0, 0, z0 + 0.08), bevel=0.03),
        body,
        nb.box("top", sz(length, depth * 0.95, h * 0.2), loc(0, 0, z0 + h * 0.9), bevel=0.06),
    ]
    glow = [nb.box("strip", sz(length * 0.92, depth * 0.97, 0.035), loc(0, 0, z0 + h * 0.78))]
    return _save(name, parts, glow)


def crate(name, s):
    """Caixa de carga: moldura de arestas, painéis rebaixados nas faces e cantoneiras."""
    core = nb.box("core", (s * 0.94, s * 0.94, s * 0.94), (0, 0, 0), bevel=s * 0.03)
    for axis in range(3):
        for side in (-1, 1):
            size = [s * 0.7] * 3
            size[axis] = s * 0.1
            pos = [0.0, 0.0, 0.0]
            pos[axis] = side * s * 0.47
            nb.cut(core, nb.box(f"panel{axis}{side}", tuple(size), tuple(pos)))
    parts = [core]
    for x in (-1, 1):
        for y in (-1, 1):
            parts.append(nb.box(f"edge_v{x}{y}", (s * 0.12, s * 0.12, s), (x * s * 0.44, y * s * 0.44, 0), bevel=s * 0.02))
    for z in (-1, 1):
        for x in (-1, 1):
            parts.append(nb.box(f"edge_x{z}{x}", (s, s * 0.1, s * 0.1), (0, x * s * 0.45, z * s * 0.45), bevel=s * 0.015))
            parts.append(nb.box(f"edge_y{z}{x}", (s * 0.1, s, s * 0.1), (x * s * 0.45, 0, z * s * 0.45), bevel=s * 0.015))
    glow = [nb.box("status", (s * 0.3, s * 0.02, s * 0.05), (0, -s * 0.475, s * 0.25))]
    return _save(name, parts, glow)


def block(name, w, h, d):
    """Bloco de plataforma/degrau: corpo chanfrado com friso de borda e laterais em painéis."""
    body = nb.box("body", (w, d, h * 0.86), (0, 0, -h * 0.07), bevel=min(0.08, h * 0.1))
    parts = [body, nb.box("lip", (w * 1.0, d * 1.0, h * 0.14), (0, 0, h * 0.43), bevel=min(0.04, h * 0.05))]
    glow = [nb.box("edge", (w * 0.96, d * 0.96, 0.025), (0, 0, h * 0.355))]
    return _save(name, parts, glow)


def pylon(w=1.2, h=5.0, d=1.2):
    """Poste de luz dos cantos: base, coluna com aletas e luminária no topo."""
    parts = [nb.box("base", (w, d, 0.6), (0, 0, -h / 2 + 0.3), bevel=0.06),
             nb.box("column", (w * 0.6, d * 0.6, h - 1.4), (0, 0, -0.1), bevel=0.05)]
    for k in range(6):
        parts.append(nb.box(f"fin{k}", (w * 0.78, d * 0.78, 0.06), (0, 0, -h / 2 + 1.2 + k * 0.45), bevel=0.01))
    parts.append(nb.box("housing", (w, d, 0.5), (0, 0, h / 2 - 0.45), bevel=0.06))
    glow = [nb.box("lamp", (w * 0.82, d * 0.82, 0.14), (0, 0, h / 2 - 0.12))]
    return _save("arch_pylon", parts, glow)


def build() -> dict:
    nb.reset()
    report = {}
    report.update(pillar())
    report.update(buttress())
    report.update(gate())
    report.update(pylon())
    report.update(barrier("cover_barrier_6", 6.0, 1.2, 0.8))
    report.update(barrier("cover_barrier_7", 7.0, 1.2, 0.8))
    report.update(barrier("cover_barrier_side_6", 0.8, 1.2, 6.0))
    report.update(crate("crate_2", 2.0))
    report.update(crate("crate_1_5", 1.5))
    for (w, h, d) in ((3, 0.5, 3), (3, 1.0, 3), (3, 1.4, 3), (6, 1.4, 12)):
        report.update(block("block_%gx%gx%g" % (w, h, d), w, h, d))
    return report


if __name__ == "__main__":
    import sys
    sys.path.insert(0, str(Path(__file__).parent))
    print(build())
