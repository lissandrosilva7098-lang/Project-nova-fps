class_name AuroraEnemyMotion
extends RefCounted
## Clipes feitos para os esqueletos já fornecidos pelo pacote Aurora.
## A biblioteca importada não é modificada. As novas curvas são compartilhadas
## por variante, enquanto cada AnimationPlayer mantém seu próprio estado.

const STRIKE_TIME := 0.43
const HIT_RECOIL := [0.0, 1.0, -0.30, 0.0]
const DEATH_RECOIL := [0.0, 0.64, 1.0, 1.36]
const CYCLOP_BONES: PackedStringArray = ["Root", "Spine_1", "Spine_2", "Spine_3", "Spine_4", "Spine_5", "Spine_6", "Eye"]
const SCOLITEX_EXTRA: PackedStringArray = [
	"Neck", "Head", "ClawBig_1.L", "ClawBig_1.R", "ClawBig_2.L", "ClawBig_2.R",
	"ClawBig2_1.L", "ClawBig2_1.R", "ClawBig2_2.L", "ClawBig2_2.R",
	"ClawSmall_1.L", "ClawSmall_1.R", "ClawSmall2_1.L", "ClawSmall2_1.R",
]

static var _libraries: Dictionary[StringName, AnimationLibrary] = {}


## `true` só para as criaturas cujo movimento agora é animado pelo esqueleto.
static func install(visual: CharacterVisual, variant: StringName) -> bool:
	if variant not in [&"cyclop", &"scolitex", &"wolf"] or visual.model_scene == null:
		return false
	if visual.model_scene.resource_path != ("res://assets/models/enemies/aurora/%s.glb" % variant):
		return false
	var player := visual.get_animation_player()
	if player == null or not player.has_animation_library(&""):
		return false
	if variant == &"wolf":
		_install_wolf(visual, player)
		return false
	var skeleton := visual.get_skeleton()
	if skeleton == null:
		return false
	if not _libraries.has(variant):
		var animation_root := player.get_node_or_null(player.root_node)
		if animation_root == null:
			return false
		var library := _copy_library(player)
		_alias_idle(library)
		var enemy_space := visual.get_parent() as Node3D
		# O nó visual pode estar girado 180°: defina o bote na direção de
		# movimento do personagem (-Z), não na convenção do arquivo 3D.
		var parent_frame := enemy_space.global_transform if enemy_space != null else visual.global_transform
		var skin_local := parent_frame.affine_inverse() * skeleton.global_transform
		var skin_path := animation_root.get_path_to(skeleton)
		for clip: StringName in [&"walk", &"run", &"attack", &"hurt", &"hurt_heavy"]:
			if not library.has_animation(clip):
				library.add_animation(clip, _make_clip(clip, variant, skeleton, skin_path, skin_local))
		_libraries[variant] = library
	_replace_library(player, _libraries[variant])
	return true


static func _copy_library(player: AnimationPlayer) -> AnimationLibrary:
	var source := player.get_animation_library(&"")
	var target := AnimationLibrary.new()
	for clip: StringName in source.get_animation_list():
		target.add_animation(clip, source.get_animation(clip))
	return target


static func _replace_library(player: AnimationPlayer, library: AnimationLibrary) -> void:
	player.remove_animation_library(&"")
	player.add_animation_library(&"", library)


static func _alias_idle(library: AnimationLibrary) -> void:
	if library.has_animation(&"idle"):
		return
	for source: StringName in library.get_animation_list():
		if str(source).to_lower().contains("idle"):
			var loop := library.get_animation(source).duplicate() as Animation
			loop.loop_mode = Animation.LOOP_LINEAR
			library.add_animation(&"idle", loop)
			return


static func _make_clip(clip: StringName, variant: StringName, skeleton: Skeleton3D,
		skin_path: NodePath, skin_local: Transform3D) -> Animation:
	var sculpted := Animation.new()
	var is_scolitex := variant == &"scolitex"
	var repeating := clip in [&"walk", &"run"]
	match clip:
		&"walk":
			sculpted.length = 0.94 if is_scolitex else 1.08
		&"run":
			sculpted.length = 0.66 if is_scolitex else 0.76
		&"attack":
			sculpted.length = 0.86
		&"hurt":
			sculpted.length = 0.27
		_:
			sculpted.length = 0.57
	sculpted.loop_mode = Animation.LOOP_LINEAR if repeating else Animation.LOOP_NONE
	var times: PackedFloat32Array
	if repeating:
		times = PackedFloat32Array()
		for step in 13:
			times.append(sculpted.length * step / 12.0)
	elif clip == &"attack":
		# STRIKE_TIME é exatamente o pico do bote; a IA ajusta a reprodução à preparação.
		times = PackedFloat32Array([0.0, 0.14, 0.31, STRIKE_TIME, 0.52, 0.68, sculpted.length])
	elif clip == &"hurt":
		times = PackedFloat32Array([0.0, 0.065, 0.14, sculpted.length])
	else:
		times = PackedFloat32Array([0.0, 0.12, 0.34, sculpted.length])
	var bones := CYCLOP_BONES.duplicate()
	if is_scolitex:
		bones.append_array(SCOLITEX_EXTRA)
	for bone_name: String in bones:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var path := NodePath("%s:%s" % [str(skin_path), bone_name])
		var rest := skeleton.get_bone_rest(bone)
		var to_bone := (skin_local.basis * skeleton.get_bone_global_rest(bone).basis).orthonormalized().inverse()
		var track := sculpted.add_track(Animation.TYPE_ROTATION_3D)
		sculpted.track_set_path(track, path)
		sculpted.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
		var rest_rotation := rest.basis.get_rotation_quaternion()
		for frame in times.size():
			var radians := _pose_angles(bone_name, clip, is_scolitex, frame, times[frame] / sculpted.length) * (PI / 180.0)
			var delta := Quaternion(to_bone.x, radians.x) * Quaternion(to_bone.y, radians.y) * Quaternion(to_bone.z, radians.z)
			sculpted.rotation_track_insert_key(track, times[frame], (rest_rotation * delta).normalized())
		if bone_name == "Root":
			var position_track := sculpted.add_track(Animation.TYPE_POSITION_3D)
			sculpted.track_set_path(position_track, path)
			sculpted.track_set_interpolation_type(position_track, Animation.INTERPOLATION_CUBIC)
			var parent := skeleton.get_bone_parent(bone)
			var parent_basis := skin_local.basis
			if parent >= 0:
				parent_basis *= skeleton.get_bone_global_rest(parent).basis
			var to_parent := parent_basis.inverse()
			for frame in times.size():
				var offset := _root_offset(clip, is_scolitex, frame, times[frame] / sculpted.length)
				sculpted.position_track_insert_key(position_track, times[frame], rest.origin + to_parent * offset)
	return sculpted


static func _pose_angles(bone: String, clip: StringName, is_scolitex: bool, frame: int, fraction: float) -> Vector3:
	var segment := int(bone.get_slice("_", 1)) if bone.begins_with("Spine_") else 0
	var side := 1.0 if bone.ends_with(".L") else -1.0
	var claw_root := bone.contains("_1.")
	var front := not bone.contains("Big2") and not bone.contains("Small2")
	if clip in [&"walk", &"run"]:
		var phase := TAU * fraction
		var fast := clip == &"run"
		var stride := 1.45 if fast else 1.0
		if bone.begins_with("Claw"):
			var leg_phase := phase + (0.0 if front else PI) + (0.0 if side > 0.0 else PI)
			var swing := sin(leg_phase)
			var lift := maxf(0.0, cos(leg_phase))
			if claw_root:
				return Vector3(-27.0 * swing, 8.0 * side * swing, 10.0 * side * lift) * stride
			return Vector3(-23.0 * lift + 6.0 * sin(leg_phase - 0.8), 0.0, -5.0 * side * lift) * stride
		if segment > 0:
			var wave := sin(phase - float(segment) * 0.76)
			return Vector3(5.0 * sin(phase * 2.0 - float(segment) * 0.8),
				wave * (3.2 if is_scolitex else 7.8), wave * 3.4) * stride
		if bone in ["Head", "Eye", "Neck"]:
			return Vector3(-3.0 * sin(phase * 2.0), -4.5 * sin(phase), 3.0 * sin(phase)) * stride
		if bone == "Root":
			return Vector3((-9.0 if fast else -4.0) + 4.0 * cos(phase * 2.0), 0.0, 5.8 * sin(phase)) * stride
		return Vector3.ZERO

	if clip == &"attack":
		var arch: Array[float] = [0.0, 0.58, 1.0, -1.25, -0.62, 0.25, 0.0]
		var sweep := arch[frame]
		if bone == "Root":
			return Vector3(13.0 * sweep, 0.0, 0.0)
		if bone.begins_with("Claw"):
			var strength := 1.0 if front else 0.58
			return Vector3(30.0 * sweep, -side * 14.0 * sweep, side * 29.0 * sweep) * strength if claw_root \
				else Vector3(-34.0 * sweep * strength, 0.0, 0.0)
		if segment > 0:
			return Vector3(-9.0 * sweep * (0.5 + float(segment) * 0.12), 2.0 * sweep, 0.0)
		if bone in ["Head", "Eye", "Neck"]:
			return Vector3(19.0 * sweep, 0.0, 0.0)
		return Vector3.ZERO

	var impact: float = HIT_RECOIL[frame] if clip == &"hurt" else DEATH_RECOIL[frame]
	if bone == "Root":
		return Vector3(17.0 * impact, 5.0 * impact, -13.0 * impact)
	if bone.begins_with("Claw"):
		return Vector3(-21.0 * impact, 0.0, side * 18.0 * impact)
	if segment > 0 or bone in ["Head", "Eye", "Neck"]:
		return Vector3(8.0 * impact, -5.0 * impact, 5.0 * impact)
	return Vector3.ZERO


static func _root_offset(clip: StringName, is_scolitex: bool, frame: int, fraction: float) -> Vector3:
	if clip in [&"walk", &"run"]:
		var amp := 1.44 if clip == &"run" else 1.0
		var phase := TAU * fraction
		var rise := 0.034 if is_scolitex else 0.074
		return Vector3(sin(phase) * 0.033, rise * (0.60 - 0.40 * cos(phase * 2.0)), 0.0) * amp
	if clip == &"attack":
		var forward: Array[float] = [0.0, 0.017, 0.07, -0.18, -0.09, 0.03, 0.0]
		var height: Array[float] = [0.0, 0.017, 0.10, -0.04, -0.012, 0.03, 0.0]
		return Vector3(0.0, height[frame], forward[frame])
	if clip == &"hurt":
		var back: Array[float] = [0.0, 0.083, 0.02, 0.0]
		return Vector3(0.0, 0.0, back[frame])
	return Vector3(0.0, -0.44 * fraction, 0.14 * fraction)


static func _install_wolf(visual: CharacterVisual, player: AnimationPlayer) -> void:
	# Não há UV nem mapas no FBX de origem. Preservamos os metais e os clipes
	# adaptados; a projeção em espaço do objeto dá relevo sem editar a malha.
	if not _libraries.has(&"wolf"):
		var library := _copy_library(player)
		if not library.has_animation(&"hurt") and library.has_animation(&"hurt_heavy"):
			library.add_animation(&"hurt", library.get_animation(&"hurt_heavy"))
		_libraries[&"wolf"] = library
	_replace_library(player, _libraries[&"wolf"])
	var diffuse_path := "res://assets/thirdparty/orion/polyhaven/metal_plate_02_diff_1k.jpg"
	var normal_path := "res://assets/thirdparty/orion/polyhaven/metal_plate_02_nor_gl_1k.jpg"
	var channels_path := "res://assets/thirdparty/orion/polyhaven/metal_plate_02_arm_1k.jpg"
	if not ResourceLoader.exists(diffuse_path) or not ResourceLoader.exists(normal_path) or not ResourceLoader.exists(channels_path):
		return
	var diffuse := load(diffuse_path) as Texture2D
	var normals := load(normal_path) as Texture2D
	var channels := load(channels_path) as Texture2D
	for mesh: MeshInstance3D in visual.get_meshes():
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var metal := mesh.get_active_material(surface) as StandardMaterial3D
			if metal == null or metal.metallic < 0.5:
				continue
			metal.uv1_triplanar = true
			metal.uv1_triplanar_sharpness = 6.0
			metal.uv1_scale = Vector3.ONE * 1.25
			metal.albedo_texture = diffuse
			metal.normal_enabled = true
			metal.normal_texture = normals
			metal.normal_scale = 0.36
			metal.roughness_texture = channels
			metal.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			metal.metallic_texture = channels
			metal.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
