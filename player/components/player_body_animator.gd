class_name PlayerBodyAnimator
extends Node
## Liga o corpo do protagonista (3ª pessoa) ao jogo: locomoção, mira, disparo,
## recarga e a arma presa na mão.
##
## Usa o modo em camadas do `CharacterVisual` (um `AnimationTree`):
## - locomoção, corpo todo: `idle`/`idle_combat`/`aim` parado, `walk` devagar,
##   `run` (velocidade proporcional), `jump`, `fall`;
## - pose `aim` só no tronco/braços (filtro de ossos) enquanto mira ou logo
##   depois de atirar, para andar e correr de arma erguida;
## - `shoot` a cada `fired` e `reload` em `reload_started` (velocidade ajustada à
##   duração), filtrados à parte superior — as pernas continuam correndo;
## - `WeaponAimCorrection`: coluna e peito apontam o cano para a mira da câmera.
##
## Também cria o `BoneAttachment3D` no osso `weapon.R` onde o `WeaponController`
## põe o modelo da arma em 3ª pessoa.

## Abaixo desta velocidade horizontal (m/s) a locomoção usa `walk`.
const WALK_ANIMATION_MAX_SPEED := 3.2
## Velocidade em que `walk`/`run` tocam na velocidade original (passada da animação).
const WALK_REFERENCE_SPEED := 1.9
const RUN_REFERENCE_SPEED := 6.5
const MIN_LOCOMOTION_SPEED_SCALE := 0.6
const MAX_LOCOMOTION_SPEED_SCALE := 1.4
## Depois de um disparo, o corpo fica com a arma erguida por este tempo.
const COMBAT_STANCE_SECONDS := 1.1
## Depois de atirar, mirar ou recarregar, o repouso é `idle_combat` por este tempo.
const ALERT_SECONDS := 5.0
## Rapidez da troca de pesos (pose de mira, correção da mira).
const WEIGHT_SPEED := 10.0
const SHOOT_FADE_IN := 0.03
const SHOOT_FADE_OUT := 0.12
const RELOAD_FADE_IN := 0.15
const RELOAD_FADE_OUT := 0.25
const WEAPON_SOCKET_BONE := "weapon.R"
const UPPER_POSE_ANIMATION := &"aim"

var _visual: CharacterVisual = null
var _weapon: WeaponController = null
var _camera: Camera3D = null
var _socket: BoneAttachment3D = null
var _aim_correction: WeaponAimCorrection = null
var _combat_timer: float = 0.0
var _alert_timer: float = 0.0
var _upper_weight: float = 0.0
var _reloading: bool = false
## Repouso fora de combate (`idle`; o lobby usa `idle_lobby`, ver `set_rest_animation`).
var _rest_animation: StringName = &"idle"


## Prepara o corpo (camadas, ponto da arma, correção da mira) e escuta a arma.
## Devolve o ponto de encaixe da arma na mão (ou `null` sem esqueleto).
func setup(visual: CharacterVisual, weapon: WeaponController, camera: Camera3D) -> BoneAttachment3D:
	_visual = visual
	_weapon = weapon
	_camera = camera
	_visual.enable_layers(UPPER_POSE_ANIMATION)
	var skeleton := _visual.get_skeleton()
	if skeleton != null and skeleton.find_bone(WEAPON_SOCKET_BONE) >= 0:
		_socket = BoneAttachment3D.new()
		_socket.name = "WeaponHandSocket"
		skeleton.add_child(_socket)
		_socket.bone_name = WEAPON_SOCKET_BONE
		_aim_correction = WeaponAimCorrection.new()
		var tree := _visual.get_animation_tree()
		if _aim_correction.bind(skeleton) and tree != null:
			# Logo depois da pose da animação e antes dos modificadores do
			# esqueleto (molas da capa) e da atualização do BoneAttachment3D.
			tree.mixer_applied.connect(_aim_correction.apply)
		else:
			_aim_correction = null
	weapon.fired.connect(_on_fired)
	weapon.reload_started.connect(_on_reload_started)
	weapon.reload_finished.connect(_on_reload_ended)
	weapon.reload_cancelled.connect(_on_reload_ended)
	return _socket


## Troca a animação de repouso fora de combate (o hub usa `idle_lobby`). Se o modelo
## não tiver essa animação, continua `idle`. Devolve a animação que ficou valendo.
func set_rest_animation(animation_name: StringName) -> StringName:
	_rest_animation = animation_name if _visual != null and _visual.has_animation(animation_name) else &"idle"
	return _rest_animation


func get_rest_animation() -> StringName:
	return _rest_animation


func get_weapon_socket() -> BoneAttachment3D:
	return _socket


func get_aim_correction() -> WeaponAimCorrection:
	return _aim_correction


## Peso atual da pose de mira na parte superior (0–1).
func get_upper_weight() -> float:
	return _upper_weight


func is_in_combat_stance() -> bool:
	return _combat_timer > 0.0


## Atualiza animação e pesos. Chame a cada tick de física, depois da locomoção.
func update(locomotion: PlayerLocomotion, horizontal_speed: float, is_aiming: bool, delta: float) -> void:
	_combat_timer = maxf(_combat_timer - delta, 0.0)
	_alert_timer = maxf(_alert_timer - delta, 0.0)
	if is_aiming:
		_alert_timer = ALERT_SECONDS
	var raised := is_aiming or _combat_timer > 0.0
	_play_locomotion(locomotion.state, horizontal_speed, raised)
	var weight := 1.0 - exp(-WEIGHT_SPEED * delta)
	_upper_weight = lerpf(_upper_weight, 1.0 if raised else 0.0, weight)
	if absf(_upper_weight - (1.0 if raised else 0.0)) < 0.002:
		_upper_weight = 1.0 if raised else 0.0
	_visual.set_upper_pose_weight(_upper_weight)
	if _aim_correction != null:
		# Na recarga a arma inclina de propósito: a correção sai.
		var target_aim := 0.0 if _reloading else _upper_weight
		_aim_correction.aim_weight = lerpf(_aim_correction.aim_weight, target_aim, weight)
		if _camera != null:
			_aim_correction.aim_direction = -_camera.global_basis.z


func _play_locomotion(state: PlayerLocomotion.State, speed: float, raised: bool) -> void:
	match state:
		PlayerLocomotion.State.WALK, PlayerLocomotion.State.SPRINT:
			if speed < WALK_ANIMATION_MAX_SPEED:
				_visual.play(&"walk", 0.2, _speed_scale(speed / WALK_REFERENCE_SPEED))
			else:
				_visual.play(&"run", 0.2, _speed_scale(speed / RUN_REFERENCE_SPEED))
		PlayerLocomotion.State.JUMP:
			_visual.play(&"jump", 0.1)
		PlayerLocomotion.State.FALL:
			_visual.play(&"fall", 0.25)
		_:
			if raised:
				_visual.play(&"aim", 0.2)
			elif _alert_timer > 0.0 or _reloading:
				_visual.play(&"idle_combat", 0.3)
			else:
				_visual.play(_rest_animation, 0.4)


func _speed_scale(ratio: float) -> float:
	return clampf(ratio, MIN_LOCOMOTION_SPEED_SCALE, MAX_LOCOMOTION_SPEED_SCALE)


func _on_fired(_definition: WeaponDefinition) -> void:
	_combat_timer = COMBAT_STANCE_SECONDS
	_alert_timer = ALERT_SECONDS
	if not _reloading:
		_visual.play_upper_body(&"shoot", 0.0, SHOOT_FADE_IN, SHOOT_FADE_OUT)


func _on_reload_started(duration: float) -> void:
	_reloading = true
	_alert_timer = ALERT_SECONDS
	_visual.stop_upper_body(&"shoot")
	_visual.play_upper_body(&"reload", duration, RELOAD_FADE_IN, RELOAD_FADE_OUT)


func _on_reload_ended() -> void:
	if not _reloading:
		return
	_reloading = false
	_visual.stop_upper_body(&"reload")


func is_reloading() -> bool:
	return _reloading
