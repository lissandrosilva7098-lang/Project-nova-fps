#!/usr/bin/env python3
"""Gera o lobby "Bastião Órion" (world/hub/hub_orion.tscn) e os materiais do hub.

Peças: tools/blender/build_hub.py (assets/models/hub/*.obj) + o kit da arena
(assets/models/arena) e os materiais PBR existentes (assets/materials). Texturas
próprias: tools/generate_hub_textures.py (assets/textures/hub).

A cena é escrita por script (como a Arena Zênite): para ajustar o layout, edite
build_scene() e rode
    python3 tools/generate_hub.py
Nunca edite o .tscn à mão.

Convenções (Godot): y para cima; o jogador surge em (0, 0, 14) olhando para -Z (a
torre). Praça baixa em y = 0 (disco de 20 m), escadaria até o terraço (y = 2,4) com a
esfera holográfica, torre e feixe ao fundo (z = -80), prédios nas laterais (x = ±27),
mirante ao sul (z = +22) e a cidade em volta (anel de 85–135 m, dentro da distância
de desenho do preset baixo, 150 m, vista do centro da praça).

Orçamento mobile (renderizador Mobile): cada superfície recebe no máximo UMA luz
pontual (máscaras de luz por zona, como na arena); só a lua projeta sombra; reflexo =
sonda estática (atualiza uma vez) + rastros falsos no piso (floor_glint.gdshader);
peças repetidas com o mesmo material são unidas pelo StaticMeshBatcher.
"""
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HUB_MODELS = "res://assets/models/hub"
ARENA_MODELS = "res://assets/models/arena"
SCENE_PATH = ROOT / "world/hub/hub_orion.tscn"
MATERIAL_DIR = ROOT / "world/hub/materials"
TPS = "res://assets/thirdparty/tps_demo/surfaces"

# Camadas visuais: 1 = mundo (lua, câmera, sonda). Zonas de luz pontual (bits 11..14).
LAYER_WORLD = 1 << 0
ZONE_PLAZA = 1 << 10   # piso da praça + posto do Intendente (luz quente)
ZONE_TERRACE = 1 << 11  # terraço, escadaria, pedestal (luz fria da esfera)
ZONE_HANGAR = 1 << 12  # nave e plataforma (luz branca-azulada)
ZONE_NONE = 0

SPAWN = (0.0, 0.1, 14.0)
TERRACE_Y = 2.4
TERRACE_FRONT_Z = -16.0
TERRACE_BACK_Z = -46.0
STAIRS_BOTTOM_Z = -11.2
TOWER_Z = -92.0
TOWER_SCALE = 0.72
# Passarela no mesmo nível do terraço; o centro da torre permanece o Farol existente.
FAROL_DECK_START_Z = -45.98
FAROL_DECK_END_Z = -87.0
FAROL_DECK_HALF_WIDTH = 4.0
FAROL_SYNTH_Z = -84.6
# Altura do modelo do Farol (tools/blender/build_hub.py, tower(height=104)).
TOWER_HEIGHT = 104.0
HOLO_POS = (0.0, TERRACE_Y, -27.0)
HOLO_SCALE = 1.3
HOLO_SPHERE_LOCAL_Y = 7.6
HOLO_SPHERE_RADIUS = 3.8
KIOSK_POS = (14.5, 0.0, -2.5)
PAD_POS = (-15.5, 0.0, -1.0)


# --- Utilidades --------------------------------------------------------------------

def yaw_toward(pos, target) -> float:
    """Giro em Y (graus) para a frente da peça (-Z do Godot = +Y do Blender) olhar o alvo."""
    dx, dz = target[0] - pos[0], target[2] - pos[2]
    return math.degrees(math.atan2(-dx, -dz))


def basis(yaw=0.0, pitch=0.0, roll=0.0, scale=(1.0, 1.0, 1.0)):
    """Base (linhas) para Y*X*Z (ordem YXZ do Godot) com escala por eixo."""
    cy, sy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    cx, sx = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    cz, sz = math.cos(math.radians(roll)), math.sin(math.radians(roll))
    ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]

    def mul(a, b):
        return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

    m = mul(mul(ry, rx), rz)
    return [[m[i][j] * scale[j] for j in range(3)] for i in range(3)]


def xf(pos, yaw=0.0, pitch=0.0, roll=0.0, scale=1.0) -> str:
    s = scale if isinstance(scale, tuple) else (scale, scale, scale)
    m = basis(yaw, pitch, roll, s)
    # O .tscn grava a base por LINHAS (Basis.rows), depois a origem.
    values = [m[0][0], m[0][1], m[0][2], m[1][0], m[1][1], m[1][2], m[2][0], m[2][1], m[2][2], *pos]
    return "Transform3D(" + ", ".join(f"{v:.6g}" for v in values) + ")"


def local_to_world(origin, yaw, local):
    """Ponto local (Godot) de uma peça girada em Y, em coordenadas do mundo."""
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    x, y, z = local
    return (origin[0] + c * x + s * z, origin[1] + y, origin[2] - s * x + c * z)


def color(rgb, a=1.0) -> str:
    return f"Color({rgb[0]:.4g}, {rgb[1]:.4g}, {rgb[2]:.4g}, {a:.4g})"


# --- Materiais (world/hub/materials/*.tres) ------------------------------------------

def standard_material(name, albedo, *, textures=None, uv_scale=0.5, metallic=0.0, roughness=0.8,
                      emission=None, emission_energy=1.0, transparent=False, triplanar=False,
                      rim=0.0, cull_disabled=False) -> str:
    ext, lines = [], []
    if textures:
        for i, (kind, slot) in enumerate((("albedo", "1"), ("normal", "2"), ("orm", "3"))):
            ext.append(f'[ext_resource type="Texture2D" path="{TPS}/{textures}_{kind}.png" id="{slot}_{kind}"]')
    lines.append(f'resource_name = "{name}"')
    if transparent:
        lines.append("transparency = 1")
    if cull_disabled:
        lines.append("cull_mode = 2")
    lines.append(f"albedo_color = {color(albedo[:3], albedo[3] if len(albedo) > 3 else 1.0)}")
    if textures:
        lines += ['albedo_texture = ExtResource("1_albedo")', f"metallic = {metallic}",
                  'metallic_texture = ExtResource("3_orm")', "metallic_texture_channel = 2",
                  f"roughness = {roughness}", 'roughness_texture = ExtResource("3_orm")', "roughness_texture_channel = 1",
                  "normal_enabled = true", 'normal_texture = ExtResource("2_normal")', "ao_enabled = true",
                  'ao_texture = ExtResource("3_orm")', "ao_texture_channel = 0",
                  f"uv1_scale = Vector3({uv_scale}, {uv_scale}, {uv_scale})"]
        if triplanar:
            lines += ["uv1_triplanar = true", "uv1_world_triplanar = true", "uv1_triplanar_sharpness = 6.0"]
        lines.append("texture_filter = 5")
    else:
        lines += [f"metallic = {metallic}", f"roughness = {roughness}"]
    if emission:
        lines += ["emission_enabled = true", f"emission = {color(emission)}", f"emission_energy_multiplier = {emission_energy}"]
    if rim > 0:
        lines += ["rim_enabled = true", f"rim = {rim}", "rim_tint = 0.6"]
    steps = len(ext) + 1
    head = f"[gd_resource type=\"StandardMaterial3D\" load_steps={steps} format=3]\n\n" if ext else \
        "[gd_resource type=\"StandardMaterial3D\" format=3]\n\n"
    body = ("\n".join(ext) + "\n\n" if ext else "") + "[resource]\n" + "\n".join(lines) + "\n"
    return head + body


def shader_material(name, shader, params: dict, textures: dict | None = None, render_priority=0) -> str:
    ext = [f'[ext_resource type="Shader" path="res://world/hub/shaders/{shader}.gdshader" id="1_shader"]']
    for i, (param, path) in enumerate((textures or {}).items()):
        ext.append(f'[ext_resource type="Texture2D" path="{path}" id="tex_{i}"]')
    lines = [f'resource_name = "{name}"', f"render_priority = {render_priority}", 'shader = ExtResource("1_shader")']
    for i, param in enumerate((textures or {}).keys()):
        lines.append(f'shader_parameter/{param} = ExtResource("tex_{i}")')
    for key, value in params.items():
        if isinstance(value, tuple) and len(value) == 3:
            value = f"Color({value[0]:.4g}, {value[1]:.4g}, {value[2]:.4g}, 1)" if key.endswith("color") or key == "tint" \
                else f"Vector3({value[0]:.4g}, {value[1]:.4g}, {value[2]:.4g})"
        elif isinstance(value, tuple) and len(value) == 2:
            value = f"Vector2({value[0]:.4g}, {value[1]:.4g})"
        lines.append(f"shader_parameter/{key} = {value}")
    return (f"[gd_resource type=\"ShaderMaterial\" load_steps={len(ext) + 1} format=3]\n\n" + "\n".join(ext) +
            "\n\n[resource]\n" + "\n".join(lines) + "\n")


HUB_TEX = "res://assets/textures/hub"
MATERIALS = {
    "hub_wet_floor": lambda: shader_material("hub_wet_floor", "wet_floor", {
        "tint": (0.42, 0.45, 0.54), "tile_meters": 5.0, "puddle_meters": 16.0, "min_wetness": 0.35}, {
        "albedo_texture": f"{TPS}/tile_simple_floor_albedo.png", "normal_texture": f"{TPS}/tile_simple_floor_normal.png",
        "orm_texture": f"{TPS}/tile_simple_floor_orm.png", "puddle_mask": f"{HUB_TEX}/puddle_mask.png"}),
    "hub_wet_stone": lambda: shader_material("hub_wet_stone", "wet_floor", {
        "tint": (0.5, 0.53, 0.62), "tile_meters": 4.0, "puddle_meters": 11.0, "min_wetness": 0.2, "wet_darken": 0.6}, {
        "albedo_texture": f"{TPS}/tile_scifi_floor_panel_albedo.png", "normal_texture": f"{TPS}/tile_scifi_floor_panel_normal.png",
        "orm_texture": f"{TPS}/tile_scifi_floor_panel_orm.png", "puddle_mask": f"{HUB_TEX}/puddle_mask.png"}),
    "hub_painted_metal": lambda: standard_material("hub_painted_metal", (1.05, 1.0, 0.95), textures="tile_painted_gun_metal",
                                                   uv_scale=0.5, metallic=0.35, roughness=0.75),
    "hub_tower_metal": lambda: standard_material("hub_tower_metal", (0.78, 0.82, 0.95), textures="tile_tech_panels",
                                                 uv_scale=0.12, metallic=0.4, roughness=0.7, triplanar=True),
    "hub_stone": lambda: standard_material("hub_stone", (0.72, 0.74, 0.8), textures="tile_tech_panels", uv_scale=0.35,
                                           metallic=0.2, roughness=0.9, triplanar=True),
    "hub_facade_metal": lambda: standard_material("hub_facade_metal", (0.55, 0.58, 0.66), textures="tile_rivet_panels",
                                                  uv_scale=0.18, metallic=0.8, roughness=0.9, triplanar=True),
    "hub_glow_gold": lambda: standard_material("hub_glow_gold", (0.2, 0.12, 0.04), roughness=0.3,
                                               emission=(1.0, 0.66, 0.26), emission_energy=3.2),
    "hub_glow_ice": lambda: standard_material("hub_glow_ice", (0.05, 0.1, 0.2), roughness=0.3,
                                              emission=(0.55, 0.78, 1.0), emission_energy=3.0),
    "hub_glow_inlay": lambda: standard_material("hub_glow_inlay", (0.03, 0.06, 0.12), roughness=0.2,
                                                emission=(0.4, 0.66, 1.0), emission_energy=1.1),
    "hub_glow_red": lambda: standard_material("hub_glow_red", (0.2, 0.03, 0.04), roughness=0.3,
                                              emission=(1.0, 0.18, 0.16), emission_energy=3.0),
    # Folhagem em cartões com alfa (árvores e floreiras) e sólida (pinheiros em cones).
    "hub_foliage_red": lambda: shader_material("hub_foliage_red", "foliage", {}, {
        "leaf_texture": f"{HUB_TEX}/foliage_cards.png", "noise_texture": f"{HUB_TEX}/puddle_mask.png"}),
    "hub_foliage_green": lambda: shader_material("hub_foliage_green", "foliage", {
        "color_a": (0.06, 0.2, 0.12), "color_b": (0.2, 0.42, 0.24), "inner_color": (0.01, 0.05, 0.03), "glow": 0.04}, {
        "leaf_texture": f"{HUB_TEX}/foliage_cards.png", "noise_texture": f"{HUB_TEX}/puddle_mask.png"}),
    "hub_foliage_conifer": lambda: shader_material("hub_foliage_conifer", "foliage_solid", {
        "color_a": (0.05, 0.16, 0.11), "color_b": (0.16, 0.36, 0.22), "inner_color": (0.01, 0.04, 0.03), "glow": 0.05},
        {"noise_texture": f"{HUB_TEX}/puddle_mask.png"}),
    "hub_bark": lambda: standard_material("hub_bark", (0.16, 0.11, 0.09), roughness=0.95),
    "hub_glass": lambda: standard_material("hub_glass", (0.45, 0.7, 1.0, 0.18), roughness=0.05, metallic=0.2,
                                           transparent=True, cull_disabled=True),
    "hub_ship_hull": lambda: standard_material("hub_ship_hull", (0.78, 0.8, 0.86), textures="tile_painted_gun_metal",
                                               uv_scale=0.6, metallic=0.9, roughness=0.6),
    # Vidro das fachadas (salas acesas por painel, alinhadas aos andares da malha) e as
    # vitrines quentes das arcadas do térreo.
    "hub_facade_glass": lambda: shader_material("hub_facade_glass", "glass_windows", {
        "cell_meters": (1.5, 4.0), "lit_ratio": 0.4, "warm_ratio": 0.62, "window_energy": 1.35}),
    "hub_shopfront": lambda: shader_material("hub_shopfront", "glass_windows", {
        "cell_meters": (1.25, 6.0), "lit_ratio": 0.85, "warm_ratio": 0.85, "window_energy": 2.2,
        "glass_color": (0.08, 0.05, 0.03), "frame_color": (0.12, 0.09, 0.06), "frame_width": 0.04}),
    # Cidade ao fundo: janelas em FITAS (faixas por andar quebradas em trechos), não em
    # quadradinhos; corpo escuro com costuras de painel.
    "hub_city": lambda: shader_material("hub_city", "city_windows", {
        "window_energy": 1.8, "lit_ratio": 0.34, "cell_meters": (2.4, 3.4), "frame_x": (0.03, 0.97), "frame_y": (0.38, 0.66)}),
    "hub_city_dense": lambda: shader_material("hub_city_dense", "city_windows", {
        "window_energy": 2.1, "lit_ratio": 0.48, "cell_meters": (1.6, 3.0), "frame_x": (0.04, 0.96), "frame_y": (0.36, 0.64)}),
    "hub_hologram": lambda: shader_material("hub_hologram", "hologram", {
        "color": (0.38, 0.68, 1.0), "energy": 1.5, "grid_lines": 12.0}),
    "hub_holo_ring": lambda: shader_material("hub_holo_ring", "hologram", {
        "color": (0.45, 0.75, 1.0), "energy": 1.9, "sphere_mode": 0.0, "grid_lines": 40.0, "base_alpha": 0.35}),
    "hub_holo_npc": lambda: shader_material("hub_holo_npc", "hologram", {
        "color": (0.45, 0.85, 1.0), "energy": 1.45, "grid_lines": 30.0, "base_alpha": 0.24, "rim_power": 1.5}),
    "hub_beam_halo": lambda: shader_material("hub_beam_halo", "light_beam", {"color": (0.4, 0.6, 1.0), "energy": 0.45,
                                                                              "fade_power": 1.2}),
    "hub_beam": lambda: shader_material("hub_beam", "light_beam", {"color": (0.55, 0.75, 1.0), "energy": 2.2}),
    "hub_beam_core": lambda: shader_material("hub_beam_core", "light_beam", {"color": (0.9, 0.95, 1.0), "energy": 5.0,
                                                                              "fade_power": 2.0}),
    "hub_engine_trail": lambda: shader_material("hub_engine_trail", "light_beam", {"color": (0.5, 0.75, 1.0), "energy": 1.4,
                                                                                    "fade_power": 1.5}),
    "hub_flare": lambda: shader_material("hub_flare", "flare", {"color": (0.6, 0.8, 1.0), "energy": 2.4}),
    "hub_glint_gold": lambda: shader_material("hub_glint_gold", "floor_glint", {
        "color": (1.0, 0.62, 0.25), "energy": 0.55, "length_meters": 7.0, "width_meters": 0.9}),
    "hub_glint_ice": lambda: shader_material("hub_glint_ice", "floor_glint", {
        "color": (0.45, 0.7, 1.0), "energy": 0.6, "length_meters": 9.0, "width_meters": 1.6}),
    "hub_glint_lamp": lambda: shader_material("hub_glint_lamp", "floor_glint", {
        "color": (1.0, 0.72, 0.4), "energy": 0.55, "length_meters": 6.0, "width_meters": 0.5}),
    "hub_glow_lamp": lambda: standard_material("hub_glow_lamp", (0.2, 0.13, 0.05), roughness=0.3,
                                               emission=(1.0, 0.76, 0.46), emission_energy=2.6),
    "hub_holo_core": lambda: standard_material("hub_holo_core", (0.05, 0.1, 0.2), roughness=0.3,
                                               emission=(0.5, 0.75, 1.0), emission_energy=1.4),
    "hub_banner_a": lambda: shader_material("hub_banner_a", "banner_cloth", {"phase": 0.0},
                                            {"banner_texture": f"{HUB_TEX}/banner_nova.png"}),
    "hub_banner_b": lambda: shader_material("hub_banner_b", "banner_cloth", {"phase": 2.1, "wave_amplitude": 0.16},
                                            {"banner_texture": f"{HUB_TEX}/banner_nova.png"}),
    # Telas (balcão do Intendente e terminais): interface com brilho contido.
    "hub_screen_gold": lambda: shader_material("hub_screen_gold", "screen", {"color": (1.0, 0.66, 0.3), "energy": 1.0}),
    "hub_screen_ice": lambda: shader_material("hub_screen_ice", "screen", {"color": (0.45, 0.78, 1.0), "energy": 1.05}),
    "hub_mote": lambda: standard_material("hub_mote", (0.6, 0.8, 1.0), emission=(0.6, 0.85, 1.0), emission_energy=3.0),
    "hub_ember": lambda: standard_material("hub_ember", (1.0, 0.6, 0.3), emission=(1.0, 0.6, 0.25), emission_energy=3.0),
}


def write_materials() -> None:
    MATERIAL_DIR.mkdir(parents=True, exist_ok=True)
    # Estes recursos passaram a ser editados diretamente na curadoria PBR.
    curated = {"hub_wet_floor", "hub_wet_stone", "hub_stone", "hub_facade_metal",
               "hub_painted_metal", "hub_tower_metal", "hub_ship_hull"}
    for name, build in MATERIALS.items():
        if name in curated:
            continue
        (MATERIAL_DIR / f"{name}.tres").write_text(build(), encoding="utf-8")


# --- Cena ------------------------------------------------------------------------------

class Hub:
    def __init__(self) -> None:
        self.ext: list[tuple[str, str, str]] = []
        self._ext_by_path: dict[str, str] = {}
        self.subs: list[str] = []
        self.nodes: list[str] = []
        self._n = 0
        self._shapes: dict = {}

    def res(self, kind: str, path: str) -> str:
        if path not in self._ext_by_path:
            ext_id = f"r{len(self.ext) + 1}"
            self.ext.append((ext_id, kind, path))
            self._ext_by_path[path] = ext_id
        return self._ext_by_path[path]

    def mat(self, name: str) -> str:
        if name in MATERIALS:
            return self.res("Material", f"res://world/hub/materials/{name}.tres")
        return self.res("Material", f"res://assets/materials/{name}.tres")

    def obj(self, model: str) -> str:
        base = HUB_MODELS if model.startswith("hub_") else ARENA_MODELS
        return self.res("ArrayMesh", f"{base}/{model}.obj")

    def sub(self, kind: str, body: str) -> str:
        self._n += 1
        sid = f"s{self._n}"
        self.subs.append(f'[sub_resource type="{kind}" id="{sid}"]\n{body}\n')
        return sid

    def node(self, name, kind, parent, props: list[str] | None = None, extra_header="") -> str:
        parent_attr = f' parent="{parent}"' if parent is not None else ""
        self.nodes.append(f'[node name="{name}" type="{kind}"{parent_attr}{extra_header}]\n' + "\n".join(props or []) + "\n")
        return name if parent in (None, ".") else f"{parent}/{name}"

    def instance(self, name, parent, scene_path, props=None):
        rid = self.res("PackedScene", scene_path)
        self.nodes.append(f'[node name="{name}" parent="{parent}" instance=ExtResource("{rid}")]\n' + "\n".join(props or []) + "\n")

    def mesh(self, name, parent, transform, model, material, *, shadow=True, layers=LAYER_WORLD, groups=None,
             visibility_end=0.0):
        props = [f"transform = {transform}", f'mesh = ExtResource("{self.obj(model)}")',
                 f'material_override = ExtResource("{self.mat(material)}")']
        if layers != LAYER_WORLD:
            props.append(f"layers = {layers}")
        if not shadow:
            props.append("cast_shadow = 0")
        if visibility_end > 0:
            props += [f"visibility_range_end = {visibility_end}", f"visibility_range_end_margin = {visibility_end * 0.1:.1f}",
                      "visibility_range_fade_mode = 1"]
        header = f' groups=["{groups}"]' if groups else ""
        self.nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"{header}]\n' + "\n".join(props) + "\n")

    def piece(self, name, parent, pos, yaw, model, material, glow=None, *, scale=1.0, shadow=True, layers=LAYER_WORLD,
              extra=None, glow_layers=None, visibility_end=0.0):
        """Peça do kit + a malha luminosa (_glow) + malhas extras (_foliage, _glass)."""
        t = xf(pos, yaw, scale=scale)
        self.mesh(name, parent, t, model, material, shadow=shadow, layers=layers, visibility_end=visibility_end)
        if glow:
            self.mesh(f"{name}Glow", parent, t, f"{model}_glow", glow, shadow=False,
                      layers=glow_layers if glow_layers is not None else layers, visibility_end=visibility_end)
        for suffix, material_name in (extra or {}).items():
            self.mesh(f"{name}{suffix.title()}", parent, t, f"{model}_{suffix}", material_name, shadow=shadow, layers=layers,
                      visibility_end=visibility_end)

    def box_shape(self, size) -> str:
        key = tuple(round(v, 4) for v in size)
        if key not in self._shapes:
            self._shapes[key] = self.sub("BoxShape3D", f"size = Vector3({size[0]:g}, {size[1]:g}, {size[2]:g})")
        return self._shapes[key]

    def collider(self, name, parent, center, size, yaw=0.0, pitch=0.0, blocks_camera=True):
        layer = 1 if blocks_camera else 1
        self.node(name, "StaticBody3D", parent, [f"transform = {xf(center, yaw, pitch)}", f"collision_layer = {layer}",
                                                 "collision_mask = 0"])
        self.node("Shape", "CollisionShape3D", f"{parent}/{name}", [f'shape = SubResource("{self.box_shape(size)}")'])

    def text(self) -> str:
        total = len(self.ext) + len(self.subs) + 1
        out = [f"[gd_scene load_steps={total} format=3]\n"]
        for ext_id, kind, path in self.ext:
            out.append(f'[ext_resource type="{kind}" path="{path}" id="{ext_id}"]')
        out.append("")
        out += self.subs
        out += self.nodes
        return "\n".join(out)


def environment(h: Hub) -> None:
    sky_mat = h.sub("ShaderMaterial", "\n".join([
        f'shader = ExtResource("{h.res("Shader", "res://world/hub/shaders/hub_sky.gdshader")}")',
        f'shader_parameter/nebula = ExtResource("{h.res("Texture2D", HUB_TEX + "/sky_nebula.png")}")',
        f'shader_parameter/planet_disc = ExtResource("{h.res("Texture2D", HUB_TEX + "/planet_disc.png")}")',
        f'shader_parameter/city_profile = ExtResource("{h.res("Texture2D", HUB_TEX + "/city_profile.png")}")',
        f'shader_parameter/cloud_panorama = ExtResource("{h.res("Texture2D", "res://assets/thirdparty/orion/clouds_2048.jpg")}")',
        f'shader_parameter/natural_horizon = ExtResource("{h.res("Texture2D", "res://assets/thirdparty/orion/horizon/orion_terra_observatorio.jpg")}")',
        # Planeta grande atrás da torre (a agulha e o feixe cortam o disco, como nos
        # conceitos), iluminado de cima/direita (fase gibosa) com halo de atmosfera.
        "shader_parameter/planet_direction = Vector3(-0.10, 0.37, -0.92)",
        "shader_parameter/planet_radius_degrees = 22.0",
        "shader_parameter/planet_light_direction = Vector3(0.8, 0.35, 0.5)",
    ]))
    sky = h.sub("Sky", f'sky_material = SubResource("{sky_mat}")\nprocess_mode = 1\nradiance_size = 2')
    env = h.sub("Environment", "\n".join([
        "background_mode = 2", f'sky = SubResource("{sky}")',
        # Ambiente frio e mais baixo (contraste azul-frio x dourado dos balcões).
        "ambient_light_source = 2", "ambient_light_color = Color(0.57, 0.56, 0.55, 1)", "ambient_light_energy = 0.9",
        "ambient_light_sky_contribution = 0.24", "reflected_light_source = 2",
        "tonemap_mode = 4", "tonemap_exposure = 1.2",
        "glow_enabled = true", "glow_intensity = 0.75", "glow_strength = 1.05", "glow_bloom = 0.01",
        "glow_hdr_threshold = 0.95", "glow_hdr_scale = 2.2", "glow_blend_mode = 1",
        # Névoa de profundidade + de altura (barata; nada de névoa volumétrica): a cidade
        # some aos poucos no azul-violeta e a cidade baixa fica numa bruma clara.
        "fog_enabled = true", "fog_mode = 0", "fog_light_color = Color(0.33, 0.30, 0.31, 1)", "fog_light_energy = 1.0",
        "fog_sun_scatter = 0.12", "fog_density = 0.0045", "fog_sky_affect = 0.0", "fog_aerial_perspective = 0.35",
        "fog_height = -4.0", "fog_height_density = 0.06",
        "adjustment_enabled = true", "adjustment_contrast = 1.05", "adjustment_saturation = 1.02",
    ]))
    h.node("WorldEnvironment", "WorldEnvironment", ".", [f'environment = SubResource("{env}")'])
    # Lua: luz-chave fria, do lado do planeta; única luz com sombra.
    h.node("Moon", "DirectionalLight3D", ".", [
        f"transform = {xf((0, 30, 0), yaw=-35, pitch=-42)}", "light_color = Color(1, 0.89, 0.76, 1)",
        "light_energy = 1.65", "shadow_enabled = true", "shadow_bias = 0.04", "shadow_normal_bias = 1.2",
        "directional_shadow_mode = 1", "directional_shadow_max_distance = 50.0"])
    h.node("EnvironmentQualityAdapter", "Node", ".", [
        f'script = ExtResource("{h.res("Script", "res://world/environment/environment_quality_adapter.gd")}")',
        'sun = NodePath("../Moon")', 'world_environment = NodePath("../WorldEnvironment")',
        'high_quality_lights = NodePath("../Lights/HighQuality")'],
        extra_header=' node_paths=PackedStringArray("sun", "world_environment", "high_quality_lights")')
    h.node("SurfaceQuality", "Node", ".", [
        f'script = ExtResource("{h.res("Script", "res://world/environment/orion_surface_quality.gd")}")',
        'station_surfaces = true', 'world_environment = NodePath("../WorldEnvironment")'],
        extra_header=' node_paths=PackedStringArray("world_environment")')
    h.node("ReflectionProbe", "ReflectionProbe", ".", [
        f"transform = {xf((0, 5, -6))}", "update_mode = 0", "size = Vector3(56, 22, 84)", "box_projection = true",
        "max_distance = 160.0", "ambient_mode = 0", "intensity = 1.0"])
    h.node("SpawnPoint", "Marker3D", ".", [f"transform = {xf(SPAWN)}",
                                           f'script = ExtResource("{h.res("Script", "res://world/spawn/spawn_point.gd")}")',
                                           'spawn_id = &"default"', "is_default = true"])
    for group in ("Geometry", "Colliders", "Decor", "Glints", "Lights", "Npcs", "Markers"):
        h.node(group, "Node3D", ".")
    # A esfera, as naves e as partículas continuam vivas atrás do menu (pausa).
    for group in ("Animated", "Particles"):
        h.node(group, "Node3D", ".", ["process_mode = 3"])
    h.node("HighQuality", "Node3D", "Lights")


def plaza(h: Hub) -> None:
    g = "Geometry"
    # Piso geral (cantos, sob os prédios) e o disco da praça com inserções luminosas.
    ground = h.sub("PlaneMesh", "size = Vector2(56, 52)")
    h.node("Ground", "MeshInstance3D", g, [f"transform = {xf((0, -0.01, 4))}", f'mesh = SubResource("{ground}")',
                                           f'material_override = ExtResource("{h.mat("hub_wet_floor")}")',
                                           f"layers = {LAYER_WORLD | ZONE_PLAZA}", "cast_shadow = 0"])
    h.piece("PlazaFloor", g, (0, 0, 2), 0, "hub_plaza_floor", "hub_wet_floor", None,
            layers=LAYER_WORLD | ZONE_PLAZA, shadow=False)
    cliff = h.sub("BoxMesh", "size = Vector3(56, 10, 52)")
    h.node("GroundCliff", "MeshInstance3D", g, [f"transform = {xf((0, -5.06, 4))}", f'mesh = SubResource("{cliff}")',
                                                f'material_override = ExtResource("{h.mat("hub_facade_metal")}")', "cast_shadow = 0"])
    h.collider("GroundBody", "Colliders", (0, -0.5, 4), (56, 1, 52))
    # Terraço: caixa de piso (topo y = 2,4) e muros de arrimo dos dois lados da escadaria.
    depth = TERRACE_FRONT_Z - TERRACE_BACK_Z
    center_z = (TERRACE_FRONT_Z + TERRACE_BACK_Z) / 2
    terrace = h.sub("BoxMesh", f"size = Vector3(40, {TERRACE_Y + 10}, {depth})")
    h.node("Terrace", "MeshInstance3D", g, [f"transform = {xf((0, (TERRACE_Y - 10) / 2, center_z))}", f'mesh = SubResource("{terrace}")',
                                            f'material_override = ExtResource("{h.mat("hub_wet_stone")}")',
                                            f"layers = {LAYER_WORLD | ZONE_TERRACE}"])
    h.collider("TerraceBody", "Colliders", (0, TERRACE_Y / 2, center_z), (40, TERRACE_Y, depth))
    for side in (-1, 1):
        h.piece(f"TerraceWall{'L' if side < 0 else 'R'}", g, (side * 13.9, 0, TERRACE_FRONT_Z), 180, "hub_terrace_wall",
                "hub_stone", "hub_glow_gold", scale=(12.2 / 11.0, 1.0, 1.0), layers=LAYER_WORLD | ZONE_PLAZA)
        for k in range(3):
            h.piece(f"TerraceSide{'L' if side < 0 else 'R'}{k}", g, (side * 20.0, 0, TERRACE_FRONT_Z - 5.0 - k * 10.0), -90 * side,
                    "hub_terrace_wall", "hub_stone", "hub_glow_gold", scale=(10.0 / 11.0, 1.0, 1.0), layers=LAYER_WORLD | ZONE_PLAZA)
    # Escadaria (rampa invisível por baixo: o CharacterBody sobe sem tropeçar nos degraus).
    h.piece("Stairs", g, (0, 0, STAIRS_BOTTOM_Z), 0, "hub_stairs", "hub_stone", "hub_glow_ice",
            layers=LAYER_WORLD | ZONE_TERRACE)
    run = TERRACE_FRONT_Z - STAIRS_BOTTOM_Z
    slope = math.degrees(math.atan2(TERRACE_Y, -run))
    length = math.hypot(run, TERRACE_Y)
    h.collider("StairsRamp", "Colliders", (0, TERRACE_Y / 2 - 0.12, (STAIRS_BOTTOM_Z + TERRACE_FRONT_Z) / 2),
               (14.0, 0.3, length + 0.2), pitch=slope)
    for side in (-1, 1):
        h.collider(f"StairsCheek{side}", "Colliders", (side * 7.4, TERRACE_Y / 2 + 0.3, (STAIRS_BOTTOM_Z + TERRACE_FRONT_Z) / 2),
                   (0.8, TERRACE_Y + 0.6, -run + 0.8))
    # Proteções, vidros e áreas laterais em OrionSafety (generate_orion_safety.py).


def centerpiece(h: Hub) -> None:
    g = "Geometry"
    h.piece("HoloPedestal", g, HOLO_POS, 0, "hub_holo_pedestal", "hub_painted_metal", "hub_glow_ice", scale=HOLO_SCALE,
            layers=LAYER_WORLD | ZONE_TERRACE)
    # Esfera holográfica + anéis (giram por script) e a luz fria da zona do terraço.
    center = (HOLO_POS[0], HOLO_POS[1] + HOLO_SPHERE_LOCAL_Y, HOLO_POS[2])
    sphere = h.sub("SphereMesh", f"radius = {HOLO_SPHERE_RADIUS}\nheight = {HOLO_SPHERE_RADIUS * 2}\nradial_segments = 40\nrings = 20")
    core = h.sub("SphereMesh", "radius = 0.75\nheight = 1.5\nradial_segments = 16\nrings = 8")
    spinner = h.res("Script", "res://world/hub/hub_spinner.gd")
    h.node("HoloSphere", "Node3D", "Animated", [f"transform = {xf(center)}", f'script = ExtResource("{spinner}")',
                                                "spin_degrees_per_second = Vector3(0, 9, 0)", "bob_amplitude = 0.35",
                                                "bob_speed = 0.7"])
    h.node("Shell", "MeshInstance3D", "Animated/HoloSphere", [f'mesh = SubResource("{sphere}")', "cast_shadow = 0",
                                                              f'material_override = ExtResource("{h.mat("hub_hologram")}")'])
    h.node("Core", "MeshInstance3D", "Animated/HoloSphere", [f'mesh = SubResource("{core}")', "cast_shadow = 0",
                                                             f'material_override = ExtResource("{h.mat("hub_holo_core")}")'])
    for k, (radius, tilt, roll, speed) in enumerate(((HOLO_SPHERE_RADIUS + 1.2, 68, 0, 22), (HOLO_SPHERE_RADIUS + 2.0, 20, 35, -14),
                                                       (HOLO_SPHERE_RADIUS + 2.9, 75, -50, 9))):
        torus = h.sub("TorusMesh", f"inner_radius = {radius - 0.07}\nouter_radius = {radius + 0.07}\nrings = 64\nring_segments = 6")
        h.node(f"Ring{k}", "Node3D", "Animated/HoloSphere", [f"transform = {xf((0, 0, 0), yaw=k * 40, pitch=tilt, roll=roll)}",
                                                              f'script = ExtResource("{spinner}")',
                                                              f"spin_degrees_per_second = Vector3(0, {speed}, 0)"])
        h.node("Mesh", "MeshInstance3D", f"Animated/HoloSphere/Ring{k}", [f'mesh = SubResource("{torus}")', "cast_shadow = 0",
                                                                         f'material_override = ExtResource("{h.mat("hub_holo_ring")}")'])
    h.node("HoloLight", "OmniLight3D", "Lights", [
        f"transform = {xf((center[0], center[1] - 2.0, center[2] + 4.0))}", "light_color = Color(0.42, 0.66, 1, 1)",
        "light_energy = 3.2", "omni_range = 19.0", "omni_attenuation = 1.4", f"light_cull_mask = {ZONE_TERRACE}"])
    h.glint("HoloGlint", (center[0], TERRACE_Y + 0.02, center[2] + 6.5), "hub_glint_ice")
    h.glint("HoloGlintPlaza", (0, 0.015, -9.0), "hub_glint_ice")
    # Torre do Farol de Órion, feixe de luz e anel elevado ao fundo.
    tower = (0, -8, TOWER_Z)
    h.piece("Tower", g, tower, 0, "hub_tower", "hub_tower_metal", "hub_glow_ice", scale=TOWER_SCALE, shadow=False)
    top = TOWER_HEIGHT * TOWER_SCALE - 8
    # Feixe: halo largo e fraco + feixe médio + núcleo fino e intenso, da agulha ao céu.
    for name, radius, material in (("BeamHalo", 4.2, "hub_beam_halo"), ("Beam", 1.5, "hub_beam"), ("BeamCore", 0.4, "hub_beam_core")):
        cyl = h.sub("CylinderMesh", f"top_radius = {radius}\nbottom_radius = {radius}\nheight = 340.0\nradial_segments = 16\n"
                                    "rings = 1\ncap_top = false\ncap_bottom = false")
        h.node(name, "MeshInstance3D", "Animated", [f"transform = {xf((0, top - 12 + 170, TOWER_Z))}", f'mesh = SubResource("{cyl}")',
                                                    "cast_shadow = 0", f'material_override = ExtResource("{h.mat(material)}")'])
    # Clarão na ponta (cartão sempre de frente para a câmera).
    flare = h.sub("QuadMesh", "size = Vector2(22, 22)")
    h.node("BeamFlare", "MeshInstance3D", "Animated", [f"transform = {xf((0, top - 2, TOWER_Z))}", f'mesh = SubResource("{flare}")',
                                                      "cast_shadow = 0", f'material_override = ExtResource("{h.mat("hub_flare")}")'])
    # Anéis que orbitam o Farol (giram devagar, em sentidos opostos).
    spinner = h.res("Script", "res://world/hub/hub_spinner.gd")
    for k, (y, scale, speed, tilt) in enumerate(((36.0, 1.0, 2.4, 4.0), (58.0, 0.62, -3.6, -6.0))):
        h.node(f"TowerHalo{k}", "Node3D", "Animated", [f"transform = {xf((0, y, TOWER_Z), pitch=tilt, scale=scale)}",
                                                       f'script = ExtResource("{spinner}")',
                                                       f"spin_degrees_per_second = Vector3(0, {speed}, 0)", "merge_meshes = true"])
        h.mesh("Ring", f"Animated/TowerHalo{k}", xf((0, 0, 0)), "hub_tower_halo", "hub_tower_metal", shadow=False)
        h.mesh("Glow", f"Animated/TowerHalo{k}", xf((0, 0, 0)), "hub_tower_halo_glow", "hub_glow_ice", shadow=False)
    h.piece("ArchRing", g, (0, -8, TOWER_Z), 0, "hub_arch_ring", "hub_facade_metal", "hub_glow_gold", scale=(0.75, 1.25, 0.75),
            shadow=False)
    farol_ring_substructure(h)


def flanks(h: Hub) -> None:
    g = "Geometry"
    # Dois pavilhões de observação deixam o horizonte da praça aberto.
    for side, roof in [(-1, 12.8), (1, 14.0)]:
        center = (side * 29.5, -15.5)
        for layer, radius, height, y, material in [
                ("Base", 9.6, roof, roof * 0.5, "hub_facade_metal"),
                ("Gallery", 10.1, 1.6, roof - 2.3, "hub_facade_glass"),
                ("Eave", 11.1, 0.6, roof - 1.3, "hub_tower_metal"),
                ("Trim", 11.0, 0.09, roof - 1.65, "hub_glow_gold")]:
            mesh = h.sub("CylinderMesh", f"top_radius = {radius}\nbottom_radius = {radius - 0.15}\nheight = {height}\nradial_segments = 48\nrings = 1")
            h.node(f"Gallery{side}{layer}", "MeshInstance3D", g,
                   [f"transform = {xf((center[0], y, center[1]))}", f'mesh = SubResource("{mesh}")',
                    f'material_override = ExtResource("{h.mat(material)}")'])
    # Passarela curva elevada entre os dois prédios do fundo (emoldura a esfera e a torre).
    h.piece("Skybridge", g, (0, 15.5, -47.0), 180, "hub_skybridge", "hub_facade_metal", "hub_glow_ice", shadow=False,
            extra={"rail": "hub_glass"})
    skybridge_supports(h)
    # Posto do Intendente (lado leste, luz quente).
    yaw = yaw_toward(KIOSK_POS, (0, 0, 10))
    h.piece("Kiosk", g, KIOSK_POS, yaw, "hub_kiosk", "hub_painted_metal", "hub_glow_gold", layers=LAYER_WORLD | ZONE_PLAZA,
            extra={"screen": "hub_screen_gold"})
    for k, local in enumerate(((-3.6, 0.45, -3.2), (-2.5, 0.35, -3.4), (3.4, 0.4, -3.3), (3.6, 0.3, -2.4))):
        h.collider(f"KioskFrontCrate{k}", "Colliders", local_to_world(KIOSK_POS, yaw, local), (0.9, 0.9, 0.9), yaw=yaw + k * 17)
    h.node("KioskLight", "OmniLight3D", "Lights", [
        f"transform = {xf(local_to_world(KIOSK_POS, yaw, (0, 3.3, -2.5)))}", "light_color = Color(1, 0.66, 0.3, 1)",
        "light_energy = 3.4", "omni_range = 13.0", "omni_attenuation = 1.1", f"light_cull_mask = {ZONE_PLAZA}"])
    h.glint("KioskGlint", local_to_world(KIOSK_POS, yaw, (0, 0.02, -3.2)), "hub_glint_gold")
    for k, local in enumerate(((-3.2, 0, -3.8), (3.0, 0, -3.6))):
        p = local_to_world(KIOSK_POS, yaw, local)
        h.piece(f"KioskTerminal{k}", "Decor", p, yaw + (25 if k else -25), "hub_terminal", "arch_steel", "hub_glow_gold", extra={"screen": "hub_screen_gold"},
                layers=LAYER_WORLD | ZONE_PLAZA)
        h.collider(f"KioskTerminalBody{k}", "Colliders", (p[0], 0.7, p[2]), (0.9, 1.4, 0.7), yaw=yaw + (25 if k else -25))
    for k, (local, model) in enumerate((((5.6, 0, -1.0), "crate_2"), ((6.2, 0, 1.2), "crate_1_5"), ((5.4, 2.0, -0.9), "crate_1_5"))):
        p = local_to_world(KIOSK_POS, yaw, (local[0], local[1] + (1.0 if model == "crate_2" else 0.75), local[2]))
        h.piece(f"KioskCrate{k}", "Decor", p, yaw + k * 12, model, "arena_platform", "nova_glow_amber",
                layers=LAYER_WORLD | ZONE_PLAZA)
    # Plataforma de pouso com a nave (lado oeste, luz fria).
    h.piece("LandingPad", g, PAD_POS, 0, "hub_landing_pad", "hub_painted_metal", "hub_glow_ice", layers=LAYER_WORLD | ZONE_HANGAR)
    ship_yaw = 205.0
    h.piece("ParkedShip", g, (PAD_POS[0], 0.3, PAD_POS[2]), ship_yaw, "hub_ship", "hub_ship_hull", "hub_glow_ice",
            layers=LAYER_WORLD | ZONE_HANGAR)
    h.collider("ParkedShipBody", "Colliders", (PAD_POS[0], 1.6, PAD_POS[2]), (6.0, 3.2, 13.0), yaw=ship_yaw)
    pad_shape = h.sub("CylinderShape3D", "radius = 6.92\nheight = 0.3")
    h.node("LandingPadBody", "StaticBody3D", "Colliders", [f"transform = {xf((PAD_POS[0], 0.15, PAD_POS[2]))}",
                                                           "collision_layer = 1", "collision_mask = 0"])
    h.node("Shape", "CollisionShape3D", "Colliders/LandingPadBody", [f'shape = SubResource("{pad_shape}")'])
    h.node("HangarLight", "OmniLight3D", "Lights", [
        f"transform = {xf((PAD_POS[0] + 3.0, 5.5, PAD_POS[2] + 3.0))}", "light_color = Color(0.7, 0.82, 1, 1)",
        "light_energy = 2.2", "omni_range = 13.0", "omni_attenuation = 1.3", f"light_cull_mask = {ZONE_HANGAR}"])
    h.glint("PadGlint", (PAD_POS[0] + 4.0, 0.33, PAD_POS[2] + 4.5), "hub_glint_ice")
    # Terminais da Estrategista (projeção holográfica) e da Arquivista.
    for k, (pos, target) in enumerate((((-6.6, 0, -6.4), SPAWN), ((-4.2, 0, -7.6), SPAWN), ((9.5, TERRACE_Y, -22.5), (0, 0, -10)))):
        h.piece(f"Terminal{k}", "Decor", pos, yaw_toward(pos, target), "hub_terminal", "arch_steel", "hub_glow_ice", extra={"screen": "hub_screen_ice"},
                layers=LAYER_WORLD | (ZONE_TERRACE if pos[1] > 1 else ZONE_PLAZA))
        h.collider(f"TerminalBody{k}", "Colliders", (pos[0], pos[1] + 0.7, pos[2]), (0.9, 1.4, 0.7), yaw=yaw_toward(pos, target))
    pad = h.sub("CylinderMesh", "top_radius = 0.9\nbottom_radius = 1.0\nheight = 0.12\nradial_segments = 24\nrings = 1")
    h.node("ProjectorPad", "MeshInstance3D", "Decor", [f"transform = {xf((-5.4, 0.06, -9.2))}", f'mesh = SubResource("{pad}")',
                                                       f'material_override = ExtResource("{h.mat("hub_glow_ice")}")',
                                                       "cast_shadow = 0"])


def skybridge_supports(h: Hub) -> None:
    """Conecta os extremos da passarela existente às galerias e ao casco.

    No OBJ, o eixo do tabuleiro vai de x = -27 a +27 e y é a altura.
    A rotação de 180° em flanks() converte a curvatura para trás do terraço.
    É um corredor técnico elevado, não um novo atalho jogável.
    """
    g = h.node("SkybridgeSupports", "Node3D", "Geometry")
    collision = h.node("SkybridgeSupports", "Node3D", "Colliders")
    meshes = {}

    def part(name, pos, size, mat="hub_facade_metal", *, yaw=0, pitch=0,
             collidable=False, shadow=True):
        if size not in meshes:
            dims = ", ".join(f"{v:.5f}".rstrip("0").rstrip(".") for v in size)
            meshes[size] = h.sub("BoxMesh", f"size = Vector3({dims})")
        h.node(name, "MeshInstance3D", g, [
            f"transform = {xf(pos, yaw, pitch)}", f'mesh = SubResource("{meshes[size]}")',
            f'material_override = ExtResource("{h.mat(mat)}")',
            f"cast_shadow = {int(shadow)}",
        ])
        if collidable:
            h.collider(name, collision, pos, size, yaw=yaw, pitch=pitch)

    def span(name, start, end, width, height, mat, *, overlap=0.42, shadow=True):
        delta = [b - a for a, b in zip(start, end)]
        center = tuple((a + b) / 2 for a, b in zip(start, end))
        yaw = yaw_toward(start, end)
        pitch = math.degrees(math.atan2(delta[1], math.hypot(delta[0], delta[2])))
        # xf() serializa a base por linhas; o eixo local -Z sobe com esta inclinação.
        part(name, center, (width, height, math.hypot(*delta) + overlap),
             mat, yaw=yaw, pitch=pitch, shadow=shadow)

    for side, gallery_y, suffix in [(-1, 10.5, "West"), (1, 11.7, "East")]:
        x = side * 27
        joint = (x, 15.50, -47.0)
        portal = (x, 15.50, -43.1)
        gallery = (side * 28.8, gallery_y, -24.0)
        # Encaixe no tabuleiro curvo e túnel envidraçado em direção às galerias.
        part(f"Junction{suffix}", (x, 15.48, -45.32), (4.28, .74, 4.7), "hub_tower_metal")
        part(f"Collar{suffix}", (x, 16.57, -46.42), (4.38, .28, .9), "hub_painted_metal")
        span(f"GalleryDeck{suffix}", gallery, portal, 3.48, .56, "hub_facade_metal")
        span(f"GalleryRoof{suffix}", (gallery[0], gallery[1] + 2.48, gallery[2]),
             (portal[0], portal[1] + 2.48, portal[2]), 3.85, .26, "hub_tower_metal")
        for side_wall in (-1, 1):
            w = side_wall * 1.72
            span(f"GalleryGlazing{suffix}{side_wall}",
                 (gallery[0] + w, gallery[1] + 1.24, gallery[2]),
                 (portal[0] + w, portal[1] + 1.24, portal[2]), .09, 2.25,
                 "hub_facade_glass", shadow=False)
            span(f"GalleryStrip{suffix}{side_wall}",
                 (gallery[0] + w, gallery[1] + 2.25, gallery[2]),
                 (portal[0] + w, portal[1] + 2.25, portal[2]), .085, .085,
                 "hub_glow_ice", shadow=False)
        for k, factor in enumerate((0.04, .27, .50, .73, .96)):
            px, py, pz = (a + (b - a) * factor for a, b in zip(gallery, portal))
            part(f"GalleryRibTop{suffix}{k}", (px, py + 2.47, pz),
                 (3.97, .22, .32), "hub_painted_metal")
            for side_wall in (-1, 1):
                part(f"GalleryRib{suffix}{k}S{side_wall}", (px + side_wall * 1.75, py + 1.22, pz),
                     (.22, 2.45, .3), "hub_painted_metal")
        # Pórtico termina na coluna, que se prende ao chassi do terraço por um
        # balanço de aço abaixo do piso e uma escora. Nada invade a rota do Farol.
        for j in (-1, 1):
            part(f"PortalPost{suffix}S{j}", (x + j * 1.91, 16.02, -46.42),
                 (.27, 1.68, .75), "hub_painted_metal")
        part(f"Pylon{suffix}", (x, 5.40, -45.4), (2.35, 18.9, 2.9), "hub_tower_metal", collidable=True)
        part(f"Bearing{suffix}", (x, 14.77, -45.4), (3.47, .68, 3.8), "hub_painted_metal")
        part(f"PylonLight{suffix}", (x, 7.7, -43.927), (.12, 10.6, .055), "hub_glow_ice", shadow=False)
        part(f"Keel{suffix}", (side * 22.3, -3.45, -43.95), (11.3, 1.85, 3.8), "hub_facade_metal")
        span(f"Brace{suffix}", (side * 18.4, -5.3, -43.9), (x, 1.42, -45.4),
             1.55, 1.38, "hub_painted_metal")
        part(f"AnchorFlange{suffix}", (side * 19.78, -3.55, -43.95),
             (1.0, 2.8, 4.47), "hub_tower_metal")


def farol_ring_substructure(h: Hub) -> None:
    """Subestrutura contínua para os pilares do anel externo do Farol.

    Usa a mesma trajetória do modelo hub_arch_ring.obj (build_hub.py). Os
    pilares decorativos deixam de acabar no ar: o casco inferior os liga
    ao Farol e o Farol ao terraço. A circulação fica no tabuleiro superior.
    """
    parent = h.node("FarolRingSubstructure", "Node3D", "Geometry")

    def shell(name, center, size, yaw=0.0, material="hub_tower_metal"):
        ext = h.mat(material)
        dims = ", ".join(f"{v:.5g}" for v in size)
        mesh = h.sub("BoxMesh", f"size = Vector3({dims})")
        h.node(name, "MeshInstance3D", parent, [f"transform = {xf(center, yaw)}",
               f'mesh = SubResource("{mesh}")', f'material_override = ExtResource("{ext}")',
               "cast_shadow = 0"])

    def ring_point(mid, y, radius=52.5):
        rad = math.radians(mid)
        return (math.cos(rad) * radius, y, TOWER_Z - math.sin(rad) * radius)

    def runner(name, a, b, width, height, material="hub_tower_metal"):
        center = tuple((v + w) * 0.5 for v, w in zip(a, b))
        length = math.hypot(a[0] - b[0], a[2] - b[2])
        shell(name, center, (width, height, length + .66), yaw_toward(a, b), material)

    start = -15.0
    sweep = 210.0
    steps = 28
    base_y = -8.55
    for k in range(steps):
        a0 = start + sweep * k / steps
        a1 = a0 + sweep / steps
        runner(f"LowerRing{k:02}", ring_point(a0, base_y), ring_point(a1, base_y), 3.5, 2.2)
        if k % 4 == 0 or k == steps - 1:
            mid = (a0 + a1) * 0.5
            x, _, z = ring_point(mid, base_y)
            shell(f"PierFoot{k:02}", (x, -8.12, z), (4.25, 1.55, 4.90),
                  mid, "hub_facade_metal")
            if k in (0, 4, 12, 20, 24, steps - 1):
                runner(f"Rib{k:02}", ring_point(mid, base_y, 2.9), ring_point(mid, base_y, 52.7),
                       2.38, 1.26, "hub_painted_metal")
    # A última ponta tinha três vãos além do último pilar; os dois terminais
    # agora têm colunas de calado equivalente e capitéis próprios.
    for label, end in (("West", start + sweep - 1.4), ("East", start + 1.4)):
        shell(f"EndPier{label}", ring_point(end, 12.54), (2.22, 43.0, 2.22), end)
        shell(f"EndCap{label}", ring_point(end, 34.62), (4.55, 1.7, 2.8),
              end + 90, "hub_painted_metal")
    shell("FarolAnchor", (0, -8.45, TOWER_Z), (10.0, 2.7, 9.0))
    runner("ServiceSpine", (0, -8.15, TERRACE_BACK_Z + .8), (0, -8.15, TOWER_Z),
           5.3, 2.1, "hub_facade_metal")


def apollo_landmarks(h: Hub) -> None:
    # Cúpulas nas alas, abaixo da linha do Farol. O trajeto de interação fica livre.
    def panel(name, mesh, material, pos, yaw=0, scale=1.0):
        asset = h.res("ArrayMesh", f"res://assets/thirdparty/orion/apollo/{mesh}.obj")
        h.node(name, "MeshInstance3D", "Decor", [
            f"transform = {xf(pos, yaw, scale=scale)}", f'mesh = ExtResource("{asset}")',
            f'material_override = ExtResource("{h.mat(material)}")', "cast_shadow = 0"])

    for side, height in [(-1, 12.8), (1, 14.0)]:
        pos = (side * 29.5, height, -15.5)
        panel(f"Observatory{side}Frame", "cupola_body", "hub_tower_metal", pos, scale=1.2)
        panel(f"Observatory{side}Glass", "cupola_accent", "hub_glass", pos, scale=1.2)
    pos = (7.7, TERRACE_Y, -24.4)
    panel("ChartTerminal", "navigation_body", "hub_facade_metal", pos, 18)
    panel("ChartDisplay", "navigation_accent", "hub_screen_gold", pos, 18)
    h.collider("ChartTerminalBody", "Colliders", (pos[0], pos[1] + 0.75, pos[2]), (1.4, 1.5, 0.8), yaw=18)
    pos = (-20.2, 0.0, -4.0)
    panel("DockCargo", "cargo_body", "hub_tower_metal", pos, -17)
    h.collider("DockCargoBody", "Colliders", (pos[0], 0.76, pos[2]), (2.4, 1.52, 2.0), yaw=-17)


def dressing(h: Hub) -> None:
    d = "Decor"
    # Postes de luz em volta da praça (cabeça virada para o centro) + rastro no piso.
    for k, angle in enumerate((200, 228, 256, 284, 312, 340, 20, 48, 132, 160)):
        a = math.radians(angle)
        pos = (math.cos(a) * 18.6, 0, 2 + math.sin(a) * 18.6)
        yaw = yaw_toward(pos, (0, 0, 2))
        # Luminárias quentes: o dourado no piso molhado contra o azul frio da cidade.
        h.piece(f"Lamp{k}", d, pos, yaw, "hub_lamp", "arch_steel", "hub_glow_lamp", layers=LAYER_WORLD | ZONE_PLAZA)
        head = local_to_world(pos, yaw, (0, 0.02, -0.85))
        h.glint(f"LampGlint{k}", head, "hub_glint_lamp")
    # Estandartes com o emblema do NOVA.
    for k, (pos, target) in enumerate((((-9.6, TERRACE_Y, -18.0), SPAWN), ((9.6, TERRACE_Y, -18.0), SPAWN),
                                       ((-21.5, 0, 9.0), (0, 0, 4)), ((21.5, 0, 9.0), (0, 0, 4)),
                                       ((-21.5, 0, -6.0), (0, 0, 0)), ((21.5, 0, -6.0), (0, 0, 0)))):
        h.banner(f"Banner{k}", pos, yaw_toward(pos, target), "hub_banner_a" if k % 2 == 0 else "hub_banner_b")
    # Jardins com malha e folhas reais já licenciadas na Terra. As árvores não
    # mudam a geometria transitável: mantemos os canteiros fora dos corredores.
    tree_species = (
        "deciduous", "tree_small_02", "deciduous", "tree_small_02")
    for k, (pos, yaw, scale) in enumerate((((20.6, 0, 3.5), 20, 0.56), ((-21.0, 0, 13.0), 140, 1.15),
                                           ((17.4, TERRACE_Y, -26.0), 70, 0.49), ((-17.4, TERRACE_Y, -27.0), 200, 1.27))):
        h.instance(f"Tree{k}", d, f"res://assets/earth/{tree_species[k]}.glb",
                   [f"transform = {xf(pos, yaw, scale=scale)}"])
        h.collider(f"TreeBody{k}", "Colliders", (pos[0], pos[1] + 1.5, pos[2]), (0.8, 3.0, 0.8))
    planter = h.sub("CylinderMesh", "top_radius = 0.79\nbottom_radius = 0.66\nheight = 0.40\nradial_segments = 12")
    soil = h.sub("CylinderMesh", "top_radius = 0.70\nbottom_radius = 0.70\nheight = 0.035\nradial_segments = 12")
    planter_finish = h.mat("hub_tower_metal")
    soil_finish = h.mat("hub_bark")
    for k, pos in enumerate(((14.5, TERRACE_Y, -21.0), (-14.5, TERRACE_Y, -21.0), (14.5, TERRACE_Y, -31.0), (-14.5, TERRACE_Y, -31.0))):
        scale = (0.28, 0.32, 0.36, 0.31)[k]
        h.instance(f"Conifer{k}", d, "res://assets/earth/conifer.glb",
                   [f"transform = {xf((pos[0], pos[1] + .42, pos[2]), k * 37, scale=scale)}"])
        h.node(f"ConiferPlanter{k}", "MeshInstance3D", d, [
            f"position = Vector3({pos[0]}, {pos[1] + .20}, {pos[2]})",
            f'mesh = SubResource("{planter}")', f'material_override = ExtResource("{planter_finish}")'])
        h.node(f"ConiferSoil{k}", "MeshInstance3D", d, [
            f"position = Vector3({pos[0]}, {pos[1] + .415}, {pos[2]})",
            f'mesh = SubResource("{soil}")', f'material_override = ExtResource("{soil_finish}")'])
        h.collider(f"ConiferBody{k}", "Colliders", (pos[0], pos[1] + 1.0, pos[2]), (1.6, 2.0, 1.6))
    for k, (pos, yaw) in enumerate((((-13.3, TERRACE_Y, -17.2), 0), ((13.3, TERRACE_Y, -17.2), 0),
                                    ((-8.0, 0, 19.5), 0), ((8.0, 0, 19.5), 0), ((-21.8, 0, -14.0), 90), ((21.8, 0, -14.0), 90))):
        h.piece(f"Planter{k}", d, pos, yaw, "hub_planter", "hub_stone", extra={"foliage": "hub_foliage_green" if k < 2 else "hub_foliage_red"},
                layers=LAYER_WORLD | (ZONE_TERRACE if pos[1] > 1 else ZONE_PLAZA))
        h.collider(f"PlanterBody{k}", "Colliders", (pos[0], pos[1] + 0.4, pos[2]), (3.0, 0.8, 1.4), yaw=yaw)
    # Colunata do terraço com as peças da arena.
    for k, x in enumerate((-18.0, 18.0)):
        for j, z in enumerate((-24.0, -34.0)):
            h.piece(f"TerracePillar{k}{j}", d, (x, TERRACE_Y + 3.0, z), 0, "arch_pillar", "arch_steel", "hub_glow_gold",
                    layers=LAYER_WORLD | ZONE_TERRACE)
        # Moldura unida às colunas, com faixa de luz voltada para a pista.
        beam = h.sub("BoxMesh", "size = Vector3(1.12, 0.44, 12.1)")
        h.node(f"TerraceColonnadeCap{k}", "MeshInstance3D", d, [
            f"transform = {xf((x, 8.5, -29.0))}", f'mesh = SubResource("{beam}")',
            f'material_override = ExtResource("{h.mat("hub_tower_metal")}")',
        ])


def skyline(h: Hub) -> None:
    # Naves em voo (circuitos lentos ao fundo), cada uma com o rastro dos motores.
    flyer = h.res("Script", "res://world/hub/hub_flyer.gd")
    trail = h.sub("CylinderMesh", "top_radius = 0.05\nbottom_radius = 0.45\nheight = 9.0\nradial_segments = 8\nrings = 1\n"
                                 "cap_top = false\ncap_bottom = false")
    for k, (center, radii, height, speed, scale, phase) in enumerate((((0, 0, -60), (70, 40), 42, 0.05, 1.4, 0.0),
                                                                       ((-20, 0, -30), (55, 30), 30, -0.07, 1.0, 2.0),
                                                                       ((30, 0, -50), (80, 55), 55, 0.04, 1.8, 4.0),
                                                                       ((10, 0, -110), (120, 30), 70, -0.03, 2.6, 1.0),
                                                                       ((-40, 0, -80), (45, 60), 24, 0.06, 0.8, 5.0))):
        h.node(f"Flyer{k}", "Node3D", "Animated", [f'script = ExtResource("{flyer}")', f"orbit_center = Vector3({center[0]}, {height}, {center[2]})",
                                                   f"orbit_radii = Vector2({radii[0]}, {radii[1]})", f"speed = {speed}",
                                                   f"phase = {phase}"])
        t = xf((0, -1.6 * scale, 0), 0, scale=scale)
        h.mesh("Hull", f"Animated/Flyer{k}", t, "hub_ship", "hub_ship_hull", shadow=False)
        h.mesh("Glow", f"Animated/Flyer{k}", t, "hub_ship_glow", "hub_glow_ice", shadow=False)
        # Rastro: cone aditivo atrás dos motores (frente da nave = -Z).
        h.node("Trail", "MeshInstance3D", f"Animated/Flyer{k}", [
            f"transform = {xf((0, 0, 7.0 * scale + 4.5 * scale), pitch=90, scale=scale)}", f'mesh = SubResource("{trail}")',
            "cast_shadow = 0", f'material_override = ExtResource("{h.mat("hub_engine_trail")}")'])


def glint(self: Hub, name: str, pos, material: str) -> None:
    quad = self._glint_quad if hasattr(self, "_glint_quad") else None
    if quad is None:
        quad = self.sub("QuadMesh", "size = Vector2(1, 1)")
        self._glint_quad = quad
    self.nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="Glints" groups=["no_batch"]]\n'
                      f"transform = {xf((pos[0], pos[1] + 0.02, pos[2]))}\n" + f'mesh = SubResource("{quad}")\n'
                      f'material_override = ExtResource("{self.mat(material)}")\ncast_shadow = 0\n'
                      "extra_cull_margin = 12.0\n")


def banner(self: Hub, name: str, pos, yaw: float, material: str) -> None:
    self.piece(f"{name}Pole", "Decor", pos, yaw, "hub_banner_pole", "arch_steel", "hub_glow_gold")
    if not hasattr(self, "_banner_mesh"):
        self._banner_mesh = self.sub("PlaneMesh", "size = Vector2(2.7, 6.0)\nsubdivide_width = 3\nsubdivide_depth = 12\norientation = 2")
    cloth = local_to_world(pos, yaw, (0, 9.0 - 0.3 - 0.08 - 3.0, -0.32))
    self.nodes.append(f'[node name="{name}Cloth" type="MeshInstance3D" parent="Animated" groups=["no_batch"]]\n'
                      f"transform = {xf(cloth, yaw + 180)}\n" + f'mesh = SubResource("{self._banner_mesh}")\n'
                      f'material_override = ExtResource("{self.mat(material)}")\n')


Hub.glint = glint
Hub.banner = banner


def npcs_and_markers(h: Hub) -> None:
    npc_script = h.res("Script", "res://world/hub/npc/hub_npc.gd")
    marker_script = h.res("Script", "res://world/hub/hub_marker.gd")
    kiosk_yaw = yaw_toward(KIOSK_POS, (0, 0, 10))
    shape = h.sub("SphereShape3D", "radius = 2.2")
    for name, npc_id, pos, target in (
            ("Strategist", "strategist_iara", (-5.4, 0.12, -9.2), SPAWN),
            ("Quartermaster", "quartermaster_brann", local_to_world(KIOSK_POS, kiosk_yaw, (0, 0.25, 0.4)), (0, 0, 10)),
            ("Archivist", "archivist_oren", (8.6, TERRACE_Y, -24.6), (0, 0, -8))):
        h.node(name, "Area3D", "Npcs", [f"transform = {xf(pos, yaw_toward(pos, target))}", f'script = ExtResource("{npc_script}")',
                                        f'npc_id = &"{npc_id}"'])
        h.node("Shape", "CollisionShape3D", f"Npcs/{name}", [f'shape = SubResource("{shape}")'])
    for name, label, role, pos, max_distance in (("TowerMarker", "Farol de Órion", "Torre central", (0, 40, TOWER_Z), 400.0),
                                                 ("HangarMarker", "Plataforma de pouso", "Hangar oeste", (PAD_POS[0], 6.0, PAD_POS[2]), 60.0)):
        h.node(name, "Marker3D", "Markers", [f"transform = {xf(pos)}", f'script = ExtResource("{marker_script}")',
                                             f'label = "{label}"', f'role = "{role}"', f"max_distance = {max_distance}"])


def particles(h: Hub) -> None:
    quad = h.sub("QuadMesh", "size = Vector2(0.06, 0.06)")
    for name, pos, extents, amount, material, velocity, lifetime in (
            ("HoloMotes", (HOLO_POS[0], HOLO_POS[1] + 6.0, HOLO_POS[2]), (6.0, 6.0, 6.0), 70, "hub_mote", 0.4, 7.0),
            ("PlazaDust", (0, 2.5, 2), (18.0, 2.5, 18.0), 90, "hub_mote", 0.12, 9.0),
            ("KioskEmbers", (KIOSK_POS[0], 2.0, KIOSK_POS[2]), (4.0, 1.5, 3.0), 30, "hub_ember", 0.25, 6.0)):
        process = h.sub("ParticleProcessMaterial", "\n".join([
            "emission_shape = 3", f"emission_box_extents = Vector3({extents[0]}, {extents[1]}, {extents[2]})",
            "direction = Vector3(0, 1, 0)", "spread = 60.0", f"initial_velocity_min = {velocity * 0.3}",
            f"initial_velocity_max = {velocity}", "gravity = Vector3(0, 0.02, 0)", "scale_min = 0.5", "scale_max = 1.4",
            "turbulence_enabled = false"]))
        draw = h.sub("StandardMaterial3D", "\n".join([
            "transparency = 1", "blend_mode = 1", "shading_mode = 0", "billboard_mode = 1",
            "vertex_color_use_as_albedo = true",
            "albedo_color = Color(0.6, 0.85, 1, 0.9)" if material == "hub_mote" else "albedo_color = Color(1, 0.62, 0.3, 0.9)"]))
        h.node(name, "GPUParticles3D", "Particles", [
            f"transform = {xf(pos)}", f"amount = {amount}", f"lifetime = {lifetime}", "preprocess = 6.0",
            f"visibility_aabb = AABB({-extents[0] - 2}, {-extents[1] - 2}, {-extents[2] - 2}, {extents[0] * 2 + 4}, {extents[1] * 2 + 6}, {extents[2] * 2 + 4})",
            f'process_material = SubResource("{process}")', f'draw_pass_1 = SubResource("{quad}")',
            f'material_override = SubResource("{draw}")', "cast_shadow = 0"])


def farol_access(h: Hub) -> None:
    """Passarela jogável e estação física da Síntese no vestíbulo do Farol."""
    length = FAROL_DECK_START_Z - FAROL_DECK_END_Z
    midpoint = (FAROL_DECK_START_Z + FAROL_DECK_END_Z) * 0.5
    width = FAROL_DECK_HALF_WIDTH * 2.0

    def panel(name, pos, size, material, shadow=False, mesh=None):
        shape = mesh or h.sub("BoxMesh", f"size = Vector3({size[0]:g}, {size[1]:g}, {size[2]:g})")
        h.node(name, "MeshInstance3D", "Geometry", [
            f"transform = {xf(pos)}", f'mesh = SubResource("{shape}")',
            f'material_override = ExtResource("{h.mat(material)}")', f"cast_shadow = {int(shadow)}"])
        return shape

    deck_pos = (0, TERRACE_Y - 0.45, midpoint)
    deck_size = (width, 0.9, length)
    panel("FarolDeck", deck_pos, deck_size, "hub_wet_stone", True)
    h.collider("FarolDeck", "Colliders", deck_pos, deck_size)

    # Duas longarinas, até o piso do terraço, sem vão no encaixe.
    for tag, sign in (("West", -1), ("East", 1)):
        x = sign * (FAROL_DECK_HALF_WIDTH - 0.12)
        panel(f"FarolParapet{tag}", (x, TERRACE_Y + 0.30, midpoint), (0.24, 0.60, length), "hub_facade_metal")
        panel(f"FarolHandrail{tag}", (x, TERRACE_Y + 1.05, midpoint), (0.13, 0.08, length), "hub_tower_metal")
        panel(f"FarolDeckLight{tag}", (x - sign * 0.18, TERRACE_Y + 0.31, midpoint), (0.025, 0.04, length),
              "hub_glow_ice")
    bulkhead = (0, TERRACE_Y + 1.4, FAROL_DECK_END_Z + 0.14)
    h.collider("FarolBulkhead", "Colliders", bulkhead, (width, 2.8, 0.28))
    panel("FarolBulkhead", bulkhead, (width, 2.8, 0.28), "hub_tower_metal")
    post, brace = None, None
    for i, z in enumerate((-52.0, -61.0, -70.0, -79.0)):
        brace = panel(f"FarolBrace{i}", (0, TERRACE_Y - 1.45, z), (9.2, 1.25, 1.0), "hub_facade_metal", mesh=brace)
        for tag, sign in (("West", -1), ("East", 1)):
            post = panel(f"FarolPost{tag}{i}", (sign * 3.87, TERRACE_Y + 0.75, z), (0.24, 0.6, 0.24),
                         "hub_painted_metal", mesh=post)
    # A estação reaproveita a linguagem visual do posto da praça.
    h.piece("FarolSynthConsole", "Geometry", (0, TERRACE_Y, FAROL_SYNTH_Z), 180, "hub_terminal",
            "hub_painted_metal", "hub_glow_ice", extra={"screen": "hub_screen_ice"})
    h.collider("FarolSynthConsole", "Colliders", (0, TERRACE_Y + 0.60, FAROL_SYNTH_Z), (1.45, 1.2, 0.65))
    interaction = h.res("Script", "res://world/interaction/interactable.gd")
    h.node("WeaponSynthesis", "Area3D", "Npcs", [
        f"transform = {xf((0, TERRACE_Y + 1.0, FAROL_SYNTH_Z + 0.56))}", f'script = ExtResource("{interaction}")',
        'interaction_id = &"farol_weapon_synthesis"', 'kind = &"terminal"', 'prompt_text = "Abrir Síntese de Armas"'])
    shape = h.sub("SphereShape3D", "radius = 1.8")
    h.node("Shape", "CollisionShape3D", "Npcs/WeaponSynthesis", [f'shape = SubResource("{shape}")'])
    marker = h.res("Script", "res://world/hub/hub_marker.gd")
    h.node("WeaponSynthesisMarker", "Marker3D", "Markers", [
        f"transform = {xf((0, TERRACE_Y + 2.35, FAROL_SYNTH_Z))}", f'script = ExtResource("{marker}")',
        'label = "Síntese de Armas"', 'role = "Farol de Órion"', 'max_distance = 65.0'])


def hud_and_tools(h: Hub) -> None:
    h.node("ArrivalCamera", "Camera3D", ".", [f"transform = {xf((0, 30, 40))}", "fov = 62.0", "far = 900.0", "current = false"])
    h.node("Arrival", "Node", ".", [f'script = ExtResource("{h.res("Script", "res://world/hub/hub_arrival.gd")}")',
                                    'camera = NodePath("../ArrivalCamera")'], extra_header=' node_paths=PackedStringArray("camera")')
    h.instance("LobbyHud", ".", "res://ui/lobby/lobby_hud.tscn")
    # Ambiência sonora (tools/generate_hub_audio.py): laço da cidade + zumbido 3D da esfera.
    sphere = (HOLO_POS[0], HOLO_POS[1] + HOLO_SPHERE_LOCAL_Y * HOLO_SCALE, HOLO_POS[2])
    h.node("Ambience", "Node", ".", [
        f'script = ExtResource("{h.res("Script", "res://world/hub/hub_ambience.gd")}")', "process_mode = 3",
        f'ambience = ExtResource("{h.res("AudioStream", "res://assets/audio/ambience/hub_orion_ambience.wav")}")',
        f'sphere_hum = ExtResource("{h.res("AudioStream", "res://assets/audio/ambience/hub_sphere_hum.wav")}")',
        f"sphere_position = Vector3({sphere[0]:g}, {sphere[1]:g}, {sphere[2]:g})"])
    h.node("GlintBatcher", "Node", ".", [f'script = ExtResource("{h.res("Script", "res://world/hub/hub_glint_batcher.gd")}")',
                                         'source_root = NodePath("../Glints")'])
    h.node("StaticMeshBatcher", "Node", ".", [
        f'script = ExtResource("{h.res("Script", "res://world/static_mesh_batcher.gd")}")',
        'source_roots = Array[NodePath]([NodePath("../Geometry"), NodePath("../Decor")])'])


def build_scene() -> str:
    h = Hub()
    world_script = h.res("Script", "res://world/hub/hub_world.gd")
    player = h.res("PackedScene", "res://player/player.tscn")
    h.nodes.append(f'[node name="HubOrion" type="Node3D"]\nscript = ExtResource("{world_script}")\n'
                   f'player_scene = ExtResource("{player}")\n')
    environment(h)
    plaza(h)
    centerpiece(h)
    flanks(h)
    dressing(h)
    apollo_landmarks(h)
    skyline(h)
    npcs_and_markers(h)
    particles(h)
    hud_and_tools(h)
    farol_access(h)
    h.instance("OrionSafety", "Geometry", "res://world/hub/orion_safety.tscn")
    return h.text()


def main() -> None:
    write_materials()
    SCENE_PATH.parent.mkdir(parents=True, exist_ok=True)
    SCENE_PATH.write_text(build_scene(), encoding="utf-8")
    print(f"Cena gerada: {SCENE_PATH.relative_to(ROOT)} · {len(MATERIALS)} materiais em {MATERIAL_DIR.relative_to(ROOT)}")


if __name__ == "__main__":
    main()

