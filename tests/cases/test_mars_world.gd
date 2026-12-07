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


func test_mars_surface_finish_is_batched_and_pebbles_touch_real_floor() -> void:
	var world := MARS.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(4)
	var terrain := world.get_node("ArgyreTerrain")
	var scree := terrain.get_node_or_null("CascalhoDeEscoria")
	check(scree != null, "cascalho fino agrupado na bacia")
	if scree == null:
		return
	check(scree.get_child_count() <= 16, "até 16 lotes locais e descartáveis")
	var count := 0
	var space := world.get_world_3d().direct_space_state
	for child: MultiMeshInstance3D in scree.get_children():
		check(child.visibility_range_end <= 70.0 and child.multimesh.use_colors
			and child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "lote tem recorte e tintas")
		count += child.multimesh.instance_count
	check(count >= 460 and count <= 912, "escória suficiente e com orçamento: %d" % count)
	# Em headless, a API de MultiMesh não devolve de volta os transforms
	# escritos no renderer. Confira diretamente a função de assentamento
	# sobre o terreno de colisão, em pontos fracionários distantes da rota.
	var excluded: Array[RID] = []
	for piece: Node in terrain.get_children():
		if piece is StaticBody3D:
			excluded.append(piece.get_rid())
	var grounded := 0
	for z in range(-135,34,9):
		for x in range(-80,81,11):
			var coords := Vector2(x+.47,z+.23)
			var distance: float = world.call(&"_road_distance", coords)
			if distance < 3.0:
				continue
			var point: Vector3 = world.call(&"_surface_mesh_point",coords,-.055)
			var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * .24,
				point - Vector3.UP * .19, PhysicsLayers.WORLD, excluded)
			var contact := space.intersect_ray(ray)
			if not contact.is_empty() and absf(float(contact.position.y) - point.y - .055) < .035:
				grounded += 1
	check(grounded >= 210, "assentamento triangulado coincide com o chão em %d pontos" % grounded)
	var material := terrain.get_child(2).material_override as ShaderMaterial
	check(material != null and material.get_shader_parameter(&"rock_color") != null
		and material.get_shader_parameter(&"rock_normal") != null, "paredões usam difuso e normal reais")


func test_mars_player_can_walk_out_of_both_canyon_banks() -> void:
	var world := MARS.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(5)
	var roster := world.get_node_or_null("PatrulhasMarcianas")
	if roster != null:
		roster.queue_free()
	for cut: float in BASIN.CANYON_EGRESS:
		for bank: int in [-1,1]:
			var center := Vector2(BASIN.canyon_axis(cut),cut)
			var start: Vector3 = world.call(&"_surface_mesh_point",center,.15)
			var yaw := -PI*float(bank)*.5
			world.player.place_at_spawn(Transform3D(Basis(Vector3.UP,yaw),start))
			await wait_physics_frames(6)
			Input.action_press(InputActions.MOVE_FORWARD)
			await wait_physics_frames(182)
			release_all_input()
			var offset := (world.player.position.x - center.x)*bank
			check(offset > 11.0 and world.player.is_on_floor() and world.player.position.y > start.y + 1.75,
				"saída %.0f margem %d sem dar pulo: %s" % [cut,bank,world.player.position])
