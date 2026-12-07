extends TestCase

const OUTPOSTS := preload("res://world/spawn/planet_outposts.gd")
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const EARTH := preload("res://world/earth/earth_frontier.tscn")
const EARTH_ROSTER := preload("res://enemies/earth_patrol_roster.gd")
const MARS_ROSTER := preload("res://world/mars/mars_enemies.gd")

func _point(p: Vector2, offset: float) -> Vector3:
	return Vector3(p.x, offset, p.y)


func _inert_actor(id: StringName) -> Enemy:
	var actor := ENEMY_SCENE.instantiate() as Enemy
	actor.enemy_id = id
	actor.ready.connect(actor.set_physics_process.bind(false), CONNECT_ONE_SHOT)
	return actor


func test_proximity_and_cleared_slots_are_not_reseeded() -> void:
	add_node(make_floor(Vector2(300.0, 300.0)))
	var visitor := add_node(Node3D.new()) as Node3D
	var controller := OUTPOSTS.new()
	controller.configure(visitor, _point, _inert_actor, [])
	add_node(controller)
	controller.install_site(&"FixedPost", "Posto de teste", Vector2(90, 0), [
		[Vector2(90, 0), &"crawler"], [Vector2(92, -2), &"wolf"]
	], false, 0, 1)
	var base := controller.get_node(^"FixedPost")
	check(base.is_in_group(&"planet_enemy_outpost") and base.has_node(^"Instalacao"), "base física fixa")
	var structure := base.get_node(^"Instalacao")
	check(structure.has_node(^"ModuloMegaKit"), "guarnição contém malha do MegaKit")
	await wait_physics_frames(13)
	check(structure.find_children("*", "StaticBody3D", true, false).size() >= 4, "estruturas do posto têm colisões")
	var shells: Array[Node] = structure.find_children("*", "MeshInstance3D", false, false)
	check(shells.size() <= 5, "geometria estática fundida por material para Android")
	check_eq(controller.living_at(&"FixedPost").size(), 0, "nenhum ator distante")
	visitor.position.x = 54.0
	check(await wait_until(func() -> bool: return controller.living_at(&"FixedPost").size() == 2, 30),
		"dois slots carregam por proximidade")
	var first_actor: Enemy
	var second_point := Vector3.INF
	for actor: Enemy in controller.living_at(&"FixedPost"):
		if actor.enemy_id == &"crawler":
			first_actor = actor
		else:
			second_point = actor.global_position
	check(first_actor != null and second_point != Vector3.INF, "identidades distintas por slot")
	if first_actor == null or second_point == Vector3.INF:
		return
	check_near(second_point.x, 92.0, 0.02, "posição definida em vez de sorteada")
	var saved := PlayerData.progression_section.capture_state()
	var inventory := PlayerData.inventory.to_save_data()
	first_actor.get_health().apply_damage(DamageInfo.create(999.0))
	check(first_actor.is_dead(), "morte real sinaliza limpeza do slot")
	visitor.position.x = 30.0
	await wait_physics_frames(15)
	check_eq(controller.living_at(&"FixedPost").size(), 1, "guarda não some na faixa de histerese")
	visitor.position.x = 6.0
	check(await wait_until(func() -> bool: return controller.living_at(&"FixedPost").is_empty(), 28),
		"guarnição distante é descarregada")
	visitor.position.x = 54.0
	check(await wait_until(func() -> bool: return controller.living_at(&"FixedPost").size() == 1, 28),
		"só o ocupante sobrevivente retorna")
	await wait_physics_frames(30)
	var remaining := controller.living_at(&"FixedPost")
	check_eq(remaining.size(), 1, "slot derrotado continua vazio")
	if remaining.size() == 1:
		check_eq(remaining[0].enemy_id, &"wolf", "mesma identidade em nova aproximação")
		check_eq(remaining[0].global_position, second_point, "mesma saída, sem sorteio")
	PlayerData.inventory.load_save_data(inventory)
	PlayerData.progression_section.restore_state(saved, PlayerData.progression_section.get_section_version())


func test_density_cap_and_planet_rosters_are_distinct() -> void:
	add_node(make_floor(Vector2(300.0, 300.0)))
	var visitor := add_node(Node3D.new()) as Node3D
	var controller := OUTPOSTS.new()
	controller.configure(visitor, _point, _inert_actor, [])
	add_node(controller)
	for n in 4:
		var center := Vector2((n - 1.5) * 18.0, 23.0)
		var slots := []
		for i in 5:
			slots.append([center + Vector2((i - 2) * 2.2, -2.0), &"crawler"])
		controller.install_site(StringName("Base%d" % n), "Teste", center, slots, n > 1, n % 3, 0)
	await wait_physics_frames(120)
	var total := 0
	var distinct_sites := 0
	for n in 4:
		var site: Array[Enemy] = controller.living_at(StringName("Base%d" % n))
		total += site.size()
		distinct_sites += int(not site.is_empty())
	check_eq(total, OUTPOSTS.MAX_ACTIVE, "teto Android preservado com 20 slots ao redor")
	check(distinct_sites >= 3, "várias bases de fato ativas próximas")
	var allowance_mars := [MARS_ROSTER.VIGIA, MARS_ROSTER.SOWER, MARS_ROSTER.WITCH, MARS_ROSTER.BOUNTY, MARS_ROSTER.SCAVENGER]
	var unique_mars := {}
	for site: Array in MARS_ROSTER.ROSTER.values():
		var key := ""
		for slot: Array in site:
			check(slot[1] in allowance_mars, "base marciana só usa papéis marcianos")
			key += String(slot[1])
		unique_mars[key] = true
	check_eq(unique_mars.size(), MARS_ROSTER.ROSTER.size(), "as bases marcianas têm composições diferentes")
	var unique_earth := {}
	for site: Array in EARTH_ROSTER.ROSTER.values():
		var key := ""
		for slot: Array in site:
			check(slot[1] not in allowance_mars, "tipos marcianos não vazam para Terra")
			key += String(slot[1])
		unique_earth[key] = true
	check_eq(unique_earth.size(), EARTH_ROSTER.ROSTER.size(), "as bases terrestres têm composições diferentes")
	for path: String in MARS_ROSTER.model_paths():
		check(ResourceLoader.exists(path, "PackedScene"), "prepara a malha correta: %s" % path)


func test_earth_all_outposts_are_traversable_and_spawn_nearby() -> void:
	var world := add_node(EARTH.instantiate()) as WorldRoot
	await wait_physics_frames(15)
	var control: Node3D = world.get_node(^"PatrulhasLocais")
	check(world.player != null and control != null, "mapa real montou jogador e as bases")
	if world.player == null or control == null:
		return
	var hp := HealthComponent.find_on(world.player)
	hp.invulnerable = true
	for site: Node3D in control.get_children():
		check_eq(control.living_at(site.name).size(), 0, "base começa inativa no pouso: %s" % site.name)
	for site: Node3D in control.get_children():
		var center: Vector3 = site.global_position
		var pos: Vector3 = world.call(&"surface_point", Vector2(center.x + 16.0, center.z + 15.0), 0.17)
		world.player.place_at_spawn(Transform3D(Basis.IDENTITY, pos))
		var expected: int = control.capacity_at(site.name)
		check(await wait_until(func() -> bool:
			return control.living_at(site.name).size() == expected, 122), "todas as saídas livres: %s" % site.name)
		await wait_physics_frames(20)
		for actor: Enemy in control.living_at(site.name):
			check(actor.is_on_floor() and actor.position.length() < 14.0, "guarda apoiado na base: %s" % actor.name)
		world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 7, 111)))
		await wait_physics_frames(8)
