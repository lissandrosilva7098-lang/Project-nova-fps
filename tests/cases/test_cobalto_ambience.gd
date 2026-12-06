extends TestCase

const SITE := "res://world/earth/earth_frontier.tscn"
const SCENERY := ^"Instalacoes/VestigiosDoTerrapleno"


func test_ambience_is_batched_and_keeps_player_route_physical() -> void:
	var scene := load(SITE) as PackedScene
	var world := scene.instantiate() as Node3D
	add_node(world)
	await wait_physics_frames(4)
	var art := world.get_node_or_null(SCENERY) as Node3D
	check(art != null, "estruturas originais e calçada estão no mapa jogável")
	if art == null:
		return
	var views := art.find_children("*", "MeshInstance3D", true, false)
	check_eq(views.size(), 3, "só três malhas e materiais sem partículas ou luzes adicionais")
	check_eq(art.find_children("*", "StaticBody3D", true, false).size(), 3, "colisores simples só no anteparo")
	var triangles := 0
	for view: MeshInstance3D in views:
		check_eq(view.mesh.get_surface_count(), 1, "cada malha cabe em um lote opaco")
		triangles += int(view.mesh.surface_get_array_len(0) / 3.0)
		check(view.visibility_range_end <= 132.0, "culling por distância em todo o acréscimo")
	check(triangles >= 500 and triangles < 4800, "silhueta detalhada com orçamento fixo de triângulos")

	var slab := art.get_node(^"CalcadaQuebrada") as MeshInstance3D
	var pbr := slab.get_active_material(0) as StandardMaterial3D
	check(pbr != null and pbr.normal_texture != null and pbr.roughness_texture != null,
		"material fotográfico normal/roughness concreto CC0 na aproximação")
	var space := world.get_world_3d().direct_space_state
	for site: Vector2 in [Vector2(99, 24.4), Vector2(105, 25.4), Vector2(110.6, 29.2)]:
		var ground: Vector3 = world.call(&"surface_point", site)
		var walk := PhysicsRayQueryParameters3D.create(ground + Vector3.UP * 1.0,
			ground - Vector3.UP * 0.4, PhysicsLayers.WORLD)
		var hit := space.intersect_ray(walk)
		check(not hit.is_empty() and absf((hit.get("position", Vector3.ZERO) as Vector3).y - ground.y) < 0.025,
			"calçada não introduz degraus físicos em %s" % site)
	var wall: Vector3 = world.call(&"surface_point", Vector2(104.25, 34.50), 0.73)
	var through := PhysicsRayQueryParameters3D.create(wall - Vector3.RIGHT, wall + Vector3.RIGHT, PhysicsLayers.WORLD)
	var blocked := space.intersect_ray(through)
	check(not blocked.is_empty() and (blocked.get("collider") as Node).get_parent() == art,
		"só o anteparo visível realmente obstrui passagem")
