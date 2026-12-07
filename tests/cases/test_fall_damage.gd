extends TestCase

const ACTOR := preload("res://player/player.tscn")


func test_fall_damage_short_drop_and_double_jump_are_safe() -> void:
	add_node(make_floor())
	var player := add_node(ACTOR.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 3.0))
	var landed := await wait_until(func() -> bool: return player.is_on_floor(), 120)
	check(landed, "aterrissa da queda pequena pela física real")
	var health := HealthComponent.find_on(player)
	check_near(health.current_health, health.max_health, 0.01, "três metros não dão dano")
	if not landed:
		return
	Input.action_press(InputActions.JUMP)
	await wait_physics_frames(7)
	Input.action_release(InputActions.JUMP)
	await wait_physics_frames(10)
	check(not player.is_on_floor(), "primeiro salto sai do chão")
	Input.action_press(InputActions.JUMP)
	await wait_physics_frames(5)
	Input.action_release(InputActions.JUMP)
	check(not player.has_air_jump_charge(), "o salto usou o reforço")
	check(await wait_until(func() -> bool: return player.is_on_floor(), 180), "aterrissa após o salto duplo")
	check_near(health.current_health, health.max_health, 0.01, "salto duplo normal não pune o jogador")


func test_fall_damage_high_drop_hurts_once_on_landing() -> void:
	add_node(make_floor())
	var player := add_node(ACTOR.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 10.0))
	var health := HealthComponent.find_on(player)
	var impacts: Array[DamageInfo] = []
	health.damaged.connect(func(info: DamageInfo, _amount: float) -> void: impacts.append(info))
	await wait_physics_frames(25)
	check_eq(impacts.size(), 0, "a queda em si não dá dano aéreo")
	check(await wait_until(func() -> bool: return player.is_on_floor(), 135), "aterrissa da queda alta")
	check_eq(impacts.size(), 1, "registra um único impacto no chão")
	check(health.current_health < health.max_health and health.current_health > 0.0, "dez metros ferem sem matar")
	if not impacts.is_empty():
		check(impacts[0].source == null, "queda é dano ambiental")
		check(impacts[0].hit_normal.dot(Vector3.UP) > 0.98, "dano guarda a normal da aterrissagem")
	await wait_physics_frames(35)
	check_eq(impacts.size(), 1, "ficar no chão não reaplica dano")
