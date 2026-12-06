extends TestCase

const HERO := preload("res://assets/models/characters/nova_protagonist.glb")

func test_atelie_keeps_original_rig_and_separate_skinning() -> void:
	var visual := CharacterVisual.new()
	visual.model_scene = HERO
	add_node(visual)
	var skeleton := visual.get_skeleton()
	var animation := visual.get_animation_player()
	check(skeleton != null and animation != null, "esqueleto e animação do protagonista presentes")
	if skeleton == null or animation == null:
		return
	check_eq(skeleton.get_bone_count(), 32, "mesmas juntas")
	check_eq(animation.get_animation_list().size(), 11, "mesmos clipes")
	check(visual.get_triangle_count() > 20500 and visual.get_triangle_count() <= 22000, "orçamento do modelo completo")
	var animated_bones := [&"upper_arm.R", &"forearm.R", &"thigh.L", &"shin.L", &"foot.L", &"head"]
	for action: StringName in [&"walk", &"run", &"aim", &"reload"]:
		if not animation.has_animation(action):
			check(false, "clip ausente: %s" % action)
			continue
		animation.play(action)
		animation.advance(animation.get_animation(action).length * 0.42)
		skeleton.force_update_all_bone_transforms()
		for name: StringName in animated_bones:
			var bone := skeleton.find_bone(name)
			assert(bone >= 0)
			var pos := skeleton.get_bone_global_pose(bone)
			check(pos.origin.is_finite() and pos.basis.is_finite() and pos.basis.determinant() > 0.0,
				"transformação válida em %s / %s" % [action, name])
	animation.stop()

func test_atelie_cape_uses_woven_map_and_keeps_original_anchors() -> void:
	var model := HERO.instantiate() as Node3D
	add_node(model)
	var cape := model.find_child("Cape", true, false) as MeshInstance3D
	check(cape != null and cape.skin != null, "capa continua conectada ao rig")
	if cape == null or cape.skin == null:
		return
	var material := cape.get_active_material(0) as StandardMaterial3D
	check(material != null and material.normal_enabled, "tecido com normal")
	if material == null:
		return
	check(material.normal_texture != null and material.normal_texture.resource_path.ends_with("atelier_cape_normal.png"),
		"trama de tecido nova aplicada no modelo")
	check(cape.get_aabb().position.y < 0.25 and cape.get_aabb().size.x > 0.7,
		"silhueta longa preservada depois das pregas")

func test_atelie_armor_has_no_cross_limb_skin_weights() -> void:
	var visual := CharacterVisual.new()
	visual.model_scene = HERO
	add_node(visual)
	var eligible_bones := {
		&"Belt": ["hips"],
		&"Legs": ["hips", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R"],
		&"Torso": ["hips", "spine", "chest"],
		&"Arms": ["shoulder.L", "shoulder.R", "upper_arm.L", "upper_arm.R", "forearm.L",
			"forearm.R", "hand.L", "hand.R"],
	}
	for mesh: MeshInstance3D in visual.get_meshes():
		if not eligible_bones.has(mesh.name):
			continue
		var found_invalid := 0
		var influences := 0
		var arrays := mesh.mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for index in bones.size():
			if weights[index] < 0.001:
				continue
			influences += 1
			var name := String(mesh.skin.get_bind_name(bones[index]))
			if not eligible_bones[mesh.name].has(name):
				found_invalid += 1
		check(influences > 0, "influências importadas em %s" % mesh.name)
		check_eq(found_invalid, 0, "nenhum osso incompatível em %s" % mesh.name)
