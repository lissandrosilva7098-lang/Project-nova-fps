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

# --- Zonas de luz (camadas visuais 11..18) -----------------------------------------
# No renderizador Mobile cada objeto recebe a lista de luzes que tocam a sua caixa, e um
# objeto com 2 ou mais luzes pontuais (ou 2 ou mais spots) perdeu a luz do sol nas capturas
# reais (Vulkan Mobile, lavapipe; ver tests/cases/test_fase02_4_lighting.gd). Os lotes do StaticMeshBatcher
# e o piso cobrem a arena inteira e recebiam todas as luzes. Por isso as luzes decorativas
# só alcançam superfícies da sua zona (máscara de luz), e cada superfície recebe no máximo
# UMA luz pontual e UM spot. A camada 1 ("world") continua em tudo (câmera, sonda, sol).
LAYER_WORLD = 1 << 0
ZONE_FLOOR = {"NW": 1 << 10, "NE": 1 << 11, "SW": 1 << 12, "SE": 1 << 13}
ZONE_WALL = {"North": 1 << 14, "South": 1 << 15, "West": 1 << 16, "East": 1 << 17}

# --- Iluminação (valores conferidos com capturas reais; o teste test_fase02_4_lighting os confere)
AMBIENT_COLOR = (0.42, 0.46, 0.62, 1)
AMBIENT_ENERGY = 1.1
AMBIENT_SKY_CONTRIBUTION = 0.5
TONEMAP_EXPOSURE = 1.1
SUN_COLOR = (1, 0.86, 0.7, 1)
SUN_ENERGY = 1.9
SUN_PITCH_DEG = -52.0
SUN_YAW_DEG = 40.0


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
    def transform_scaled(center, rot_y_deg: float = 0.0, scale=(1.0, 1.0, 1.0)) -> str:
        """Transform3D com giro em Y e escala por eixo (só para malhas: corpos físicos não escalam)."""
        ay = math.radians(rot_y_deg)
        cy, sy = math.cos(ay), math.sin(ay)
        sx_, sy_, sz_ = scale
        rows = [(cy * sx_, 0.0, sy * sz_), (0.0, sy_, 0.0), (-sy * sx_, 0.0, cy * sz_)]
        values = [v for row in rows for v in row] + list(center)
        return "Transform3D(" + ", ".join(f"{v:.6g}" for v in values) + ")"

    def mesh_node(self, name: str, parent: str, xf: str, model: str, material: str, shadow: bool = True,
                  visible: bool = True) -> None:
        """MeshInstance3D com uma peça do kit (assets/models/arena) e material do kit."""
        self.nodes.append(
            f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\ntransform = {xf}\n'
            + ('' if visible else 'visible = false\n') + ('' if shadow else 'cast_shadow = 0\n')
            + f'mesh = ExtResource("{self.model_mesh(model)}")\nmaterial_override = ExtResource("{material}")\n')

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
                   rot_x_deg: float = 0.0, rot_y_deg: float = 0.0, layers: int = 1) -> None:
        shape = self.box_shape(size)
        mesh = self.box_mesh(size, material)
        xf = self.transform(center, rot_x_deg, rot_y_deg)
        self.nodes.append(
            f'[node name="{name}" type="StaticBody3D" parent="{parent}"]\n'
            f'transform = {xf}\ncollision_layer = {WORLD_LAYER}\ncollision_mask = 0\n')
        self.nodes.append(f'[node name="Shape" type="CollisionShape3D" parent="{parent}/{name}"]\nshape = SubResource("{shape}")\n')
        self.nodes.append(f'[node name="Mesh" type="MeshInstance3D" parent="{parent}/{name}"]\n'
                          + (f'layers = {layers}\n' if layers != 1 else '') + f'mesh = SubResource("{mesh}")\n')

    def tiled_floor(self, name: str, parent: str, half: float, thickness: float, material: str,
                    tiles: list[tuple[str, int]]) -> None:
        """Piso com UMA colisão e malha em 4 placas (quadrantes), cada uma na sua camada de zona de luz.

        No renderizador Mobile, cada objeto recebe as luzes cujo alcance toca a sua caixa; um piso
        único de 64 m recebia todas as luzes da arena. Em placas, cada uma recebe só a luz do seu canto.
        A primeira placa se chama "Mesh" (compatível com quem procura Props/Floor/Mesh). O piso não
        projeta sombra (não há nada abaixo dele): as 4 placas não entram nas passadas de sombra."""
        size = (half * 2, thickness, half * 2)
        shape = self.box_shape(size)
        self.nodes.append(
            f'[node name="{name}" type="StaticBody3D" parent="{parent}"]\n'
            f'transform = {self.transform((0, -thickness / 2.0, 0))}\ncollision_layer = {WORLD_LAYER}\ncollision_mask = 0\n')
        self.nodes.append(f'[node name="Shape" type="CollisionShape3D" parent="{parent}/{name}"]\nshape = SubResource("{shape}")\n')
        tile_mesh = self.box_mesh((half, thickness, half), material)
        for index, (quadrant, layers) in enumerate(tiles):
            sx = -1.0 if "W" in quadrant else 1.0
            sz = -1.0 if "N" in quadrant else 1.0
            node_name = "Mesh" if index == 0 else f"Mesh{quadrant}"
            self.nodes.append(
                f'[node name="{node_name}" type="MeshInstance3D" parent="{parent}/{name}"]\n'
                f'transform = {self.transform((sx * half / 2.0, 0, sz * half / 2.0))}\n'
                f'layers = {layers}\ncast_shadow = 0\nmesh = SubResource("{tile_mesh}")\n')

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

    def static_box_model(self, name: str, parent: str, center, size, model: str, material: str,
                         scale=(1.0, 1.0, 1.0), rot_y_deg: float = 0.0) -> None:
        """Como static_model, mas a malha do kit é escalada (o corpo e a colisão não: física sem escala)."""
        shape = self.box_shape(size)
        self.nodes.append(
            f'[node name="{name}" type="StaticBody3D" parent="{parent}"]\n'
            f'transform = {self.transform(center)}\ncollision_layer = {WORLD_LAYER}\ncollision_mask = 0\n')
        self.nodes.append(f'[node name="Shape" type="CollisionShape3D" parent="{parent}/{name}"]\nshape = SubResource("{shape}")\n')
        self.mesh_node("Mesh", f"{parent}/{name}", self.transform_scaled((0, 0, 0), rot_y_deg, scale), model, material)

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

    def omni(self, name: str, position, color, energy: float, light_range: float, cull_mask: int,
             parent: str = "Lights", attenuation: float = 1.4) -> None:
        self.nodes.append(
            f'[node name="{name}" type="OmniLight3D" parent="{parent}"]\n'
            f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {position[0]}, {position[1]}, {position[2]})\n'
            f'light_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\nlight_energy = {energy}\n'
            f'light_specular = 0.5\nlight_cull_mask = {cull_mask}\n'
            f'omni_range = {light_range}\nomni_attenuation = {attenuation}\n')

    def spot(self, name: str, position, rot_x_deg: float, rot_y_deg: float, color, energy: float,
             light_range: float, angle: float, cull_mask: int, parent: str = "Lights",
             attenuation: float = 1.2) -> None:
        """Luz de cone sem sombra (o -Z do nó aponta o cone)."""
        self.nodes.append(
            f'[node name="{name}" type="SpotLight3D" parent="{parent}"]\n'
            f'transform = {self.transform(position, rot_x_deg, rot_y_deg)}\n'
            f'light_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\nlight_energy = {energy}\n'
            f'light_specular = 0.5\nlight_cull_mask = {cull_mask}\n'
            f'spot_range = {light_range}\nspot_attenuation = {attenuation}\nspot_angle = {angle}\nspot_angle_attenuation = 1.6\n')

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


def build_scene(variant: str = "arena") -> str:
    """variant = "arena" (Arena Zênite livre) ou "assault" (Assalto: Núcleo de Zênite: mesma
    arena, sem os pontos de inimigo fixos, com a camada de missão de build_assault())."""
    assault = variant == "assault"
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
    with_enemies = "--no-enemies" not in sys.argv and not assault
    if with_enemies:
        b.add_ext("9_spawner", "Script", "res://enemies/enemy_spawner.gd")
    if assault:
        add_assault_resources(b)

    # --- Ambiente: crepúsculo frio, sol quente, névoa de profundidade, AgX.
    # Fase 02.4: a luz ambiente vinha só do céu (topo quase preto em linear: ~0,004-0,024), então
    # tudo o que o sol não tocava ficava preto. Agora metade vem de uma cor fria (aço/violeta),
    # que dá leitura às sombras sem achatar a luz do sol; o céu visível não mudou.
    b.add_ext("sky_shader", "Shader", "res://world/environment/shaders/zenith_sky.gdshader")
    b.add_ext("clouds", "Texture2D", "res://assets/thirdparty/orion/clouds_2048.jpg")
    b.add_ext("surface_quality", "Script", "res://world/environment/orion_surface_quality.gd")
    b.subs.append('[sub_resource type="ShaderMaterial" id="sky_mat"]\n'
                  'shader = ExtResource("sky_shader")\nshader_parameter/cloud_panorama = ExtResource("clouds")\n')
    b.subs.append('[sub_resource type="Sky" id="sky"]\nsky_material = SubResource("sky_mat")\n')
    b.subs.append(
        '[sub_resource type="Environment" id="env"]\nbackground_mode = 2\nsky = SubResource("sky")\n'
        f'ambient_light_source = 3\nambient_light_color = Color{AMBIENT_COLOR}\n'
        f'ambient_light_energy = {AMBIENT_ENERGY}\nambient_light_sky_contribution = {AMBIENT_SKY_CONTRIBUTION}\n'
        'reflected_light_source = 2\n'
        f'tonemap_mode = 4\ntonemap_exposure = {TONEMAP_EXPOSURE}\n'
        'glow_enabled = true\nglow_intensity = 0.45\nglow_strength = 0.9\nglow_bloom = 0.0\nglow_hdr_threshold = 1.15\n'
        'fog_enabled = true\nfog_light_color = Color(0.24, 0.22, 0.34, 1)\nfog_light_energy = 0.7\n'
        'fog_density = 0.007\nfog_sky_affect = 0.2\nfog_aerial_perspective = 0.35\n'
        'adjustment_enabled = true\nadjustment_contrast = 1.06\nadjustment_saturation = 1.04\n')

    # --- Raiz e iluminação
    root_name = "AssaultZenithCore" if assault else "NovaArena"
    b.nodes.append(f'[node name="{root_name}" type="Node3D"]\nscript = ExtResource("1_world")\nplayer_scene = ExtResource("4_player")\n')
    b.nodes.append('[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\nenvironment = SubResource("env")\n')
    b.nodes.append('[node name="SurfaceQuality" type="Node" parent="." node_paths=PackedStringArray("world_environment")]\n'
                       'script = ExtResource("surface_quality")\nworld_environment = NodePath("../WorldEnvironment")\n')
    # Sol vindo do sudeste (antes, sudoeste): ilumina a parede oeste e o portal; as paredes leste
    # e sul ficam na sombra e recebem a luz colorida dos postes (contraste de cor quente x frio).
    sun = SceneBuilder.transform((0, 20, 0), SUN_PITCH_DEG, SUN_YAW_DEG)
    b.nodes.append(
        f'[node name="Sun" type="DirectionalLight3D" parent="."]\ntransform = {sun}\n'
        f'light_color = Color{SUN_COLOR}\nlight_energy = {SUN_ENERGY}\nshadow_enabled = true\n'
        'shadow_bias = 0.04\nshadow_normal_bias = 1.2\ndirectional_shadow_mode = 1\ndirectional_shadow_max_distance = 50.0\n')
    b.nodes.append(
        '[node name="EnvironmentQualityAdapter" type="Node" parent="." '
        'node_paths=PackedStringArray("sun", "world_environment", "high_quality_lights")]\nscript = ExtResource("2_adapter")\n'
        'sun = NodePath("../Sun")\nworld_environment = NodePath("../WorldEnvironment")\n'
        'high_quality_lights = NodePath("../Lights/HighQuality")\n')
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
    b.tiled_floor("Floor", "Props", HALF, 1.0, "arena_floor",
                  [(q, LAYER_WORLD | ZONE_FLOOR[q]) for q in ("NW", "NE", "SW", "SE")])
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
    b.static_box("WallNorth", "Props", (0, wy, -HALF - wall_t / 2), (HALF * 2 + wall_t * 2, WALL_HEIGHT, wall_t), "arena_wall",
                 layers=LAYER_WORLD | ZONE_WALL["North"])
    b.static_box("WallSouth", "Props", (0, wy, HALF + wall_t / 2), (HALF * 2 + wall_t * 2, WALL_HEIGHT, wall_t), "arena_wall",
                 layers=LAYER_WORLD | ZONE_WALL["South"])
    b.static_box("WallWest", "Props", (-HALF - wall_t / 2, wy, 0), (wall_t, WALL_HEIGHT, HALF * 2), "arena_wall",
                 layers=LAYER_WORLD | ZONE_WALL["West"])
    b.static_box("WallEast", "Props", (HALF + wall_t / 2, wy, 0), (wall_t, WALL_HEIGHT, HALF * 2), "arena_wall",
                 layers=LAYER_WORLD | ZONE_WALL["East"])
    for side, (pos, size) in {
        "North": ((0, 0, -HALF + 0.15), (HALF * 2, 1, 0.3)), "South": ((0, 0, HALF - 0.15), (HALF * 2, 1, 0.3)),
        "West": ((-HALF + 0.15, 0, 0), (0.3, 1, HALF * 2)), "East": ((HALF - 0.15, 0, 0), (0.3, 1, HALF * 2)),
    }.items():
        b.visual_box(f"Band{side}", "Decor", (pos[0], 4.2, pos[2]), (size[0], 0.5, size[2]), "arena_wall_rivet")
        # Cornija: 0,6 m mais comprida que a parede e 2,4x mais funda (antes o fator ia no
        # comprimento das cornijas leste/oeste, que passavam 45 m para fora da arena).
        along_x = side in ("North", "South")
        cornice = (size[0] + 0.6, 0.3, size[2] * 2.4) if along_x else (size[0] * 2.4, 0.3, size[2] + 0.6)
        b.visual_box(f"Cornice{side}", "Decor", (pos[0], 8.15, pos[2]), cornice, "arch_trim")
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

    # Galeria sul elevada: rampa livre, passadiço e guarda-corpo no lado externo.
    b.static_box("SouthGallery", "Props", (-19, 1.25, 14), (8, 0.5, 5), "arena_floor_panel")
    b.ramp("SouthGalleryRamp", "Props", -19, 16.5, 8, 1.5, 3.5, "arena_grate")
    b.static_box("GalleryRail", "Props", (-22.8, 2.05, 14), (0.22, 1.1, 5), "arch_steel")
    b.visual_box("GalleryRailLight", "Decor", (-22.8, 2.62, 14), (0.24, 0.05, 5), "nova_glow_amber")
    for x in (-22, -16):
        b.static_box("GalleryLeg%d" % abs(x), "Props", (x, 0.5, 13), (0.45, 1, 3), "arch_rivet")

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
    # Cada poste ilumina a placa de piso do seu canto e UMA parede (cada parede recebe um poste).
    # As paredes leste e sul (na sombra do sol) recebem os postes dos cantos NE e SE.
    corners = [(-28, -28, "nova_glow_cyan", (0.35, 0.85, 1.0), "NW", "North"),
               (28, -28, "nova_glow_violet", (0.78, 0.4, 1.0), "NE", "East"),
               (-28, 28, "nova_glow_violet", (0.78, 0.4, 1.0), "SW", "West"),
               (28, 28, "nova_glow_cyan", (0.35, 0.85, 1.0), "SE", "South")]
    for index, (cx, cz, glow, color, quadrant, wall) in enumerate(corners):
        b.static_model(f"Pylon{index}", "Props", (cx, 2.5, cz), (1.2, 5.0, 1.2), "arch_pylon", "arch_dark_metal", glow=glow)
        # Atenuação 0,7 (antes 1,4: a 8 m sobrava ~5% da energia e a poça de cor sumia).
        b.omni(f"PylonLight{index}", (cx, 4.4, cz), color, 1.4, 16.0, ZONE_FLOOR[quadrant] | ZONE_WALL[wall],
               attenuation=0.7)
    # Luz quente do portal: um spot só (antes eram 2 omni lado a lado, que somavam 2 luzes em
    # tudo por perto). Ele pode tocar a camada 1: é o único spot que alcança os lotes.
    b.spot("GateLight", (0, 4.8, -25.2), -38.0, 180.0, (1.0, 0.72, 0.48), 2.0, 14.0, 42.0,
           LAYER_WORLD | ZONE_FLOOR["NW"] | ZONE_FLOOR["NE"] | ZONE_WALL["North"], attenuation=0.8)
    # Preenchimento das paredes na sombra (só Alto/Ultra, ligado pelo EnvironmentQualityAdapter): spot largo, fraco, sem sombra, que só
    # toca a parede da sua zona (cada parede: no máximo 1 omni + 1 spot).
    b.nodes.append('[node name="HighQuality" type="Node3D" parent="Lights"]\n')
    # Atenuação baixa: a 30-40 m, com o decaimento físico padrão, sobraria ~1% da energia.
    b.spot("FillEast", (-6, 9, 0), -8.0, -90.0, (0.62, 0.7, 1.0), 1.4, 50.0, 55.0,
           ZONE_WALL["East"], parent="Lights/HighQuality", attenuation=0.25)
    b.spot("FillSouth", (0, 9, -6), -8.0, 180.0, (0.62, 0.7, 1.0), 1.4, 50.0, 55.0,
           ZONE_WALL["South"], parent="Lights/HighQuality", attenuation=0.25)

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
            species = ("crawler", "cyclop", "scolitex", "knighty", "cyclop")[index]
            b.nodes.append(
                f'[node name="Spawner{index}" type="Marker3D" parent="Enemies"]\n'
                f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {ex}, 0.1, {ez})\n'
                f'script = ExtResource("9_spawner")\nenemy_id = &"{species}"\nrespawn_delay_seconds = 10.0\n')

    if assault:
        build_assault(b)

    # Une, em tempo de execução, as malhas estáticas que dividem o mesmo material.
    b.nodes.append(
        '[node name="StaticMeshBatcher" type="Node" parent="."]\n'
        'script = ExtResource("10_batcher")\n'
        'source_roots = Array[NodePath]([NodePath("../Props"), NodePath("../Decor")])\n')
    b.nodes.append('[node name="Hud" parent="." instance=ExtResource("5_hud")]\n')
    return b.render(root_name)


# --- Assalto: Núcleo de Zênite (world/missions/assault_zenith_core.tscn) -----------------------
# Mesma arena, sem os pontos de inimigo fixos; a camada "Mission" traz o MissionRunner, gatilhos,
# terminais, o núcleo, sinalizações, pontos de reaparecimento e os marcadores das ondas. Os ids
# abaixo são os de resources/definitions/missions/assault_zenith_core.tres (o teste
# test_fase3_missions confere que todo id citado pela missão existe na cena).
# Sem luzes novas: a sinalização é por emissão/aditivo (regra 1D: no máximo 1 omni + 1 spot por
# superfície). O que muda de estado (brilhos, terminais, feixes) fica fora de Props/Decor, para o
# StaticMeshBatcher não unir.
MISSION_ID = "assault_zenith_core"
CORE_POS = (0.0, 0.0, -18.0)
# Zona de defesa ao redor do núcleo (caixa: centro, tamanho).
CORE_ZONE = ((0.0, 2.0, -18.0), (15.0, 4.0, 15.0))
# Gatilhos de área: id -> (centro, tamanho).
TRIGGERS = {
    "overlook_west": ((-22.0, 2.6, -8.5), (7.6, 2.2, 9.0)),   # topo da plataforma oeste (mirante)
    "core_zone": CORE_ZONE,
    "extraction": ((0.0, 1.5, -29.6), (9.0, 3.0, 4.4)),        # atrás do portal norte
}
# Terminais: id -> (posição, giro em Y; a frente do console é +Z local).
TERMINALS = {
    "terminal_north": ((14.0, 0.0, -27.0), 0.0),
    "terminal_east": ((27.0, 0.0, -8.0), -90.0),
}
# Pontos de reaparecimento por objetivo: id -> (posição, rumo; 0 = olhando para -Z).
CHECKPOINTS = {
    "cp_overlook": ((-22.0, 1.6, -5.0), 0.0),
    "cp_terminals": ((8.0, 0.1, -8.0), -45.0),
    "cp_core": ((0.0, 0.1, -9.0), 0.0),
}
# Sinalizações: id -> (posição, cor do feixe, material da placa ou "", altura do feixe, terminal ligado).
BEACONS = {
    "overlook_west": ((-22.0, 1.5, -9.0), (1.0, 0.62, 0.2), "nova_glow_amber", 14.0, ""),
    "patrol_sector": ((-12.0, 0.0, -21.0), (1.0, 0.3, 0.35), "", 12.0, ""),
    "terminal_north": ((14.0, 0.0, -27.0), (1.0, 0.62, 0.2), "", 14.0, "TerminalNorth"),
    "terminal_east": ((27.0, 0.0, -8.0), (1.0, 0.62, 0.2), "", 14.0, "TerminalEast"),
    "boss_arena": ((0.0, 0.0, -24.0), (1.0, 0.3, 0.35), "nova_glow_red", 18.0, ""),
    "extraction": ((0.0, 0.0, -29.6), (0.3, 0.85, 1.0), "nova_glow_cyan", 18.0, ""),
}
# Marcadores das ondas: grupo -> posições (y = 0,1: o inimigo cai no piso).
ENCOUNTER_MARKERS = {
    "patrol": [(-12.0, -18.0), (-15.0, -22.5), (-8.0, -23.0)],
    "terminals": [(22.0, -26.0), (29.0, -17.0), (19.0, 2.0), (6.0, -21.0)],
    "defense_flank": [(-17.0, -16.0), (17.0, -18.0), (-12.0, -4.0), (11.0, -8.0)],
    "gate": [(-2.5, -30.0), (2.5, -30.0)],
    "boss": [(0.0, -30.0), (-3.0, -29.5), (3.0, -29.5)],
}


def add_assault_resources(b: SceneBuilder) -> None:
    b.add_ext("20_runner", "Script", "res://missions/mission_runner.gd")
    b.add_ext("21_encounter", "Script", "res://missions/encounter_spawner.gd")
    b.add_ext("22_marker", "Script", "res://missions/encounter_marker.gd")
    b.add_ext("23_beacon", "Script", "res://missions/objective_beacon.gd")
    b.add_ext("24_trigger", "Script", "res://world/interaction/mission_trigger.gd")
    b.add_ext("25_terminal", "PackedScene", "res://world/interaction/mission_terminal.tscn")
    b.add_ext("nova_glow_red", "Material", "res://assets/materials/nova_glow_red.tres")


def build_assault(b: SceneBuilder) -> None:
    cx, _, cz = CORE_POS
    # --- Núcleo de Zênite: base, coluna e 4 condutores (peças do kit). Corpo e malha em Props
    # (colisão de mundo, unidos pelo batcher); as faixas de brilho ficam em Mission/Core.
    b.static_model("CorePlinth", "Props", (cx, 0.25, cz), (3.0, 0.5, 3.0), "block_3x0.5x3", "arch_steel")
    b.static_box_model("CorePillar", "Props", (cx, 2.75, cz), (1.6, 4.5, 1.6), "arch_pillar", "arch_dark_metal",
                       scale=(1.0, 0.75, 1.0))
    conduits = [(cx + dx, cz + dz) for dx, dz in ((-2.6, -2.6), (2.6, -2.6), (-2.6, 2.6), (2.6, 2.6))]
    for index, (px, pz) in enumerate(conduits):
        b.static_box_model(f"CoreConduit{index}", "Props", (px, 1.25, pz), (0.6, 2.5, 0.6), "arch_pylon",
                           "arch_dark_metal", scale=(0.5, 0.5, 0.5), rot_y_deg=45.0)

    b.nodes.append('[node name="Mission" type="Node3D" parent="."]\n')
    b.nodes.append(
        '[node name="MissionRunner" type="Node" parent="Mission"]\nscript = ExtResource("20_runner")\n'
        f'mission_id = &"{MISSION_ID}"\nencounter_spawner_path = NodePath("../Encounters")\n'
        'scope_path = NodePath("../..")\n')

    # --- Pontos de reaparecimento (o jogador volta no ponto do objetivo atual; morrer não falha).
    b.nodes.append('[node name="Checkpoints" type="Node3D" parent="Mission"]\n')
    for cp_id, (pos, yaw) in CHECKPOINTS.items():
        b.nodes.append(
            f'[node name="{cp_id}" type="Marker3D" parent="Mission/Checkpoints"]\n'
            f'transform = {SceneBuilder.transform(pos, 0.0, yaw)}\nscript = ExtResource("3_spawn")\n'
            f'spawn_id = &"{cp_id}"\n')

    # --- Gatilhos de área (camada triggers; só o jogador).
    b.nodes.append('[node name="Triggers" type="Node3D" parent="Mission"]\n')
    for area_id, (center, size) in TRIGGERS.items():
        name = "".join(part.capitalize() for part in area_id.split("_"))
        b.nodes.append(
            f'[node name="{name}" type="Area3D" parent="Mission/Triggers"]\n'
            f'transform = {SceneBuilder.transform(center)}\nscript = ExtResource("24_trigger")\n'
            f'area_id = &"{area_id}"\n')
        b.nodes.append(f'[node name="Shape" type="CollisionShape3D" parent="Mission/Triggers/{name}"]\n'
                       f'shape = SubResource("{b.box_shape(size)}")\n')

    # --- Terminais (cena reutilizável world/interaction/mission_terminal.tscn).
    b.nodes.append('[node name="Devices" type="Node3D" parent="Mission"]\n')
    for terminal_id, (pos, yaw) in TERMINALS.items():
        name = "".join(part.capitalize() for part in terminal_id.split("_"))
        b.nodes.append(
            f'[node name="{name}" parent="Mission/Devices" instance=ExtResource("25_terminal")]\n'
            f'transform = {SceneBuilder.transform(pos, 0.0, yaw)}\ninteraction_id = &"{terminal_id}"\n')

    # --- Brilhos do núcleo: uma sinalização (ObjectiveBeacon) que troca o material por estado
    # (violeta adormecido, âmbar pulsando na defesa, ciano quando protegido) e acende o feixe.
    glow_paths = ["PlinthGlow", "PillarGlow"] + [f"Conduit{i}Glow" for i in range(len(conduits))]
    b.nodes.append(
        '[node name="Core" type="Node3D" parent="Mission"]\n'
        f'transform = {SceneBuilder.transform(CORE_POS)}\nscript = ExtResource("23_beacon")\n'
        'beacon_id = &"core"\nbeam_color = Color(1, 0.62, 0.2, 1)\nbeam_height = 22.0\nbeam_width = 2.8\n'
        'glow_paths = Array[NodePath]([' + ", ".join(f'NodePath("{g}")' for g in glow_paths) + '])\n'
        'dormant_material = ExtResource("nova_glow_violet")\nactive_material = ExtResource("nova_glow_amber")\n'
        'done_material = ExtResource("nova_glow_cyan")\n')
    b.mesh_node("PlinthGlow", "Mission/Core", SceneBuilder.transform((0, 0.25, 0)), "block_3x0.5x3_glow",
                "nova_glow_violet", shadow=False)
    b.mesh_node("PillarGlow", "Mission/Core", SceneBuilder.transform_scaled((0, 2.75, 0), 0.0, (1.0, 0.75, 1.0)),
                "arch_pillar_glow", "nova_glow_violet", shadow=False)
    for index, (px, pz) in enumerate(conduits):
        b.mesh_node(f"Conduit{index}Glow", "Mission/Core",
                    SceneBuilder.transform_scaled((px - cx, 1.25, pz - cz), 45.0, (0.5, 0.5, 0.5)),
                    "arch_pylon_glow", "nova_glow_violet", shadow=False)

    # --- Sinalizações do caminho: feixe vertical + placa luminosa do kit no chão.
    b.nodes.append('[node name="Beacons" type="Node3D" parent="Mission"]\n')
    for beacon_id, (pos, color, pad, height, linked) in BEACONS.items():
        name = "".join(part.capitalize() for part in beacon_id.split("_"))
        node_path = f"Mission/Beacons/{name}"
        b.nodes.append(
            f'[node name="{name}" type="Node3D" parent="Mission/Beacons"]\n'
            f'transform = {SceneBuilder.transform(pos)}\nscript = ExtResource("23_beacon")\n'
            f'beacon_id = &"{beacon_id}"\nbeam_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\n'
            f'beam_height = {height}\n'
            + ('pad_path = NodePath("Pad")\n' if pad else '')
            + (f'linked_interactable_path = NodePath("../../Devices/{linked}")\n' if linked else ''))
        if pad:
            # A placa de brilho do kit tem a face em y = 0,17..0,19: desce para ficar rente ao piso.
            b.mesh_node("Pad", node_path, SceneBuilder.transform_scaled((0, -0.16, 0), 0.0, (1.1, 1.0, 1.1)),
                        "block_3x0.5x3_glow", pad, shadow=False, visible=False)

    # --- Encontros: o EncounterSpawner cria as ondas nos marcadores (limite de vivos vem da missão).
    b.nodes.append('[node name="Encounters" type="Node3D" parent="Mission"]\nscript = ExtResource("21_encounter")\n'
                   'max_alive = 6\n')
    for group, points in ENCOUNTER_MARKERS.items():
        for index, (mx, mz) in enumerate(points):
            yaw = math.degrees(math.atan2(mx - cx, mz - cz))  # -Z do marcador aponta para o núcleo
            b.nodes.append(
                f'[node name="{group}_{index}" type="Marker3D" parent="Mission/Encounters"]\n'
                f'transform = {SceneBuilder.transform((mx, 0.1, mz), 0.0, yaw)}\nscript = ExtResource("22_marker")\n'
                f'group_id = &"{group}"\n')


def write_scene_definition(scene_id: str, scene_path: str, kind: int, hint: str, name: str, description: str) -> None:
    text = (
        '[gd_resource type="Resource" script_class="SceneDefinition" load_steps=2 format=3]\n\n'
        '[ext_resource type="Script" path="res://core/scenes/scene_definition.gd" id="1_scene"]\n\n'
        '[resource]\nscript = ExtResource("1_scene")\n'
        f'scene_path = "{scene_path}"\nkind = {kind}\n'
        f'loading_hint = "{hint}"\n'
        f'id = &"{scene_id}"\ndisplay_name = "{name}"\n'
        f'description = "{description}"\n')
    (ROOT / f"resources/definitions/scenes/{scene_id}.tres").write_text(text, encoding="utf-8")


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
    mission = build_scene("assault")
    mission_out = ROOT / "world/missions/assault_zenith_core.tscn"
    mission_out.parent.mkdir(parents=True, exist_ok=True)
    mission_out.write_text(mission, encoding="utf-8")
    # kind = 2: SceneDefinition.Kind.MISSION (ao continuar o jogo, volta-se ao último mundo).
    write_scene_definition(MISSION_ID, "res://world/missions/assault_zenith_core.tscn", 2,
                           "Preparando o Assalto: Núcleo de Zênite...", "Assalto: Núcleo de Zênite",
                           "Primeiro assalto: infiltração, terminais, defesa do núcleo, guardião e extração.")
    print(f"Missão gerada: {mission_out.relative_to(ROOT)} ({mission.count('[node ')} nós)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
