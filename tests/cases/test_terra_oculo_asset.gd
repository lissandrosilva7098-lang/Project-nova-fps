extends TestCase

const SHOWCASE := preload("res://scenes/showcase/terra_oculo_showcase.tscn")

func test_oculo_has_rig_pbr_and_real_idle_and_evasion() -> void:
	var showcase := SHOWCASE.instantiate() as Node3D
	add_node(showcase)
	showcase.set_process(false)
	var drone := showcase.get_node("Oculo")
	var players := drone.find_children("*", "AnimationPlayer", true, false)
	var rigs := drone.find_children("*", "Skeleton3D", true, false)
	var meshes := drone.find_children("*", "MeshInstance3D", true, false)
	check_eq(players.size(), 1, "animação original integrada")
	check_eq(rigs.size(), 1, "esqueleto importado")
	check(not meshes.is_empty(), "geometria real integrada")
	if players.is_empty() or rigs.is_empty() or meshes.is_empty():
		return
	var ap := players[0] as AnimationPlayer
	var rig := rigs[0] as Skeleton3D
	var body := meshes[0] as MeshInstance3D
	var material := body.get_active_material(0) as StandardMaterial3D
	check(rig.get_bone_count() >= 6 and body.skin != null, "pesos e ossos reais")
	check(material != null and material.albedo_texture != null and material.normal_texture != null
		and material.roughness_texture != null and material.emission_texture != null, "PBR completo sem dependência externa")
	for clip: StringName in [&"idle", &"scan", &"evade", &"charge", &"pulse", &"hurt"]:
		check(ap.has_animation(clip), "clipe importado: " + String(clip))
	for clip: StringName in [&"idle", &"evade"]:
		if not ap.has_animation(clip):
			continue
		ap.play(clip)
		ap.seek(0.0, true)
		rig.force_update_all_bone_transforms()
		var poses: Array[Transform3D] = []
		for i: int in rig.get_bone_count():
			poses.append(rig.get_bone_global_pose(i))
		ap.seek(ap.get_animation(clip).length * 0.43, true)
		rig.force_update_all_bone_transforms()
		var animated := false
		for i: int in rig.get_bone_count():
			var pose := rig.get_bone_global_pose(i)
			animated = animated or not poses[i].is_equal_approx(pose)
			check(pose.is_finite() and pose.origin.length() < 6.0, "sem pose inválida ou escala explodida")
		check(animated, "movimento real no esqueleto: " + String(clip))
