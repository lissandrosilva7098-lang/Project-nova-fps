#!/usr/bin/env python3
"""Gera a Arena Zênite (cenário de teste da Fase 02) e suas texturas originais.

Saídas (todas originais, geradas por código, sem recursos de terceiros):
  assets/textures/nova_floor_grid.png        grade do piso (albedo)
  assets/textures/nova_floor_grid_emit.png   linhas luminosas da grade
  assets/textures/nova_panel.png             painel metálico de paredes e blocos
  world/arena/nova_arena.tscn                cena do mundo
  resources/definitions/scenes/nova_arena.tres  definição de cena

A cena é escrita por script para evitar erros de edição manual em dezenas de
corpos estáticos. Para ajustar o layout, edite as listas em `build_scene()` e
rode:  python3 tools/generate_arena.py

Convenções: o piso tem o topo em y = 0; o jogador surge em +Z olhando para -Z.
"""
import math
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_visuals  # noqa: E402  (malhas chanfradas e materiais PBR originais)

CYAN = (0.208, 0.839, 1.0)
VIOLET = (0.62, 0.36, 1.0)

WORLD_LAYER = 1
HALF = 32.0  # meia largura útil da arena (m)
WALL_HEIGHT = 8.0


# --- Texturas ------------------------------------------------------------------
def write_png(path: Path, width: int, height: int, pixels: list[tuple[int, int, int]]) -> None:
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            raw.extend(pixels[y * width + x])

    def chunk(tag: bytes, data: bytes) -> bytes:
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def make_textures() -> None:
    size = 256
    line = 3
    base = (13, 17, 26)
    grid_line = (30, 64, 84)
    accent = (53, 214, 255)
    floor_pixels, emit_pixels = [], []
    for y in range(size):
        for x in range(size):
            on_line = x < line or y < line
            minor = (x % (size // 4) < 1) or (y % (size // 4) < 1)
            if on_line:
                floor_pixels.append(grid_line)
                emit_pixels.append(accent)
            elif minor:
                floor_pixels.append((18, 24, 36))
                emit_pixels.append((6, 22, 30))
            else:
                floor_pixels.append(base)
                emit_pixels.append((0, 0, 0))
    write_png(ROOT / "assets/textures/nova_floor_grid.png", size, size, floor_pixels)
    write_png(ROOT / "assets/textures/nova_floor_grid_emit.png", size, size, emit_pixels)

    panel = []
    for y in range(size):
        for x in range(size):
            border = min(x, y, size - 1 - x, size - 1 - y)
            if border < 6:
                color = (22, 28, 40)
            elif border < 9:
                color = (52, 64, 86)
            else:
                shade = 36 + (y * 10) // size
                color = (shade, shade + 8, shade + 24)
            corner = (min(x, size - 1 - x) in range(14, 20)) and (min(y, size - 1 - y) in range(14, 20))
            if corner:
                color = (70, 84, 108)
            panel.append(color)
    write_png(ROOT / "assets/textures/nova_panel.png", size, size, panel)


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

    def chamfer_mesh(self, size) -> str:
        key = tuple(size)
        if key not in self._obj_ids:
            path = generate_visuals.write_chamfer_obj(size)
            self._obj_ids[key] = self.add_ext(f"obj_{len(self._obj_ids) + 1}", "ArrayMesh", path)
        return self._obj_ids[key]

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

    def static_chamfer(self, name: str, parent: str, center, size, material: str,
                       rot_y_deg: float = 0.0) -> None:
        """Corpo estático com colisão em caixa e malha chanfrada (visual 'hard-surface')."""
        shape = self.box_shape(size)
        mesh = self.chamfer_mesh(size)
        xf = self.transform(center, 0.0, rot_y_deg)
        self.nodes.append(
            f'[node name="{name}" type="StaticBody3D" parent="{parent}"]\n'
            f'transform = {xf}\ncollision_layer = {WORLD_LAYER}\ncollision_mask = 0\n')
        self.nodes.append(f'[node name="Shape" type="CollisionShape3D" parent="{parent}/{name}"]\nshape = SubResource("{shape}")\n')
        self.nodes.append(
            f'[node name="Mesh" type="MeshInstance3D" parent="{parent}/{name}"]\n'
            f'mesh = ExtResource("{mesh}")\nmaterial_override = ExtResource("{material}")\n')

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
    b.add_ext("mat_floor", "Material", "res://assets/materials/nova_floor.tres")
    b.add_ext("mat_wall", "Material", "res://assets/materials/nova_wall.tres")
    b.add_ext("mat_cover", "Material", "res://assets/materials/nova_crate.tres")
    b.add_ext("mat_cyan", "Material", "res://assets/materials/nova_glow_cyan.tres")
    b.add_ext("mat_violet", "Material", "res://assets/materials/nova_glow_violet.tres")
    b.add_ext("10_batcher", "Script", "res://world/static_mesh_batcher.gd")
    with_enemies = "--no-enemies" not in sys.argv
    if with_enemies:
        b.add_ext("9_spawner", "Script", "res://enemies/enemy_spawner.gd")

    # --- Ambiente
    b.subs.append(
        '[sub_resource type="ProceduralSkyMaterial" id="sky_mat"]\n'
        'sky_top_color = Color(0.015, 0.03, 0.11, 1)\nsky_horizon_color = Color(0.22, 0.3, 0.5, 1)\nsky_curve = 0.18\n'
        'ground_bottom_color = Color(0.03, 0.04, 0.08, 1)\nground_horizon_color = Color(0.22, 0.3, 0.5, 1)\n')
    b.subs.append('[sub_resource type="Sky" id="sky"]\nsky_material = SubResource("sky_mat")\n')
    b.subs.append(
        '[sub_resource type="Environment" id="env"]\nbackground_mode = 2\nsky = SubResource("sky")\n'
        'ambient_light_source = 3\nambient_light_energy = 1.1\nreflected_light_source = 2\ntonemap_mode = 3\ntonemap_white = 6.0\n'
        'adjustment_enabled = true\nadjustment_contrast = 1.08\nadjustment_saturation = 1.12\n'
        'glow_enabled = true\nglow_intensity = 0.9\nglow_bloom = 0.12\nglow_hdr_threshold = 0.9\n'
        'fog_enabled = true\nfog_light_color = Color(0.1, 0.15, 0.3, 1)\nfog_density = 0.006\n')

    # --- Materiais: PBR originais em assets/materials (gerados por tools/generate_visuals.py)
    # --- Raiz e iluminação
    b.nodes.append('[node name="NovaArena" type="Node3D"]\nscript = ExtResource("1_world")\nplayer_scene = ExtResource("4_player")\n')
    b.nodes.append('[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\nenvironment = SubResource("env")\n')
    b.nodes.append(
        '[node name="Sun" type="DirectionalLight3D" parent="."]\n'
        'transform = Transform3D(0.819152, 0.451984, -0.353129, 0, 0.615661, 0.788011, 0.573576, -0.645501, 0.50432, 0, 12, 0)\n'
        'light_color = Color(0.62, 0.7, 1, 1)\nlight_energy = 1.15\nshadow_enabled = true\ndirectional_shadow_max_distance = 60.0\n')
    b.nodes.append(
        '[node name="EnvironmentQualityAdapter" type="Node" parent="."]\nscript = ExtResource("2_adapter")\n'
        'sun = NodePath("../Sun")\nworld_environment = NodePath("../WorldEnvironment")\n')
    b.nodes.append(
        '[node name="SpawnPoint" type="Marker3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.1, 26)\n'
        'script = ExtResource("3_spawn")\nspawn_id = &"default"\nis_default = true\n')
    b.nodes.append('[node name="Props" type="Node3D" parent="."]\n')
    b.nodes.append('[node name="Decor" type="Node3D" parent="."]\n')
    b.nodes.append('[node name="Lights" type="Node3D" parent="."]\n')

    # --- Piso e paredes-limite
    b.static_box("Floor", "Props", (0, -0.5, 0), (HALF * 2, 1.0, HALF * 2), "mat_floor")
    wall_t = 2.0
    wy = WALL_HEIGHT / 2.0
    b.static_box("WallNorth", "Props", (0, wy, -HALF - wall_t / 2), (HALF * 2 + wall_t * 2, WALL_HEIGHT, wall_t), "mat_wall")
    b.static_box("WallSouth", "Props", (0, wy, HALF + wall_t / 2), (HALF * 2 + wall_t * 2, WALL_HEIGHT, wall_t), "mat_wall")
    b.static_box("WallWest", "Props", (-HALF - wall_t / 2, wy, 0), (wall_t, WALL_HEIGHT, HALF * 2), "mat_wall")
    b.static_box("WallEast", "Props", (HALF + wall_t / 2, wy, 0), (wall_t, WALL_HEIGHT, HALF * 2), "mat_wall")
    # Faixas luminosas rente ao piso, junto às paredes (só visual).
    inner = HALF - 0.06
    b.visual_box("StripNorth", "Decor", (0, 0.35, -inner), (HALF * 2, 0.14, 0.1), "mat_cyan")
    b.visual_box("StripSouth", "Decor", (0, 0.35, inner), (HALF * 2, 0.14, 0.1), "mat_cyan")
    b.visual_box("StripWest", "Decor", (-inner, 0.35, 0), (0.1, 0.14, HALF * 2), "mat_violet")
    b.visual_box("StripEast", "Decor", (inner, 0.35, 0), (0.1, 0.14, HALF * 2), "mat_violet")
    b.visual_box("StripNorthHigh", "Decor", (0, 5.6, -inner), (HALF * 2, 0.2, 0.1), "mat_violet")
    b.visual_box("StripSouthHigh", "Decor", (0, 5.6, inner), (HALF * 2, 0.2, 0.1), "mat_violet")

    # --- Plataforma central com rampa
    b.static_box("CentralPlatform", "Props", (0, 0.6, 0), (12, 1.2, 12), "mat_floor")
    b.ramp("CentralRamp", "Props", 0.0, 6.0, 9.0, 1.2, 6.0, "mat_floor")
    b.visual_box("CentralTrim", "Decor", (0, 1.23, 6.0), (12, 0.06, 0.12), "mat_cyan")

    # --- Plataforma oeste com rampa longa
    b.static_box("WestPlatform", "Props", (-22, 0.75, -8), (8, 1.5, 10), "mat_floor")
    b.ramp("WestRamp", "Props", -22.0, -3.0, 12.0, 1.5, 4.0, "mat_floor")
    b.visual_box("WestTrim", "Decor", (-22, 1.53, -2.95), (8, 0.06, 0.12), "mat_violet")

    # --- Degraus de salto a leste (exigem pular)
    b.static_chamfer("JumpStepA", "Props", (14, 0.25, 8), (3, 0.5, 3), "mat_cover")
    b.static_chamfer("JumpStepB", "Props", (17.5, 0.5, 11), (3, 1.0, 3), "mat_cover")
    b.static_chamfer("JumpStepC", "Props", (21, 0.7, 14), (3, 1.4, 3), "mat_cover")
    b.static_chamfer("EastLedge", "Props", (24.5, 0.7, 8), (6, 1.4, 12), "mat_cover")

    # --- Coberturas
    b.static_chamfer("LowWallA", "Props", (-8, 0.6, 14), (6, 1.2, 0.8), "mat_cover")
    b.static_chamfer("LowWallB", "Props", (9, 0.6, -14), (7, 1.2, 0.8), "mat_cover")
    b.static_chamfer("LowWallC", "Props", (-12, 0.6, 2), (0.8, 1.2, 6), "mat_cover")
    b.static_chamfer("CrateA", "Props", (4, 1.0, 18), (2, 2, 2), "mat_cover")
    b.static_chamfer("CrateB", "Props", (6.4, 0.75, 19), (1.5, 1.5, 1.5), "mat_cover")
    b.static_chamfer("CrateC", "Props", (-15, 1.0, 20), (2, 2, 2), "mat_cover")
    b.static_chamfer("PillarNW", "Props", (-10, 3.0, -20), (1.6, 6, 1.6), "mat_cover")
    b.static_chamfer("PillarNE", "Props", (12, 3.0, -22), (1.6, 6, 1.6), "mat_cover")
    b.static_chamfer("PillarMid", "Props", (14, 3.0, -4), (1.6, 6, 1.6), "mat_cover")

    # --- Portal ao norte
    b.static_chamfer("GateLeft", "Props", (-4.5, 2.5, -27), (1.0, 5.0, 1.0), "mat_cover")
    b.static_chamfer("GateRight", "Props", (4.5, 2.5, -27), (1.0, 5.0, 1.0), "mat_cover")
    b.static_chamfer("GateTop", "Props", (0, 5.25, -27), (10, 0.5, 1.0), "mat_cover")
    b.visual_box("GateGlow", "Decor", (0, 4.9, -27), (8, 0.12, 0.2), "mat_cyan")

    # --- Pilares de luz nos cantos (luzes sem sombra, baratas no celular)
    corners = [(-28, -28, "mat_cyan", (0.208, 0.839, 1.0)), (28, -28, "mat_violet", (0.62, 0.36, 1.0)),
               (-28, 28, "mat_violet", (0.62, 0.36, 1.0)), (28, 28, "mat_cyan", (0.208, 0.839, 1.0))]
    for index, (cx, cz, mat, color) in enumerate(corners):
        b.static_chamfer(f"Pylon{index}", "Props", (cx, 2.5, cz), (1.2, 5.0, 1.2), "mat_cover")
        b.visual_box(f"PylonCap{index}", "Decor", (cx, 5.15, cz), (1.5, 0.3, 1.5), mat)
        b.nodes.append(
            f'[node name="PylonLight{index}" type="OmniLight3D" parent="Lights"]\n'
            f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {cx}, 4.6, {cz})\n'
            f'light_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\nlight_energy = 1.4\nomni_range = 18.0\n')

    # --- Anéis decorativos
    for index, (rx, ry, rz, mat) in enumerate([(-14, 4.2, -14, "mat_violet"), (16, 4.4, 4, "mat_cyan")]):
        b.subs.append(
            f'[sub_resource type="TorusMesh" id="ring_{index}"]\nmaterial = ExtResource("{mat}")\n'
            'inner_radius = 1.4\nouter_radius = 1.8\nrings = 24\nring_segments = 8\n')
        b.nodes.append(
            f'[node name="Ring{index}" type="MeshInstance3D" parent="Decor"]\n'
            f'transform = Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, {rx}, {ry}, {rz})\nmesh = SubResource("ring_{index}")\n')

    # --- Pontos de surgimento de inimigos
    if with_enemies:
        b.nodes.append('[node name="Enemies" type="Node3D" parent="."]\n')
        for index, (ex, ez) in enumerate([(-16, 8), (20, -6), (-6, -22), (8, -24), (0, -12)]):
            b.nodes.append(
                f'[node name="Spawner{index}" type="Marker3D" parent="Enemies"]\n'
                f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {ex}, 0.1, {ez})\n'
                'script = ExtResource("9_spawner")\nenemy_id = &"crawler"\nrespawn_delay_seconds = 10.0\n')

    # --- Contrafortes nas paredes (profundidade e faixas luminosas verticais)
    for i, c in enumerate((-16, 0, 16)):
        glow = "mat_cyan" if i % 2 == 0 else "mat_violet"
        b.static_chamfer(f"ButtressN{i}", "Props", (c, 3.5, -HALF + 0.45), (1.6, 7.0, 0.9), "mat_cover")
        b.static_chamfer(f"ButtressS{i}", "Props", (c, 3.5, HALF - 0.45), (1.6, 7.0, 0.9), "mat_cover")
        b.static_chamfer(f"ButtressW{i}", "Props", (-HALF + 0.45, 3.5, c), (0.9, 7.0, 1.6), "mat_cover")
        b.static_chamfer(f"ButtressE{i}", "Props", (HALF - 0.45, 3.5, c), (0.9, 7.0, 1.6), "mat_cover")
        b.visual_box(f"ButtressGlowN{i}", "Decor", (c, 3.4, -HALF + 0.93), (0.1, 5.2, 0.06), glow)
        b.visual_box(f"ButtressGlowS{i}", "Decor", (c, 3.4, HALF - 0.93), (0.1, 5.2, 0.06), glow)
        b.visual_box(f"ButtressGlowW{i}", "Decor", (-HALF + 0.93, 3.4, c), (0.06, 5.2, 0.1), glow)
        b.visual_box(f"ButtressGlowE{i}", "Decor", (HALF - 0.93, 3.4, c), (0.06, 5.2, 0.1), glow)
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
    generate_visuals.main()
    scene = build_scene()
    out = ROOT / "world/arena/nova_arena.tscn"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(scene, encoding="utf-8")
    write_definition()
    print(f"Arena gerada: {out.relative_to(ROOT)} ({scene.count('[node ')} nós)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
