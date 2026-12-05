extends TestCase
## Exercita cena, malha/colisões, entrada e pontos consumidos pelas atividades.

const EARTH := preload("res://world/earth/earth_frontier.tscn")
const ROUTES: Array[Vector2] = [
	Vector2(0, 111), Vector2(-6, 81), Vector2(-23, 59), Vector2(-27, 34),
	Vector2(-49, 12), Vector2(-58, -13), Vector2(-66, -44),
	Vector2(-59, -70), Vector2(-46, -89), Vector2(16, 9), Vector2(65, 0),
	Vector2(84, -18), Vector2(91, -35), Vector2(91, -52), Vector2(91, -65),
]


func test_earth_landing_routes_and_activities() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(6)
	check(is_instance_valid(world.player), "a Terra usa o personagem e a entrada de mundo padrão")
	var spawn := world.get_node_or_null("EarthLandfall") as SpawnPoint
	check(is_instance_valid(spawn), "ponto de chegada explícito")
	if spawn == null or world.player == null:
		return
	check_eq(spawn.spawn_id, &"earth_landfall", "id de viagem")
	check(world.player.global_position.distance_to(spawn.global_position) < 2.0, "jogador na área de pouso")
	check_eq(world.get_node("Terrain").get_child_count(), 36, "36 células de terreno contíguas")
	var state := world.get_world_3d().direct_space_state
	for p: Vector2 in ROUTES:
		var origin: Vector3 = world.call(&"surface_point", p, 0.0)
		var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 2.4,
			origin - Vector3.UP * 1.3, PhysicsLayers.WORLD)
		var hit := state.intersect_ray(query)
		check(not hit.is_empty(), "colisão contínua no percurso em %s" % p)
	var secret := world.call(&"get_anchor", &"objective_find") as Marker3D
	var approach := world.call(&"get_anchor", &"lab_surface") as Marker3D
	check(secret != null and approach != null and secret.position.y < approach.position.y - 1.0,
		"segredo do Arquivo abaixo do nível de entrada")
	for id: StringName in [&"campaign", &"eliminate", &"investigate", &"recover", &"defend", &"destroy",
			&"find", &"objective_recover", &"return_ship", &"campaign_combat", &"defense_zone", &"relay_target"]:
		check(world.call(&"get_anchor", id) is Marker3D, "marcador real: %s" % id)
	check_eq(world.get_node("PatrulhasLocais").get_child_count(), 9, "patrulhas instanciam inimigos do jogo")


func test_walk_into_underground_archive() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(8)
	if world.player == null:
		check(false, "jogador necessário para caminhar no arquivo")
		return
	var start: Vector3 = world.call(&"surface_point", Vector2(91, -36), 0.09)
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, start))
	await wait_physics_frames(12)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(285)
	release_all_input()
	var arrived := world.player.global_position
	check(arrived.z < -53.0, "entrou a pé sob a cobertura (%s)" % arrived)
	check(arrived.y < start.y - 2.0, "entrada desce mais de dois metros")
	check(world.player.is_on_floor(), "entrada não atravessa buraco nem despenca")


func test_earth_imported_vegetation_is_instanced() -> void:
	check(ResourceLoader.exists("res://assets/earth/tree_small_02.glb", "PackedScene"),
		"árvore fornecida e preparada para a cena")
	var world := EARTH.instantiate()
	add_node(world)
	await wait_physics_frames(2)
	var batches: int = 0
	var tree_instances: int = 0
	for node: Node in world.get_node("Vegetacao").find_children("*", "MultiMeshInstance3D", true, false):
		if not String(node.name).begins_with("Arvores"):
			continue
		var batch := node as MultiMeshInstance3D
		if batch != null and batch.multimesh != null:
			batches += 1
			tree_instances += batch.multimesh.instance_count
	check(batches > 12 and tree_instances > 180, "floresta real agrupada em lotes por célula")
