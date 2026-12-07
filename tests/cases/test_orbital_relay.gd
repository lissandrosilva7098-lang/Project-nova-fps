extends TestCase

func test_viktor_station_is_visible_in_isolated_orbital_shot() -> void:
	var travel := PlanetTravel.new()
	add_node(travel)
	var overlay := CanvasLayer.new()
	travel.add_child(overlay)
	travel.set("_overlay", overlay)
	var shot := travel.call("_make_space_ship") as SubViewportContainer
	check(shot != null, "tomada orbital real")
	if shot == null:
		return
	var viewport := shot.get_child(0) as SubViewport
	var relay := viewport.get_node_or_null("OrbitalRelayBackdrop") as Node3D
	check(relay != null and viewport.own_world_3d, "estação isolada do cenário jogável")
	if relay == null:
		return
	var camera := viewport.get_camera_3d()
	check(camera != null and camera.is_position_in_frustum(relay.global_position), "estação dentro do quadro")
	check(relay.find_children("*", "CollisionShape3D", true, false).is_empty(), "sem colisores de jogo")
	var meshes := relay.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(), "arquitetura original visível")
	var tris := 0
	var with_maps := false
	for item: MeshInstance3D in meshes:
		for i: int in item.mesh.get_surface_count():
			tris += item.mesh.surface_get_array_index_len(i) / 3
			var m := item.mesh.surface_get_material(i) as StandardMaterial3D
			with_maps = with_maps or (m != null and m.albedo_texture != null and m.normal_texture != null)
	check(tris > 500 and tris < 6000, "triângulos limitados na tomada")
	check(with_maps, "albedo e normal originais")
