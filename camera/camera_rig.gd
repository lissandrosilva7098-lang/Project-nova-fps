class_name CameraRig
extends Node3D
## Câmera jogável exclusivamente na altura dos olhos. Os perfis de ombro
## ficam disponíveis somente para revisão de animações no editor.
##
## O pivô de primeira pessoa fica dentro da cápsula do jogador; a câmera não
## segue a cabeça do esqueleto nem a arma. A passada vem da locomoção real.
##
## Emitido no carregamento e nas prévias de desenvolvimento.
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
const WALK_STEP_HEIGHT := 0.026
const RUN_STEP_HEIGHT := 0.043
const GAIT_RESPONSE := 25.0
const AIR_THRUST_FOV := 4.0
const AIR_THRUST_DURATION := 0.32
var _air_thrust_left := 0.0

var perspective: Perspective = Perspective.FIRST_PERSON
var _stance_offset := 0.0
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
	_snap_to_profile()
	_camera.current = true


func _process(delta: float) -> void:
	var profile := get_active_profile()
	var weight := 1.0 - exp(-profile.transition_speed * delta)
	var target_pivot := profile.pivot_offset
	target_pivot.y += _stance_offset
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
	var socket_angles := Vector3.ZERO
	var grip_pivot := Vector3.ZERO
	var aimed_anchor := Vector3.ZERO
	var has_aimed_anchor := false
	var player := get_parent() as Player
	if _is_aiming:
		var weapon_model := player.get_weapon().get_view_model() if player != null else null
		var anchor := weapon_model.get_node_or_null("SightAnchor") as Node3D if weapon_model != null else null
		if anchor != null:
			var rest: Transform3D = weapon_model.get_meta(&"fps_rest_transform", weapon_model.transform)
			aimed_anchor = rest * anchor.position
			has_aimed_anchor = true
			socket_target = Vector3(0, 0, -0.31)
		else:
			socket_target = Vector3(0.0, -0.1, -0.3)
	elif perspective == Perspective.FIRST_PERSON and player != null and player.get_active_blade_definition() == null:
		var firearm := player.get_weapon()
		if is_instance_valid(firearm) and firearm.definition != null:
			var compact := firearm.definition.weapon_category == WeaponDefinition.Category.SIDEARM
			var reload := firearm.get_reload_progress()
			var lift := smoothstep(0.02, 0.21, reload) * (1.0 - smoothstep(0.72, 0.99, reload))
			var framing := tan(deg_to_rad(GameSettings.get_float(SettingKeys.CAMERA_FOV) * 0.5)) / tan(deg_to_rad(32.5))
			socket_target += hip_viewmodel_trim(compact, lift, _hip_long_offset(firearm.definition.id),
				_reload_view_rise(firearm.definition.id, compact)) * framing
			# Pivot on the actual grip. This raises the muzzle in the frame without
			# dragging the cuff back into view or shifting the camera/reticle.
			var draw := (1.0 - 0.82 * lift) * (0.69 if is_ground_sprinting() else 1.0)
			socket_angles = Vector3(7.7 if compact else 21.0, 3.4 if compact else 8.5, -1.4 if compact else -2.6) * (PI / 180.0) * draw
			var model := firearm.get_view_model()
			var grip := model.get_node_or_null(^"GripRight") as Node3D if model != null else null
			if grip != null:
				var rest: Transform3D = model.get_meta(&"fps_rest_transform", model.transform)
				grip_pivot = rest * grip.position
	var previous := _view_socket.rotation
	_view_socket.rotation = Vector3(lerp_angle(previous.x, socket_angles.x, weight),
		lerp_angle(previous.y, socket_angles.y, weight), lerp_angle(previous.z, socket_angles.z, weight))
	if has_aimed_anchor:
		socket_target -= _view_socket.basis * aimed_anchor
	else:
		socket_target += grip_pivot - _view_socket.basis * grip_pivot
	_view_socket.position = _view_socket.position.lerp(socket_target, weight)
	_arm.spring_length = lerpf(_arm.spring_length, _get_target_arm_length(profile), weight)
	var fov_factor := AIM_FOV_FACTOR if _is_aiming else 1.0
	_air_thrust_left = maxf(0.0, _air_thrust_left - delta)
	var boost := AIR_THRUST_FOV * smoothstep(0.0, AIR_THRUST_DURATION, _air_thrust_left)
	_camera.fov = lerpf(_camera.fov, GameSettings.get_float(SettingKeys.CAMERA_FOV) * fov_factor + boost * fov_factor, weight)


## No repouso, a luva ocupa o canto inferior e a manga sai do quadro.
## Só a recarga traz o punho para cima; mira, disparo e cinemática de parkour
## não usam esse deslocamento da câmera da arma.
static func hip_viewmodel_trim(compact: bool, reload_lift: float, long_drop: float = 0.127, reload_rise: float = -1.0) -> Vector3:
	var tuck := 1.0 - clampf(reload_lift, 0.0, 1.0)
	var drop := 0.037 if compact else long_drop
	var rise := reload_rise if reload_rise >= 0.0 else (0.100 if compact else 0.135)
	return Vector3((0.035 if compact else 0.059) * tuck, lerpf(rise, -drop, tuck), (0.025 if compact else 0.051) * tuck)


static func _hip_long_offset(weapon_id: StringName) -> float:
	match weapon_id:
		&"caldera":
			return 0.219
		&"nemesis_vortex", &"meridian":
			return 0.198
		&"zephyr_pulse":
			return 0.176
		&"vesper":
			return 0.135
		_:
			return 0.156


static func _reload_view_rise(weapon_id: StringName, compact: bool) -> float:
	if compact:
		return 0.119
	match weapon_id:
		&"caldera":
			return 0.178
		&"relay", &"meridian":
			return 0.094
		_:
			return 0.135


func pulse_air_thrust() -> void:
	_air_thrust_left = AIR_THRUST_DURATION


## Recebe a fase da passada do corpo após a física ter resolvido o movimento.
func set_ground_gait(phase: float, weight: float, sprinting: bool) -> void:
	_gait_phase = phase
	_gait_weight = weight
	_gait_sprinting = sprinting


func is_ground_sprinting() -> bool:
	return _gait_sprinting and _gait_weight > 0.15


func reset_ground_gait() -> void:
	_air_thrust_left = 0.0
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
	var target_angles := Vector2(0.48 * sin(_gait_phase * 2.0 - 0.4), 0.69 * sway) * (active_weight * strength)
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


## Offset de altura em metros fornecido pelo sistema de postura.
func set_stance_offset(offset_meters: float) -> void:
	_stance_offset = clampf(offset_meters, -0.85, 0.0)


## Preservado para chamadas legadas. Não há como trocar câmera enquanto joga.
func is_perspective_locked() -> bool:
	return true


func toggle_perspective() -> void:
	set_perspective(Perspective.FIRST_PERSON)


func set_perspective(_new_perspective: Perspective) -> void:
	if perspective != Perspective.FIRST_PERSON:
		_apply_perspective(Perspective.FIRST_PERSON)


## Ferramenta de captura/testes de rig; indisponível em qualquer APK/export.
func set_preview_perspective(new_perspective: Perspective) -> void:
	if OS.has_feature("editor") and new_perspective != perspective:
		_apply_perspective(new_perspective)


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
	_view_socket.rotation = Vector3.ZERO
	_arm.spring_length = _get_target_arm_length(profile)
	_camera.fov = GameSettings.get_float(SettingKeys.CAMERA_FOV)
	add_pitch(0.0)
	perspective_changed.emit(perspective)


func _get_target_arm_length(profile: CameraProfile) -> float:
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


