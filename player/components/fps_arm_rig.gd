class_name FpsArmRig
extends Node3D
## Apresentação local, sem hitbox e sem autoridade sobre munição ou dano.
## Usa os braços MakeHuman já adaptados ao NOVA (malha, materiais e seis
## clipes próprios). Os eventos e tempos são do mesmo WeaponController que
## controla a arma: a recarga visual não consegue inventar outro relógio.

const ARMS := preload("res://assets/models/characters/nova_fp_arms.glb")
const IDLE := &"fp_idle"
const FIRE := &"fp_fire"
const RELOAD := &"fp_reload"
const EQUIP := &"fp_equip"
const SPRINT := &"fp_sprint"
const MELEE := &"fp_melee"
const LEFT_PALM := Vector3(0.0, 0.05, -0.026)
const MIN_VIEW_DISTANCE := 0.14

var _weapon: WeaponController
var _katana: PlayerKatana
var _rig: CameraRig
var _skeleton: Skeleton3D
var _animation: AnimationPlayer
var _weapon_bone := -1
var _upper_l := -1
var _lower_l := -1
var _hand_l := -1
var _phase := 0.0
var _fire_age := INF
var _model: Node3D
var _right_grip: Node3D
var _left_grip: Node3D
var _magazine: Node3D
var _support_bones: Array[int] = []
var _uncorrected_support: Array[Quaternion] = []


func bind(weapon: WeaponController, katana: PlayerKatana, rig: CameraRig) -> void:
	_weapon = weapon
	_katana = katana
	_rig = rig
	# Câmera, arma/recuo e carregador atualizam antes da correção das mãos.
	process_priority = 30
	var arms := ARMS.instantiate() as Node3D
	arms.name = &"Arms"
	add_child(arms)
	var skeletons := arms.find_children("*", "Skeleton3D", true, false)
	var animations := arms.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or animations.is_empty():
		hide()
		set_process(false)
		Log.warn("FpsArmRig", "Braços sem esqueleto ou clipes importados.")
		return
	_skeleton = skeletons[0] as Skeleton3D
	_animation = animations[0] as AnimationPlayer
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_weapon_bone = _skeleton.find_bone(&"fp_weapon")
	_upper_l = _skeleton.find_bone(&"upperarm.L")
	_lower_l = _skeleton.find_bone(&"forearm.L")
	_hand_l = _skeleton.find_bone(&"hand.L")
	if mini(_upper_l, mini(_lower_l, _hand_l)) >= 0:
		_support_bones = [_upper_l, _lower_l, _hand_l]
	for child: Node in arms.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.layers = 1 << 2
		# A topologia dos dedos e da manga não deve trocar a centímetros da câmera.
		mesh.lod_bias = 64.0
	_weapon.shot_fired.connect(_on_shot)
	_weapon.weapon_equipped.connect(_on_equip)
	_on_equip(_weapon.definition)
	visible = _weapon_bone >= 0 and _animation.has_animation(IDLE)
	set_process(visible)


func get_clip() -> StringName:
	return _animation.current_animation if _animation != null else &""


func get_clip_position() -> float:
	return _animation.current_animation_position if _animation != null else 0.0


func _on_equip(_definition: WeaponDefinition) -> void:
	_model = _weapon.get_view_model()
	_right_grip = _model.get_node_or_null(^"GripRight") as Node3D if _model != null else null
	_left_grip = _model.get_node_or_null(^"GripLeft") as Node3D if _model != null else null
	_magazine = _model.get_node_or_null(^"Magazine") as Node3D if _model != null else null
	_fire_age = INF


func _on_shot(_origin: Vector3, _end: Vector3, _did_hit: bool) -> void:
	_fire_age = 0.0


func _process(delta: float) -> void:
	if _rig.perspective == CameraRig.Perspective.THIRD_PERSON and _weapon.is_third_person():
		hide()
		return
	var blade := _katana.get_fps_blade()
	visible = (is_instance_valid(_model) and _model.is_visible_in_tree()) or (blade != null and blade.is_visible_in_tree())
	if not visible:
		return

	_fire_age += delta
	_phase = fposmod(_phase + delta * (1.25 if _rig.is_ground_sprinting() else 0.55), 1.0)
	var clip := IDLE
	var time := _phase
	if blade != null and blade.is_visible_in_tree():
		clip = MELEE
		time = _katana.get_swing_progress()
	elif _weapon.is_swapping():
		clip = EQUIP
		time = _weapon.get_swap_progress()
	elif _weapon.is_reloading():
		clip = RELOAD
		time = _weapon.get_reload_progress()
	elif _fire_age < 0.19:
		clip = FIRE
		time = _fire_age / 0.19
	elif _rig.is_ground_sprinting() and not _rig.is_aiming():
		clip = SPRINT
	_sample(clip, time)

	# O osso fp_weapon foi produzido com o mesmo eixo dos modelos de arma.
	# Alinhar este osso (e não arrastar a arma para a mão) mantém miras,
	# posição do cano, partículas e traços compatíveis com o sistema existente.
	if blade != null and blade.is_visible_in_tree():
		_fit_to(blade, Vector3(0.0, -0.04, 0.0))
	else:
		_fit_to(_model, _right_grip.position if _right_grip != null else Vector3(0.0, -0.09, 0.04))
		_place_support_hand(clip, time)


func _sample(clip: StringName, phase: float) -> void:
	# O importador descarta canais constantes. Retirar a correção anterior antes
	# de amostrar impede que um canal ausente herde a IK do quadro anterior.
	for i in _uncorrected_support.size():
		_skeleton.set_bone_pose_rotation(_support_bones[i], _uncorrected_support[i])
	_uncorrected_support.clear()
	var name_to_play := clip if _animation.has_animation(clip) else IDLE
	if _animation.current_animation != name_to_play:
		_animation.play(name_to_play)
		_animation.advance(0.0)
	var length := _animation.get_animation(name_to_play).length
	_animation.seek(clampf(phase, 0.0, 0.999) * length, true)
	for bone: int in _support_bones:
		_uncorrected_support.append(_skeleton.get_bone_pose_rotation(bone))


func _fit_to(target: Node3D, grip: Vector3) -> void:
	var camera_pivot := get_parent() as Node3D
	var target_transform := camera_pivot.global_transform.affine_inverse() * target.global_transform
	var grip_point := target_transform * grip
	grip_point.z = minf(grip_point.z, -MIN_VIEW_DISTANCE)
	var in_root := global_transform.affine_inverse() * _skeleton.global_transform
	var authored_grip := in_root * _skeleton.get_bone_global_pose(_weapon_bone)
	if not grip_point.is_finite() or not authored_grip.origin.is_finite():
		return
	var expected := Transform3D(target_transform.basis.orthonormalized(), grip_point)
	var authored_frame := Transform3D(authored_grip.basis.orthonormalized(), authored_grip.origin)
	transform = expected * authored_frame.inverse()


func _place_support_hand(clip: StringName, phase: float) -> void:
	if _upper_l < 0 or _lower_l < 0 or _hand_l < 0 or _left_grip == null:
		return
	# No meio da troca, a mão deliberadamente sai do guarda-mão; o clipe
	# original faz a mão nova voltar no final. Isso evita pinçar no ar.
	var influence := smoothstep(0.48, 0.97, phase) if clip == EQUIP else 1.0
	var target := _left_grip.global_position
	if clip == RELOAD:
		var take := smoothstep(0.02, 0.12, phase) * (1.0 - smoothstep(0.74, 0.97, phase))
		var mag_local := Vector3(-0.025, -0.18, -0.11)
		if _magazine != null:
			# Alguns modelos OBJ têm origem no corpo da arma e só deslocam
			# o carregador ao animar; o offset vem do animador, não da origem.
			mag_local += _weapon.get_view_model_animator().get_magazine_offset()
		else:
			mag_local.y -= 0.12 * sin(PI * phase)
		target = target.lerp(_model.to_global(mag_local), take)
	if influence <= 0.0:
		return
	_left_arm_ik(_skeleton.to_local(target), influence)


## IK de 2 ossos, preservando comprimentos e o plano do cotovelo do clipe.
func _left_arm_ik(palm_target: Vector3, weight: float) -> void:
	var shoulder := _skeleton.get_bone_global_pose(_upper_l)
	var elbow := _skeleton.get_bone_global_pose(_lower_l)
	var wrist := _skeleton.get_bone_global_pose(_hand_l)
	var upper_len := shoulder.origin.distance_to(elbow.origin)
	var lower_len := elbow.origin.distance_to(wrist.origin)
	if minf(upper_len, lower_len) < 0.01:
		return
	var wrist_target := wrist.origin.lerp(palm_target - wrist.basis * LEFT_PALM, weight)
	var along := wrist_target - shoulder.origin
	var axis := along.normalized()
	if axis.is_zero_approx():
		return
	var distance := clampf(along.length(), absf(upper_len - lower_len) + 0.004, upper_len + lower_len - 0.004)
	var bend := elbow.origin - shoulder.origin
	var outward := (bend - axis * bend.dot(axis)).normalized()
	if outward.is_zero_approx():
		outward = axis.cross(Vector3.UP).normalized()
	if outward.is_zero_approx():
		return
	var projected := (upper_len * upper_len - lower_len * lower_len + distance * distance) / (2.0 * distance)
	var height := sqrt(maxf(upper_len * upper_len - projected * projected, 0.0))
	var desired_elbow := shoulder.origin + axis * projected + outward * height
	var desired_wrist := shoulder.origin + axis * distance
	var held_wrist_basis := wrist.basis
	var upper_turn := _shortest_rotation(elbow.origin - shoulder.origin, desired_elbow - shoulder.origin)
	_set_support_rotation(_upper_l, Basis(upper_turn) * shoulder.basis)
	elbow = _skeleton.get_bone_global_pose(_lower_l)
	wrist = _skeleton.get_bone_global_pose(_hand_l)
	var lower_turn := _shortest_rotation(wrist.origin - elbow.origin, desired_wrist - elbow.origin)
	_set_support_rotation(_lower_l, Basis(lower_turn) * elbow.basis)
	_set_support_rotation(_hand_l, held_wrist_basis)


## Só altera rotação local: escala e comprimentos da malha vêm do clipe.
func _set_support_rotation(bone: int, skeleton_basis: Basis) -> void:
	var parent := _skeleton.get_bone_parent(bone)
	var parent_basis := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	var local := (parent_basis.transposed() * skeleton_basis).orthonormalized().get_rotation_quaternion()
	if local.is_finite():
		_skeleton.set_bone_pose_rotation(bone, local.normalized())


## Evita eixo quase nulo quando os dois vetores apontam em sentidos opostos.
static func _shortest_rotation(from: Vector3, to: Vector3) -> Quaternion:
	if not from.is_finite() or not to.is_finite() or from.is_zero_approx() or to.is_zero_approx():
		return Quaternion.IDENTITY
	var a := from.normalized()
	var b := to.normalized()
	var dot := clampf(a.dot(b), -1.0, 1.0)
	if dot > 0.99999:
		return Quaternion.IDENTITY
	if dot < -0.99999:
		var reference := Vector3.UP if absf(a.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		return Quaternion(a.cross(reference).normalized(), PI)
	return Quaternion(a, b)
