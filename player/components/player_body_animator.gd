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

const VORTICE_CONTACT := preload("res://characters/vortice_contact.gd")

## Velocidade em que os clipes tocam no ritmo original.
const WALK_REFERENCE_SPEED := 3.6
const RUN_REFERENCE_SPEED := 6.5
const MIN_LOCOMOTION_SPEED_SCALE := 0.2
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
const GAIT_BONES: PackedStringArray = [
	"spine", "chest", "neck", "shoulder.L", "shoulder.R",
	"upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R",
	"hips", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R",
]

## Fase (rad) e peso da passada usados pelo esqueleto e pela câmera.
var gait_phase: float = 0.0
var gait_weight: float = 0.0
var _gait_skeleton: Skeleton3D
var _gait_bones: Dictionary[StringName, int] = {}
var _gait_axes: Dictionary[int, Basis] = {}
var _gait_clip: StringName = &""
var _gait_sprinting: bool = false
var _gait_phase_key: StringName
var _gait_length_key: StringName
var _gait_free_arms: bool = false
var _crouch_weight: float = 0.0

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
	var tree := _visual.get_animation_tree()
	if skeleton != null and tree != null:
		_gait_skeleton = skeleton
		for bone_name: String in GAIT_BONES:
			var bone := skeleton.find_bone(bone_name)
			if bone >= 0:
				_gait_bones[StringName(bone_name)] = bone
				_gait_axes[bone] = skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse()
		# Usa a pose fresca do clipe: não acumula transformações entre quadros.
		tree.mixer_applied.connect(_apply_gait_pose)
	if skeleton != null and skeleton.find_bone(WEAPON_SOCKET_BONE) >= 0:
		_socket = BoneAttachment3D.new()
		_socket.name = "WeaponHandSocket"
		skeleton.add_child(_socket)
		_socket.bone_name = WEAPON_SOCKET_BONE
		_aim_correction = WeaponAimCorrection.new()
		if _aim_correction.bind(skeleton) and tree != null:
			# Logo depois da pose da animação e antes dos modificadores do
			# esqueleto (molas da capa) e da atualização do BoneAttachment3D.
			tree.mixer_applied.connect(_aim_correction.apply)
		else:
			_aim_correction = null
	if skeleton != null and tree != null:
		tree.mixer_applied.connect(_align_support_hand)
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
func update(locomotion: PlayerLocomotion, is_aiming: bool, free_arms: bool, delta: float) -> void:
	_combat_timer = maxf(_combat_timer - delta, 0.0)
	_alert_timer = maxf(_alert_timer - delta, 0.0)
	if is_aiming:
		_alert_timer = ALERT_SECONDS
	var raised := is_aiming or _combat_timer > 0.0
	_gait_free_arms = free_arms
	_play_locomotion(locomotion.state, locomotion.horizontal_speed, raised, delta)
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


func _play_locomotion(state: PlayerLocomotion.State, speed: float, raised: bool, delta: float) -> void:
	var moving := state == PlayerLocomotion.State.WALK or state == PlayerLocomotion.State.SPRINT
	var locomotion_weight := clampf(speed / 4.2, 0.0, 1.0) if moving else 0.0
	gait_weight = lerpf(gait_weight, locomotion_weight, 1.0 - exp(-14.0 * delta))
	if gait_weight < 0.002:
		gait_weight = 0.0
	if not moving:
		_gait_clip = &""
		_gait_sprinting = false
	match state:
		PlayerLocomotion.State.WALK, PlayerLocomotion.State.SPRINT:
			_gait_sprinting = state == PlayerLocomotion.State.SPRINT
			var clip := &"run" if _gait_sprinting else &"walk"
			var scale := _speed_scale(speed / (RUN_REFERENCE_SPEED if _gait_sprinting else WALK_REFERENCE_SPEED))
			if clip != _gait_clip:
				if _gait_clip == &"":
					gait_phase = 0.0
				_gait_phase_key = StringName("parameters/base_%s/current_position" % clip)
				_gait_length_key = StringName("parameters/base_%s/current_length" % clip)
				_gait_clip = clip
			# Dois apoios por ciclo de esqueleto. A câmera e a pose adicional seguem a
			# mesma frequência, desacelerando com o progresso real após colisão.
			var player := _visual.get_animation_player()
			var length := 0.8 if _gait_sprinting else 1.06
			if player != null and player.has_animation(clip):
				length = maxf(player.get_animation(clip).length, 0.1)
			gait_phase = fposmod(gait_phase + TAU * delta * scale / length, TAU)
			_visual.play(clip, 0.18, scale)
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


## Transição procedural do rig já animado. O clipe de passo continua
## aplicado por baixo da flexão dos joelhos, quadril e tornozelos.
func set_crouch(active: bool, delta: float) -> void:
	_crouch_weight = move_toward(_crouch_weight, 1.0 if active else 0.0, delta * 6.5)


func _apply_crouch_pose() -> void:
	if _gait_skeleton == null or _crouch_weight <= 0.0:
		return
	var hips: int = _gait_bones.get(&"hips", -1)
	if hips >= 0:
		var parent := _gait_skeleton.get_bone_parent(hips)
		var axes := Basis.IDENTITY
		if parent >= 0:
			axes = _gait_skeleton.get_bone_global_pose(parent).basis.orthonormalized().inverse()
		var offset := axes * Vector3(0.0, -0.38, 0.07) * _crouch_weight
		_gait_skeleton.set_bone_pose_position(hips, _gait_skeleton.get_bone_pose_position(hips) + offset)
	for side: String in ["L", "R"]:
		_offset_gait_bone(StringName("thigh." + side), _crouch_weight, Vector3(50.0, 0.0, 0.0))
		_offset_gait_bone(StringName("shin." + side), _crouch_weight, Vector3(-95.0, 0.0, 0.0))
		_offset_gait_bone(StringName("foot." + side), _crouch_weight, Vector3(45.0, 0.0, 0.0))
	_offset_gait_bone(&"spine", _crouch_weight, Vector3(-12.0, 0.0, 0.0))


## A arma continua presa à mão pelo rig. Quando ela está visível, não
## desalinhamos o apoio das duas mãos; o peito conduz a oscilação dos braços.
func _apply_gait_pose() -> void:
	_apply_crouch_pose()
	if gait_weight <= 0.0 or _gait_skeleton == null:
		return
	if _gait_clip != &"":
		# Reancora a fase no clipe efetivamente aplicado pelo AnimationTree.
		# Isso mantém os apoios mesmo quando a transição reinicia o próximo clipe.
		var tree := _visual.get_animation_tree()
		var live_length := float(tree.get(_gait_length_key))
		if live_length > 0.0:
			gait_phase = fposmod(TAU * float(tree.get(_gait_phase_key)) / live_length, TAU)
	var swing := sin(gait_phase)
	var step := sin(gait_phase * 2.0 - 0.4)
	var amplitude := (1.25 if _gait_sprinting else 0.8) * gait_weight
	var body_mix := 0.13 if _reloading else lerpf(1.0, 0.12, _upper_weight)
	_offset_gait_bone(&"spine", amplitude * body_mix,
		Vector3(2.2 * step, -4.0 * swing, 2.5 * swing))
	_offset_gait_bone(&"chest", amplitude * body_mix,
		Vector3(3.5 * step, 7.5 * swing, -4.0 * swing))
	_offset_gait_bone(&"neck", amplitude * body_mix,
		Vector3(-1.5 * step, -2.4 * swing, 1.5 * swing))
	if not _gait_free_arms:
		return
	for entry: Array in [[&"upper_arm.L", &"forearm.L", &"shoulder.L", 1.0],
			[&"upper_arm.R", &"forearm.R", &"shoulder.R", -1.0]]:
		var side: float = entry[3]
		_offset_gait_bone(entry[2], amplitude, Vector3(side * swing * 4.0, 0.0, 0.0), true)
		var swing_degrees := 30.0 if _gait_sprinting else 20.0
		var elbow_bend := 63.0 if _gait_sprinting else 25.0
		_offset_gait_bone(entry[0], gait_weight,
			Vector3(-side * swing * swing_degrees, 0.0, 0.0), true)
		_offset_gait_bone(entry[1], gait_weight,
			Vector3(-elbow_bend - side * swing * 10.0, 0.0, 0.0), true)


func _offset_gait_bone(bone_name: StringName, weight: float, angles: Vector3, from_rest: bool = false) -> void:
	var bone: int = _gait_bones.get(bone_name, -1)
	if bone < 0:
		return
	var axes: Basis = _gait_axes[bone]
	var add := (
		Quaternion(axes.x, deg_to_rad(angles.x))
		* Quaternion(axes.y, deg_to_rad(angles.y))
		* Quaternion(axes.z, deg_to_rad(angles.z))
	)
	var pose := _gait_skeleton.get_bone_pose_rotation(bone)
	var origin := _gait_skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() if from_rest else pose
	_gait_skeleton.set_bone_pose_rotation(bone, pose.slerp((origin * add).normalized(), clampf(weight, 0.0, 1.0)))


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


## Applies only to the R216 presentation of the Vórtice. Keep the right-hand
## attachment unchanged; the left hand follows the visual prop in the shared clock.
func _align_support_hand() -> void:
	if _visual == null or _gait_skeleton == null or _socket == null or _weapon == null:
		return
	if not _weapon.is_third_person() or not _visual.is_visible_in_tree() or _gait_skeleton.find_bone("index.01.L") < 0:
		return
	if _weapon.definition == null or _weapon.definition.is_melee():
		return
	var gun := _weapon.get_body_model()
	if not is_instance_valid(gun) or not gun.is_visible_in_tree():
		return
	if _weapon.definition.id != &"nemesis_vortex":
		var support := gun.get_node_or_null("GripLeft") as Node3D
		if support == null or _weapon.is_swapping():
			return
		var influence := 1.0
		if _weapon.is_reloading():
			var phase := _weapon.get_reload_progress()
			influence = 1.0 - smoothstep(0.0, 0.14, phase) + smoothstep(0.77, 1.0, phase)
		var mount_bone := _gait_skeleton.find_bone(WEAPON_SOCKET_BONE)
		if mount_bone >= 0 and influence > 0.001:
			VORTICE_CONTACT.fit_pair(_gait_skeleton, mount_bone, gun.transform * support.position, influence)
		return
	var front := gun.get_node_or_null("R216_LeftSupport") as Node3D
	var cell_hold := gun.get_node_or_null("Magazine/R216_CellHold") as Node3D
	var index := gun.get_node_or_null("R216_RightIndex") as Node3D
	var socket_bone := _gait_skeleton.find_bone(WEAPON_SOCKET_BONE)
	if front == null or cell_hold == null or index == null or socket_bone < 0:
		return
	var rel := -1.0
	if _weapon.is_reloading():
		rel = _weapon.get_reload_progress()
		var total := maxf(_weapon.definition.reload_seconds, 0.01)
		rel = clampf(rel + Engine.get_physics_interpolation_fraction() / (float(Engine.physics_ticks_per_second) * total), 0.0, 1.0)
	# The right hand and its attachment move as a unit before the support IK.
	VORTICE_CONTACT.clear_body_stock(_gait_skeleton)
	var seat := _weapon.definition.reload_insert_fraction
	var cell_rest := Transform3D(Basis.IDENTITY, Vector3(0.0, -0.078, -0.078))
	var gun_world := _gait_skeleton.global_transform * _gait_skeleton.get_bone_global_pose(socket_bone) * gun.transform
	var grip := VORTICE_CONTACT.contact_frame(gun_world,front.transform,cell_hold.transform,cell_rest,rel,seat)
	for pass_ in 2:
		VORTICE_CONTACT.keep_body_grip_in_reach(_gait_skeleton,grip)
		gun_world = _gait_skeleton.global_transform * _gait_skeleton.get_bone_global_pose(socket_bone) * gun.transform
		grip = VORTICE_CONTACT.contact_frame(gun_world,front.transform,cell_hold.transform,cell_rest,rel,seat)
	VORTICE_CONTACT.solve_left(_gait_skeleton,false,grip,1.,rel,seat)
	VORTICE_CONTACT.apply_cell_contact(_gait_skeleton,false,gun_world,cell_hold,cell_rest,rel,seat)
	var recoil := _weapon.get_body_model_animator().get_core_pulse()
	VORTICE_CONTACT.guide_index(_gait_skeleton,gun_world * (index.position+Vector3(0.,-.003*recoil,.001*recoil)),recoil)
