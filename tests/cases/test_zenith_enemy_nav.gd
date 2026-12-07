extends TestCase

const ARENA := "res://world/arena/nova_arena.tscn"


func test_zenith_enemy_routes_around_a_real_pillar() -> void:
	var scene := load(ARENA) as PackedScene
	var arena := add_node(scene.instantiate()) as WorldRoot
	await wait_physics_frames(12)
	var spawner := arena.get_node("Enemies/Spawner1") as EnemySpawner
	var patrol := spawner.enemy
	check(patrol != null, "inimigo original da Arena foi gerado")
	if patrol == null:
		return
	for candidate: Node in arena.get_node("Enemies").get_children():
		if candidate is Enemy and candidate != patrol:
			candidate.set_physics_process(false)
	patrol.set_physics_process(false)
	var pillar := arena.get_node("Props/PillarMid") as StaticBody3D
	var center := pillar.global_position
	var spawning := Vector3(center.x - 3.7, 0.08, center.z)
	var finish := Vector3(center.x + 3.7, 0.08, center.z)
	patrol.global_position = spawning
	arena.player.global_position = finish
	patrol.set_target(arena.player)
	patrol.get_health().apply_damage(DamageInfo.create(1.0, arena.player, patrol.global_position + Vector3.UP))
	patrol.set_physics_process(true)
	var crossed := false
	var went_around := false
	for i in 205:
		await tree.physics_frame
		var at := patrol.global_position
		if absf(at.x - center.x) < 0.74:
			went_around = went_around or absf(at.z - center.z) >= 1.03
		check(at.y >= -0.055, "origem da cápsula acima do piso durante a perseguição")
		if at.x > center.x + 1.35:
			crossed = true
			break
	check(crossed, "alcança o lado oposto do pilar real")
	check(went_around, "contorna o pilar em vez de cruzar seu volume")
	check(patrol.state == Enemy.State.CHASE or patrol.state == Enemy.State.ATTACK, "continua seguindo o último contato")


func test_zenith_spawn_finds_ground_and_moves_out_of_blocked_marker() -> void:
	var scene := load(ARENA) as PackedScene
	var arena := add_node(scene.instantiate()) as WorldRoot
	await wait_physics_frames(14)
	var group := arena.get_node("Enemies")
	for i in 5:
		var spawner := group.get_node("Spawner%d" % i) as EnemySpawner
		var patrol := spawner.enemy
		check(patrol != null and patrol.is_on_floor() and patrol.global_position.y >= -0.05,
			"spawner original %d nasce acima e se apoia no piso" % i)
	var extra := EnemySpawner.new()
	extra.spawn_on_ready = false
	extra.enemy_id = &"crawler"
	var pillar := arena.get_node("Props/PillarNE") as StaticBody3D
	group.add_child(extra)
	extra.global_position = Vector3(pillar.global_position.x, -0.25, pillar.global_position.z)
	var shifted := extra.spawn()
	check(shifted != null, "encontra espaço válido perto de marcador obstruído")
	if shifted != null:
		check(shifted.global_position.distance_to(extra.global_position) >= 1.2,
			"novo inimigo não nasce no centro do pilar")
		await wait_physics_frames(10)
		check(shifted.is_on_floor() and shifted.global_position.y >= -0.05, "vira um corpo apoiado no piso")


func test_zenith_ground_clearance_preserves_real_collision_foot() -> void:
	var scene := load(ARENA) as PackedScene
	var arena := add_node(scene.instantiate()) as WorldRoot
	await wait_physics_frames(14)
	var wolf := (arena.get_node("Enemies/Spawner4") as EnemySpawner).enemy
	check(wolf != null, "Lobo da Arena está carregado")
	if wolf == null:
		return
	var model := wolf.get_node("Model") as CharacterVisual
	var capsule := wolf.get_node("CollisionShape") as CollisionShape3D
	var shape := capsule.shape as CapsuleShape3D
	check_near(capsule.position.y - shape.height * 0.5, 0.0, 0.001,
		"cápsula continua alinhada com os pés")
	wolf.set_target(null)
	wolf._set_state(Enemy.State.PATROL)
	var walk_destination := wolf.global_position + Vector3.RIGHT * 16.0
	wolf.set("_patrol_point", walk_destination)
	wolf.set("_patrol_time", 4.0)
	await wait_physics_frames(26)
	check_eq(model.get_current_animation(), &"walk", "teste usa o clipe real de marcha")
	check(model.position.y > 0.135, "elevação visual compensa a passada que penetrava o piso")
	check(wolf.is_on_floor() and wolf.global_position.y < 0.06, "colisão não flutua junto com a malha")
