#!/usr/bin/env python3
"""Gera a Arena Zênite (world/arena/nova_arena.tscn).

Fase 02.3: a arena usa as peças modeladas no Blender (tools/blender/build_architecture.py,
em assets/models/arena/*.obj), os materiais PBR de tools/generate_materials.py
(texturas da Godot TPS Demo, CC-BY 3.0) e uma iluminação nova (céu de crepúsculo,
sol com sombra, luzes de destaque, sonda de reflexo, névoa e tonemapping AgX).
As colisões continuam sendo caixas com os mesmos tamanhos da Fase 02.

A cena é escrita por script para evitar erros de edição manual em dezenas de
corpos estáticos. Para ajustar o layout, edite build_scene() e rode:
    python3 tools/generate_arena.py

Convenções: o piso tem o topo em y = 0; o jogador surge em +Z olhando para -Z.
"""
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODELS = "res://assets/models/arena"

WORLD_LAYER = 1
HALF = 32.0  # meia largura útil da arena (m)
WALL_HEIGHT = 8.0


# --- Cena -----------------------------------------------------------------------
class SceneBuilder:
    def __init__(self) -> None:
        self.ext: list[tuple[str, str, str]] = []  # (id, type, path)
        self.subs: list[str] = []
        self.nodes: list[str] = []
        self._shape_ids: dict[tuple, str] = {}
        self._mesh_ids: dict[tuple, str] = {}
        self._counter = 0
        self.ext_ids: set[str] = set()
        self._obj_ids: dict[tuple, str] = {}

    def add_ext(self, ext_id: str, kind: str, path: str) -> str:
        self.ext.append((ext_id, kind, path))
        self.ext_ids.add(ext_id)
        return ext_id

    def model_mesh(self, model: str) -> str:
        """Malha .obj de assets/models/arena (gerada pelo Blender)."""
        if model not in self._obj_ids:
            self._obj_ids[model] = self.add_ext(f"obj_{model}", "ArrayMesh", f"{MODELS}/{model}.obj")
        return self._obj_ids[model]

    def _next(self, prefix: str) -> str:
        self._counter += 1
        return f"{prefix}_{self._counter}"

    def material(self, mat_id: str, props: list[str]) -> str:
        self.subs.append(f'[sub_resource type="StandardMaterial3D" id="{mat_id}"]\n' + "\n".join(props) + "\n")
        return mat_id

    def box_shape(self, size: tuple[float, float, float]) -> str:
        key = ("shape", size)
        if key not in self._shape_ids:
            sid = self._next("shape")
            self._shape_ids[key] = sid
            self.subs.append(f'[sub_resource type="BoxShape3D" id="{sid}"]\nsize = Vector3({size[0]:g}, {size[1]:g}, {size[2]:g})\n')
        return self._shape_ids[key]

    def box_mesh(self, size: tuple[float, float, float], material: str) -> str:
        key = ("mesh", size, material)
        if key not in self._mesh_ids:
            mid = self._next("mesh")
            self._mesh_ids[key] = mid
            ref = f'ExtResource("{material}")' if material in self.ext_ids else f'SubResource("{material}")'
            self.subs.append(f'[sub_resource type="BoxMesh" id="{mid}"]\nmaterial = {ref}\nsize = Vector3({size[0]:g}, {size[1]:g}, {size[2]:g})\n')
        return self._mesh_ids[key]

    @staticmethod
    def transform(center: tuple[float, float, float], rot_x_deg: float = 0.0, rot_y_deg: float = 0.0) -> str:
        ax = math.radians(rot_x_deg)
        ay = math.radians(rot_y_deg)
        cx, sx, cy, sy = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay)
        # Basis = Ry * Rx (linhas), formato de Transform3D em arquivos de cena.
        rows = [
            (cy, sy * sx, sy * cx),
            (0.0, cx, -sx),
            (-sy, cy * sx, cy * cx),
        ]
        values = [v for row in rows for v in row] + list(center)
        return "Transform3D(" + ", ".join(f"{v:.6g}" for v in values) + ")"

    def static_box(self, name: str, parent: str, center, size, material: str,
                   rot_x_deg: float = 0.0, rot_y_deg: float = 0.0) -> None:
        shape = self.box_shape(size)
        mesh = self.box_mesh(size, material)
        xf = self.transform(center, rot_x_deg, rot_y_deg)
        self.nodes.append(
            f'[node name="{name}" type="StaticBody3D" parent="{parent}"]\n'
            f'transform = {xf}\ncollision_layer = {WORLD_LAYER}\ncollision_mask = 0\n')
        self.nodes.append(f'[node name="Shape" type="CollisionShape3D" parent="{parent}/{name}"]\nshape = SubResource("{shape}")\n')
        self.nodes.append(f'[node name="Mesh" type="MeshInstance3D" parent="{parent}/{name}"]\nmesh = SubResource("{mesh}")\n')

    def static_model(self, name: str, parent: str, center, size, model: str, material: str,
                     rot_y_deg: float = 0.0, glow: str = "", show_mesh: bool = True) -> None:
        """Corpo estático: colisão em caixa (tamanho do jogo) + malha modelada + faixa luminosa."""
        shape = self.box_shape(size)
        xf = self.transform(center, 0.0, rot_y_deg)
        self.nodes.append(
            f'[node name="{name}" type="StaticBody3D" parent="{parent}"]\n'
            f'transform = {xf}\ncollision_layer = {WORLD_LAYER}\ncollision_mask = 0\n')
        self.nodes.append(f'[node name="Shape" type="CollisionShape3D" parent="{parent}/{name}"]\nshape = SubResource("{shape}")\n')
        if not show_mesh:
            return
        self.nodes.append(
            f'[node name="Mesh" type="MeshInstance3D" parent="{parent}/{name}"]\n'
            f'mesh = ExtResource("{self.model_mesh(model)}")\nmaterial_override = ExtResource("{material}")\n')
        if glow:
            self.nodes.append(
                f'[node name="Glow" type="MeshInstance3D" parent="{parent}/{name}"]\n'
                f'mesh = ExtResource("{self.model_mesh(model + "_glow")}")\nmaterial_override = ExtResource("{glow}")\n'
                'cast_shadow = 0\n')

    def visual_model(self, name: str, parent: str, center, model: str, material: str, rot_y_deg: float = 0.0,
                     glow: str = "") -> None:
        xf = self.transform(center, 0.0, rot_y_deg)
        self.nodes.append(
            f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\ntransform = {xf}\n'
            f'mesh = ExtResource("{self.model_mesh(model)}")\nmaterial_override = ExtResource("{material}")\n')
        if glow:
            self.nodes.append(
                f'[node name="{name}Glow" type="MeshInstance3D" parent="{parent}"]\ntransform = {xf}\n'
                f'mesh = ExtResource("{self.model_mesh(model + "_glow")}")\nmaterial_override = ExtResource("{glow}")\n'
                'cast_shadow = 0\n')

    def omni(self, name: str, position, color, energy: float, light_range: float) -> None:
        self.nodes.append(
            f'[node name="{name}" type="OmniLight3D" parent="Lights"]\n'
            f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {position[0]}, {position[1]}, {position[2]})\n'
            f'light_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\nlight_energy = {energy}\n'
            f'omni_range = {light_range}\nomni_attenuation = 1.4\n')

    def visual_box(self, name: str, parent: str, center, size, material: str) -> None:
        mesh = self.box_mesh(size, material)
        xf = self.transform(center)
        self.nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\ntransform = {xf}\nmesh = SubResource("{mesh}")\n')

    def ramp(self, name: str, parent: str, x: float, top_edge_z: float, run: float, rise: float,
             width: float, material: str) -> None:
        """Rampa que sobe em direção a -Z e termina rente ao topo de uma plataforma."""
        theta = math.atan2(rise, run)
        thickness = 0.4
        length = math.hypot(run, rise)
        mid_z = top_edge_z + run / 2.0
        mid_y = rise / 2.0
        center = (x, mid_y - (thickness / 2.0) * math.cos(theta), mid_z - (thickness / 2.0) * math.sin(theta))
        self.static_box(name, parent, center, (width, thickness, round(length, 4)), material, rot_x_deg=math.degrees(theta))

    def render(self, root_name: str) -> str:
        total = len(self.ext) + len(self.subs) + 1
        out = [f"[gd_scene load_steps={total} format=3]\n"]
        for ext_id, kind, path in self.ext:
            out.append(f'[ext_resource type="{kind}" path="{path}" id="{ext_id}"]')
        out.append("")
        out.extend(self.subs)
        out.extend(self.nodes)
        return "\n".join(out).rstrip("\n") + "\n"


def build_scene() -> str:
    b = SceneBuilder()
    b.add_ext("1_world", "Script", "res://world/world_root.gd")
    b.add_ext("2_adapter", "Script", "res://world/environment/environment_quality_adapter.gd")
    b.add_ext("3_spawn", "Script", "res://world/spawn/spawn_point.gd")
    b.add_ext("4_player", "PackedScene", "res://player/player.tscn")
    b.add_ext("5_hud", "PackedScene", "res://ui/hud/game_hud.tscn")
    for mat in ("arena_floor", "arena_floor_panel", "arena_grate", "arena_wall", "arena_wall_rivet", "arena_platform",
                "arch_dark_metal", "arch_steel", "arch_rivet", "arch_trim",
                "nova_glow_cyan", "nova_glow_violet", "nova_glow_amber"):
        b.add_ext(mat, "Material", f"res://assets/materials/{mat}.tres")
    b.add_ext("10_batcher", "Script", "res://world/static_mesh_batcher.gd")
    with_enemies = "--no-enemies" not in sys.argv
    if with_enemies:
        b.add_ext("9_spawner", "Script", "res://enemies/enemy_spawner.gd")

    # --- Ambiente: crepúsculo frio, sol quente baixo, névoa de profundidade, AgX.
    b.subs.append(
        '[sub_resource type="ProceduralSkyMaterial" id="sky_mat"]\n'
        'sky_top_color = Color(0.045, 0.07, 0.17, 1)\nsky_horizon_color = Color(0.46, 0.4, 0.56, 1)\nsky_curve = 0.12\n'
        'ground_bottom_color = Color(0.03, 0.035, 0.05, 1)\nground_horizon_color = Color(0.3, 0.28, 0.38, 1)\n'
        'sun_angle_max = 25.0\nsun_curve = 0.1\n')
    b.subs.append('[sub_resource type="Sky" id="sky"]\nsky_material = SubResource("sky_mat")\n')
    b.subs.append(
        '[sub_resource type="Environment" id="env"]\nbackground_mode = 2\nsky = SubResource("sky")\n'
        'ambient_light_source = 3\nambient_light_energy = 1.2\nambient_light_sky_contribution = 0.85\nreflected_light_source = 2\n'
        'tonemap_mode = 4\ntonemap_exposure = 1.25\n'
        'glow_enabled = true\nglow_intensity = 0.45\nglow_strength = 0.9\nglow_bloom = 0.0\nglow_hdr_threshold = 1.15\n'
        'fog_enabled = true\nfog_light_color = Color(0.24, 0.22, 0.34, 1)\nfog_light_energy = 0.7\n'
        'fog_density = 0.007\nfog_sky_affect = 0.2\nfog_aerial_perspective = 0.35\n'
        'adjustment_enabled = true\nadjustment_contrast = 1.06\nadjustment_saturation = 1.04\n')

    # --- Raiz e iluminação
    b.nodes.append('[node name="NovaArena" type="Node3D"]\nscript = ExtResource("1_world")\nplayer_scene = ExtResource("4_player")\n')
    b.nodes.append('[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\nenvironment = SubResource("env")\n')
    sun = SceneBuilder.transform((0, 20, 0), -58.0, -40.0)
    b.nodes.append(
        f'[node name="Sun" type="DirectionalLight3D" parent="."]\ntransform = {sun}\n'
        'light_color = Color(1, 0.92, 0.82, 1)\nlight_energy = 2.1\nshadow_enabled = true\n'
        'shadow_bias = 0.04\nshadow_normal_bias = 1.2\ndirectional_shadow_mode = 1\ndirectional_shadow_max_distance = 50.0\n')
    b.nodes.append(
        '[node name="EnvironmentQualityAdapter" type="Node" parent="."]\nscript = ExtResource("2_adapter")\n'
        'sun = NodePath("../Sun")\nworld_environment = NodePath("../WorldEnvironment")\n')
    # Reflexos para os metais (sem ela, metal no celular reflete só o céu e fica preto).
    b.nodes.append(
        '[node name="ReflectionProbe" type="ReflectionProbe" parent="."]\n'
        'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 3, 0)\n'
        'update_mode = 0\nsize = Vector3(70, 14, 70)\nbox_projection = true\nambient_mode = 0\n')
    b.nodes.append(
        '[node name="SpawnPoint" type="Marker3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.1, 26)\n'
        'script = ExtResource("3_spawn")\nspawn_id = &"default"\nis_default = true\n')
    b.nodes.append('[node name="Props" type="Node3D" parent="."]\n')
    b.nodes.append('[node name="Decor" type="Node3D" parent="."]\n')
    b.nodes.append('[node name="Lights" type="Node3D" parent="."]\n')

    # --- Piso: placas principais, passarelas com outro material e grades.
    b.static_box("Floor", "Props", (0, -0.5, 0), (HALF * 2, 1.0, HALF * 2), "arena_floor")
    b.visual_box("WalkwayNS", "Decor", (0, 0.012, 16.5), (3.2, 0.024, 19), "arena_floor_panel")
    b.visual_box("WalkwayNorth", "Decor", (0, 0.012, -17.5), (3.2, 0.024, 17), "arena_floor_panel")
    b.visual_box("WalkwayEW", "Decor", (-17.5, 0.012, 0), (17, 0.024, 3.2), "arena_floor_panel")
    b.visual_box("WalkwayEast", "Decor", (17.5, 0.012, 0), (17, 0.024, 3.2), "arena_floor_panel")
    for index, (gx, gz) in enumerate(((-28, -28), (28, -28), (-28, 28), (28, 28), (0, -27))):
        size = (10, 0.02, 3.4) if gz == -27 and gx == 0 else (5, 0.02, 5)
        b.visual_box(f"Grate{index}", "Decor", (gx, 0.014, gz + (0 if gx else 2.2)), size, "arena_grate")

    # --- Paredes: painéis tecnológicos, friso intermediário e cornija.
    wall_t = 2.0
    wy = WALL_HEIGHT / 2.0
    b.static_box("WallNorth", "Props", (0, wy, -HALF - wall_t / 2), (HALF * 2 + wall_t * 2, WALL_HEIGHT, wall_t), "arena_wall")
    b.static_box("WallSouth", "Props", (0, wy, HALF + wall_t / 2), (HALF * 2 + wall_t * 2, WALL_HEIGHT, wall_t), "arena_wall")
    b.static_box("WallWest", "Props", (-HALF - wall_t / 2, wy, 0), (wall_t, WALL_HEIGHT, HALF * 2), "arena_wall")
    b.static_box("WallEast", "Props", (HALF + wall_t / 2, wy, 0), (wall_t, WALL_HEIGHT, HALF * 2), "arena_wall")
    for side, (pos, size) in {
        "North": ((0, 0, -HALF + 0.15), (HALF * 2, 1, 0.3)), "South": ((0, 0, HALF - 0.15), (HALF * 2, 1, 0.3)),
        "West": ((-HALF + 0.15, 0, 0), (0.3, 1, HALF * 2)), "East": ((HALF - 0.15, 0, 0), (0.3, 1, HALF * 2)),
    }.items():
        b.visual_box(f"Band{side}", "Decor", (pos[0], 4.2, pos[2]), (size[0], 0.5, size[2]), "arena_wall_rivet")
        b.visual_box(f"Cornice{side}", "Decor", (pos[0] * 1.0, 8.15, pos[2]), (size[0] + 0.6, 0.3, size[2] * 2.4), "arch_trim")
        glow = "nova_glow_cyan" if side in ("North", "South") else "nova_glow_violet"
        b.visual_box(f"Baseline{side}", "Decor", (pos[0], 0.32, pos[2]), (size[0], 0.06, size[2] * 0.4), glow)

    # --- Plataforma central com rampa e plataforma oeste.
    b.static_box("CentralPlatform", "Props", (0, 0.6, 0), (12, 1.2, 12), "arena_platform")
    b.ramp("CentralRamp", "Props", 0.0, 6.0, 9.0, 1.2, 6.0, "arena_grate")
    b.visual_box("CentralTrim", "Decor", (0, 1.215, 5.94), (12, 0.04, 0.12), "nova_glow_cyan")
    b.visual_box("CentralInlay", "Decor", (0, 1.212, 0), (6, 0.024, 6), "arena_floor_panel")
    b.static_box("WestPlatform", "Props", (-22, 0.75, -8), (8, 1.5, 10), "arena_platform")
    b.ramp("WestRamp", "Props", -22.0, -3.0, 12.0, 1.5, 4.0, "arena_grate")
    b.visual_box("WestTrim", "Decor", (-22, 1.515, -2.95), (8, 0.04, 0.12), "nova_glow_violet")

    # --- Degraus de salto a leste (exigem pular).
    b.static_model("JumpStepA", "Props", (14, 0.25, 8), (3, 0.5, 3), "block_3x0.5x3", "arch_steel", glow="nova_glow_amber")
    b.static_model("JumpStepB", "Props", (17.5, 0.5, 11), (3, 1.0, 3), "block_3x1x3", "arch_steel", glow="nova_glow_amber")
    b.static_model("JumpStepC", "Props", (21, 0.7, 14), (3, 1.4, 3), "block_3x1.4x3", "arch_steel", glow="nova_glow_amber")
    b.static_model("EastLedge", "Props", (24.5, 0.7, 8), (6, 1.4, 12), "block_6x1.4x12", "arch_rivet", glow="nova_glow_cyan")

    # --- Coberturas.
    b.static_model("LowWallA", "Props", (-8, 0.6, 14), (6, 1.2, 0.8), "cover_barrier_6", "arch_dark_metal", glow="nova_glow_cyan")
    b.static_model("LowWallB", "Props", (9, 0.6, -14), (7, 1.2, 0.8), "cover_barrier_7", "arch_dark_metal", glow="nova_glow_violet")
    b.static_model("LowWallC", "Props", (-12, 0.6, 2), (0.8, 1.2, 6), "cover_barrier_side_6", "arch_dark_metal", glow="nova_glow_cyan")
    b.static_model("CrateA", "Props", (4, 1.0, 18), (2, 2, 2), "crate_2", "arch_rivet", glow="nova_glow_amber")
    b.static_model("CrateB", "Props", (6.4, 0.75, 19), (1.5, 1.5, 1.5), "crate_1_5", "arch_rivet", rot_y_deg=18.0, glow="nova_glow_amber")
    b.static_model("CrateC", "Props", (-15, 1.0, 20), (2, 2, 2), "crate_2", "arch_rivet", rot_y_deg=-12.0, glow="nova_glow_amber")
    for name, pos in (("PillarNW", (-10, 3.0, -20)), ("PillarNE", (12, 3.0, -22)), ("PillarMid", (14, 3.0, -4))):
        b.static_model(name, "Props", pos, (1.6, 6, 1.6), "arch_pillar", "arch_dark_metal", glow="nova_glow_cyan")

    # --- Portal ao norte: três colisões, uma peça modelada.
    b.static_model("GateLeft", "Props", (-4.5, 2.5, -27), (1.0, 5.0, 1.0), "", "", show_mesh=False)
    b.static_model("GateRight", "Props", (4.5, 2.5, -27), (1.0, 5.0, 1.0), "", "", show_mesh=False)
    b.static_model("GateTop", "Props", (0, 5.25, -27), (10, 0.5, 1.0), "", "", show_mesh=False)
    b.visual_model("Gate", "Decor", (0, 2.75, -27), "arch_gate", "arch_dark_metal", glow="nova_glow_cyan")

    # --- Postes de luz nos cantos (luzes sem sombra, baratas no celular).
    corners = [(-28, -28, "nova_glow_cyan", (0.35, 0.85, 1.0)), (28, -28, "nova_glow_violet", (0.78, 0.4, 1.0)),
               (-28, 28, "nova_glow_violet", (0.78, 0.4, 1.0)), (28, 28, "nova_glow_cyan", (0.35, 0.85, 1.0))]
    for index, (cx, cz, glow, color) in enumerate(corners):
        b.static_model(f"Pylon{index}", "Props", (cx, 2.5, cz), (1.2, 5.0, 1.2), "arch_pylon", "arch_dark_metal", glow=glow)
        b.omni(f"PylonLight{index}", (cx, 4.4, cz), color, 1.6, 16.0)
    # Luzes quentes do portal (destacam a entrada e dão contraste de cor).
    b.omni("GateLightL", (-3.2, 3.8, -25.4), (1.0, 0.7, 0.45), 1.2, 9.0)
    b.omni("GateLightR", (3.2, 3.8, -25.4), (1.0, 0.7, 0.45), 1.2, 9.0)

    # --- Contrafortes nas paredes (a parede fica "atrás" da peça: frente para dentro).
    for i, c in enumerate((-16, 0, 16)):
        glow = "nova_glow_cyan" if i % 2 == 0 else "nova_glow_violet"
        size = (1.6, 7.0, 0.9)
        b.static_model(f"ButtressN{i}", "Props", (c, 3.5, -HALF + 0.45), size, "arch_buttress", "arch_dark_metal", 0.0, glow)
        b.static_model(f"ButtressS{i}", "Props", (c, 3.5, HALF - 0.45), size, "arch_buttress", "arch_dark_metal", 180.0, glow)
        b.static_model(f"ButtressW{i}", "Props", (-HALF + 0.45, 3.5, c), size, "arch_buttress", "arch_dark_metal", 90.0, glow)
        b.static_model(f"ButtressE{i}", "Props", (HALF - 0.45, 3.5, c), size, "arch_buttress", "arch_dark_metal", -90.0, glow)

    # --- Profundidade: torres e estruturas além das paredes (só silhueta, sem colisão).
    towers = [(-46, -40, 7, 30, 7), (-20, -52, 10, 22, 6), (18, -50, 8, 34, 8), (48, -36, 6, 26, 6),
              (52, 10, 7, 20, 9), (-52, 14, 9, 28, 7), (-30, 50, 8, 18, 6), (34, 48, 10, 24, 8)]
    for index, (tx, tz, tw, th, td) in enumerate(towers):
        b.visual_box(f"Tower{index}", "Decor", (tx, th / 2.0 - 1.0, tz), (tw, th, td), "arena_wall_rivet")
        b.visual_box(f"TowerLight{index}", "Decor", (tx, th - 1.8, tz), (tw + 0.1, 0.25, td + 0.1),
                     "nova_glow_cyan" if index % 2 == 0 else "nova_glow_violet")

    # --- Pontos de surgimento de inimigos.
    if with_enemies:
        b.nodes.append('[node name="Enemies" type="Node3D" parent="."]\n')
        for index, (ex, ez) in enumerate([(-16, 8), (20, -6), (-6, -22), (8, -24), (0, -12)]):
            b.nodes.append(
                f'[node name="Spawner{index}" type="Marker3D" parent="Enemies"]\n'
                f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {ex}, 0.1, {ez})\n'
                'script = ExtResource("9_spawner")\nenemy_id = &"crawler"\nrespawn_delay_seconds = 10.0\n')

    # Une, em tempo de execução, as malhas estáticas que dividem o mesmo material.
    b.nodes.append(
        '[node name="StaticMeshBatcher" type="Node" parent="."]\n'
        'script = ExtResource("10_batcher")\n'
        'source_roots = Array[NodePath]([NodePath("../Props"), NodePath("../Decor")])\n')
    b.nodes.append('[node name="Hud" parent="." instance=ExtResource("5_hud")]\n')
    return b.render("NovaArena")


def write_definition() -> None:
    text = (
        '[gd_resource type="Resource" script_class="SceneDefinition" load_steps=2 format=3]\n\n'
        '[ext_resource type="Script" path="res://core/scenes/scene_definition.gd" id="1_scene"]\n\n'
        '[resource]\nscript = ExtResource("1_scene")\n'
        'scene_path = "res://world/arena/nova_arena.tscn"\nkind = 1\n'
        'loading_hint = "Carregando a Arena Zênite..."\n'
        'id = &"nova_arena"\ndisplay_name = "Arena Zênite"\n'
        'description = "Campo de testes de movimento, câmera e combate."\n')
    path = ROOT / "resources/definitions/scenes/nova_arena.tres"
    path.write_text(text, encoding="utf-8")


def main() -> int:
    scene = build_scene()
    out = ROOT / "world/arena/nova_arena.tscn"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(scene, encoding="utf-8")
    write_definition()
    print(f"Arena gerada: {out.relative_to(ROOT)} ({scene.count('[node ')} nós)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
