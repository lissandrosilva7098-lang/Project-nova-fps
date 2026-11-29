class_name ObjectiveBeacon
extends Node3D
## Sinalização de um objetivo no mundo: um feixe vertical visível de longe, uma
## placa luminosa no chão (peça de brilho do kit) e, opcionalmente, as faixas
## de brilho de um dispositivo (ex.: o núcleo), que trocam de material por estado.
##
## Sem luz dinâmica: tudo é emissão/aditivo (a regra da 1D — no máximo 1 luz
## pontual e 1 spot por superfície — continua valendo para a cena). O
## `MissionRunner` acende as sinalizações do objetivo atual (`beacon_ids`).
##
## Estados: DORMANT (feixe e placa escondidos, brilhos em `dormant_material`),
## ACTIVE (feixe pulsando, placa e brilhos em `active_material`), DONE (feixe e
## placa escondidos, brilhos em `done_material`).

enum State { DORMANT, ACTIVE, DONE }

const GROUP := &"objective_beacons"
const BEAM_TEXTURE_SIZE := Vector2i(16, 64)
const PULSE_SPEED := 2.4
const PULSE_MIN := 0.6
const PULSE_MAX := 1.0
## Acima de 1 o centro do feixe passa o limiar do brilho (glow) do ambiente e ganha halo.
const BEAM_INTENSITY := 1.6

static var _beam_texture: ImageTexture = null

@export var beacon_id: StringName = &""
@export var beam_color: Color = Color(1.0, 0.62, 0.2, 1.0)
@export var show_beam: bool = true
@export_range(1.0, 60.0, 0.5) var beam_height: float = 16.0
@export_range(0.2, 6.0, 0.1) var beam_width: float = 2.2
## Placa no chão (filha), acesa só no estado ACTIVE.
@export var pad_path: NodePath = ^""
## Faixas de brilho controladas por estado (ex.: as do núcleo).
@export var glow_paths: Array[NodePath] = []
@export var dormant_material: Material
@export var active_material: Material
@export var done_material: Material
## Dispositivo ligado a esta sinalização: quando ele é acionado, ela passa a DONE
## (ex.: o feixe de um terminal apaga assim que ele é sobrecarregado).
@export var linked_interactable_path: NodePath = ^""

var state: State = State.DORMANT
var _beam: MeshInstance3D = null
var _beam_material: StandardMaterial3D = null
var _pad: Node3D = null
var _glows: Array[MeshInstance3D] = []
var _active_instance: StandardMaterial3D = null
var _active_energy: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_pad = get_node_or_null(pad_path) as Node3D
	for path: NodePath in glow_paths:
		var mesh := get_node_or_null(path) as MeshInstance3D
		if mesh != null:
			_glows.append(mesh)
	var active_standard := active_material as StandardMaterial3D
	if active_standard != null and not _glows.is_empty():
		_active_instance = active_standard.duplicate() as StandardMaterial3D
		_active_energy = active_standard.emission_energy_multiplier
	if show_beam:
		_build_beam()
	var linked := get_node_or_null(linked_interactable_path) as Interactable
	if linked != null:
		linked.interaction_performed.connect(func(_by: Node) -> void: set_state(State.DONE))
	_apply_state()


func _process(delta: float) -> void:
	if state != State.ACTIVE:
		set_process(false)
		return
	_time += delta * PULSE_SPEED
	var wave := 0.5 + 0.5 * sin(_time)
	if _beam_material != null:
		_beam_material.albedo_color = _beam_color(lerpf(PULSE_MIN, PULSE_MAX, wave))
	if _active_instance != null:
		_active_instance.emission_energy_multiplier = _active_energy * lerpf(0.7, 1.5, wave)


func set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	_time = 0.0
	if is_node_ready():
		_apply_state()


func get_state() -> State:
	return state


func is_beam_visible() -> bool:
	return _beam != null and _beam.visible


func _apply_state() -> void:
	var active := state == State.ACTIVE
	if _beam != null:
		_beam.visible = active
	if _pad != null:
		_pad.visible = active
	var material: Material = dormant_material
	if active:
		material = _active_instance if _active_instance != null else active_material
	elif state == State.DONE:
		material = done_material
	if material != null:
		for mesh: MeshInstance3D in _glows:
			if is_instance_valid(mesh):
				mesh.material_override = material
	set_process(active)


func _build_beam() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(beam_width, beam_height)
	_beam_material = StandardMaterial3D.new()
	_beam_material.resource_name = "objective_beam"
	_beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_beam_material.disable_receive_shadows = true
	_beam_material.albedo_texture = _get_beam_texture()
	_beam_material.albedo_color = _beam_color(PULSE_MAX)
	quad.material = _beam_material
	_beam = MeshInstance3D.new()
	_beam.name = "Beam"
	_beam.mesh = quad
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position = Vector3(0.0, beam_height * 0.5, 0.0)
	_beam.add_to_group(StaticMeshBatcher.GROUP_NO_BATCH)
	add_child(_beam)


func _beam_color(alpha: float) -> Color:
	return Color(beam_color.r * BEAM_INTENSITY, beam_color.g * BEAM_INTENSITY, beam_color.b * BEAM_INTENSITY, alpha)


## Textura do feixe (gerada uma vez): bordas suaves na largura, forte embaixo e
## sumindo para cima. Branca com alfa; a cor vem de `albedo_color`.
static func _get_beam_texture() -> ImageTexture:
	if _beam_texture != null:
		return _beam_texture
	var image := Image.create(BEAM_TEXTURE_SIZE.x, BEAM_TEXTURE_SIZE.y, false, Image.FORMAT_RGBA8)
	for y in BEAM_TEXTURE_SIZE.y:
		var bottom := float(y) / float(BEAM_TEXTURE_SIZE.y - 1)  # 0 no topo, 1 embaixo
		var fade := pow(bottom, 1.8)
		for x in BEAM_TEXTURE_SIZE.x:
			var across := float(x) / float(BEAM_TEXTURE_SIZE.x - 1)
			var edge := 1.0 - absf(across * 2.0 - 1.0)
			var alpha := edge * edge * (3.0 - 2.0 * edge) * fade
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_beam_texture = ImageTexture.create_from_image(image)
	return _beam_texture
