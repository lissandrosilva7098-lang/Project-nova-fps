extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")

func test_ferns_are_batched_cutout_and_set_off_the_trails() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(6)
	var decor := world.get_node("Vegetacao")
	var pockets := {}
	var cutout := false
	for child in decor.get_children():
		var view := child as MultiMeshInstance3D
		if view == null or not String(view.name).begins_with("SamambaiasEncosta"):
			continue
		var pocket := String(view.name).get_slice("_", 0)
		pockets[pocket] = view.multimesh.instance_count
		check(view.visibility_range_end <= 92.0 and view.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "custo visual limitado")
		var mesh := view.multimesh.mesh
		for i: int in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as StandardMaterial3D
			if mat != null:
				check(mat.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA, "sem blend por árvore")
				cutout = cutout or mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		for i: int in view.multimesh.instance_count:
			var pos: Vector3 = view.to_global(view.multimesh.get_instance_transform(i).origin)
			check(bool(world.call("_can_place_understory", Vector2(pos.x, pos.z))), "longe de corredores e sítios")
	check_eq(pockets.size(), 2, "dois grupos pequenos")
	var total := 0
	for n: int in pockets.values():
		total += n
	check(total >= 12 and total <= 16, "samambaias suficientes sem saturar a cena")
	check(cutout, "folhas recortadas por alfa")
