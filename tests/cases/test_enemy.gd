extends TestCase
## Testes do inimigo básico e do spawner: percepção, perseguição, ataque,
## dano recebido, morte, patrulha e reaparecimento.

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const SPAWNER_SCRIPT := preload("res://enemies/enemy_spawner.gd")
const GROUND_Y := 0.05


func _make_dummy_player(position: Vector3) -> Node3D:
	var dummy := Node3D.new()
	dummy.add_to_group(&"player")
	dummy.position = position
	var health := HealthComponent.new()
	health.max_health = 100.0
	dummy.add_child(health)
	add_node(dummy)
	return dummy


## Cria chão e um inimigo (com ajustes na definição) na origem.
func _spawn_enemy(overrides: Dictionary = {}) -> Enemy:
	add_node(make_floor())
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.position = Vector3(0.0, GROUND_Y, 0.0)
	add_node(enemy)
	var base := DataRegistry.get_definition(EnemyDefinition.CATEGORY, &"crawler") as EnemyDefinition
	var copy := base.duplicate() as EnemyDefinition
	for property: String in overrides:
		copy.set(property, overrides[property])
	enemy.apply_definition(copy)
	enemy.rng.seed = 7
	await wait_physics_frames(3)
	return enemy


func _health_of(node: Node) -> float:
	return HealthComponent.find_on(node).current_health


func test_definition_is_registered_and_valid() -> void:
	var definition := DataRegistry.get_definition(EnemyDefinition.CATEGORY, &"crawler") as EnemyDefinition
	check(definition != null, "o inimigo provisório está no DataRegistry")
	if definition != null:
		check_eq(definition.validate().size(), 0, "a definição é válida")
		check(definition.has_tag(&"placeholder"), "marcado como provisório")


func test_invalid_definition_reports_problems() -> void:
	var broken := EnemyDefinition.new()
	broken.id = &"broken"
	broken.detection_range = 5.0
	broken.attack_range = 6.0
	broken.lose_target_range = 3.0
	check(broken.validate().size() >= 2, "alcances incoerentes são apontados")


func test_applies_definition_to_health_and_group() -> void:
	var enemy := await _spawn_enemy()
	check_eq(enemy.get_health().max_health, 60.0, "vida vem da definição")
	check_eq(enemy.get_health().current_health, 60.0, "começa com vida cheia")
	check_eq(enemy.collision_layer, PhysicsLayers.ENEMIES, "está na camada de inimigos")
	check_eq(enemy.get_display_name(), "Rastreador", "nome exibido vem da definição")
	check(HealthComponent.find_on(enemy) == enemy.get_health(), "vida localizável por find_on")


func test_stays_idle_without_a_target() -> void:
	var enemy := await _spawn_enemy({"patrol_radius": 0.0})
	await wait_physics_frames(60)
	check_eq(enemy.state, Enemy.State.IDLE, "sem jogador, fica parado")
	check(enemy.is_on_floor(), "apoiado no chão")


func test_detects_player_in_range_and_chases() -> void:
	var player := _make_dummy_player(Vector3(8.0, 0.0, 0.0))
	var enemy := await _spawn_enemy({"patrol_radius": 0.0})
	var chasing := await wait_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 60)
	check(chasing, "percebe o jogador a 8 m e passa a perseguir")
	var distance_before := enemy.global_position.distance_to(player.global_position)
	await wait_physics_frames(30)
	var distance_after := enemy.global_position.distance_to(player.global_position)
	check(distance_after < distance_before - 1.0, "aproxima-se do jogador (%.1f -> %.1f)" % [distance_before, distance_after])
	var facing := -enemy.global_basis.z
	check(facing.dot(Vector3.RIGHT) > 0.9, "vira de frente para o jogador")


func test_ignores_player_out_of_detection_range() -> void:
	_make_dummy_player(Vector3(0.0, 0.0, -20.0))
	var enemy := await _spawn_enemy({"patrol_radius": 0.0})
	await wait_physics_frames(60)
	check_eq(enemy.state, Enemy.State.IDLE, "a 20 m (alcance 14) não percebe")


func test_wall_blocks_detection_until_removed() -> void:
	_make_dummy_player(Vector3(0.0, 0.0, -8.0))
	# A parede precisa existir (e estar no espaço físico) antes de o inimigo
	# fazer a primeira checagem de visão.
	var wall := make_block(Vector3(0.0, 1.5, -4.0), Vector3(8.0, 4.0, 0.5))
	add_node(wall)
	await wait_physics_frames(3)
	var enemy := await _spawn_enemy({"patrol_radius": 0.0})
	await wait_physics_frames(75)
	check_eq(enemy.state, Enemy.State.IDLE, "parede entre os dois: não vê o jogador")
	wall.queue_free()
	var chasing := await wait_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 90)
	check(chasing, "sem a parede, passa a perseguir")


func test_attack_hits_after_windup_and_respects_cooldown() -> void:
	var player := _make_dummy_player(Vector3(0.0, 0.0, -1.2))
	var enemy := await _spawn_enemy({"patrol_radius": 0.0, "attack_windup_seconds": 0.2,
		"attack_cooldown_seconds": 0.6, "attack_damage": 12.0})
	var attacking := await wait_until(func() -> bool: return enemy.state == Enemy.State.ATTACK, 30)
	check(attacking, "dentro do alcance, ataca")
	check_eq(_health_of(player), 100.0, "o golpe ainda não saiu durante o preparo")
	await wait_physics_frames(30)
	check_eq(_health_of(player), 88.0, "um golpe de 12 de dano depois do preparo")
	await wait_physics_frames(75)
	check(_health_of(player) <= 76.0, "novo golpe só depois da recuperação (vida %.0f)" % _health_of(player))
	check(_health_of(player) >= 64.0, "não golpeia a cada quadro (vida %.0f)" % _health_of(player))


func test_player_can_dodge_the_strike() -> void:
	var player := _make_dummy_player(Vector3(0.0, 0.0, -1.2))
	var enemy := await _spawn_enemy({"patrol_radius": 0.0, "attack_windup_seconds": 0.5})
	await wait_until(func() -> bool: return enemy.state == Enemy.State.ATTACK, 30)
	player.position = Vector3(0.0, 0.0, -6.0)
	await wait_physics_frames(45)
	check_eq(_health_of(player), 100.0, "quem se afasta durante o preparo não leva o golpe")


func test_does_not_attack_a_dead_player() -> void:
	var player := _make_dummy_player(Vector3(0.0, 0.0, -1.2))
	var enemy := await _spawn_enemy({"patrol_radius": 0.0})
	await wait_until(func() -> bool: return enemy.state == Enemy.State.ATTACK, 30)
	HealthComponent.find_on(player).apply_damage(DamageInfo.create(500.0))
	await wait_physics_frames(90)
	check(enemy.state == Enemy.State.IDLE or enemy.state == Enemy.State.PATROL, "perde o interesse em quem morreu")
	check_eq(_health_of(player), 0.0, "vida do jogador morto não muda")


func test_damage_from_afar_pulls_the_enemy_into_the_fight() -> void:
	var player := _make_dummy_player(Vector3(0.0, 0.0, -18.0))
	var enemy := await _spawn_enemy({"patrol_radius": 0.0})
	check_eq(enemy.state, Enemy.State.IDLE, "a 18 m ainda não percebeu")
	enemy.get_health().apply_damage(DamageInfo.create(10.0, player))
	check_eq(enemy.get_health().current_health, 50.0, "dano reduz a vida")
	check_eq(enemy.state, Enemy.State.CHASE, "levar dano faz o inimigo reagir")


func test_gives_up_when_player_is_too_far() -> void:
	var player := _make_dummy_player(Vector3(8.0, 0.0, 0.0))
	var enemy := await _spawn_enemy({"patrol_radius": 0.0})
	await wait_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 60)
	player.position = Vector3(60.0, 0.0, 0.0)
	await wait_physics_frames(10)
	check(enemy.state != Enemy.State.CHASE, "desiste da perseguição quando o jogador some de vista")


func test_dies_at_zero_health_and_cleans_up() -> void:
	var player := _make_dummy_player(Vector3(0.0, 0.0, -1.2))
	var enemy := await _spawn_enemy({"patrol_radius": 0.0})
	var deaths: Array[int] = [0]
	enemy.died.connect(func(_dead: Enemy) -> void: deaths[0] += 1)
	var killed_ids: Array[StringName] = []
	EventBus.enemy_killed.connect(func(enemy_id: StringName) -> void: killed_ids.append(enemy_id))
	enemy.get_health().apply_damage(DamageInfo.create(1000.0, player))
	check(enemy.is_dead(), "estado DEAD")
	check_eq(deaths[0], 1, "sinal died emitido uma vez")
	check(killed_ids.has(&"crawler"), "EventBus.enemy_killed com o id da definição")
	await wait_physics_frames(2)
	check_eq(enemy.collision_layer, 0, "sem colisão depois de morrer")
	var health_before := _health_of(player)
	await tree.create_timer(0.9).timeout
	check(not is_instance_valid(enemy), "o inimigo some depois do efeito de morte")
	check_eq(_health_of(player), health_before, "inimigo morto não ataca")


func test_patrols_around_home_without_wandering_off() -> void:
	var enemy := await _spawn_enemy({"patrol_radius": 4.0, "patrol_wait_seconds": 0.3})
	var home := enemy.global_position
	var farthest := 0.0
	var patrolled := false
	for _step in 40:
		await wait_physics_frames(10)
		farthest = maxf(farthest, enemy.global_position.distance_to(home))
		patrolled = patrolled or enemy.state == Enemy.State.PATROL
	check(patrolled, "entra em patrulha depois de esperar")
	check(farthest > 0.8, "sai do lugar (%.1f m)" % farthest)
	check(farthest < 4.0 + 1.0, "fica perto do ponto inicial (%.1f m)" % farthest)


func test_falls_and_lands_on_floor() -> void:
	add_node(make_floor())
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.position = Vector3(0.0, 3.0, 0.0)
	add_node(enemy)
	var landed := await wait_until(func() -> bool: return enemy.is_on_floor(), 120)
	check(landed, "cai e pousa no chão")
	check(enemy.global_position.y > -0.1, "não atravessa o chão")


func test_spawner_creates_and_respawns_enemy() -> void:
	add_node(make_floor())
	var holder := Node3D.new()
	add_node(holder)
	var spawner := Marker3D.new()
	spawner.set_script(SPAWNER_SCRIPT)
	spawner.position = Vector3(5.0, GROUND_Y, 5.0)
	spawner.set("respawn_delay_seconds", 0.5)
	holder.add_child(spawner)
	await wait_physics_frames(5)
	var first := spawner.get("enemy") as Enemy
	check(first != null, "o spawner cria o inimigo")
	if first == null:
		return
	check(first.get_parent() == holder, "o inimigo nasce ao lado do spawner")
	check_near(first.global_position.x, 5.0, 0.2, "nasce na posição do spawner")
	first.get_health().apply_damage(DamageInfo.create(1000.0))
	await tree.create_timer(1.3).timeout
	var second := spawner.get("enemy") as Enemy
	check(second != null and second != first, "um novo inimigo reaparece depois do atraso")
	check(second != null and not second.is_dead(), "o novo inimigo está vivo")
