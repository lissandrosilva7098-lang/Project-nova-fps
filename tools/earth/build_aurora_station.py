#!/usr/bin/env python3
"""Author the Aurora chamber layout using the genuine 4 m Quaternius Standard grid.

Outputs only the station TSCN. No meshes are regenerated. Physical boundaries
are simplified collision primitives; the visible shell is original glTF.
"""
from __future__ import annotations

import json
import math
from pathlib import Path


KIT = "res://assets/thirdparty/quaternius_megakit/"
ROOMS = {
    "Airlock": [(0, 0)],
    "Intake": [(0, 1)],
    "Reactor": [(x, y) for y in (2, 3) for x in (-1, 0, 1)],
    "SecuritySpine": [(0, 4)],
    "Quarantine": [(x, y) for y in (5, 6, 7) for x in (-1, 0, 1)],
    "ArchiveApproach": [(0, 8)],
    "Archive": [(x, y) for y in (9, 10) for x in (-1, 0, 1)],
    "Lab": [(2, 9), (2, 10)],
    "ServiceLoop": [(-2, y) for y in range(2, 11)],
}
FLOORS = {
    "Airlock": "Platform_DarkPlates", "Intake": "Platform_Metal2",
    "Reactor": "Platform_CenterPlate", "SecuritySpine": "Platform_DarkPlates",
    "Quarantine": "Platform_Metal2", "ArchiveApproach": "Platform_DarkPlates",
    "Archive": "Platform_Simple", "Lab": "Platform_Squares", "ServiceLoop": "Platform_DarkPlates",
}
WALLS = {
    "Airlock": ("WallBand_Straight", "TopCables_Straight"),
    "Intake": ("WallBand_Straight", "TopPlastic_Straight"),
    "Reactor": ("WallAstra_Straight_Flat", "TopCables_Straight"),
    "SecuritySpine": ("WallBand_Straight", "TopPlastic_Straight"),
    "Quarantine": ("WallBand_Straight", "TopPlastic_Straight"),
    "ArchiveApproach": ("WallAstra_Straight_Flat", "TopSimple_Straight"),
    "Archive": ("WallAstra_Straight_Flat", "TopSimple_Straight"),
    "Lab": ("WallAstra_Straight_Flat", "TopPlastic_Straight"),
    "ServiceLoop": ("WallAstra_Straight_Flat", "TopCables_Straight"),
}
DOORS = {
    frozenset(pair) for pair in [
        ((0, 0), (0, 1)), ((0, 1), (0, 2)), ((0, 3), (0, 4)),
        ((0, 4), (0, 5)), ((0, 7), (0, 8)), ((0, 8), (0, 9)),
        ((-2, 2), (-1, 2)), ((-2, 10), (-1, 10)), ((1, 10), (2, 10)),
    ]
}
OBSERVATION = frozenset(((1, 9), (2, 9)))
TILE_DIRECTION = [
    (-1, 0, 0.0), (1, 0, math.pi), (0, -1, math.pi / 2), (0, 1, -math.pi / 2),
]


def fmt(n: float) -> str:
    return f"{n:.5f}".rstrip("0").rstrip(".") if abs(n) > 1e-7 else "0"


def v3(vals) -> str:
    return "Vector3(" + ", ".join(fmt(v) for v in vals) + ")"


def c(vals) -> str:
    return "Color(" + ", ".join(fmt(v) for v in (*vals, 1.0)) + ")"


class Scene:
    def __init__(self):
        self.ext = {}
        self.sub = {}
        self.nodes = []
        self.serial = 0
        self.collisions = []

    def ext_res(self, key, resource, path):
        self.ext[key] = f'[ext_resource type="{resource}" path="{path}" id="{key}"]'
        return f'ExtResource("{key}")'

    def sub_resource(self, key, kind, p):
        if key not in self.sub:
            self.sub[key] = f'[sub_resource type="{kind}" id="{key}"]\n{self.props(p)}'
        return f'SubResource("{key}")'

    @staticmethod
    def props(props):
        return "\n".join(f"{k} = {v}" for k, v in props.items())

    def node(self, label, kind=None, parent=None, props=None, instance=None):
        bits = [f'name="{label}"']
        if kind:
            bits.append(f'type="{kind}"')
        if parent is not None:
            bits.append(f'parent="{parent}"')
        if instance is not None:
            bits.append(f"instance={instance}")
        self.nodes.append("[node " + " ".join(bits) + "]" + ("\n" + self.props(props) if props else ""))

    def model(self, category, model, area, position, yaw=0.0, pitch=0.0, roll=0.0, scale=None):
        ref = self.ext_res(model, "PackedScene", f"{KIT}{category}/{model}.gltf")
        props = {"position": v3(position)}
        if yaw or pitch or roll:
            props["rotation"] = v3((pitch, yaw, roll))
        if scale:
            props["scale"] = v3(scale)
        self.serial += 1
        self.node(f"{model}_{self.serial}", parent=f"Architecture/{area}", props=props, instance=ref)

    def solid(self, tag, position, size, yaw=0.0):
        self.collisions.append((tag, position, size, yaw))

    def lighting(self, label, color, at, energy, radius):
        self.node(label, "OmniLight3D", "Lighting", {
            "position": v3(at), "light_color": c(color),
            "light_energy": energy, "omni_range": radius,
            "omni_attenuation": "1.18", "light_specular": "0.28",
            "shadow_enabled": "false",
        })

    def _sign_frame(self, kind):
        dark = self.sub_resource("SignSteel", "StandardMaterial3D", {
            "albedo_color": "Color(0.018, 0.043, 0.05, 1)", "metallic": "0.2", "roughness": "0.66",
        })
        lite = self.sub_resource(
            "SignCyan" if kind == "Cyan" else "SignAmber",
            "StandardMaterial3D", {
                "albedo_color": "Color(0.14, 0.65, 0.72, 1)" if kind == "Cyan" else "Color(0.97, 0.46, 0.12, 1)",
                "emission_enabled": "true",
                "emission": "Color(0.23, 0.86, 0.93, 1)" if kind == "Cyan" else "Color(0.93, 0.37, 0.09, 1)",
                "emission_energy_multiplier": "0.59", "shading_mode": "0",
            })
        panel = self.sub_resource("SignPlate", "BoxMesh", {"size": "Vector3(2.35, 0.395, 0.046)", "material": dark})
        stripe = self.sub_resource("SignBar" + kind, "BoxMesh", {"size": "Vector3(2.29, 0.024, 0.013)", "material": lite})
        return panel, stripe

    def sign(self, tag, text, at, yaw=0.0, kind="Cyan"):
        panel, stripe = self._sign_frame(kind)
        parent = f"Signage/{tag}"
        self.node(tag, "Node3D", "Signage", {"position": v3(at), "rotation": v3((0, yaw, 0))})
        self.node("Steel", "MeshInstance3D", parent, {"mesh": panel, "cast_shadow": "0"})
        self.node("Line", "MeshInstance3D", parent, {
            "mesh": stripe, "position": "Vector3(0, -0.158, 0.027)", "cast_shadow": "0",
        })
        self.node("Title", "Label3D", parent, {
            "text": json.dumps(text, ensure_ascii=False),
            "position": "Vector3(0, 0.032, 0.031)", "font_size": "38", "pixel_size": "0.0045",
            "modulate": "Color(0.71, 0.92, 0.92, 1)" if kind == "Cyan" else "Color(1, 0.76, 0.44, 1)",
            "outline_size": "0", "texture_filter": "3",
        })

    def finish(self):
        for i, (tag, position, size, yaw) in enumerate(self.collisions):
            key = "B_" + "_".join(fmt(x).replace(".", "p") for x in size)
            shape = self.sub_resource(key, "BoxShape3D", {"size": v3(size)})
            self.node(f"{tag}_{i}", "CollisionShape3D", "StationCollision", {
                "shape": shape, "position": v3(position), "rotation": v3((0, yaw, 0)),
            })
        header = f"[gd_scene load_steps={len(self.ext) + len(self.sub) + 1} format=3]"
        return "\n\n".join([header, "\n".join(self.ext.values()), *self.sub.values(), *self.nodes]) + "\n"


def door(scene, area, mid, yaw, tall=False):
    arch = "Door_Frame_SquareTall" if tall else "Door_Frame_Square"
    scene.model("Platforms", arch, area, mid, yaw)
    x, _, z = mid
    for sign in (-1, 1):
        side = sign * 2.12
        scene.solid("PortalJamb", (x + side * math.cos(yaw), 2.47, z - side * math.sin(yaw)),
                    (0.44, 4.95, 0.40), yaw)
    scene.solid("PortalLintel", (x, 4.56, z), (4.3, 0.88, 0.40), yaw)


def create_scene() -> Scene:
    sc = Scene()
    code = sc.ext_res("StationScript", "Script", "res://world/earth/megakit/aurora_station.gd")
    player = sc.ext_res("Player", "PackedScene", "res://player/player.tscn")
    hud = sc.ext_res("HUD", "PackedScene", "res://ui/hud/game_hud.tscn")
    spawner = sc.ext_res("SpawnPoint", "Script", "res://world/spawn/spawn_point.gd")
    environment = sc.sub_resource("AuroraAmbience", "Environment", {
        "background_mode": "1", "background_color": "Color(0.024, 0.039, 0.055, 1)",
        "ambient_light_source": "2", "ambient_light_color": "Color(0.60, 0.68, 0.76, 1)",
        "ambient_light_energy": "0.69", "reflected_light_source": "2",
        "tonemap_mode": "2", "tonemap_white": "5.4",
        "fog_enabled": "true", "fog_density": "0.008",
        "fog_light_color": "Color(0.14, 0.22, 0.27, 1)", "fog_sky_affect": "0.0",
    })
    sc.node("EstacaoAurora", "Node3D", props={"script": code, "player_scene": player})
    sc.node("WorldEnvironment", "WorldEnvironment", ".", {"environment": environment})
    sc.node("Architecture", "Node3D", ".")
    for area in ROOMS:
        sc.node(area, "Node3D", "Architecture")
    sc.node("StationCollision", "StaticBody3D", ".", {"collision_layer": "1", "collision_mask": "0"})
    sc.node("Lighting", "Node3D", ".")
    sc.node("Signage", "Node3D", ".")
    sc.node("Anchors", "Node3D", ".")
    sc.node("GameHUD", parent=".", instance=hud)
    sc.node("Spawn", "Marker3D", "Anchors", {
        "position": v3((0, .15, .55)), "script": spawner,
        "spawn_id": '&"aurora_ingress"', "is_default": "true",
    })
    anchors = {
        "Exit": ((0, .06, 1.68), math.pi),
        "ReactorConsole": ((2.60, 0.035, -9.51), -math.pi / 2),
        "SecurityTrigger": ((0, 0.18, -19.35), 0),
        "SecurityEnemyA": ((-2.9, 0.14, -23.7), 0),
        "SecurityEnemyB": ((2.8, 0.14, -25), 0),
        "ServiceCache": ((1.80, .035, -38.4), 0),
        "ColdReadoutA": ((-4.55, .035, -24.43), math.pi / 2),
        "ColdReadoutB": ((-2.83, .035, -39.36), 0),
    }
    for name, (position, yaw) in anchors.items():
        sc.node(name, "Marker3D", "Anchors", {"position": v3(position), "rotation": v3((0, yaw, 0))})

    cells = {cell: area for area, border in ROOMS.items() for cell in border}
    special_floor = {
        (-1, 2): "Platform_Window_Wide", (-1, 3): "Platform_Window_Wide",
        (0, 6): "Platform_X", (0, 9): "Platform_CenterPlate",
        (2, 9): "Platform_Window_Wide",
    }
    for (x, row), area in cells.items():
        origin = (x * 4.0, 0.0, -row * 4.0)
        sc.model("Platforms", special_floor.get((x, row), FLOORS[area]), area, origin, math.pi * ((x + row) % 2))
        sc.model("Platforms", "Platform_Simple2", area, (origin[0], 5.012, origin[2]), pitch=math.pi)
        sc.solid("Floor", (origin[0], -0.15, origin[2]), (4.0, 0.30, 4.0))
        sc.solid("Ceiling", (origin[0], 5.16, origin[2]), (4.0, 0.32, 4.0))
        for dx, dr, yaw in TILE_DIRECTION:
            neighbor = (x + dx, row + dr)
            near = cells.get(neighbor)
            link = frozenset(((x, row), neighbor))
            center = (origin[0] + dx * 2, 0.0, origin[2] - dr * 2)
            if near == area:
                continue
            if link in DOORS:
                if (x, row) < neighbor:
                    door(sc, area, center, math.pi / 2 if dx else 0, tall=area in ("Quarantine", "Reactor"))
                continue
            observed = link == OBSERVATION
            # Two adjacent rooms use one double-sided center infill rather than
            # overlapping coplanar wall meshes. Both standard wall surfaces render.
            if near is not None and (x, row) >= neighbor:
                continue
            if (x, row) == (0, 0) and dr == -1:
                # Sealed exterior dock, not a second route to the live scene.
                door(sc, area, center, 0.0, tall=True)
                sc.model("Platforms", "Door_DarkMetal", area, (0.0, 0.0, 2.14))
                sc.model("Platforms", "Door_DarkMetal", area, (0.0, 0.0, 2.14), scale=(-1.0, 1.0, 1.0))
                sc.solid("ClosedAirlock", (0.0, 2.5, 2.14), (4.10, 5.04, 0.35))
                continue
            wall, crown = ("WallWindow_Straight", "TopWindow_Straight") if observed else WALLS[area]
            sc.model("Walls", wall, area, origin, yaw)
            sc.model("Walls", crown, area, origin, yaw)
            sc.model("Walls", "BottomMetal_Straight", area, (origin[0], 0.017, origin[2]), yaw)
            sc.solid("ObservationGlass" if observed else "Wall", (center[0], 2.5, center[2]), (0.26, 5.0, 4.0), yaw)

    # Genuine Quaternius props and architectural modules are the visible set.
    def prop(area, name, x, z, y=0.0, yaw=0.0, box=None):
        sc.model("Props", name, area, (x, y, z), yaw)
        if box is not None:
            sc.solid("PropCover", (x, box[1] / 2.0, z), box, yaw)

    def support(area, name, x, z, yaw=0.0, width=0.83):
        sc.model("Columns", name, area, (x, 0.0, z), yaw)
        sc.solid("Column", (x, 2.5, z), (width, 5.0, width), yaw)

    prop("Airlock", "Prop_Computer", 1.53, .18, yaw=-math.pi / 2, box=(.64, 1.59, .56))
    prop("Airlock", "Prop_Vent_Big", -1.01, 1.44, .03)
    prop("Intake", "Prop_Light_Wide", .69, -4.0, 4.95)
    prop("Intake", "Prop_AccessPoint", -1.61, -4.20)
    support("Reactor", "Column_Round", -3.60, -9.69)
    support("Reactor", "Column_Pipes", -4.59, -12.95, yaw=math.pi / 2)
    support("Reactor", "Column_Pipes", -4.65, -7.03)
    support("Reactor", "Column_Simple", 4.59, -10.12, width=.51)
    prop("Reactor", "Prop_Computer", 3.54, -12.84, yaw=-math.pi / 2, box=(.66, 1.58, .55))
    prop("Reactor", "Prop_Barrel_Large", -5.0, -10.39, box=(.52, 1.10, .53))
    prop("Reactor", "Prop_Crate3", -2.8, -12.53, .50, -.32, box=(1.0, 1.0, 1.0))
    prop("Reactor", "Prop_Light_Small", -2.9, -10.6, 4.9, -math.pi / 2)
    prop("Reactor", "Prop_Light_Wide", 3.69, -9.98, 4.92, math.pi / 2)
    prop("SecuritySpine", "Prop_Light_Wide", 0.68, -16.14, 4.95)
    prop("Quarantine", "Prop_Crate4", -2.43, -21.68, .56, -.16, box=(1.08, 1.12, 1.08))
    prop("Quarantine", "Prop_Crate3", -3.45, -21.29, .50, -.09, box=(1, 1, 1))
    prop("Quarantine", "Prop_Crate3", -3.45, -21.29, 1.47, -.04)
    sc.solid("UpperCover", (-3.45, 1.47, -21.29), (1, 1, 1), -.04)
    prop("Quarantine", "Prop_Crate4", 2.58, -23.07, .56, .19, box=(1.08, 1.12, 1.08))
    prop("Quarantine", "Prop_Crate3", 3.52, -22.71, .50, .28, box=(1, 1, 1))
    prop("Quarantine", "Prop_Crate3", 3.52, -22.71, 1.47, .22)
    sc.solid("UpperCover", (3.52, 1.47, -22.71), (1, 1, 1), .22)
    prop("Quarantine", "Prop_Barrel_Large", 5.02, -27.88, box=(.54, 1.1, .53))
    prop("Quarantine", "Prop_Barrel_Large", 5.17, -26.94, box=(.54, 1.1, .53))
    prop("Quarantine", "Prop_Crate4", -4.53, -26.80, .56, .16, box=(1.05, 1.12, 1.05))
    prop("Quarantine", "Prop_Light_Wide", 2.72, -21.3, 4.94, math.pi/2)
    prop("Quarantine", "Prop_Light_Wide", -3.05, -25.0, 4.94, -math.pi/2)
    prop("ArchiveApproach", "Prop_Light_Wide", 0.68, -32.0, 4.94)
    prop("Archive", "Prop_Crate3", -3.95, -37.09, .50, .16, box=(1, 1, 1))
    prop("Archive", "Prop_Crate4", -2.8, -37.63, .56, -.16, box=(1.08, 1.12, 1.08))
    prop("Archive", "Prop_Computer", -4.69, -39.05, yaw=math.pi / 2, box=(.66, 1.58, .55))
    prop("Archive", "Prop_ItemHolder", 3.48, -40.27, yaw=math.pi)
    prop("Archive", "Prop_Light_Wide", .68, -36.05, 4.93)
    prop("Archive", "Prop_Light_Wide", .68, -40.07, 4.93)
    support("Lab", "Column_Astra", 8.95, -35.97, width=.96)
    prop("Lab", "Prop_Computer", 9.02, -39.17, yaw=-math.pi / 2, box=(.66, 1.58, .55))
    prop("Lab", "Prop_ItemHolder", 7.13, -36.57)
    prop("Lab", "Prop_Light_Wide", 8.42, -36.77, 4.95)
    for index in (3, 5, 7, 9):
        prop("ServiceLoop", "Prop_Light_Small", -7.53, -4.0 * index, 4.90, math.pi/2)
    for index in (4, 6, 8):
        prop("ServiceLoop", "Prop_Vent_Big", -8.86, -4.0 * index, .035, math.pi/2)

    sc.lighting("IntakeWhite", (.85, .94, 1.00), (0, 3.58, -2.75), 1.05, 6.9)
    sc.lighting("DockBlue", (.61, .84, 1.00), (0, 3.75, 0.72), .66, 4.2)
    sc.lighting("ReactorBlue", (.40, .85, 1.00), (-3.3, 3.30, -9.6), 2.05, 7)
    sc.lighting("ReactorStation", (.84, .95, 1.00), (2.54, 3.84, -11.2), 1.59, 7.0)
    sc.lighting("QuarantineThreshold", (.97, .66, .44), (0, 3.65, -16.42), 1.34, 5.5)
    sc.lighting("QuarantineAmber", (1.0, .64, .31), (-2.15, 3.69, -21.15), 1.63, 8.2)
    sc.lighting("QuarantineCool", (.65, .81, 1.0), (2.58, 3.04, -26.25), 1.48, 7.3)
    sc.lighting("QuarantineFloor", (.77, .86, 1.0), (0, 2.15, -23.9), .61, 5.9)
    sc.lighting("ArchiveVestibule", (.65, .90, 1.0), (0, 3.65, -31.8), 1.16, 5.4)
    sc.lighting("ArchiveWhite", (.82, .96, 1.0), (-1.5, 3.50, -37.8), 1.66, 7.3)
    sc.lighting("ArchiveCache", (.79, .98, 1.0), (1.84, 3.32, -39.05), .82, 4.4)
    sc.lighting("LabAqua", (.37, .85, .77), (8.2, 3.22, -37.9), 1.44, 5.8)
    for cluster, row in enumerate((3, 5, 7, 9)):
        sc.lighting(f"Service{cluster}", (.78, .89, .94), (-8, 3.64, -row * 4.0), .95, 5.9)

    sc.sign("Dock", "ESTAÇÃO AURORA  ·  DOCAS", (0, 3.59, -1.62))
    sc.sign("ReactorEntry", "01  ·  CONTROLE DO REATOR", (0, 3.60, -5.60))
    sc.sign("ReactorStation", "CONTROLE  /  A-01", (3.88, 2.63, -9.67), -math.pi/2)
    sc.sign("QuarantineEntry", "02  ·  QUARENTENA", (0, 3.58, -17.60), kind="Amber")
    sc.sign("Personnel", "ACESSO TÉCNICO  /  TRIAGEM", (-5.79, 2.96, -24.04), math.pi/2, "Amber")
    sc.sign("ArchiveEntry", "03  ·  ARQUIVO DE PESQUISA", (0, 3.60, -33.62))
    sc.sign("LabView", "OBSERVAÇÃO  /  LABORATÓRIO", (5.83, 3.63, -36.0), -math.pi/2)
    sc.sign("LoopArchive", "GALERIA TÉCNICA  /  RETORNO", (-5.66, 3.64, -40), math.pi/2)
    sc.sign("LoopReactor", "SAÍDA  /  REATOR", (-6.32, 3.67, -8.0), -math.pi/2)
    sc.sign("ReturnDock", "DOCAS  /  SUPERFÍCIE", (0, 3.54, -2.41), math.pi)
    return sc


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[2]
    target = root / "world/earth/megakit/estacao_aurora.tscn"
    scene = create_scene()
    target.write_text(scene.finish(), encoding="utf-8")
    print(f"{target}: {scene.serial} authentic instances, {len(scene.collisions)} simplified colliders")
