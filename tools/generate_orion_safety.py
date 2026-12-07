#!/usr/bin/env python3
"""Gera os guarda-corpos, colisores simples, estações e bancos do Bastião.

O conjunto é instanciado em Geometry/hub_orion; usa mesmos materiais do cenário.
Os limites do terraço/passarela abaixo devem continuar alinhados a generate_hub.py.
Não precisa do Blender e não reexporta as outras peças.
"""
import math

from generate_hub import (
    ROOT, Hub, xf, yaw_toward, local_to_world, HOLO_POS, HOLO_SCALE,
    HOLO_SPHERE_LOCAL_Y, HOLO_SPHERE_RADIUS, TERRACE_Y, TERRACE_BACK_Z,
    TERRACE_FRONT_Z, FAROL_DECK_START_Z, FAROL_DECK_END_Z, FAROL_DECK_HALF_WIDTH,
    KIOSK_POS, PAD_POS,
)

PATH = ROOT / "world/hub/orion_safety.tscn"
METAL = "hub_tower_metal"
FRAME = "arch_steel"
ICE = "hub_glow_ice"
GLASS = "hub_glass"
RAIL_HEIGHT = 2.12  # salto normal (5,5 m/s, ~1,55 m); envidraçado acima da mureta


def build_scene() -> str:
    h = Hub()
    h.nodes.append('[node name="OrionSafety" type="Node3D"]\n')
    for name in ("Railings", "Architecture", "Fixtures", "Stations"):
        h.node(name, "Node3D", ".")
    boxes = {}
    quads = {}

    def box(name, parent, pos, size, material=METAL, yaw=0.0, pitch=0.0):
        key = tuple(round(x, 4) for x in size)
        if key not in boxes:
            boxes[key] = h.sub("BoxMesh", "size = Vector3(%g, %g, %g)" % key)
        h.node(name, "MeshInstance3D", parent, [
            f"transform = {xf(pos, yaw=yaw, pitch=pitch)}",
            f'mesh = SubResource("{boxes[key]}")',
            f'material_override = ExtResource("{h.mat(material)}")',
            "cast_shadow = 0",
        ])

    def rail(name, start, end, height=RAIL_HEIGHT, bridge=False):
        # Posicionamento das estruturas e formas vem das mesmas coordenadas.
        dx, dz = end[0] - start[0], end[2] - start[2]
        length = math.hypot(dx, dz)
        yaw = math.degrees(math.atan2(-dz, dx))
        origin = tuple((a + b) * .5 for a, b in zip(start, end))
        parent = f"Railings/{name}"
        h.collider(name, "Railings", origin, (length + .16, height, .16), yaw=yaw)
        # Rebasea a forma dentro do corpo: visual feito no espaço local do mesmo eixo.
        h.nodes[-1] += "position = Vector3(0, %g, 0)\n" % ((height - .03) * .5)
        if not bridge:
            box("Base", parent, (0, .15, 0), (length + .12, .31, .19))
            box("BaseLight", parent, (0, .28, .10), (length, .025, .018), ICE)
        box("Top", parent, (0, height - .045, 0), (length + .13, .095, .19), FRAME)
        start_y = .57 if bridge else .28
        n = math.ceil(length / 4.0)
        panel = length / n
        width, pane_height = round(panel - .03, 4), round(height - start_y - .04, 4)
        key = (width, pane_height)
        if key not in quads:
            quads[key] = h.sub("QuadMesh", "size = Vector2(%g, %g)" % key)
        glass = h.mat(GLASS)
        for i in range(n + 1):
            x = -length * .5 + i * panel
            box(f"Mullion{i}", parent, (x, (height + start_y) * .5, 0), (.12, height - start_y, .18), FRAME)
            if i < n:
                h.node(f"Glass{i}", "MeshInstance3D", parent, [
                    f"position = Vector3({x + panel / 2:g}, {(height + start_y) * .5:g}, 0)",
                    f'mesh = SubResource("{quads[key]}")', f'material_override = ExtResource("{glass}")', "cast_shadow = 0",
                ])

    def static_shape(name, parent, pos, kind, props):
        h.node(name, "StaticBody3D", parent, [f"position = Vector3({pos[0]:g}, {pos[1]:g}, {pos[2]:g})",
                                                "collision_layer = 1", "collision_mask = 0"])
        shape = h.sub(kind, props)
        h.node("Shape", "CollisionShape3D", f"{parent}/{name}", [f'shape = SubResource("{shape}")'])

    def cylinder(name, parent, pos, radius, height):
        static_shape(name, parent, pos, "CylinderShape3D", f"radius = {radius:g}\nheight = {height:g}")

    def claw(name, parent, points, radii):
        h.node(name, "StaticBody3D", parent, ["collision_layer = 1", "collision_mask = 0"])
        for i, r in enumerate(radii):
            a, b = points[i], points[i + 1]
            lx, ly, lz = (b[j] - a[j] for j in range(3))
            length = math.sqrt(lx * lx + ly * ly + lz * lz)
            pitch = math.degrees(math.atan2(math.hypot(lx, lz), ly))
            yaw = math.degrees(math.atan2(lx, lz))
            origin = tuple((a[j] + b[j]) * .5 for j in range(3))
            shape = h.sub("CapsuleShape3D", f"radius = {r:g}\nheight = {length + r * 1.45:g}")
            h.node(f"Segment{i}", "CollisionShape3D", f"{parent}/{name}",
                   [f"transform = {xf(origin, yaw=yaw, pitch=pitch)}", f'shape = SubResource("{shape}")'])

    def add_label(name, parent, pos, text, color, font_scale=.0055):
        h.node(name, "Label3D", parent, [
            f'position = Vector3({pos[0]:g}, {pos[1]:g}, {pos[2]:g})',
            f'text = "{text}"', "font_size = 30", f"pixel_size = {font_scale:g}", "outline_size = 4",
            f"modulate = {color}", "outline_modulate = Color(0.02, 0.035, 0.06, 1)",
        ])

    def station(name, interaction_id, signage, prompt, destination, pos, yaw, industrial=False):
        h.node(name, "Node3D", "Stations", [f"transform = {xf(pos, yaw=yaw)}"])
        parent = f"Stations/{name}"
        accent = "hub_glow_gold" if industrial else ICE
        detailed = "hub_facade_metal" if industrial else "hub_painted_metal"
        tint = "Color(1, 0.78, 0.39, 1)" if industrial else "Color(0.57, 0.88, 1, 1)"
        box("Plinth", parent, (0, .07, 0), (2.72, .14, 1.28), FRAME)
        box("ConsoleFeet", parent, (0, .23, 0), (2.53, .20, .90), METAL)
        box("Console", parent, (0, .70, .08), (2.10, .95, .69), detailed)
        box("Keel", parent, (0, .56, .42), (1.42, .61, .055), METAL)
        box("Worktop", parent, (0, 1.15, .08), (2.56, .13, .99), FRAME)
        box("UnderLight", parent, (0, 1.09, .57), (2.34, .028, .023), accent)
        box("DisplayFrame", parent, (0, 1.48, -.20), (1.54, .58, .17), detailed, pitch=-15)
        box("Display", parent, (0, 1.50, -.09), (1.40, .45, .045),
            "hub_screen_gold" if industrial else "hub_screen_ice", pitch=-15)
        for i, x in enumerate((-.72, -.35, 0, .35, .72)):
            box(f"Keys{i}", parent, (x, 1.23, .42), (.20, .025, .12), accent)
        for s in (-1, 1):
            box(f"SideArmor{s}", parent, (s * .94, .65, .42), (.13, .68, .07), FRAME)
            box(f"CornerLight{s}", parent, (s * 1.16, .91, .41), (.048, .21, .038), accent)
        h.collider("DeskBody", parent, (0, .602, .04), (2.55, 1.205, 1.06))
        h.collider("DisplayBody", parent, (0, 1.47, -.20), (1.54, .57, .18), pitch=-15)
        add_label("Sign", parent, (0, 2.02, .11), signage, tint)
        script = h.res("Script", "res://world/hub/orion_side_station.gd")
        h.node("ConsoleArea", "Area3D", parent, [
            "position = Vector3(0, 1.05, 0.67)", f'script = ExtResource("{script}")',
            f'interaction_id = &"{interaction_id}"', 'kind = &"terminal"',
            f'prompt_text = "{prompt}"', f'panel_id = &"{destination}"',
        ])
        activation = h.sub("SphereShape3D", "radius = 0.63")
        h.node("Shape", "CollisionShape3D", parent + "/ConsoleArea", [f'shape = SubResource("{activation}")'])

    def seating(name, pos):
        h.node(name, "Node3D", "Stations", [f"transform = {xf(pos)}"])
        parent = f"Stations/{name}"
        box("Back", parent, (0, .86, -.43), (3.8, .72, .11), METAL)
        box("SeatBase", parent, (0, .39, 0), (3.8, .17, .84), FRAME)
        for i, x in enumerate((-1.24, 0.0, 1.24)):
            box(f"Pad{i}", parent, (x, .49, .03), (1.18, .12, .76), "hub_painted_metal")
            box(f"BackPad{i}", parent, (x, .87, -.33), (1.17, .50, .11), "hub_painted_metal")
        for s in (-1, 1):
            box(f"Support{s}", parent, (s * 1.53, .21, -.08), (.40, .43, .67), METAL)
        box("EdgeLight", parent, (0, .34, .43), (3.52, .022, .022), ICE)
        h.collider("SeatBody", parent, (0, .28, 0), (3.8, .56, .84))
        h.collider("BackBody", parent, (0, .86, -.39), (3.8, .71, .17))
        add_label("Sign", parent, (0, 1.52, 0), "MIRANTE · DESCANSO", "Color(0.62, 0.82, 0.90, 1)")

    rail("PlazaSouth", (-24, 0, 22), (24, 0, 22))
    for side, label in ((-1, "West"), (1, "East")):
        rail(f"Plaza{label}", (side * 24, 0, -21.7), (side * 24, 0, 22))
        rail(f"FlankReturn{label}", (side * 20, 0, -21.7), (side * 24, 0, -21.7))
        rail(f"TerraceSide{label}", (side * 20, TERRACE_Y, TERRACE_BACK_Z + .08),
             (side * 20, TERRACE_Y, TERRACE_FRONT_Z - .10))
        rail(f"TerraceFront{label}", (side * 7.08, TERRACE_Y, TERRACE_FRONT_Z - .10),
             (side * 20, TERRACE_Y, TERRACE_FRONT_Z - .10))
        rail(f"TerraceBack{label}", (side * (FAROL_DECK_HALF_WIDTH - .12), TERRACE_Y, TERRACE_BACK_Z + .08),
             (side * 20, TERRACE_Y, TERRACE_BACK_Z + .08))
        x = side * (FAROL_DECK_HALF_WIDTH - .12)
        rail(f"Farol{label}", (x, TERRACE_Y, FAROL_DECK_START_Z), (x, TERRACE_Y, FAROL_DECK_END_Z + .06), bridge=True)
        # O cilindro encaixa dentro do chanfro da fachada; não sela o vão da escada.
        cylinder(f"Gallery{label}", "Architecture", (side * 29.5, 6.4, -15.5), 9.46, 12.8)
        cylinder(f"LandingLeg{label}", "Fixtures",
                 local_to_world((PAD_POS[0], .8, PAD_POS[2]), 205, (side * 1.4, 0, 0)), .18, .9)
        # Só as asas externas, sem engrossar a fuselagem nem cobrir o console no plano z=0.
        origin = (PAD_POS[0], .30, PAD_POS[2])
        wing = local_to_world(origin, 205, (side * 3.36, 1.50, 3.9))
        h.collider(f"Wing{label}", "Fixtures", wing, (2.30, .36, 2.35), yaw=205 - side * 27)
        for j, z in enumerate((-24.0, -34.0)):
            h.collider(f"TerracePillar{label}{j}", "Fixtures", (side * 18, TERRACE_Y + 2.7, z), (1.13, 5.4, 1.13))

    # Rampas rasas nas duas chegadas habituais ao disco de pouso.
    rise, run = .32, 1.95
    pad_slope = math.degrees(math.atan2(rise, run))
    pad_length = math.hypot(rise, run)
    for direction, yaw, x, z in (("East", 90, PAD_POS[0] + 7.63, PAD_POS[2]),
                                 ("South", 0, PAD_POS[0], PAD_POS[2] + 7.63)):
        pos = (x, .11, z)
        size = (2.28, .10, pad_length)
        box(f"PadRamp{direction}", "Fixtures", pos, size, FRAME, yaw=yaw, pitch=pad_slope)
        h.collider(f"PadRampBody{direction}", "Fixtures", pos, size, yaw=yaw, pitch=pad_slope)
        for edge in (-1, 1):
            light_pos = local_to_world((x, .165, z), yaw, (edge * 1.04, 0, 0))
            box(f"PadRampTrim{direction}{edge}", "Fixtures", light_pos, (.03, .014, pad_length - .04),
                ICE, yaw=yaw, pitch=pad_slope)
    # Pedestal do console de navegação criado dinamicamente por PlanetTravel.
    nav = local_to_world((PAD_POS[0], .30, PAD_POS[2]), 205, (4.15, .42, 0))
    h.collider("NavigationStem", "Fixtures", nav, (.27, 1.02, .30), yaw=205)

    # Base circular escalonada acompanha o contorno do modelo, sem bloquear os cantos.
    for i, (radius, height, center_y) in enumerate(((5.39, .30, .15), (4.57, .35, .47), (3.58, .50, .88), (1.76, .82, 1.50))):
        cylinder(f"PedestalTier{i}", "Architecture",
                 (HOLO_POS[0], HOLO_POS[1] + center_y * HOLO_SCALE, HOLO_POS[2]), radius * HOLO_SCALE, height * HOLO_SCALE)
    sphere_y = HOLO_POS[1] + HOLO_SPHERE_LOCAL_Y
    # Núcleo esférico estável; margem sob a casca que flutua evita empurrões na física.
    static_shape("Orb", "Architecture", (HOLO_POS[0], sphere_y, HOLO_POS[2]), "SphereShape3D",
                 f"radius = {HOLO_SPHERE_RADIUS - .22:g}")
    for corner in range(4):
        a = math.radians(45 + 90 * corner)
        # Cápsulas se sobrepõem apenas no eixo das garras. Pontos seguem o loft original.
        points = []
        for i in range(5):
            f = i / 4
            radius = (3.8 + math.sin(f * math.pi) * 1.4 - f * 1.2) * HOLO_SCALE
            points.append((radius * math.cos(a), HOLO_POS[1] + (1.0 + f * 7.6) * HOLO_SCALE,
                           HOLO_POS[2] + radius * math.sin(a)))
        claw(f"Claw{corner}", "Architecture", points, (0.46, .40, .33, .26))

    # Pés dos postes das luminárias e estandartes, não a copa ou tecido.
    for i, angle in enumerate((200, 228, 256, 284, 312, 340, 20, 48, 132, 160)):
        a = math.radians(angle)
        cylinder(f"LampFoot{i}", "Fixtures", (18.6 * math.cos(a), .20, 2 + 18.6 * math.sin(a)), .35, .40)
        cylinder(f"LampStem{i}", "Fixtures", (18.6 * math.cos(a), 2.74, 2 + 18.6 * math.sin(a)), .11, 4.70)
    for i, (x, y, z) in enumerate(((-9.6, TERRACE_Y, -18), (9.6, TERRACE_Y, -18),
                                    (-21.5, 0, 9), (21.5, 0, 9), (-21.5, 0, -6), (21.5, 0, -6))):
        h.collider(f"BannerBase{i}", "Fixtures", (x, y + .25, z), (.8, .5, .8))
        cylinder(f"BannerStem{i}", "Fixtures", (x, y + 4.5, z), .11, 9.0)

    kiosk_yaw = yaw_toward(KIOSK_POS, (0, 0, 10))
    def kiosk_box(name, local, size, yaw_delta=0):
        h.collider(name, "Fixtures", local_to_world(KIOSK_POS, kiosk_yaw, local), size, yaw=kiosk_yaw + yaw_delta)
    # Só sólidos reais da loja, em vez do antigo bloco que ocupa o interior inteiro.
    kiosk_box("KioskFloor", (0, .125, 0), (9.0, .25, 4.60))
    kiosk_box("KioskCounter", (0, .80, -1.0), (6.9, 1.12, .93))
    kiosk_box("KioskBackWall", (0, 1.95, 2.05), (8.58, 3.40, .30))
    kiosk_box("KioskCanopy", (0, 3.94, -.10), (9.6, .18, 5.40))
    for s in (-1, 1):
        kiosk_box(f"KioskSide{s}", (s * 4.35, 1.55, .10), (.22, 2.60, 4.00))
        kiosk_box(f"KioskPost{s}", (s * 4.30, 2.05, -2.4), (.30, 3.60, .30))
    for k, (local, size) in enumerate((((5.6, 1.0, -1.0), 2.0),
                                        ((6.2, .75, 1.2), 1.5), ((5.4, 2.75, -.9), 1.5))):
        kiosk_box(f"KioskCargo{k}", local, (size, size, size), k * 12)

    station("Maintenance", "orion_maintenance", "OFICINA · 01", "Consultar materiais da oficina",
            "inventory", (-19.0, 0, 17.8), 180, True)
    station("Equipment", "orion_outfit", "EQUIPAMENTOS · 02", "Abrir equipamento e builds",
            "character", (19.0, 0, 17.8), 180, False)
    station("Cartography", "orion_cartography", "CARTOGRAFIA · 03", "Consultar mapa da Estação Limiar",
            "map", (13.0, TERRACE_Y, -40.2), 0, False)
    seating("Lookout", (-13.4, TERRACE_Y, -42.7))
    return h.text()


if __name__ == "__main__":
    PATH.write_text(build_scene(), encoding="utf-8")
    print(f"Cena gerada: {PATH.relative_to(ROOT)}")
