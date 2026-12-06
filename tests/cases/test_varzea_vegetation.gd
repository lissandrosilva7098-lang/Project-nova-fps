extends TestCase

const COVER := preload("res://world/earth/varzea_vegetation.gd")


func test_varzea_instanced_botany_keeps_routes_and_lod() -> void:
	var world := Node3D.new()
	add_node(world)
	var instance := COVER.new()
	var root := instance.install(world, func(p: Vector2) -> Vector3: return Vector3(p.x, 0.0, p.y))
	var near_count := 0
	var far_count := 0
	var reed_count := 0
	var clear := true
	for cell: Node in root.get_children():
		for p: Vector3 in cell.get_meta(&"sample_positions", PackedVector3Array()):
			clear = clear and COVER.can_plant(Vector2(p.x, p.z))
		for child: Node in cell.get_children():
			var batch := child as MultiMeshInstance3D
			if batch == null:
				continue
			var mesh := batch.multimesh.mesh as ArrayMesh
			check(mesh != null and mesh.surface_get_material(0) is ShaderMaterial,
				"folhas são malhas com material próprio")
			check(batch.visibility_range_end > batch.visibility_range_begin, "intervalo de visibilidade")
			match String(batch.name):
				"Samambaias":
					near_count += batch.multimesh.instance_count
				"Silhuetas":
					far_count += batch.multimesh.instance_count
					var detailed := cell.get_node("Samambaias") as MultiMeshInstance3D
					var detailed_mesh := detailed.multimesh.mesh as ArrayMesh
					check(mesh.surface_get_array_len(0) < detailed_mesh.surface_get_array_len(0), "LOD reduz folíolos")
				"Juncos":
					reed_count += batch.multimesh.instance_count
	check(near_count >= 80 and near_count == far_count and reed_count >= 25, "duas espécies em leitos coerentes")
	check(clear and not COVER.can_plant(Vector2(121, 43)) and not COVER.can_plant(Vector2(121, 11)),
		"folhas afastadas das duas rotas e das entradas")
	check(root.find_children("*", "CollisionObject3D", true, false).is_empty(), "não cria colisões")
