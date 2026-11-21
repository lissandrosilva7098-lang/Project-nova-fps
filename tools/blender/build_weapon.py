"""Pulso Zéfiro — fuzil de pulso do NOVA, modelado no Blender por script.

Hard-surface: chanfros reais (Bevel com normais endurecidas), cortes booleanos
(ventilações, entalhes do trilho, janela da mira, rasgos do freio de boca), aletas
de refrigeração, capacitor lateral e cartucho de energia. As peças saem separadas
(uma por material/animação), com os nomes que o jogo usa.
"""
from pathlib import Path

import nova_bpy as nb

OUT = Path(__file__).resolve().parents[2] / "assets/models/weapons"


def body():
    parts = []
    shell = nb.box("shell", (0.064, 0.30, 0.10), (0, 0, 0), bevel=0.006, segments=3)
    vents = nb.box("vent_cutter", (0.08, 0.034, 0.009), (0, -0.075, -0.004))
    nb.array(vents, 4, (0, 0.05, 0))
    nb.cut(shell, vents)
    port = nb.box("port_cutter", (0.03, 0.06, 0.024), (0.034, 0.035, 0.03))
    nb.cut(shell, port)
    parts.append(shell)
    upper = nb.box("upper", (0.056, 0.26, 0.034), (0, 0.012, 0.064), bevel=0.004, segments=2)
    parts.append(upper)
    rail = nb.box("rail", (0.03, 0.22, 0.009), (0, 0.0, 0.0855), bevel=0.0015, segments=1)
    notches = nb.box("rail_cutter", (0.04, 0.006, 0.007), (0, -0.098, 0.091))
    nb.array(notches, 14, (0, 0.015, 0))
    nb.cut(rail, notches)
    parts.append(rail)
    parts.append(nb.box("magwell", (0.05, 0.078, 0.034), (0, 0.06, -0.062), bevel=0.004))
    parts.append(nb.box("guard", (0.012, 0.075, 0.011), (0, -0.012, -0.072), bevel=0.003))
    parts.append(nb.box("guard_post", (0.012, 0.011, 0.03), (0, 0.022, -0.06), bevel=0.003))
    parts.append(nb.cylinder("capacitor", 0.017, 0.13, (-0.041, 0.0, 0.018), (90, 0, 0), sides=12, bevel=0.002))
    for k, y in enumerate((-0.068, 0.068)):
        parts.append(nb.cylinder(f"cap_end{k}", 0.02, 0.012, (-0.041, y, 0.018), (90, 0, 0), sides=12, bevel=0.002))
    parts.append(nb.box("cap_mount", (0.012, 0.11, 0.02), (-0.034, 0.0, 0.018), bevel=0.002))
    obj = nb.join("zephyr_body", parts)
    nb.delete_cutters()
    return nb.finish(obj)


def barrel():
    parts = []
    guard = nb.cylinder("handguard", 0.036, 0.20, (0, 0.25, 0.015), (90, 0, 0), sides=8, bevel=0.004)
    slots = nb.box("guard_slots", (0.02, 0.03, 0.09), (0, 0.205, 0.015))
    nb.array(slots, 3, (0, 0.045, 0))
    nb.cut(guard, slots)
    parts.append(guard)
    for k in range(7):
        parts.append(nb.cylinder(f"fin{k}", 0.026, 0.006, (0, 0.365 + k * 0.011, 0.015), (90, 0, 0), sides=12, bevel=0.001, segments=1))
    parts.append(nb.cylinder("bore", 0.013, 0.27, (0, 0.38, 0.015), (90, 0, 0), sides=10))
    brake = nb.cylinder("brake", 0.023, 0.055, (0, 0.475, 0.015), (90, 0, 0), sides=10, bevel=0.003)
    brake_cut = nb.box("brake_cutter", (0.06, 0.012, 0.012), (0, 0.468, 0.015))
    nb.array(brake_cut, 2, (0, 0.018, 0))
    nb.cut(brake, brake_cut)
    parts.append(brake)
    parts.append(nb.box("guard_rail", (0.022, 0.16, 0.008), (0, 0.25, 0.054), bevel=0.0015, segments=1))
    obj = nb.join("zephyr_barrel", parts)
    nb.delete_cutters()
    return nb.finish(obj)


def stock():
    parts = [
        nb.box("beam_top", (0.022, 0.17, 0.022), (0, -0.235, 0.032), bevel=0.004),
        nb.box("beam_low", (0.02, 0.185, 0.02), (0, -0.24, -0.028), (12, 0, 0), bevel=0.004),
        nb.box("butt", (0.05, 0.03, 0.13), (0, -0.33, 0.0), bevel=0.009, segments=3),
        nb.box("pad", (0.046, 0.012, 0.11), (0, -0.349, 0.0), bevel=0.004),
        nb.box("cheek", (0.04, 0.085, 0.02), (0, -0.25, 0.058), bevel=0.006),
    ]
    obj = nb.join("zephyr_stock", parts)
    return nb.finish(obj)


def grip():
    g = nb.wedge("grip", (0.04, 0.052, 0.115), (0, -0.048, -0.098), (-14, 0, 0), taper=0.25, bevel=0.009)
    grooves = nb.box("groove_cutter", (0.06, 0.008, 0.012), (0, -0.02, -0.08))
    nb.array(grooves, 3, (0, 0.0, -0.022))
    nb.cut(g, grooves)
    obj = nb.join("zephyr_grip", [g])
    nb.delete_cutters()
    return nb.finish(obj)


def magazine():
    cell = nb.box("cell", (0.044, 0.062, 0.125), (0, 0.062, -0.13), (9, 0, 0), bevel=0.008, segments=3)
    window = nb.box("window_cutter", (0.06, 0.03, 0.07), (0, 0.062, -0.135), (9, 0, 0))
    nb.cut(cell, window)
    base = nb.box("base", (0.05, 0.07, 0.014), (0, 0.072, -0.196), (9, 0, 0), bevel=0.004)
    obj = nb.join("zephyr_magazine", [cell, base])
    nb.delete_cutters()
    return nb.finish(obj)


def sight():
    base = nb.box("sight_base", (0.03, 0.06, 0.012), (0, 0.03, 0.096), bevel=0.002)
    frame = nb.box("sight_frame", (0.036, 0.014, 0.042), (0, 0.05, 0.123), bevel=0.004)
    window = nb.box("sight_window", (0.026, 0.04, 0.03), (0, 0.05, 0.125))
    nb.cut(frame, window)
    rear = nb.box("sight_rear", (0.03, 0.026, 0.022), (0, 0.012, 0.11), bevel=0.003)
    obj = nb.join("zephyr_sight", [base, frame, rear])
    nb.delete_cutters()
    return nb.finish(obj)


def accent():
    parts = []
    for side in (-1, 1):
        parts.append(nb.box(f"strip_upper{side}", (0.002, 0.17, 0.005), (side * 0.0285, 0.012, 0.064)))
        parts.append(nb.box(f"strip_guard{side}", (0.003, 0.10, 0.004), (side * 0.0335, 0.26, 0.015)))
    for k in range(3):
        parts.append(nb.cylinder(f"cap_ring{k}", 0.0176, 0.005, (-0.041, -0.03 + k * 0.03, 0.018), (90, 0, 0), sides=12))
    parts.append(nb.box("cell_core", (0.034, 0.024, 0.06), (0, 0.062, -0.135), (9, 0, 0)))
    parts.append(nb.box("lens", (0.026, 0.002, 0.03), (0, 0.05, 0.125)))
    obj = nb.join("zephyr_accent", parts)
    return nb.finish(obj, smooth_angle=10.0)


def build() -> dict:
    nb.reset()
    report = {}
    for builder in (body, barrel, stock, grip, magazine, sight, accent):
        obj = builder()
        report[obj.name] = nb.export_obj(obj, OUT / f"{obj.name}.obj")
    return report


if __name__ == "__main__":
    import sys
    sys.path.insert(0, str(Path(__file__).parent))
    print(build())
