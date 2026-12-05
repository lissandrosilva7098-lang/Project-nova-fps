class_name CameraRig
extends Node3D
## Conjunto de câmera que alterna entre primeira e terceira pessoa sem
## reiniciar a cena.
##
## Estrutura: `CameraRig` > `Pivot` (inclinação) > `Arm` (SpringArm3D, evita
## atravessar paredes) > `Camera`. A rotação horizontal fica com o dono do rig
## (o personagem); este nó cuida só da inclinação, da distância e do campo de
## visão.
##
## Fase 01: apenas a arquitetura e a troca de perspectiva. Mira, ombro,
## recuo e efeitos de câmera entram nas próximas fases como novos perfis ou
## novos componentes.

## Emitido quando a perspectiva muda.
signal perspective_changed(perspective: Perspective)

enum Perspective { FIRST_PERSON, THIRD_PERSON }

const _TAG := "CameraRig"
const _PERSPECTIVE_KEYS := {
	Perspective.FIRST_PERSON: &"first_person",
	Perspective.THIRD_PERSON: &"third_person",
}

## Fração do campo de visão usada ao mirar (zoom).
const AIM_FOV_FACTOR := 0.75
## Folga extra (além do raio da forma do braço) entre o pivô e uma parede ao lado.
const SIDE_WALL_EXTRA_MARGIN := 0.03
## Deslocamento real do pivô (posição e rotação), não só da arma na tela.
const WALK_STEP_HEIGHT := 0.034
const RUN_STEP_HEIGHT := 0.059
const GAIT_RESPONSE := 25.0

var perspective: Perspective = Perspective.THIRD_PERSON
## Perspectiva travada por quem controla a cena (lobby: 3ª pessoa). Enquanto
## travada, a tecla/botão de câmera e a configuração não a mudam, e nada é
## gravado nas configurações.
var _perspective_locked: bool = false
var _is_aiming: bool = false

var _profiles: Dictionary = {}
var _pitch_degrees: float = 0.0
var _base_pivot: Vector3
var _gait_phase := 0.0
var _gait_weight := 0.0
var _gait_sprinting := false
var _gait_offset := Vector3.ZERO
var _gait_angles := Vector2.ZERO
var _side_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()

@onready var _pivot: Node3D = %Pivot
@onready var _view_socket: Node3D = %ViewSocket
@onready var _arm: SpringArm3D = %Arm
@onready var _camera: Camera3D = %Camera


func _ready() -> void:
	_arm.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.CAMERA_BLOCKERS
	_side_query.collision_mask = _arm.collision_mask
	var owner_body := get_parent() as CollisionObject3D
	if owner_body != null:
		_side_query.exclude = [owner_body.get_rid()]
	_load_profiles()
	perspective = _perspective_from_key(GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE))
	GameSettings.setting_changed.connect(_on_setting_changed)
	_snap_to_profile()
	_camera.current = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.TOGGLE_CAMERA):
		toggle_perspective()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var profile := get_active_profile()
	var weight := 1.0 - exp(-profile.transition_speed * delta)
	var target_pivot := profile.pivot_offset
	if not _is_aiming and perspective == Perspective.THIRD_PERSON:
		target_pivot.x += signf(target_pivot.x) * 0.32 * smoothstep(40.0, 65.0, _pitch_degrees)
	var desired_side := target_pivot.x
	target_pivot.x = _limit_side_offset(target_pivot)
	var wall_limited := not is_equal_approx(target_pivot.x, desired_side)
	_base_pivot = _base_pivot.lerp(target_pivot, weight)
	# Parede chegando: recua na hora (a câmera nunca entra nela); volta suave.
	if wall_limited and absf(_base_pivot.x) > absf(target_pivot.x):
		_base_pivot.x = target_pivot.x
	_apply_ground_gait(delta)
	var socket_target := profile.view_socket_offset
	if _is_aiming:
		var player := get_parent() as Player
		var weapon_model := player.get_weapon().get_view_model() if player != null else null
		var anchor := weapon_model.get_node_or_null("SightAnchor") as Node3D if weapon_model != null else null
		if anchor != null:
			socket_target = Vector3(0, 0, -0.24) - weapon_model.transform * anchor.position
		else:
			socket_target = Vector3(0.0, -0.1, -0.3)
	_view_socket.position = _view_socket.position.lerp(socket_target, weight)
	_arm.spring_length = lerpf(_arm.spring_length, _get_target_arm_length(profile), weight)
	var fov_factor := AIM_FOV_FACTOR if _is_aiming else 1.0
	_camera.fov = lerpf(_camera.fov, GameSettings.get_float(SettingKeys.CAMERA_FOV) * fov_factor, weight)


## Recebe a fase da passada do corpo após a física ter resolvido o movimento.
func set_ground_gait(phase: float, weight: float, sprinting: bool) -> void:
	_gait_phase = phase
	_gait_weight = weight
	_gait_sprinting = sprinting


func reset_ground_gait() -> void:
	_gait_weight = 0.0
	_gait_offset = Vector3.ZERO
	_gait_angles = Vector2.ZERO


func _apply_ground_gait(delta: float) -> void:
	var active_weight := _gait_weight if perspective == Perspective.FIRST_PERSON and not _is_aiming else 0.0
	var step := cos(_gait_phase * 2.0)
	var sway := sin(_gait_phase)
	var height := RUN_STEP_HEIGHT if _gait_sprinting else WALK_STEP_HEIGHT
	var target_offset := Vector3(height * 0.44 * sway, height * (step - 0.24), 0.0) * active_weight
	var strength := 1.0 if _gait_sprinting else 0.7
	var target_angles := Vector2(0.68 * sin(_gait_phase * 2.0 - 0.4), 1.05 * sway) * (active_weight * strength)
	var follow := 1.0 - exp(-GAIT_RESPONSE * delta)
	_gait_offset = _gait_offset.lerp(target_offset, follow)
	_gait_angles = _gait_angles.lerp(target_angles, follow)
	var desired := _base_pivot + _gait_offset
	if not _gait_offset.is_zero_approx():
		desired.x = _limit_side_offset(desired)
	_pivot.position = desired
	_pivot.rotation_degrees = Vector3(_pitch_degrees + _gait_angles.x, 0.0, _gait_angles.y)


## Deslocamento lateral do pivô (ombro) limitado por paredes: um raio do eixo do
## corpo, na altura do pivô, até o ombro. Com o ombro encostado numa parede o
## pivô ficaria dentro dela, e o SpringArm (que parte do pivô) começaria preso
## nela: a câmera iria parar dentro da parede. Folga = raio da forma do braço.
func _limit_side_offset(offset: Vector3) -> float:
	if is_zero_approx(offset.x) or not is_inside_tree():
		return offset.x
	var side := signf(offset.x)
	var clearance := _arm_shape_radius() + SIDE_WALL_EXTRA_MARGIN
	var origin := global_transform * Vector3(0.0, offset.y, 0.0)
	var reach := global_transform * Vector3(offset.x + side * clearance, offset.y, 0.0)
	_side_query.from = origin
	_side_query.to = reach
	var hit := get_world_3d().direct_space_state.intersect_ray(_side_query)
	if hit.is_empty():
		return offset.x
	var free := maxf(origin.distance_to(hit["position"]) - clearance, 0.0)
	return side * minf(absf(offset.x), free)


func _arm_shape_radius() -> float:
	var sphere := _arm.shape as SphereShape3D
	return sphere.radius if sphere != null else 0.0


func get_active_profile() -> CameraProfile:
	return _profiles[Perspective.FIRST_PERSON if _is_aiming else perspective] as CameraProfile


func get_camera() -> Camera3D:
	return _camera


## Liga ou desliga o zoom de mira (suave, junto com o resto da câmera).
func set_aiming(is_aiming: bool) -> void:
	_is_aiming = is_aiming


func is_aiming() -> bool:
	return _is_aiming


## Ponto que segue a inclinação da câmera, onde armas e itens são encaixados.
func get_view_socket() -> Node3D:
	return _view_socket


## Distância real entre o pivô e a câmera (menor que a do perfil quando uma
## parede encurta o braço).
func get_pivot_distance() -> float:
	return _camera.global_position.distance_to(_pivot.global_position)


## Trava (ou destrava) a perspectiva sem gravar nas configurações. Ao destravar,
## volta à perspectiva das configurações.
func lock_perspective(locked: bool, locked_perspective: Perspective = Perspective.THIRD_PERSON) -> void:
	_perspective_locked = false
	var target := locked_perspective if locked else _perspective_from_key(GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE))
	if target != perspective:
		_apply_perspective(target)
	_perspective_locked = locked


func is_perspective_locked() -> bool:
	return _perspective_locked


func toggle_perspective() -> void:
	if _perspective_locked:
		return
	if perspective == Perspective.FIRST_PERSON:
		set_perspective(Perspective.THIRD_PERSON)
	else:
		set_perspective(Perspective.FIRST_PERSON)


## Muda a perspectiva e a grava nas configurações.
func set_perspective(new_perspective: Perspective) -> void:
	if new_perspective == perspective or _perspective_locked:
		return
	_apply_perspective(new_perspective)
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, _PERSPECTIVE_KEYS[new_perspective])


## Soma graus à inclinação vertical (positivo = olhar para cima).
func add_pitch(degrees: float) -> void:
	var profile := get_active_profile()
	_pitch_degrees = clampf(_pitch_degrees + degrees, profile.pitch_min_degrees, profile.pitch_max_degrees)
	_pivot.rotation_degrees.x = _pitch_degrees + _gait_angles.x


func _apply_perspective(new_perspective: Perspective) -> void:
	perspective = new_perspective
	add_pitch(0.0)
	perspective_changed.emit(perspective)
	EventBus.camera_perspective_changed.emit(int(perspective))
	Log.debug(_TAG, "Perspectiva: %s" % _PERSPECTIVE_KEYS[perspective])


func _snap_to_profile() -> void:
	var profile := get_active_profile()
	_base_pivot = profile.pivot_offset
	_pivot.position = _base_pivot
	_view_socket.position = profile.view_socket_offset
	_arm.spring_length = _get_target_arm_length(profile)
	_camera.fov = GameSettings.get_float(SettingKeys.CAMERA_FOV)
	add_pitch(0.0)
	perspective_changed.emit(perspective)


func _get_target_arm_length(profile: CameraProfile) -> float:
	if profile.uses_distance_setting:
		return GameSettings.get_float(SettingKeys.CAMERA_TP_DISTANCE)
	return profile.arm_length


func _load_profiles() -> void:
	_profiles.clear()
	for definition: GameDefinition in DataRegistry.get_all(CameraProfile.CATEGORY):
		var profile := definition as CameraProfile
		var key := _perspective_from_key(String(profile.perspective_key))
		if _PERSPECTIVE_KEYS[key] == profile.perspective_key:
			_profiles[key] = profile
	# Alternativas internas: o jogo continua funcionando se um perfil sumir.
	for key: Perspective in _PERSPECTIVE_KEYS:
		if not _profiles.has(key):
			Log.warn(_TAG, "Perfil de câmera ausente para '%s'; usando o padrão." % _PERSPECTIVE_KEYS[key])
			_profiles[key] = _create_fallback_profile(key)


func _create_fallback_profile(key: Perspective) -> CameraProfile:
	var profile := CameraProfile.new()
	profile.id = StringName("fallback_%s" % _PERSPECTIVE_KEYS[key])
	profile.perspective_key = _PERSPECTIVE_KEYS[key]
	if key == Perspective.FIRST_PERSON:
		profile.pivot_offset = Vector3(0.0, 1.65, 0.0)
		profile.arm_length = 0.0
		profile.shows_body = false
	else:
		profile.pivot_offset = Vector3(0.55, 1.6, 0.0)
		profile.arm_length = 3.2
		profile.uses_distance_setting = true
	return profile


func _perspective_from_key(key: String) -> Perspective:
	if key == "first_person":
		return Perspective.FIRST_PERSON
	return Perspective.THIRD_PERSON


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if key != SettingKeys.CAMERA_PERSPECTIVE:
		return
	var requested := _perspective_from_key(str(value))
	if requested != perspective and not _perspective_locked:
		_apply_perspective(requested)
