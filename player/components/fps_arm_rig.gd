class_name FpsArmRig
extends Node3D
## Apresentação local, sem hitbox e sem autoridade sobre munição ou dano.
## A prévia R216 usa as mangas e luvas da personagem no mesmo rig
## e nos mesmos clipes do viewmodel. Os eventos e tempos são do mesmo WeaponController que
## controla a arma: a recarga visual não consegue inventar outro relógio.

const ARMS := preload("res://assets/models/characters/nova_fp_arms.glb")
const R216_ARMS := preload("res://assets/models/characters/nova_r217_fps.glb")
const R216_FINISH := preload("res://characters/r217_showcase_materials.gd")
const VORTICE_CONTACT := preload("res://characters/vortice_contact.gd")
const DRIVE_MOTION := preload("res://characters/drive_fp_motion.res")
const IDLE := &"fp_idle"
const FIRE := &"fp_fire"
const RELOAD := &"fp_reload"
const EQUIP := &"fp_equip"
const SPRINT := &"fp_sprint"
const MELEE := &"fp_melee"
const RIGHT_PALM := Vector3(0.0, 0.05, -0.030)
const LEFT_PALM := Vector3(0.0, 0.05, -0.026)
const MIN_VIEW_DISTANCE := 0.14

# Da passada para a parada, a manga não deve aparecer de repente no meio da tela.
const RUN_ANCHOR_RESPONSE := 18.0

var _body: Node
var _uses_r216_mesh: bool = false
var _run_anchor := 0.0
var _weapon: WeaponController
var _katana: PlayerKatana
var _rig: CameraRig
var _skeleton: Skeleton3D
var _animation: AnimationPlayer
var _weapon_bone := -1
var _upper_l := -1
var _lower_l := -1
var _hand_l := -1
var _upper_r := -1
var _lower_r := -1
var _hand_r := -1
var _is_sidearm := false
var _support_thumb: Array[int] = []
var _phase := 0.0
var _fire_age := INF
var _model: Node3D
var _right_grip: Node3D
var _left_grip: Node3D
var _magazine: Node3D
var _support_bones: Array[int] = []
var _uncorrected_support: Array[Quaternion] = []
var _mantle_digits: Array[int] = []
var _mantle_hidden: Dictionary = {}
var _mantle_weapon: Node3D
var _mantle_blade: Node3D


func bind(weapon: WeaponController, katana: PlayerKatana, rig: CameraRig, r216_palette := false) -> void:
	_uses_r216_mesh = r216_palette
	_weapon = weapon
	_katana = katana
	_rig = rig
	_body = rig.get_parent()
	# Câmera, arma/recuo e carregador atualizam antes da correção das mãos.
	process_priority = 30
	var arms := (R216_ARMS if r216_palette else ARMS).instantiate() as Node3D
	arms.name = &"Arms"
	add_child(arms)
	if r216_palette:
		R216_FINISH.apply_to(arms)
		# Cover the exposed wrist in the first-person presentation so that the
		# cuff reads as a continuous glove during aiming and reload.
		for mesh in arms.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh == null:
				continue
			for surface in mesh.mesh.get_surface_count():
				var material: Material = mesh.mesh.surface_get_material(surface)
				if material != null and material.resource_name == "Pele":
					var glove := StandardMaterial3D.new()
					glove.albedo_color = Color(0.075, 0.08, 0.09)
					glove.roughness = 0.85
					mesh.set_surface_override_material(surface, glove)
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
	if r216_palette:
		var clips := _animation.get_animation_library(&"").duplicate() as AnimationLibrary
		_animation.remove_animation_library(&"")
		_animation.add_animation_library(&"", clips)
		for key in [&"fire", &"equip", &"reload"]:
			var name_in_rig := StringName("fp_" + str(key))
			clips.remove_animation(name_in_rig)
			clips.add_animation(name_in_rig, DRIVE_MOTION.get_animation(key))
		clips.add_animation(&"fp_reload_empty", DRIVE_MOTION.get_animation(&"empty"))
	_weapon_bone = _skeleton.find_bone(&"fp_weapon")
	_upper_l = _skeleton.find_bone(&"upperarm.L")
	_lower_l = _skeleton.find_bone(&"forearm.L")
	_hand_l = _skeleton.find_bone(&"hand.L")
	_upper_r = _skeleton.find_bone(&"upperarm.R")
	_lower_r = _skeleton.find_bone(&"forearm.R")
	_hand_r = _skeleton.find_bone(&"hand.R")
	if mini(_upper_l, mini(_lower_l, _hand_l)) >= 0:
		_support_bones = [_upper_l, _lower_l, _hand_l]
	if mini(_upper_r, mini(_lower_r, _hand_r)) >= 0:
		_support_bones.append_array([_upper_r, _lower_r, _hand_r])
	for bone_name in [&"thumb.01.L", &"thumb.02.L"]:
		var thumb_bone := _skeleton.find_bone(bone_name)
		if thumb_bone >= 0:
			_support_thumb.append(thumb_bone)
			_support_bones.append(thumb_bone)
	for side: String in ["L", "R"]:
		for digit: String in ["thumb", "index", "middle", "ring", "pinky"]:
			for joint: int in [1, 2]:
				var index := _skeleton.find_bone("%s.0%d.%s" % [digit, joint, side])
				if index >= 0:
					_mantle_digits.append(index)
					if index not in _support_bones:
						_support_bones.append(index)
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
	if _animation != null and _animation.current_animation == "fp_reload_empty":
		return RELOAD
	return _animation.current_animation if _animation != null else &""


func get_clip_position() -> float:
	return _animation.current_animation_position if _animation != null else 0.0


func _on_equip(definition: WeaponDefinition) -> void:
	_is_sidearm = definition != null and definition.weapon_category == WeaponDefinition.Category.SIDEARM
	_model = _weapon.get_view_model()
	_right_grip = _model.get_node_or_null(^"GripRight") as Node3D if _model != null else null
	_left_grip = _model.get_node_or_null(^"GripLeft") as Node3D if _model != null else null
	_magazine = _model.get_node_or_null(^"Magazine") as Node3D if _model != null else null
	_fire_age = INF


func _on_shot(_origin: Vector3, _end: Vector3, _did_hit: bool) -> void:
	_fire_age = 0.0


func _process(delta: float) -> void:
	if _rig.perspective == CameraRig.Perspective.THIRD_PERSON and _weapon.is_third_person():
		_restore_mantle_layers()
		hide()
		return
	var blade := _katana.get_fps_blade()
	var mantle := -1.0
	if is_instance_valid(_body) and _body.has_method(&"get_mantle_animation_progress"):
		mantle = float(_body.call(&"get_mantle_animation_progress"))
	if mantle >= 0.0 and mantle < 0.78:
		show()
		_pose_mantle(mantle, blade)
		return
	_restore_mantle_layers()
	visible = (is_instance_valid(_model) and _model.is_visible_in_tree()) or (blade != null and blade.is_visible_in_tree())
	if not visible:
		return

	_fire_age += delta
	_phase = fposmod(_phase + delta * (1.25 if _rig.is_ground_sprinting() else 0.55), 1.0)
	var clip := IDLE
	var time := _phase
	var punch := -1.0
	if is_instance_valid(_body) and _body.has_method(&"get_punch_animation_progress"):
		punch = float(_body.call(&"get_punch_animation_progress"))
	if blade != null and blade.is_visible_in_tree():
		clip = MELEE
		time = _katana.get_swing_progress() if _katana.is_swinging() else 0.20
	elif punch >= 0.0:
		clip = MELEE
		time = punch
	elif mantle >= 0.78:
		clip = EQUIP
		time = inverse_lerp(0.78, 1.0, mantle)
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
	_run_anchor = lerpf(_run_anchor, 1.0 if clip == SPRINT else 0.0, 1.0 - exp(-RUN_ANCHOR_RESPONSE * delta))
	_sample(clip, time)

	# O osso fp_weapon foi produzido com o mesmo eixo dos modelos de arma.
	# Alinhar este osso (e não arrastar a arma para a mão) mantém miras,
	# posição do cano, partículas e traços compatíveis com o sistema existente.
	if blade != null and blade.is_visible_in_tree():
		_pose_katana(blade, time)
	else:
		_fit_to(_model, _right_grip.position if _right_grip != null else Vector3(0.0, -0.09, 0.04))
		if punch < 0.0:
			_place_support_hand(clip, time)
		else:
			# O encaixe da mão direita fica com a arma; não prender o punho
			# esquerdo ao guarda-mão durante o golpe do clipe fp_melee.
			_pass_punch_back_to_grip(time)


## Physical ledge contact comes from the player, not from the weapon. Keep camera
## hands close enough to read even with a very wide fisheye or a head pitched away.
func _pose_mantle(phase: float, blade: Node3D) -> void:
	if not is_same(_mantle_weapon, _model) or not is_same(_mantle_blade, blade):
		_restore_mantle_layers()
		_mantle_weapon = _model
		_mantle_blade = blade
		_hide_mantle_geometry(_model)
		_hide_mantle_geometry(blade)
	if mini(_upper_l, mini(_lower_l, _hand_l)) < 0 or mini(_upper_r, mini(_lower_r, _hand_r)) < 0:
		return
	_run_anchor = 0.0
	_sample(IDLE, 0.0)
	transform = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.015, -0.022))
	var center := Vector3(0.0, -0.20, -0.47)
	var right := Vector3.RIGHT
	# The idle component intentionally has no contact. Do not project its inactive
	# zero position into a forced pose (e.g. a preview or a late frame).
	if is_instance_valid(_body) and _body.has_method(&"get_mantle_animation_progress") \
			and _body.has_method(&"get_mantle_visual_contact") and _body.has_method(&"get_mantle_visual_right") \
			and float(_body.call(&"get_mantle_animation_progress")) >= 0.0:
		center = to_local(_body.call(&"get_mantle_visual_contact") as Vector3)
		var tangent: Vector3 = _body.call(&"get_mantle_visual_right")
		right = (global_basis.inverse() * tangent).normalized()
		if right.length_squared() < 0.5:
			right = Vector3.RIGHT
	center = center.clamp(Vector3(-0.12, -0.28, -0.62), Vector3(0.12, 0.13, -0.40))
	# Stay readable when the head is up or the ledge is right against the lens.
	center.y = maxf(center.y, center.z * 0.47)
	# Approach, catch and push down. Near release the hands follow the edge
	# below the image before the firearm rises with its normal equip animation.
	var reach := smoothstep(0.0, 0.11, phase)
	var release := smoothstep(0.44, 0.78, phase)
	center += Vector3(0.0, -0.16 * (1.0 - reach) - 0.20 * release, 0.10 * (1.0 - reach))
	var forward := Vector3.FORWARD - right * Vector3.FORWARD.dot(right)
	if forward.length_squared() < 0.1:
		forward = Vector3.FORWARD
	var finger_dir := (forward.normalized() + Vector3.UP * 0.14).normalized()
	var across := (right - finger_dir * right.dot(finger_dir)).normalized()
	if across.length_squared() < 0.1:
		across = Vector3.RIGHT
	var wrist := Basis(across, finger_dir, across.cross(finger_dir)).orthonormalized()
	var rig_basis := _skeleton.global_basis.inverse() * global_basis
	var orientation := (rig_basis * wrist).orthonormalized()
	var left_goal := _skeleton.to_local(to_global(center - right * (0.14 + 0.035 * release)))
	var right_goal := _skeleton.to_local(to_global(center + right * (0.14 + 0.035 * release)))
	_solve_arm(_upper_l, _lower_l, _hand_l, left_goal, LEFT_PALM, orientation, 1.0, Vector3(-0.55, -1, 0))
	_solve_arm(_upper_r, _lower_r, _hand_r, right_goal, RIGHT_PALM, orientation, 1.0, Vector3(0.55, -1, 0))
	var hook := deg_to_rad(-9.0 - 29.0 * reach * (1.0 - release))
	for i in _mantle_digits.size():
		_skeleton.set_bone_pose_rotation(_mantle_digits[i], Quaternion(Vector3.RIGHT, hook * (0.72 if i % 2 == 0 else 1.0)))


func _hide_mantle_geometry(model: Node3D) -> void:
	if not is_instance_valid(model):
		return
	var meshes := model.find_children("*", "GeometryInstance3D", true, false)
	if model is GeometryInstance3D:
		meshes.append(model)
	for mesh: GeometryInstance3D in meshes:
		if not _mantle_hidden.has(mesh):
			_mantle_hidden[mesh] = mesh.layers
			mesh.layers = 0


func _restore_mantle_layers() -> void:
	for mesh: Variant in _mantle_hidden.keys():
		if is_instance_valid(mesh):
			mesh.layers = int(_mantle_hidden[mesh])
	_mantle_hidden.clear()
	_mantle_weapon = null
	_mantle_blade = null


func _sample(clip: StringName, phase: float) -> void:
	# O importador descarta canais constantes. Retirar a correção anterior antes
	# de amostrar impede que um canal ausente herde a IK do quadro anterior.
	for i in _uncorrected_support.size():
		_skeleton.set_bone_pose_rotation(_support_bones[i], _uncorrected_support[i])
	_uncorrected_support.clear()
	var name_to_play := clip if _animation.has_animation(clip) else IDLE
	if clip == RELOAD and _uses_r216_mesh and _weapon.magazine == 0:
		name_to_play = &"fp_reload_empty"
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
	var free_rig := expected * authored_frame.inverse()
	# Rotacionar os dois braços junto com a arma na corrida expõe a tampa
	# da manga esquerda diante da câmera. Na corrida, fixe a raiz do rig:
	# o ombro fica no quadro da câmera e só punho/cotovelo seguem a pega.
	if _run_anchor < 0.002 or mini(_upper_r, mini(_lower_r, _hand_r)) < 0:
		transform = free_rig
		return
	transform = free_rig.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.018, 0.018)), _run_anchor)
	var authored_wrist := _skeleton.get_bone_global_pose(_hand_r)
	var authored_socket := _skeleton.get_bone_global_pose(_weapon_bone)
	var target_local := _skeleton.to_local(camera_pivot.to_global(grip_point))
	var target_basis := _skeleton.global_basis.orthonormalized().inverse() * target.global_basis.orthonormalized()
	var aligned_wrist := (target_basis * authored_socket.basis.orthonormalized().inverse() * authored_wrist.basis).orthonormalized()
	_solve_arm(_upper_r, _lower_r, _hand_r, target_local, authored_wrist.affine_inverse() * authored_socket.origin, aligned_wrist, 1.0, Vector3(0.45, -1.0, 0.0) * _run_anchor)


func _pass_punch_back_to_grip(phase: float) -> void:
	if _left_grip == null or mini(_upper_l, mini(_lower_l, _hand_l)) < 0:
		return
	var handoff := 1.0 - smoothstep(0.0, 0.12, phase) + smoothstep(0.78, 1.0, phase)
	var wrist_basis := _skeleton.get_bone_global_pose(_hand_l).basis.orthonormalized()
	_solve_arm(_upper_l, _lower_l, _hand_l, _skeleton.to_local(_left_grip.global_position), LEFT_PALM, wrist_basis, handoff)


func _place_support_hand(clip: StringName, phase: float) -> void:
	if _upper_l < 0 or _lower_l < 0 or _hand_l < 0 or _left_grip == null:
		return
	# No meio da troca, a mão deliberadamente sai do guarda-mão; o clipe
	# original faz a mão nova voltar no final. Isso evita pinçar no ar.
	var influence := smoothstep(0.48, 0.97, phase) if clip == EQUIP else 1.0
	var target := _left_grip.global_position
	# The Vórtice carries its own support, cell and index markers.
	if _uses_r216_mesh and _weapon.definition != null and _weapon.definition.id == &"nemesis_vortex":
		var support := _model.get_node_or_null("R216_LeftSupport") as Node3D
		var cell_hold := _model.get_node_or_null("Magazine/R216_CellHold") as Node3D
		var index := _model.get_node_or_null("R216_RightIndex") as Node3D
		if support != null and cell_hold != null and index != null and influence > 0.0:
			var rel := phase if clip == RELOAD else -1.0
			var cell_rest := Transform3D(Basis.IDENTITY, Vector3(0.0, -0.078, -0.078))
			var seat := _weapon.definition.reload_insert_fraction
			var grip := VORTICE_CONTACT.contact_frame(_model.global_transform,support.transform,cell_hold.transform,cell_rest,rel,seat)
			VORTICE_CONTACT.solve_left(_skeleton,true,grip,influence,rel,seat)
			VORTICE_CONTACT.apply_cell_contact(_skeleton,true,_model.global_transform,cell_hold,cell_rest,rel,seat)
			var recoil := clampf(1.0-_fire_age/.15,0.0,1.0)
			VORTICE_CONTACT.guide_index(_skeleton,index.to_global(Vector3(0.,-.003*recoil,.001*recoil)),recoil)
		return
	var compact_weight := 1.0 if _is_sidearm else 0.0
	if clip == RELOAD:
		var take := smoothstep(0.02, 0.12, phase) * (1.0 - smoothstep(0.74, 0.97, phase))
		var mag_local := Vector3(-0.025, -0.18, -0.11)
		if _is_sidearm:
			mag_local = _model.to_local(_left_grip.global_position) + Vector3(0.012, -0.055, 0.025)
			compact_weight *= 1.0 - take
		if _magazine != null:
			# Alguns modelos OBJ têm origem no corpo da arma e só deslocam
			# o carregador ao animar; o offset vem do animador, não da origem.
			mag_local += _weapon.get_view_model_animator().get_magazine_offset()
		else:
			mag_local.y -= 0.12 * sin(PI * phase)
		target = target.lerp(_model.to_global(mag_local), take)
	if influence <= 0.0:
		return
	var wrist_basis := _skeleton.get_bone_global_pose(_hand_l).basis.orthonormalized()
	if compact_weight > 0.0:
		var gun_basis := _skeleton.global_basis.orthonormalized().inverse() * _model.global_basis.orthonormalized()
		# Palma contra a lateral da mão principal em vez da pose sob o fuzil.
		var fingers := Vector3(0.0, -0.35, -0.94).normalized()
		var back := Vector3.LEFT
		var support := gun_basis * Basis(fingers.cross(back), fingers, back)
		wrist_basis = wrist_basis.slerp(support, 0.80 * compact_weight * influence)
		# Dobra adicional nos eixos locais da luva, para o polegar não
		# apontar para cima pela pose original de suporte do fuzil.
		for bone: int in _support_thumb:
			var pose := _skeleton.get_bone_pose_rotation(bone)
			var curl := Quaternion(Vector3.RIGHT, deg_to_rad(-21.0 * compact_weight * influence))
			_skeleton.set_bone_pose_rotation(bone, (pose * curl).normalized())
	_solve_arm(_upper_l, _lower_l, _hand_l, _skeleton.to_local(target), LEFT_PALM, wrist_basis, influence, Vector3(-0.48, -1.0, 0.0) * _run_anchor)


func _pose_katana(blade: Node3D, phase: float) -> void:
	# Raiz no referencial da câmera, não na rotação da lâmina. Ombros e
	# antebraços mantêm a trajetória do clipe mesmo quando o corte gira.
	transform = Transform3D.IDENTITY
	if _katana.is_dagger_active():
		# The FPS-only shoulder follows the lunge. IK still locks the palm
		# to the blade with the original upper/forearm lengths.
		position.z = -0.13 * _katana.get_dagger_extension()
	if _hand_r < 0 or _upper_r < 0 or _lower_r < 0:
		return
	var hand := _skeleton.get_bone_global_pose(_hand_r)
	var handle := (_skeleton.global_basis.orthonormalized().inverse() * blade.global_basis.orthonormalized()) * Vector3.FORWARD
	var across := handle.normalized()
	var fingers := hand.basis.y - across * hand.basis.y.dot(across)
	if fingers.length_squared() < 0.01:
		fingers = hand.basis.z.cross(across)
	fingers = fingers.normalized()
	var grip_basis := Basis(across, fingers, across.cross(fingers)).orthonormalized()
	var wrist_basis := hand.basis.orthonormalized().slerp(grip_basis, 0.82)
	_solve_arm(_upper_r, _lower_r, _hand_r, _skeleton.to_local(blade.global_position), RIGHT_PALM, wrist_basis, 1.0)
	hand = _skeleton.get_bone_global_pose(_hand_r)
	blade.global_position = _skeleton.to_global(hand * RIGHT_PALM)
	if _hand_l >= 0 and _upper_l >= 0 and _lower_l >= 0:
		var guard := _skeleton.get_bone_global_pose(_hand_l).basis.orthonormalized()
		var lift := sin(PI * phase)
		var ready := Vector3(-0.29, -0.52 + 0.14 * lift, -0.38)
		if _katana.is_dagger_active():
			ready = Vector3(-0.32, -0.44 + 0.07 * lift, -0.36 - 0.04 * lift)
		_solve_arm(_upper_l, _lower_l, _hand_l, _skeleton.to_local(to_global(ready)), LEFT_PALM, guard, 0.9)


## IK de 2 ossos, preservando comprimentos e o plano do cotovelo do clipe.
func _solve_arm(upper: int, lower: int, hand: int, palm_target: Vector3, palm_offset: Vector3, wrist_basis: Basis, weight: float, elbow_bias := Vector3.ZERO) -> void:
	var shoulder := _skeleton.get_bone_global_pose(upper)
	var elbow := _skeleton.get_bone_global_pose(lower)
	var wrist := _skeleton.get_bone_global_pose(hand)
	var upper_len := shoulder.origin.distance_to(elbow.origin)
	var lower_len := elbow.origin.distance_to(wrist.origin)
	if minf(upper_len, lower_len) < 0.01:
		return
	var wrist_target := wrist.origin.lerp(palm_target - wrist_basis * palm_offset, weight)
	var along := wrist_target - shoulder.origin
	var axis := along.normalized()
	if axis.is_zero_approx():
		return
	var distance := clampf(along.length(), absf(upper_len - lower_len) + 0.004, upper_len + lower_len - 0.004)
	var bend := (elbow.origin - shoulder.origin).normalized() + elbow_bias
	var outward := (bend - axis * bend.dot(axis)).normalized()
	if outward.is_zero_approx():
		outward = axis.cross(Vector3.UP).normalized()
	if outward.is_zero_approx():
		return
	var projected := (upper_len * upper_len - lower_len * lower_len + distance * distance) / (2.0 * distance)
	var height := sqrt(maxf(upper_len * upper_len - projected * projected, 0.0))
	var desired_elbow := shoulder.origin + axis * projected + outward * height
	var desired_wrist := shoulder.origin + axis * distance
	var upper_turn := _shortest_rotation(elbow.origin - shoulder.origin, desired_elbow - shoulder.origin)
	_set_support_rotation(upper, Basis(upper_turn) * shoulder.basis)
	elbow = _skeleton.get_bone_global_pose(lower)
	wrist = _skeleton.get_bone_global_pose(hand)
	var lower_turn := _shortest_rotation(wrist.origin - elbow.origin, desired_wrist - elbow.origin)
	_set_support_rotation(lower, Basis(lower_turn) * elbow.basis)
	_set_support_rotation(hand, wrist_basis)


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

