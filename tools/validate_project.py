#!/usr/bin/env python3
"""Validador estático do Projeto NOVA.

Não substitui abrir o projeto no Godot: ele confere o que dá para verificar
sem o motor (caminhos, ids de recursos, nós únicos, autoloads, constantes,
indentação e definições de dados). Sai com código 1 quando encontra erros.

Uso:  python3 tools/validate_project.py [raiz_do_projeto]
"""
import configparser
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent).resolve()
errors: list[str] = []
warnings: list[str] = []
stats: dict[str, int] = {}

SKIP_DIRS = {".godot", ".git", "__pycache__", ".import"}
CODE_EXT = {".gd", ".tscn", ".tres", ".godot", ".cfg"}
# Membros herdados de Object/Node/RefCounted: não são verificados nos autoloads.
INHERITED_OK = set("""new free queue_free add_child remove_child get_tree get_node get_node_or_null name
process_mode connect disconnect emit_signal is_connected has_signal set_process set_physics_process
add_to_group is_in_group get_parent get_children call_deferred call set get has_method to_string
get_viewport get_window set_meta get_meta has_meta is_inside_tree is_node_ready ready tree_entered
tree_exiting tree_exited visible hide show get_class is_instance_valid get_instance_id notification
process_priority owner scene_file_path set_deferred get_path create_timer""".split())


def rel(path: Path) -> str:
    return str(path.relative_to(ROOT))


def is_skipped(path: Path) -> bool:
    """Pastas que o Godot não importa: as de SKIP_DIRS e qualquer pasta oculta
    (nome começando com ponto, ex.: `.claude/worktrees` dos agentes, `.github`),
    como o próprio editor faz. Só as pastas contam: arquivos continuam no filtro
    por extensão."""
    folders = path.relative_to(ROOT).parts[:-1]
    return any(part in SKIP_DIRS or part.startswith(".") for part in folders)


def files(*suffixes: str):
    for p in sorted(ROOT.rglob("*")):
        if p.is_file() and not is_skipped(p) and p.suffix in suffixes:
            yield p


def err(msg: str) -> None:
    errors.append(msg)


def res_to_path(res: str) -> Path:
    return ROOT / res[len("res://"):]


# --- 1. Caminhos res:// -------------------------------------------------------
def check_res_paths() -> None:
    pattern = re.compile(r'res://[^\s"\'\)\]\},;]*')
    count = 0
    for p in files(*CODE_EXT):
        text = p.read_text(encoding="utf-8")
        for line_no, line in enumerate(text.splitlines(), 1):
            if line.lstrip().startswith("#") and p.suffix == ".gd":
                continue
            for token in pattern.finditer(line):
                match = token.group()
                # Caminhos de recurso entre aspas podem conter espaços no Godot.
                quote = line[token.start() - 1] if token.start() else ""
                if quote in ('"', "'"):
                    end = line.find(quote, token.end())
                    if end >= 0:
                        match = line[token.start():end]
                if "%" in match or "*" in match or match.endswith("/") and False:
                    continue
                count += 1
                if not res_to_path(match).exists():
                    err(f"{rel(p)}:{line_no}: caminho inexistente {match}")
    stats["caminhos res:// verificados"] = count


# --- 2. Scripts ---------------------------------------------------------------
class ScriptInfo:
    def __init__(self, path: Path):
        self.path = path
        text = path.read_text(encoding="utf-8")
        self.text = text
        m = re.search(r"^class_name\s+(\w+)", text, re.M)
        self.class_name = m.group(1) if m else None
        m = re.search(r"^extends\s+(\w+)", text, re.M)
        self.extends = m.group(1) if m else None
        self.members: set[str] = set()
        for rx in (r"^\s*(?:static\s+)?func\s+(\w+)", r"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?var\s+(\w+)",
                   r"^\s*const\s+(\w+)", r"^\s*signal\s+(\w+)", r"^\s*enum\s+(\w+)"):
            self.members |= set(re.findall(rx, text, re.M))
        for body in re.findall(r"enum\s*\w*\s*\{([^}]*)\}", text, re.S):
            for item in body.split(","):
                name = item.split("=")[0].split("#")[0].strip()
                if name:
                    self.members.add(name)
        self.exports = set(re.findall(r"^@export\w*(?:\([^)]*\))?\s+var\s+(\w+)", text, re.M))
        self.exports |= set(re.findall(r"^@export\w*(?:\([^)]*\))?\s*\n?\s*var\s+(\w+)", text, re.M))


def check_scripts(scripts: dict[Path, ScriptInfo], autoloads: dict[str, str]) -> None:
    by_class = {s.class_name: s for s in scripts.values() if s.class_name}
    seen: dict[str, Path] = {}
    for s in scripts.values():
        if s.class_name:
            if s.class_name in seen:
                err(f"class_name duplicado {s.class_name}: {rel(s.path)} e {rel(seen[s.class_name])}")
            seen[s.class_name] = s.path
            if s.class_name in autoloads:
                err(f"class_name {s.class_name} conflita com autoload de mesmo nome ({rel(s.path)})")
        # indentação
        for n, line in enumerate(s.text.splitlines(), 1):
            if line.startswith(" ") and line.strip() and not line.strip().startswith("#"):
                prev = s.text.splitlines()[n - 2] if n > 1 else ""
                if not prev.rstrip().endswith(("\\", ",", "(", "[", "{")) and not prev.startswith("\t\t") and "(" not in prev:
                    err(f"{rel(s.path)}:{n}: indentação com espaços")
                    break
        if s.extends and s.extends[0].isupper() and s.extends not in by_class and s.extends not in KNOWN_ENGINE:
            err(f"{rel(s.path)}: extends {s.extends} não encontrado")
    # Referências Classe.membro / Autoload.membro
    targets: dict[str, ScriptInfo] = dict(by_class)
    for name, path in autoloads.items():
        if path.endswith(".gd") and res_to_path(path) in scripts:
            targets[name] = scripts[res_to_path(path)]
        elif path.endswith(".tscn"):
            sc = scene_script(res_to_path(path))
            if sc and sc in scripts:
                targets[name] = scripts[sc]
    ref = re.compile(r"\b([A-Z]\w+)\.([A-Za-z_]\w*)")
    checked = 0
    for s in scripts.values():
        in_string_free = re.sub(r'"(?:\\.|[^"\\])*"|#.*', '""', s.text)
        for m in ref.finditer(in_string_free):
            cls, member = m.group(1), m.group(2)
            if cls not in targets or cls == s.class_name:
                continue
            checked += 1
            info = targets[cls]
            if member in info.members or member in INHERITED_OK:
                continue
            if cls in autoloads and member in {"new"}:
                continue
            err(f"{rel(s.path)}: {cls}.{member} não existe em {rel(info.path)}")
    stats["referências Classe.membro verificadas"] = checked


KNOWN_ENGINE = {"Node", "Node2D", "Node3D", "Control", "RefCounted", "Resource", "Object", "CanvasLayer", "Marker3D",
                "CharacterBody3D", "Button", "MarginContainer", "Label", "HBoxContainer", "VBoxContainer",
                "PanelContainer", "Container", "ColorRect", "TextureRect", "ProgressBar", "CenterContainer",
                "SpringArm3D", "Camera3D", "AudioStreamPlayer", "Timer", "Window", "SubViewport", "RichTextLabel",
                "HSlider", "CheckButton", "OptionButton", "TabContainer", "ScrollContainer", "StaticBody3D",
                # Fase 02
                "SceneTree", "Area3D", "MeshInstance3D", "OmniLight3D", "Label3D", "RayCast3D", "Panel",
                "GridContainer", "TextureProgressBar", "AnimationPlayer", "Sprite3D", "Tween",
                # Fase 02.4 (esqueleto, molas da capa, arma no osso, áudio 3D, log dos testes)
                "Skeleton3D", "SkeletonModifier3D", "SpringBoneSimulator3D", "BoneAttachment3D",
                "LookAtModifier3D", "AnimationTree", "AnimationMixer", "AudioStreamPlayer3D",
                "GPUParticles3D", "CPUParticles3D", "DirectionalLight3D", "SpotLight3D", "WorldEnvironment",
                "ReflectionProbe", "CollisionShape3D", "RigidBody3D", "AnimatableBody3D", "ShapeCast3D",
                "MultiMeshInstance3D", "Decal", "SubViewportContainer", "LineEdit", "CheckBox", "Logger",
                "MainLoop"}


def scene_script(scene: Path) -> Path | None:
    if not scene.exists():
        return None
    text = scene.read_text(encoding="utf-8")
    ext = dict(re.findall(r'\[ext_resource type="Script" path="(res://[^"]+)" id="([^"]+)"\]', text))
    ext = {v: k for k, v in ext.items()}
    m = re.search(r'^\[node [^\]]*\]\n(?:[^\[\n].*\n)*?script = ExtResource\("([^"]+)"\)', text, re.M)
    return res_to_path(ext[m.group(1)]) if m and m.group(1) in ext else None


# --- 2b. Qualidade básica dos scripts -----------------------------------------
def check_script_quality(scripts: dict[Path, ScriptInfo]) -> None:
    """Delimitadores balanceados, funções vazias e marcadores de pseudocódigo."""
    pairs = {")": "(", "]": "[", "}": "{"}
    for s in scripts.values():
        clean = re.sub(r'"""[\s\S]*?"""', '""', s.text)
        clean = re.sub(r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'', '""', clean)
        clean = re.sub(r"#.*", "", clean)
        stack: list[str] = []
        for ch in clean:
            if ch in "([{":
                stack.append(ch)
            elif ch in pairs:
                if not stack or stack.pop() != pairs[ch]:
                    err(f"{rel(s.path)}: delimitadores desbalanceados")
                    break
        else:
            if stack:
                err(f"{rel(s.path)}: delimitador não fechado")
        lines = s.text.splitlines()
        for i, line in enumerate(lines):
            if re.match(r"\s*(static\s+)?func\s+\w+", line) and line.rstrip().endswith(":"):
                indent = len(line) - len(line.lstrip("\t"))
                body = []
                for nxt in lines[i + 1:]:
                    if not nxt.strip() or nxt.strip().startswith("#"):
                        continue
                    if len(nxt) - len(nxt.lstrip("\t")) <= indent:
                        break
                    body.append(nxt.strip())
                params = re.search(r"\(([^)]*)\)", line)
                names = [x.strip().split(":")[0] for x in params.group(1).split(",") if x.strip()] if params else []
                is_hook = bool(names) and all(n.startswith("_") for n in names)  # gancho opcional de classe base
                if (not body or body == ["pass"]) and not is_hook:
                    err(f"{rel(s.path)}:{i + 1}: função vazia")
        if re.search(r"\b(TODO|FIXME|XXX)\b|pseudo-?c[óo]digo", s.text):
            err(f"{rel(s.path)}: marcador de pendência/pseudocódigo no código")


# --- 3. Cenas e recursos -------------------------------------------------------
def check_scenes(scripts: dict[Path, ScriptInfo]) -> None:
    count = 0
    for p in files(".tscn", ".tres"):
        text = p.read_text(encoding="utf-8")
        count += 1
        ext_ids = re.findall(r'\[ext_resource [^\]]*\bid="([^"]+)"', text)
        sub_ids = re.findall(r'\[sub_resource [^\]]*\bid="([^"]+)"', text)
        for kind, ids in (("ext_resource", ext_ids), ("sub_resource", sub_ids)):
            if len(ids) != len(set(ids)):
                err(f"{rel(p)}: ids de {kind} duplicados")
        used_ext = set(re.findall(r'ExtResource\("([^"]+)"\)', text))
        used_sub = set(re.findall(r'SubResource\("([^"]+)"\)', text))
        for i in used_ext - set(ext_ids):
            err(f"{rel(p)}: ExtResource '{i}' não declarado")
        for i in used_sub - set(sub_ids):
            err(f"{rel(p)}: SubResource '{i}' não declarado")
        for i in set(ext_ids) - used_ext:
            warnings.append(f"{rel(p)}: ExtResource '{i}' declarado e não usado")
        for i in set(sub_ids) - used_sub:
            warnings.append(f"{rel(p)}: SubResource '{i}' declarado e não usado")
        if p.suffix == ".tscn":
            check_scene_nodes(p, text, scripts)


def check_scene_nodes(p: Path, text: str, scripts: dict[Path, ScriptInfo]) -> None:
    nodes = re.findall(r'^\[node name="([^"]+)"(?: type="[^"]*")?(?: parent="([^"]*)")?[^\]]*\]', text, re.M)
    paths = set()
    for index, (name, parent) in enumerate(nodes):
        if index == 0:
            paths.add(".")
            continue
        if parent not in paths:
            err(f"{rel(p)}: nó '{name}' com pai inexistente '{parent}'")
        paths.add(name if parent == "." else f"{parent}/{name}")
    unique = set(re.findall(r'^\[node name="([^"]+)"[^\]]*\]\n(?:(?!\[)[^\n]*\n)*?unique_name_in_owner = true', text, re.M))
    ext = {i: path for path, i in re.findall(r'\[ext_resource type="Script" path="(res://[^"]+)" id="([^"]+)"\]', text)}
    for sid in set(re.findall(r'^script = ExtResource\("([^"]+)"\)', text, re.M)):
        info = scripts.get(res_to_path(ext.get(sid, "res://?")))
        if not info:
            continue
        # Strings may contain a literal # (for example, Color("#4d5c60")).
        # Remove strings first so comment stripping cannot leave half a literal.
        stripped = re.sub(r'#.*', '', re.sub(r'"(?:\\.|[^"\\])*"', '""', info.text))
        for name in set(re.findall(r'%(\w+)', stripped)):
            if name not in unique:
                err(f"{rel(info.path)}: usa %{name}, mas {rel(p)} não tem nó único com esse nome")
    # propriedades @export usadas na cena
    for m in re.finditer(r'^\[node name="([^"]+)"[^\]]*\]\n((?:(?!\[)[^\n]*\n)*)', text, re.M):
        body = m.group(2)
        sm = re.search(r'^script = ExtResource\("([^"]+)"\)', body, re.M)
        if not sm:
            continue
        info = scripts.get(res_to_path(ext.get(sm.group(1), "res://?")))
        if not info:
            continue
        for prop in re.findall(r'^(\w+) = ', body, re.M):
            if prop in info.exports or prop in info.members or prop == "script":
                continue
            if prop in ENGINE_PROPS:
                continue
            warnings.append(f"{rel(p)}: propriedade '{prop}' do nó {m.group(1)} não é @export de {rel(info.path)} (pode ser da classe base)")


ENGINE_PROPS = set("""layout_mode anchors_preset anchor_left anchor_top anchor_right anchor_bottom offset_left offset_top
offset_right offset_bottom grow_horizontal grow_vertical mouse_filter visible process_mode transform unique_name_in_owner
size_flags_horizontal size_flags_vertical custom_minimum_size theme theme_override_constants/margin_left layer
collision_layer collision_mask text horizontal_alignment vertical_alignment icon alignment""".split())


# --- 4. Definições de dados ----------------------------------------------------
def check_definitions(scripts: dict[Path, ScriptInfo]) -> None:
    seen: dict[tuple[str, str], Path] = {}
    by_name = scripts_by_name(scripts)
    count = 0
    for p in sorted((ROOT / "resources/definitions").rglob("*.tres")):
        count += 1
        text = p.read_text(encoding="utf-8")
        sm = re.search(r'script_class="(\w+)"', text)
        im = re.search(r'^id = &"([^"]*)"', text, re.M)
        if not sm or not im:
            err(f"{rel(p)}: sem script_class ou id")
            continue
        info = next((s for s in scripts.values() if s.class_name == sm.group(1)), None)
        if info is None:
            err(f"{rel(p)}: classe {sm.group(1)} inexistente")
            continue
        cls = info
        allowed: set[str] = set()
        chain_seen: set[Path] = set()
        cat = None
        while cls is not None and cls.path not in chain_seen:
            chain_seen.add(cls.path)
            allowed.update(cls.exports)
            cat = cat or re.search(r'const CATEGORY := &"(\w+)"', cls.text)
            cls = by_name.get(cls.extends or "")
        if not cat:
            err(f"{rel(info.path)}: sem constante CATEGORY")
            continue
        if not re.fullmatch(r"[a-z0-9_]+", im.group(1)):
            err(f"{rel(p)}: id inválido '{im.group(1)}'")
        if p.stem != im.group(1):
            warnings.append(f"{rel(p)}: nome do arquivo diferente do id '{im.group(1)}'")
        key = (cat.group(1), im.group(1))
        if key in seen:
            err(f"{rel(p)}: id duplicado {key} (já em {rel(seen[key])})")
        seen[key] = p
        for prop in re.findall(r'^(\w+) = ', text.split("[resource]")[1], re.M):
            if prop != "script" and prop not in allowed:
                err(f"{rel(p)}: propriedade '{prop}' não existe em {sm.group(1)}")
    stats["definições .tres"] = count
    cats = {c for c, _ in seen}
    for need, label in (("scene", "cenas"), ("graphics_preset", "presets gráficos"), ("camera_profile", "perfis de câmera")):
        if need not in cats:
            err(f"nenhuma definição de {label}")
    for sid in ("title_screen", "hub_orion", "foundation_sandbox"):
        if ("scene", sid) not in seen:
            err(f"definição de cena '{sid}' ausente")
    for need in ("low", "medium", "high"):
        if ("graphics_preset", need) not in seen:
            err(f"preset gráfico '{need}' ausente (retornado por PlatformInfo)")
    for sid in ("first_person", "third_person"):
        if ("camera_profile", sid) not in seen:
            err(f"perfil de câmera '{sid}' ausente")


def scripts_by_name(scripts):
    return {s.class_name: s for s in scripts.values() if s.class_name}


# --- 5. project.godot e exportação --------------------------------------------
def check_project() -> dict[str, str]:
    text = (ROOT / "project.godot").read_text(encoding="utf-8")
    autoloads = dict(re.findall(r'^(\w+)="\*?(res://[^"]+)"', text.split("[autoload]")[1].split("\n[")[0], re.M)) \
        if "[autoload]" in text else {}
    for name, path in autoloads.items():
        if not res_to_path(path).exists():
            err(f"autoload {name}: {path} inexistente")
    m = re.search(r'run/main_scene="([^"]+)"', text)
    if not m or not res_to_path(m.group(1)).exists():
        err("run/main_scene ausente ou inexistente")
    m = re.search(r'config/features=PackedStringArray\(([^)]*)\)', text)
    if not m or '"Mobile"' not in m.group(1):
        err("config/features sem Mobile")
    if 'rendering_method="mobile"' not in text:
        err("renderer não é mobile")
    for key in ("boot_splash", "theme/custom", "config/icon"):
        for path in re.findall(rf'{re.escape(key)}[^=]*="(res://[^"]+)"', text):
            if not res_to_path(path).exists():
                err(f"project.godot: {path} inexistente")
    stats["autoloads"] = len(autoloads)
    # export
    cfg = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    for needed in ('platform="Android"', "architectures/arm64-v8a=true", "package/unique_name=\"com.projetonova.game\"",
                   "architectures/armeabi-v7a=false", "architectures/x86_64=false"):
        if needed not in cfg:
            err(f"export_presets.cfg: falta {needed}")
    if "keystore/release_password" in cfg and re.search(r'keystore/release_password="[^"]+"', cfg):
        err("export_presets.cfg: senha de keystore gravada em texto")
    # sanity de INI
    try:
        parser = configparser.RawConfigParser(strict=False)
        parser.read_string(cfg)
    except configparser.Error as exc:
        err(f"export_presets.cfg inválido: {exc}")
    return autoloads


# --- 6. Eventos, configurações e ações ------------------------------------------
def check_signals_and_keys(scripts: dict[Path, ScriptInfo]) -> None:
    by = scripts_by_name(scripts)
    schema = by["SettingsSchema"].text
    declared = set(re.findall(r"SettingKeys\.(\w+)", schema))
    keys = {m for m in by["SettingKeys"].members}
    for k in keys - declared - {"SettingKeys"}:
        warnings.append(f"SettingKeys.{k} não declarada em SettingsSchema")
    actions = set(re.findall(r"^const (\w+) := &", by["InputActions"].text, re.M)) - {"ANALOG_DEADZONE"}
    registered = set(re.findall(r"_bind\((\w+)", by["InputActions"].text))
    for a in actions - registered:
        err(f"InputActions.{a} sem mapeamento em register_defaults()")
    # nomes das camadas físicas
    proj = (ROOT / "project.godot").read_text(encoding="utf-8")
    names = re.findall(r'3d_physics/layer_(\d+)="(\w+)"', proj)
    consts = re.findall(r"^const (\w+) := 1 << (\d+)", by["PhysicsLayers"].text, re.M)
    for const, bit in consts:
        match = [n for i, n in names if int(i) == int(bit) + 1]
        if not match or match[0].upper() != const:
            err(f"PhysicsLayers.{const} (bit {bit}) não bate com layer_names ({match})")


def main() -> int:
    scripts = {p: ScriptInfo(p) for p in files(".gd")}
    stats["scripts .gd"] = len(scripts)
    stats["cenas .tscn"] = len(list(files(".tscn")))
    autoloads = check_project()
    check_res_paths()
    check_scripts(scripts, autoloads)
    check_script_quality(scripts)
    check_scenes(scripts)
    check_definitions(scripts)
    check_signals_and_keys(scripts)
    for k, v in stats.items():
        print(f"  {k}: {v}")
    for w in warnings:
        print(f"AVISO: {w}")
    for e in errors:
        print(f"ERRO:  {e}")
    print(f"\nResultado: {len(errors)} erro(s), {len(warnings)} aviso(s).")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
