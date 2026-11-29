class_name HubFigurant
extends Node3D
## Figurante do Bastião Órion: dá vida ao fundo (gente parada conversando, gente indo e
## voltando). Não é interativo, não tem colisão nem física: só um modelo leve
## (`assets/models/hub/hub_figurant.glb`, tools/blender/build_hub_figurant.py) com
## material próprio e, se houver `waypoints`, um vai-e-vem entre os pontos.
##
## Custo: um objeto de malha (~3,2 mil triângulos) por figurante; some além de
## `visibility_end` (m). Continua andando atrás do menu (o grupo Animated é ALWAYS).

const MODEL := preload("res://assets/models/hub/hub_figurant.glb")
## A malha do figurante não tem "walk": a corrida bem devagar vira uma caminhada.
const WALK_ANIMATION := &"run"
const WALK_ANIMATION_SPEED := 0.42
const TURN_SPEED := 4.0

@export var tint: Color = Color(0.55, 0.58, 0.66)
@export var accent: Color = Color(0.45, 0.7, 1.0)
@export var idle_animation: StringName = &"idle"
## Pontos (mundo) do vai-e-vem; vazio = parado.
@export var waypoints: PackedVector3Array = PackedVector3Array()
@export var walk_speed: float = 1.3
## Pausa em cada ponta do caminho (s).
@export var pause_seconds: float = 2.5
@export var visibility_end: float = 55.0

var _model: Node3D = null
var _player: AnimationPlayer = null
var _target: int = 1
var _pause: float = 0.0


func _ready() -> void:
	_model = MODEL.instantiate() as Node3D
	_model.name = "Model"
	add_child(_model)
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.55
	material.roughness = 0.5
	material.rim_enabled = true
	material.rim = 0.35
	material.emission_enabled = true
	material.emission = accent
	material.emission_energy_multiplier = 0.06
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.visibility_range_end = visibility_end
		mesh.visibility_range_end_margin = visibility_end * 0.1
		mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var players := _model.find_children("*", "AnimationPlayer", true, false)
	_player = players[0] as AnimationPlayer if not players.is_empty() else null
	for animation_name: StringName in [idle_animation, WALK_ANIMATION]:
		if _player != null and _player.has_animation(animation_name):
			_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	if waypoints.size() >= 2:
		global_position = waypoints[0]
	_play(idle_animation if waypoints.size() < 2 else WALK_ANIMATION)
	# Cada figurante num tempo diferente da animação.
	if _player != null and _player.is_playing():
		_player.seek(fmod(float(hash(name) % 1000) / 1000.0 * 3.0, maxf(_player.current_animation_length, 0.01)), true)


func is_walking() -> bool:
	return waypoints.size() >= 2 and _pause <= 0.0


func _process(delta: float) -> void:
	if waypoints.size() < 2:
		return
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_play(WALK_ANIMATION)
		return
	var goal := waypoints[_target]
	var to_goal := goal - global_position
	to_goal.y = 0.0
	var step := walk_speed * delta
	if to_goal.length() <= step:
		global_position = Vector3(goal.x, global_position.y, goal.z)
		_target = (_target + 1) % waypoints.size()
		_pause = pause_seconds
		_play(idle_animation)
		return
	var direction := to_goal.normalized()
	global_position += direction * step
	# A frente do modelo é -Z (como o protagonista).
	var yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-TURN_SPEED * delta))


func _play(animation_name: StringName) -> void:
	if _player == null or not _player.has_animation(animation_name):
		return
	_player.play(animation_name, 0.3, WALK_ANIMATION_SPEED if animation_name == WALK_ANIMATION else 1.0)
