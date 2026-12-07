extends TestCase

const MARS := preload("res://world/mars/mars.tscn")
const BASIN := preload("res://world/mars/mars_world.gd")


func test_mars_markers_and_connected_graded_routes() -> void:
	var world := MARS.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(5)
	check(world.get_node_or_null("FlightPad") is PlanetTravel, "Marte instala a nave e a viagem ao iniciar")
	for id: StringName in [&"landing", &"return_ship", &"ridge", &"relay", &"habitat", &"observatory", &"shelter"]:
		check(world.call(&"get_anchor", id) is Marker3D, "âncora disponível: %s" % id)
	var state := world.get_world_3d().direct_space_state
	var missing := 0
	var max_step := 0.0
	for route: Array[Vector2] in [BASIN.PATH_MAIN, BASIN.PATH_HAB, BASIN.PATH_SHELTER]:
		var previous := Vector3.INF
		for leg in route.size()-1:
			var a := route[leg]
			var b := route[leg+1]
			var samples := maxi(int(a.distance_to(b)), 1)
			for i in range(samples+1):
				var xz := a.lerp(b,float(i)/samples)
				var p: Vector3 = world.call(&"surface_point", xz)
				var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.0,p-Vector3.UP*2.0,PhysicsLayers.WORLD)
				var floor_hit := state.intersect_ray(ray)
				if floor_hit.is_empty():
					missing += 1
					continue
				var at: Vector3 = floor_hit.position
				if previous != Vector3.INF:
					max_step = maxf(max_step,absf(at.y-previous.y))
				previous = at
	check_eq(missing, 0, "todas as três rotas têm piso contínuo")
	check(max_step < 0.38, "a altura muda suavemente ao longo das rotas: %s" % max_step)


func test_mars_player_walks_up_observatory_ramp_without_jumping() -> void:
	var world := MARS.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(5)
	var roster := world.get_node_or_null("PatrulhasMarcianas")
	if roster != null:
		roster.queue_free()
	var player := world.player
	if player == null:
		check(false, "personagem nasceu no ponto de viagem")
		return
	var start: Vector3 = world.call(&"surface_point",Vector2(18,-103.7),0.16)
	player.place_at_spawn(Transform3D(Basis.IDENTITY,start))
	await wait_physics_frames(8)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(118)
	release_all_input()
	check(player.position.z < -110.85 and player.position.y > start.y + 0.84 and player.is_on_floor(),
		"personagem entrou no deck pela rampa, sem pulo: %s" % player.position)


func test_mars_player_crosses_both_pressure_hatches() -> void:
	var world := MARS.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(5)
	var roster := world.get_node_or_null("PatrulhasMarcianas")
	if roster != null:
		roster.queue_free()
	for entry: Vector3 in [Vector3(34,-60.35,-64.0),Vector3(49,-86.42,-90.0)]:
		var start: Vector3 = world.call(&"surface_point",Vector2(entry.x,entry.y),.16)
		world.player.place_at_spawn(Transform3D(Basis.IDENTITY,start))
		await wait_physics_frames(8)
		Input.action_press(InputActions.MOVE_FORWARD)
		await wait_physics_frames(78)
		release_all_input()
		check(world.player.position.z < entry.z and world.player.is_on_floor(), "cruzou a soleira sem pulo: %s" % world.player.position)
