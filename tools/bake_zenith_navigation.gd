extends SceneTree
## Regenera a navegação estática da Arena Zênite a partir das colisões reais:
## godot --headless --path . --script res://tools/bake_zenith_navigation.gd
const SOURCE := "res://world/arena/nova_arena.tscn"
const DESTINATION := "res://world/arena/zenith_enemy_navigation.tres"


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var arena := (load(SOURCE) as PackedScene).instantiate()
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.22
	mesh.cell_height = 0.12
	mesh.agent_radius = 0.66
	mesh.agent_height = 1.92
	mesh.agent_max_climb = 0.24
	mesh.agent_max_slope = 42.0
	mesh.region_min_size = 1.0
	# As passarelas acionáveis ficam dentro do volume, mas não os topos
	# isolados de pilares, paredes ou degraus aéreos exclusivos do jogador.
	mesh.filter_baking_aabb = AABB(Vector3(-32.1, -1.2, -32.1), Vector3(64.2, 4.3, 64.2))
	var source := NavigationMeshSourceGeometryData3D.new()
	for candidate: Node in arena.get_node("Props").get_children():
		if not candidate is StaticBody3D or not (candidate.collision_layer & 1):
			continue
		for shape: Node in candidate.get_children():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is BoxShape3D:
				continue
			var box := BoxMesh.new()
			box.size = (shape.shape as BoxShape3D).size
			source.add_mesh_array(box.get_mesh_arrays(), candidate.transform * shape.transform)
	arena.free()
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	if mesh.get_polygon_count() <= 20:
		push_error("Navegação da Arena Zênite vazia ou incompleta")
		quit(1)
		return
	print("ZÊNITE NAV: %d polígonos de colisão" % mesh.get_polygon_count())
	quit(ResourceSaver.save(mesh, DESTINATION))
