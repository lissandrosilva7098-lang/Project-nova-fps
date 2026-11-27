class_name HubArrival
extends Node
## Travelling de chegada ao lobby: uma câmera própria parte do alto, sobre o
## mirante, passa pela praça com a torre e a esfera em quadro e pousa atrás do
## protagonista, exatamente na câmera de 3ª pessoa dele. Pulável a qualquer
## momento (toque, clique, tecla, botão do controle ou "voltar"): o pulo faz uma
## mistura curta até a câmera do jogador, sem corte seco.
##
## Durante o travelling o jogador fica parado (física e entrada desligadas) e o
## HUD do lobby espera `finished`.

signal finished(skipped: bool)

const SKIP_BLEND_SECONDS := 0.45
## Foco inicial (torre/feixe) e final (à frente do jogador), para onde a câmera olha.
const START_FOCUS := Vector3(0.0, 26.0, -70.0)

@export var camera: Camera3D
@export var duration: float = 5.2
## Pontos de controle do caminho (curva de Bézier cúbica até a câmera do jogador).
@export var start_position: Vector3 = Vector3(-26.0, 34.0, 44.0)
@export var middle_position: Vector3 = Vector3(16.0, 16.0, 10.0)

var _player: Player = null
var _active: bool = false
var _skipped: bool = false
var _elapsed: float = 0.0
var _blend_from: Transform3D = Transform3D.IDENTITY
var _blend_elapsed: float = -1.0


func is_active() -> bool:
	return _active


## Começa o travelling. Sem câmera ou jogador, termina na hora (sem prender ninguém).
func begin(player: Player) -> void:
	_player = player
	if camera == null or player == null:
		_finish()
		return
	_active = true
	_skipped = false
	_elapsed = 0.0
	_blend_elapsed = -1.0
	player.set_physics_process(false)
	player.set_process_input(false)
	camera.global_position = start_position
	camera.look_at(START_FOCUS, Vector3.UP)
	camera.current = true
	GameManager.push_back_handler(skip)


## Pula o restante: mistura curta até a câmera do jogador.
func skip() -> void:
	if not _active or _blend_elapsed >= 0.0:
		return
	_skipped = true
	_blend_from = camera.global_transform
	_blend_elapsed = 0.0


func _input(event: InputEvent) -> void:
	if not _active or not _is_skip_event(event):
		return
	get_viewport().set_input_as_handled()
	skip()


func _process(delta: float) -> void:
	if not _active:
		return
	var target := _player_camera_transform()
	if _blend_elapsed >= 0.0:
		_blend_elapsed += delta
		var w := smoothstep(0.0, 1.0, clampf(_blend_elapsed / SKIP_BLEND_SECONDS, 0.0, 1.0))
		camera.global_transform = _blend_from.interpolate_with(target, w)
		if w >= 1.0:
			_finish()
		return
	_elapsed += delta
	var u := clampf(_elapsed / maxf(duration, 0.01), 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	var end := target.origin
	var approach := end + target.basis.z * 7.0 + Vector3.UP * 2.5
	var position := _bezier(start_position, middle_position, approach, end, e)
	var focus := START_FOCUS.lerp(end - target.basis.z * 30.0, smoothstep(0.35, 1.0, e))
	var look := Transform3D(Basis.IDENTITY, position).looking_at(focus, Vector3.UP)
	# Pousa exatamente na orientação da câmera do jogador.
	look.basis = look.basis.slerp(target.basis.orthonormalized(), smoothstep(0.7, 1.0, e))
	camera.global_transform = look
	if u >= 1.0:
		_finish()


func _player_camera_transform() -> Transform3D:
	if _player == null or not is_instance_valid(_player):
		return camera.global_transform
	return _player.get_camera_rig().get_camera().global_transform


func _finish() -> void:
	var was_active := _active
	_active = false
	GameManager.remove_back_handler(skip)
	if _player != null and is_instance_valid(_player):
		_player.set_physics_process(true)
		_player.set_process_input(true)
		_player.get_camera_rig().get_camera().current = true
	InputService.clear_look_delta()
	if camera != null:
		camera.current = false
	if was_active or camera == null or _player == null:
		finished.emit(_skipped)


static func _bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var s := 1.0 - t
	return a * s * s * s + b * 3.0 * s * s * t + c * 3.0 * s * t * t + d * t * t * t


static func _is_skip_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		return (event as InputEventKey).pressed and not (event as InputEventKey).echo
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	return false
