extends TestCase

const NEMESIS := preload("res://weapons/models/nemesis_vortex_model.tscn")


func test_nemesis_geometry_preserves_the_first_person_asset_contract() -> void:
	var rifle := NEMESIS.instantiate() as Node3D
	add_node(rifle)
	check_eq((rifle.get_node(^"GripRight") as Marker3D).position, Vector3(0, -.105, .066), "empunhadura do gatilho preservada")
	check_eq((rifle.get_node(^"GripLeft") as Marker3D).position, Vector3(0, -.022, -.3), "apoio da mão preservado")
	check_eq((rifle.get_node(^"Muzzle") as Marker3D).position, Vector3(0, .02, -.572), "emissor preserva o ponto de efeitos")
	check_eq((rifle.get_node(^"Magazine") as Node3D).position, Vector3(0, -.078, -.078), "pivô da recarga preservado")
	var total := 0
	for key: String in ["Body", "Frame", "Stock", "Sight", "Barrel", "Magazine", "Grip", "Core", "Accent"]:
		var part := rifle.get_node(NodePath(key)) as MeshInstance3D
		check(part.mesh != null and part.mesh.get_surface_count() > 0, "%s tem geometria visual importada" % key)
		if part.mesh == null:
			continue
		for surface: int in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var elements: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var count := elements.size() if not elements.is_empty() else verts.size()
			total += int(float(count) / 3.0)
			check(count > 0, "%s não foi exportado como peça vazia" % key)
	check(total > 10000 and total < 14000, "detalhe de perto dentro do orçamento medido: %d faces triangulares" % total)


func test_readable_emblems_are_not_light_sources_or_new_attach_points() -> void:
	var rifle := NEMESIS.instantiate() as Node3D
	add_node(rifle)
	var panels := rifle.get_node_or_null(^"FieldTabs") as MeshInstance3D
	check(panels != null and panels.mesh != null, "rótulos cerâmicos modelados")
	if panels != null and panels.mesh != null:
		var material := panels.get_active_material(0) as StandardMaterial3D
		check(material != null and not material.emission_enabled, "marcas decorativas sem emissão")
		var arrays := panels.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var triangles := float(indices.size()) / 3.0
		check(triangles > 48.0 and triangles < 1000.0, "detalhe leve para o Android")
