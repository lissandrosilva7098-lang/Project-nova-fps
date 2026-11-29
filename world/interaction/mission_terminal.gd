class_name MissionTerminal
extends Interactable
## Terminal de missão: console e mastro feitos com as peças do kit da arena
## (`assets/models/arena`), com o brilho mudando conforme o estado.
##
## Estados visuais (só troca de material nas faixas de brilho, sem luz dinâmica):
## - BLOQUEADO (desabilitado): violeta, apagado;
## - PRONTO (habilitado): âmbar pulsando, o pulso acelera e fica mais forte
##   enquanto o jogador carrega a ativação por proximidade;
## - ATIVADO (usado): ciano fixo.
## Os materiais são os do kit (`nova_glow_*`); o âmbar é duplicado uma vez por
## terminal para poder pulsar sem afetar o resto da arena.

enum VisualState { LOCKED, READY, ACTIVATED }

const PULSE_SPEED := 3.2
const CHARGE_PULSE_SPEED := 11.0
## Energia do brilho âmbar: mínima, máxima do pulso e acréscimo pela carga.
const PULSE_MIN := 0.55
const PULSE_MAX := 1.35
const CHARGE_BOOST := 1.6

@export var locked_material: Material
@export var ready_material: Material
@export var activated_material: Material
## Malhas cujo material muda com o estado (faixas de brilho do kit).
@export var glow_paths: Array[NodePath] = []

var visual_state: VisualState = VisualState.LOCKED
var _glows: Array[MeshInstance3D] = []
var _ready_instance: StandardMaterial3D = null
var _base_energy: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	for path: NodePath in glow_paths:
		var mesh := get_node_or_null(path) as MeshInstance3D
		if mesh != null:
			_glows.append(mesh)
	var ready_standard := ready_material as StandardMaterial3D
	if ready_standard != null:
		_ready_instance = ready_standard.duplicate() as StandardMaterial3D
		_base_energy = ready_standard.emission_energy_multiplier
	super()


func _process(delta: float) -> void:
	if visual_state != VisualState.READY or _ready_instance == null:
		set_process(false)
		return
	var ratio := get_hold_ratio()
	_time += delta * lerpf(PULSE_SPEED, CHARGE_PULSE_SPEED, ratio)
	var wave := 0.5 + 0.5 * sin(_time)
	_ready_instance.emission_energy_multiplier = _base_energy * (lerpf(PULSE_MIN, PULSE_MAX, wave) + CHARGE_BOOST * ratio)


func get_visual_state() -> VisualState:
	return visual_state


func _on_availability_changed(available: bool) -> void:
	if was_used():
		_apply_visual(VisualState.ACTIVATED)
	elif available:
		_apply_visual(VisualState.READY)
	else:
		_apply_visual(VisualState.LOCKED)


func _on_interacted(_by: Node) -> void:
	_apply_visual(VisualState.ACTIVATED)


func _apply_visual(new_state: VisualState) -> void:
	visual_state = new_state
	var material: Material = locked_material
	match new_state:
		VisualState.READY:
			material = _ready_instance if _ready_instance != null else ready_material
		VisualState.ACTIVATED:
			material = activated_material
	for mesh: MeshInstance3D in _glows:
		if is_instance_valid(mesh):
			mesh.material_override = material
	set_process(new_state == VisualState.READY)
