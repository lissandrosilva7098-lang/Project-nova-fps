extends TestCase
## Meridiano e Caldeira recebem malhas próprias, sem retocar números de combate.

const R7 := preload("res://weapons/models/meridian_model.tscn")
const M6 := preload("res://weapons/models/caldera_model.tscn")


func test_playable_longarm_meshes_keep_sight_and_hand_markers() -> void:
	var models: Array[PackedScene] = [R7, M6]
	for scene: PackedScene in models:
		var model := scene.instantiate() as Node3D
		add_node(model)
		var magazine := model.get_node_or_null("Magazine") as Node3D
		check(magazine != null and magazine.position.y < -0.07, "carregador direto e encaixado")
		check(model.get_node("GripRight") is Marker3D and model.get_node("GripLeft") is Marker3D,
			"marcadores originais para as duas mãos")
		check_eq((model.get_node("SightAnchor") as Marker3D).position, Vector3(0, 0.112, -0.075),
			"janela óptica alinhada ao ADS")
		var expected_muzzle := -0.96 if scene == R7 else -0.73
		check_near((model.get_node("Muzzle") as Marker3D).position.z, expected_muzzle, 0.001,
			"origem de disparo foi preservada")
		var body_tri := _triangles_under(model.get_node("Core"))
		check(body_tri > 4200 and body_tri < 13500, "silhueta detalhada com orçamento mobile")
		if magazine != null:
			check(_triangles_under(magazine) > 200, "carregador tem geometria independente")


func test_longarm_reload_moves_and_restores_artist_magazine() -> void:
	for id: StringName in [&"meridian", &"caldera"]:
		var def := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		check(def != null, "arma existente ainda registrada")
		if def == null:
			continue
		var shooter := CharacterBody3D.new()
		add_node(shooter)
		var camera := Camera3D.new()
		shooter.add_child(camera)
		var socket := Node3D.new()
		camera.add_child(socket)
		var weapon := WeaponController.new()
		shooter.add_child(weapon)
		weapon.setup(shooter, camera, socket)
		weapon.equip(def)
		var animator := weapon.get_view_model_animator()
		var magazine := weapon.get_view_model().get_node("Magazine") as Node3D
		var rest := magazine.transform
		check(animator.has_magazine(), "animador liga Magazine da nova arte")
		weapon.magazine = 2
		check(weapon.request_reload(), "recarrega com munição disponível")
		await wait_until(func() -> bool: return weapon.get_reload_progress() >= 0.24, 240)
		check(magazine.transform != rest, "carregador sai da arma na recarga")
		await wait_until(func() -> bool: return not weapon.is_reloading(), 240)
		check(magazine.visible and magazine.transform.is_equal_approx(rest), "retorna visível ao encaixe")


func _triangles_under(node: Node) -> int:
	var all: Array[Node] = [node]
	all.append_array(node.find_children("*", "MeshInstance3D", true, false))
	var tris := 0
	for part: Node in all:
		if part is MeshInstance3D and part.mesh is ArrayMesh:
			var mesh := part.mesh as ArrayMesh
			for i: int in mesh.get_surface_count():
				tris += int(mesh.surface_get_array_index_len(i) / 3.0)
	return tris


func test_rendered_optical_centers_are_open() -> void:
	for scene: PackedScene in [R7, M6]:
		var model := scene.instantiate() as Node3D
		add_node(model)
		var sight := model.get_node("SightAnchor") as Marker3D
		var p := sight.global_position
		var near := p + Vector3.BACK * 0.095
		var far := p + Vector3.FORWARD * 0.245
		var body := model.get_node("Core")
		var hits: int = 0
		for candidate: Node in body.find_children("*", "MeshInstance3D", true, false):
			var mesh := candidate as MeshInstance3D
			for surface: int in mesh.mesh.get_surface_count():
				var arrays := mesh.mesh.surface_get_arrays(surface)
				var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
				var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
				for i: int in range(0, indices.size(), 3):
					var a := mesh.global_transform * vertices[indices[i]]
					var b := mesh.global_transform * vertices[indices[i + 1]]
					var c := mesh.global_transform * vertices[indices[i + 2]]
					if Geometry3D.segment_intersects_triangle(near, far, a, b, c) != null:
						hits += 1
		check_eq(hits, 0, "a linha central do ADS atravessa a mira sem colidir com sua geometria")
