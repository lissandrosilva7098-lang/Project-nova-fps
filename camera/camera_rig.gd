class_name CameraRig
extends Node3D
## Câmera jogável: primeira pessoa por padrão e terceira pessoa pelo ombro.
## O perfil de ombro recua apenas quando há espaço atrás do jogador.
##
## O pivô de primeira pessoa fica dentro da cápsula do jogador; a câmera não
## segue a cabeça do esqueleto nem a arma. A passada vem da locomoção real.
##
## Emitido ao carregar ou alterar a perspectiva.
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
# Pose de espera por silhueta: graus e deslocamento do encaixe do modelo.
# A lateral fica próxima aos olhos, mas a câmera e o eixo da mira do jogo
# não se movem junto com essa pose.
# Ready composition derived from the reference screen, not from the aiming
# axis: the muzzle projects left and above the optic, with the stock low right.
# The real eye camera and the ADS optic keep their existing trajectories.
const LOW_READY := {
	&"challenger": [Vector3(18.0, 15.0, 6.0), Vector3(0.142, -0.071, -0.156)],
	&"hitpoints": [Vector3(21.5, 17.0, 8.0), Vector3(0.163, -0.088, -0.082)],
	&"point": [Vector3(16.0, 25.0, 7.0), Vector3(0.140, -0.062, -0.057)],
	&"codreanu": [Vector3(15.0, 14.0, 8.0), Vector3(0.211, -0.097, -0.142)],
	&"lumen": [Vector3(11.5, 28.0, 7.0), Vector3(0.145, 0.070, 0.051)],
	&"nemesis_vortex": [Vector3(14.0, 21.5, 10.0), Vector3(0.151, -0.045, 0.004)],
	&"vesper": [Vector3(13.0, 20.0, 7.0), Vector3(0.124, -0.054, 0.010)],
	&"caldera": [Vector3(12.0, 13.5, 8.0), Vector3(0.149, -0.048, 0.013)],
	&"zephyr_pulse": [Vector3(13.0, 20.0, 8.0), Vector3(0.150, -0.058, -0.010)],
	&"relay": [Vector3(13.0, 17.0, 7.0), Vector3(0.137, -0.054, 0.010)],
	&"meridian": [Vector3(14.0, 11.0, 7.0), Vector3(0.141, -0.057, 0.028)],
}
# Ajustes de repouso/passada em torno da pega dominante. Cada arma tem
# proporções diferentes entre a coronha, o guarda-mão e a boca do cano.
# A recarga usa seu ajuste próprio para a mão acompanhar o carregador.
const READY_FRAMING := {
	&"challenger": [Vector3(-8.0000, -2.5000, 1.5000), Vector3(-0.1500, -0.0110, 0.3080)],
	&"hitpoints": [Vector3(-2.1656, 17.3015, 14.3083), Vector3(-0.1262, 0.0637, 0.2713)],
	&"point": [Vector3(-4.6206, 7.7353, 11.5153), Vector3(-0.1432, 0.0128, 0.0613)],
	&"codreanu": [Vector3(11.6990, 10.7186, -13.3872), Vector3(-0.0811, -0.2074, 0.3704)],
	&"caldera": [Vector3(1.5166, -5.5802, -4.2450), Vector3(-0.1229, -0.0922, 0.1585)],
	&"meridian": [Vector3(-7.4752, -10.9989, -3.3442), Vector3(-0.1685, -0.0574, 0.0317)],
	&"relay": [Vector3(0.4871, -8.3394, -6.0493), Vector3(-0.1278, -0.0537, 0.0820)],
	&"vesper": [Vector3(4.5060, -6.2028, -6.8752), Vector3(-0.1178, -0.0436, 0.1493)],
	&"zephyr_pulse": [Vector3(2.0560, -8.3222, -7.1373), Vector3(-0.1372, -0.0469, 0.1253)],
	&"quaternius_arco": [Vector3(-1.1195, 13.1676, -25.0730), Vector3(-0.1548, -0.0240, 0.0019)],
	&"quaternius_indice": [Vector3(9.4475, 6.0677, -1.4279), Vector3(-0.1161, -0.0492, 0.1802)],
	&"quaternius_pulsar": [Vector3(3.1020, 4.0476, -11.0752), Vector3(-0.1343, -0.0690, -0.0761)],
	&"quaternius_rubra": [Vector3(4.2697, 5.1631, -2.3057), Vector3(-0.0855, -0.0848, 0.2686)],
	&"quaternius_siroco": [Vector3(2.8424, 9.4782, -1.2461), Vector3(-0.1148, -0.0183, 0.2424)],
	&"quaternius_vertice": [Vector3(2.2516, -5.6364, -2.3945), Vector3(-0.1214, -0.0938, 0.1113)],
	&"quaternius_vigilia": [Vector3(3.9658, -3.8796, -6.2105), Vector3(-0.1486, -0.0730, 0.1595)],
	&"nemesis_vortex": [Vector3(-1.0079, -13.9253, -12.2178), Vector3(-0.1588, -0.0648, -0.0106)],
	&"lumen": [Vector3(-11.0, -14.0, -26.0), Vector3(-0.200, -0.020, 0.012)],
}
# Ajustes por modelo durante a recarga, medidos na inserção do carregador.
const RELOAD_FRAMING := {
	&"codreanu": [Vector3(52.9966, 47.9934, 54.3516), Vector3(0.1192, -0.3393, 0.3791)],
	&"nemesis_vortex": [Vector3(-2.2741, 5.8938, 24.4521), Vector3(0.0173, 0.1086, 0.0412)],
	&"zephyr_pulse": [Vector3(36.8029, 17.4795, 34.4264), Vector3(0.0113, -0.0988, 0.2550)],
	&"lumen": [Vector3(24.0, 16.0, 18.0), Vector3(-0.103, -0.042, -0.032)],
	&"vesper": [Vector3(47.3488, 25.1295, 37.5986), Vector3(-0.0100, -0.1009, 0.2442)],
	&"caldera": [Vector3(35.9308, 25.8920, 26.8694), Vector3(0.0950, -0.1916, 0.1963)],
	&"relay": [Vector3(32.3540, 22.8210, 27.5178), Vector3(0.0436, -0.0266, 0.2140)],
	&"meridian": [Vector3(26.8389, 17.6988, 11.6085), Vector3(0.0744, -0.1152, 0.1871)],
	&"hitpoints": [Vector3(35.0, 32.0, 28.0), Vector3(-0.061, -0.095, 0.250)],
	&"point": [Vector3(45.3467, 34.1723, 37.0507), Vector3(-0.1740, 0.1822, 0.1855)],
	&"quaternius_arco": [Vector3(29.6257, 22.5153, 33.4574), Vector3(-0.1439, 0.0388, 0.3878)],
	&"quaternius_indice": [Vector3(27.4388, 21.1389, 14.5388), Vector3(-0.1080, -0.0117, 0.3513)],
	&"quaternius_pulsar": [Vector3(25.7829, 18.9718, 25.5188), Vector3(-0.1382, -0.0317, 0.3514)],
	&"quaternius_rubra": [Vector3(28.0934, 17.9651, 18.8730), Vector3(-0.0925, -0.0603, 0.2881)],
	&"quaternius_siroco": [Vector3(27.5766, 20.1108, 24.0878), Vector3(-0.1155, -0.0254, 0.3638)],
	&"quaternius_vertice": [Vector3(27.2942, 17.0989, 13.1392), Vector3(-0.0801, -0.0609, 0.2753)],
	&"quaternius_vigilia": [Vector3(27.8068, 19.3529, 18.6406), Vector3(-0.0928, -0.0475, 0.3124)],
}
const DEFAULT_READY_ANGLES := Vector3(12.0, 14.0, 5.0)
const DEFAULT_READY_OFFSET := Vector3(0.112, -0.059, 0.0)
var _air_thrust_left := 0.0

var perspective: Perspective = Perspective.FIRST_PERSON
var _stance_offset := 0.0
var _perspective_locked := false
var _perspective_pending := false
var _is_aiming: bool = false

var _profiles: Dictionary = {}
var _pitch_degrees: float = 0.0
var _orbit_yaw := 0.0
var _base_pivot: Vector3
var _gait_phase := 0.0
var _gait_weight := 0.0
var _gait_sprinting := false
var _gait_offset := Vector3.ZERO
var _gait_angles := Vector2.ZERO
var _ready_run_mix := 0.0
var _side_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
var _driving_exclude := RID()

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
	perspective = _preferred_perspective()
	GameSettings.setting_changed.connect(_on_camera_setting_changed)
	_snap_to_profile()
	_camera.current = true


var _challenger_airborne := false
var _challenger_landing := 0.0
var _challenger_breath := 0.0


func _process(delta: float) -> void:
	var profile := get_active_profile()
	var weight := 1.0 - exp(-profile.transition_speed * delta)
	var target_pivot := profile.pivot_offset
	target_pivot.y += _stance_offset
	if not _is_aiming and perspective == Perspective.THIRD_PERSON:
		if _driving_exclude.is_valid():
			target_pivot.x = 0.0
			target_pivot.y += 0.34
		else:
			target_pivot.x += signf(target_pivot.x) * 0.32 * smoothstep(40.0, 65.0, _pitch_degrees)
	var desired_side := target_pivot.x
	target_pivot.x = _limit_side_offset(target_pivot)
	var wall_limited := not is_equal_approx(target_pivot.x, desired_side)
	_base_pivot = _base_pivot.lerp(target_pivot, weight)
	# Parede chegando: recua na hora (a câmera nunca entra nela); volta suave.
	if wall_limited and absf(_base_pivot.x) > absf(target_pivot.x):
		_base_pivot.x = target_pivot.x
	_apply_ground_gait(delta)
	var sprint_weight := clampf(_gait_weight, 0.0, 1.0) if is_ground_sprinting() and not _is_aiming else 0.0
	_ready_run_mix = lerpf(_ready_run_mix, sprint_weight, 1.0 - exp(-14.0 * delta))
	var socket_target := profile.view_socket_offset
	var socket_angles := Vector3.ZERO
	var grip_pivot := Vector3.ZERO
	var aimed_anchor := Vector3.ZERO
	var has_aimed_anchor := false
	var player := get_parent() as Player
	var owns_challenger := perspective == Perspective.FIRST_PERSON and player != null \
		and player.get_weapon() != null and player.get_weapon().definition != null \
		and player.get_weapon().definition.id == &"challenger" and player.get_active_blade_definition() == null
	if owns_challenger:
		var airborne := not player.is_on_floor()
		if _challenger_airborne and not airborne:
			_challenger_landing = 0.010
		_challenger_airborne = airborne
		_challenger_landing *= exp(-19.0 * delta)
		_challenger_breath = fposmod(_challenger_breath + delta * 1.55, TAU)
	else:
		_challenger_airborne = false
		_challenger_landing = 0.0
	if _is_aiming:
		var weapon_model := player.get_weapon().get_view_model() if player != null else null
		var anchor := weapon_model.get_node_or_null("SightAnchor") as Node3D if weapon_model != null else null
		if anchor != null:
			var rest: Transform3D = weapon_model.get_meta(&"fps_rest_transform", weapon_model.transform)
			aimed_anchor = rest * anchor.position
			has_aimed_anchor = true
			var definition: WeaponDefinition = player.get_weapon().definition
			var clearance := definition.fps_aim_clearance if definition != null else 0.0
			socket_target = Vector3(0, 0, -0.31 - clearance)
		else:
			socket_target = Vector3(0.0, -0.1, -0.3)
	elif perspective == Perspective.FIRST_PERSON and player != null and player.get_active_blade_definition() == null:
		var firearm := player.get_weapon()
		if is_instance_valid(firearm) and firearm.definition != null:
			var compact := firearm.definition.weapon_category == WeaponDefinition.Category.SIDEARM
			var reload := firearm.get_reload_progress()
			var lift := smoothstep(0.02, 0.21, reload) * (1.0 - smoothstep(0.72, 0.99, reload))
			var configured_fov := GameSettings.get_float(SettingKeys.CAMERA_FOV)
			var framing := clampf(tan(deg_to_rad(configured_fov * 0.5)) / tan(deg_to_rad(32.5)), 0.79, 1.45)
			var ready: Array = LOW_READY.get(firearm.definition.id, [])
			var angles: Vector3 = ready[0] if not ready.is_empty() else DEFAULT_READY_ANGLES
			var offset: Vector3 = ready[1] if not ready.is_empty() else DEFAULT_READY_OFFSET
			var rightward := 0.043 if firearm.definition.id == &"nemesis_vortex" else 0.0
			var reload_depth := offset.z - 0.070 if firearm.definition.fps_aim_clearance > 0.0 else -0.048
			var reload_height := _reload_view_rise(firearm.definition.id, compact)
			if firearm.definition.id == &"nemesis_vortex":
				# During reload only, let the stock sit close to the body while
				# the muzzle pitches across the upper-left of the frame.
				reload_depth = 0.058
				# The grip sits at the lower edge: fingers and wrist enter the
				# shot, not the length of the sleeve.
				var seat := smoothstep(0.43, 0.59, reload) * (1.0 - smoothstep(0.74, 0.88, reload))
				reload_height -= 0.030 + 0.035 * seat
			if firearm.definition.id == &"challenger":
				rightward = -0.101
				reload_height = 0.234
				reload_depth = 0.092
			var raised := Vector3(rightward, reload_height, reload_depth)
			socket_target += offset.lerp(raised, lift)
			# O conjunto de primeira pessoa sai discretamente para a esquerda
			# e sobe no repouso/passada. ADS e o enquadramento aprovado de
			# recarga são calculados separadamente.
			if firearm.definition.id in [&"challenger", &"hitpoints", &"point", &"codreanu"]:
				var ready_adjust := (1.0 - lift) * (1.0 - _ready_run_mix * 0.78)
				socket_target += Vector3(-0.014, 0.022, 0.0) * ready_adjust
			# Bring the presentation only towards the eye. The world lens,
			# aiming axis and game hit detection keep their original values.
			var close_view := 0.040
			match firearm.definition.id:
				&"lumen":
					close_view = 0.043
				&"nemesis_vortex":
					close_view = 0.036
				&"caldera":
					close_view = 0.025
				&"relay":
					close_view = 0.016
				&"meridian", &"vesper":
					close_view = 0.032
			var framing_margin := lerpf(0.38, 1.0, smoothstep(49.0, 63.0, configured_fov))
			var approach := close_view * framing_margin * (1.0 - lift * 0.58)
			socket_target += Vector3(-0.28, 0.42, 1.0) * approach
			var show_hand := framing_margin * (1.0 - lift) * (1.0 - _ready_run_mix * 0.43)
			if firearm.definition.id not in [&"lumen", &"nemesis_vortex"]:
				# Dê presença à luva aproximando só o conjunto do visor,
				# sem modificar o cabo, o eixo da mira nem a recarga.
				socket_target += Vector3(-0.012, 0.015, 0.029) * show_hand

			var framing_angles := Vector3.ZERO
			var fit: Array = READY_FRAMING.get(firearm.definition.id, [])
			if not fit.is_empty():
				var pose_weight := 1.0 - lift
				var fit_offset: Vector3 = fit[1]
				# Reserve profundidade para o recuo e para lentes fechadas.
				fit_offset.z *= framing_margin
				socket_target += fit_offset * pose_weight
				framing_angles = fit[0] * pose_weight

			# Compensa o quadro da arma, não a lente do mundo: aumentar o FOV
			# não deve puxar a manga inteira para dentro da visão.
			socket_target.x *= framing
			socket_target.y *= framing
			# A coronha pode invadir a região da mira em lentes muito
			# fechadas. Reserve essa margem sem descer a mira nem a câmera.
			var narrow := (1.0 - smoothstep(50.0, 60.0, configured_fov)) * (1.0 - lift)
			socket_target += Vector3(0.066, -0.050, 0.0) * narrow
			if firearm.definition.id == &"challenger":
				# A palma continua no guarda-mão; o punho sai pela borda inferior.
				socket_target += Vector3(-0.036, -0.005, 0.030) * narrow
				var wide := smoothstep(70.0, 90.0, configured_fov) * (1.0 - lift)
				socket_target += Vector3(-0.012, -0.038, 0.010) * wide
			if firearm.definition.id == &"nemesis_vortex":
				# Lentes muito abertas não devem revelar a manga inteira.
				var wide := smoothstep(72.0, 90.0, configured_fov) * (1.0 - lift)
				socket_target.y -= 0.090 * wide
				angles.x += 3.0 * wide
				# No retorno da mão de apoio, manter a parte alta da manga
				# abaixo da tela. Deslocar o conjunto visual inteiro mantém
				# a mão em contato com o carregador e não mexe na câmera real.
				var settle := smoothstep(0.44, 0.63, reload) * (1.0 - smoothstep(0.86, 0.995, reload))
				socket_target += Vector3(0.0, -0.098 * framing, 0.028) * settle
			# A corrida parte da mesma composição de repouso. Só a oscilação escala com
			# a passada real; sem arrancar a arma da pose ao apertar sprint.
			var lateral := sin(_gait_phase)
			var stride := sin(_gait_phase * 2.0 + 0.42)
			var rhythm := _ready_run_mix * (1.0 - lift)
			socket_target += Vector3(0.016 * lateral, 0.011 * stride, 0.004 * cos(_gait_phase)) * rhythm
			var rocking := Vector3(2.5 * stride, 1.4 * lateral, 2.0 * lateral) * rhythm
			var reload_presentation := Vector3.ZERO
			if firearm.definition.id == &"nemesis_vortex":
				# Mostrar o conjunto de recarga sem arrastar a câmera do mundo.
				reload_presentation = Vector3(38.0, 21.0, 3.0) * lift
			if firearm.definition.id == &"challenger":
				reload_presentation = Vector3(28.7, 23.3, 13.65) * lift
				var still := (1.0 - smoothstep(0.25, 2.2, Vector2(player.velocity.x, player.velocity.z).length())) * (1.0 - _ready_run_mix)
				var bounce := -clampf(player.velocity.y, -6.0, 6.0) * 0.00175 if _challenger_airborne else -_challenger_landing
				# Local viewmodel only. The camera's FOV, ADS anchor and
				# authored reload route remain the same.
				socket_target += Vector3(-0.009, 0.028, -0.031) * (1.0 - lift) * (1.0 - _ready_run_mix)
				socket_target.y += (sin(_challenger_breath) * 0.0023 * still + bounce * (1.0 - _ready_run_mix)) * (1.0 - lift)
				socket_target.y -= 0.023 * _ready_run_mix * (1.0 - lift)
			var reload_fit: Array = RELOAD_FRAMING.get(firearm.definition.id, [])
			if not reload_fit.is_empty():
				socket_target += (reload_fit[1] as Vector3) * lift
				reload_presentation += (reload_fit[0] as Vector3) * lift
			socket_angles = (angles * (1.0 - 0.9 * lift) + framing_angles + rocking + reload_presentation) * (PI / 180.0)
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


static func _reload_view_rise(weapon_id: StringName, compact: bool) -> float:
	if compact:
		return 0.072
	match weapon_id:
		&"nemesis_vortex":
			return 0.052
		&"caldera":
			return 0.157
		&"vesper":
			return 0.102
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
	_ready_run_mix = 0.0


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


## Órbita de inspeção: o eixo inteiro do rig (inclusive o teste lateral
## contra paredes) gira em torno do jogador, sem girar seu corpo.
func add_orbit_yaw(radians: float) -> void:
	_orbit_yaw = wrapf(_orbit_yaw + radians, -PI, PI)
	rotation.y = _orbit_yaw


func reset_orbit_yaw() -> void:
	_orbit_yaw = 0.0
	rotation.y = 0.0


## Entrega o rumo da câmera ao corpo antes de andar/mirar sem mover a vista.
func sync_orbit_heading() -> void:
	if is_zero_approx(_orbit_yaw):
		return
	(get_parent() as Node3D).rotate_y(_orbit_yaw)
	reset_orbit_yaw()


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


## Keep the view level on the collision tick; the usual pivot easing then
## catches up. The body and every gameplay collision remain at floor height.
func damp_ground_step(rise_meters: float) -> void:
	var previous := _base_pivot.y
	var lower_limit := get_active_profile().pivot_offset.y + _stance_offset - 0.40
	_base_pivot.y = maxf(previous - rise_meters, lower_limit)
	_pivot.position.y += _base_pivot.y - previous


## A visão atual pode ser alterada nas configurações ou pela ação de câmera.
func is_perspective_locked() -> bool:
	return _perspective_locked


func set_perspective_locked(locked: bool) -> void:
	_perspective_locked = locked
	if not locked and _perspective_pending:
		_perspective_pending = false
		set_perspective(_preferred_perspective())


func toggle_perspective() -> void:
	if _perspective_locked:
		return
	var next := Perspective.THIRD_PERSON if perspective == Perspective.FIRST_PERSON else Perspective.FIRST_PERSON
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, String(_PERSPECTIVE_KEYS[next]))
	set_perspective(next)


func set_perspective(new_perspective: Perspective) -> void:
	if not _perspective_locked and new_perspective != perspective:
		_apply_perspective(new_perspective)


func _preferred_perspective() -> Perspective:
	if GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE) == "third_person":
		return Perspective.THIRD_PERSON
	return Perspective.FIRST_PERSON


func _on_camera_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.CAMERA_PERSPECTIVE:
		if _perspective_locked:
			_perspective_pending = true
		else:
			set_perspective(_preferred_perspective())


func get_fps_eye_transform(body_pose: Transform3D, pitch: float, offset: float) -> Transform3D:
	var standing := _profiles[Perspective.FIRST_PERSON] as CameraProfile
	var rotation := Basis(Vector3.RIGHT, deg_to_rad(clampf(pitch, standing.pitch_min_degrees, standing.pitch_max_degrees)))
	return body_pose * Transform3D(rotation, standing.pivot_offset + Vector3.UP * offset)


func snap_stance_offset(offset: float) -> void:
	set_stance_offset(offset)
	_base_pivot = get_active_profile().pivot_offset + Vector3.UP * _stance_offset
	_apply_ground_gait(0.0)


## Ferramenta de captura/testes de rig; indisponível em qualquer APK/export.
func set_preview_perspective(new_perspective: Perspective) -> void:
	if OS.has_feature("editor") and new_perspective != perspective:
		_apply_perspective(new_perspective)


## Guarda/restaura o olhar quando a câmera passa entre caminhada e cabine.
func get_pitch_degrees() -> float:
	return _pitch_degrees


func set_pitch_degrees(degrees: float) -> void:
	add_pitch(degrees - _pitch_degrees)


## Soma graus à inclinação vertical (positivo = olhar para cima).
func add_pitch(degrees: float) -> void:
	var profile := get_active_profile()
	_pitch_degrees = clampf(_pitch_degrees + degrees, profile.pitch_min_degrees, profile.pitch_max_degrees)
	_pivot.rotation_degrees.x = _pitch_degrees + _gait_angles.x


func _apply_perspective(new_perspective: Perspective) -> void:
	if new_perspective == Perspective.FIRST_PERSON:
		sync_orbit_heading()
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


func set_driving_camera(rover: CollisionObject3D) -> void:
	# A chase camera starts inside the rover's collision volume. Exclude
	# only that chassis; walls, scenery and other bodies retain collision.
	if _driving_exclude.is_valid():
		_arm.remove_excluded_object(_driving_exclude)
		var exclusions := _side_query.exclude
		exclusions.erase(_driving_exclude)
		_side_query.exclude = exclusions
		_driving_exclude = RID()
	if is_instance_valid(rover):
		reset_orbit_yaw()
		_driving_exclude = rover.get_rid()
		_arm.add_excluded_object(_driving_exclude)
		var exclusions := _side_query.exclude
		exclusions.append(_driving_exclude)
		_side_query.exclude = exclusions


func _get_target_arm_length(profile: CameraProfile) -> float:
	if _driving_exclude.is_valid() and not _is_aiming and perspective == Perspective.THIRD_PERSON:
		return maxf(profile.arm_length, 3.8)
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


