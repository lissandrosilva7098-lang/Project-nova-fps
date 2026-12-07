extends TestCase

const CRAWLER := preload("res://enemies/enemy.tscn")


func test_combat_curve_preserves_early_game_and_caps_late_game() -> void:
	check_near(EnemyCombatProfile.health_factor(1), 1.0, 0.001, "vida base no nível 1")
	check_near(EnemyCombatProfile.damage_factor(1), 1.0, 0.001, "dano base no nível 1")
	check_near(EnemyCombatProfile.recovery_factor(1), 1.0, 0.001, "recuperação base no nível 1")
	for level: int in range(2, EnemyCombatProfile.MAX_LEVEL + 1):
		check(EnemyCombatProfile.health_factor(level) > EnemyCombatProfile.health_factor(level - 1),
			"vida avança a cada nível")
		check(EnemyCombatProfile.damage_factor(level) > EnemyCombatProfile.damage_factor(level - 1),
			"dano avança a cada nível")
		check(EnemyCombatProfile.recovery_factor(level) < EnemyCombatProfile.recovery_factor(level - 1),
			"recuperação encurta sem mexer no aviso")
	check_near(EnemyCombatProfile.health_factor(99), 1.418, 0.001, "vida limitada ao nível 20")
	check_near(EnemyCombatProfile.damage_factor(99), 1.57, 0.001, "dano limitado ao nível 20")
	check_near(EnemyCombatProfile.recovery_factor(99), 0.772, 0.001, "recuperação limitada ao nível 20")


func test_spawn_samples_player_level_without_mutating_the_enemy_definition() -> void:
	var saved := PlayerData.progression_section.capture_state()
	add_node(make_floor())
	PlayerData.progression.set_total_xp(0)
	var low := CRAWLER.instantiate() as Enemy
	add_node(low)
	var authored := low.definition
	var base_hp := authored.max_health
	var base_damage := authored.attack_damage
	PlayerData.progression.set_total_xp(PlayerProgression.total_xp_for_level(11))
	var high := CRAWLER.instantiate() as Enemy
	high.position = Vector3(6, 0.05, 0)
	add_node(high)
	check_eq(low.get_combat_level(), 1, "inimigo já presente não muda no meio da luta")
	check_eq(high.get_combat_level(), 11, "novo inimigo recebe o nível do jogador")
	check_near(low.get_health().max_health, base_hp, 0.001, "vida existente preservada")
	check_near(high.get_health().max_health, base_hp * 1.22, 0.001, "vida efetiva sobe")
	check_near(high.get_attack_damage(), base_damage * 1.30, 0.001, "dano efetivo sobe")
	check_near(high.get_attack_recovery(), authored.attack_cooldown_seconds * 0.88, 0.001, "cadência sobe com limite")
	check(high.definition == authored, "definição original é compartilhada")
	check_near(authored.attack_damage, base_damage, 0.001, "não modifica dano autoral")
	check_near(authored.max_health, base_hp, 0.001, "não modifica vida autoral")
	PlayerData.progression_section.restore_state(saved, PlayerData.progression_section.get_section_version())


func test_aim_prediction_ignores_vertical_speed_and_caps_offset() -> void:
	var sprint := Vector3(17.0, 12.0, 7.0)
	var normal := EnemyCombatProfile.projectile_offset(19.0, 22.0, sprint, 1)
	var expert := EnemyCombatProfile.projectile_offset(19.0, 22.0, sprint, 20)
	check(expert.length() > normal.length(), "atirador experiente corrige mais o movimento lateral")
	check_near(expert.length(), 4.0, 0.01, "mira não lidera indefinidamente")
	check_near(expert.y, 0.0, 0.01, "não tenta acompanhar o pulo vertical")
	check_eq(EnemyCombatProfile.field_offset(sprint, 1), Vector3.ZERO, "magia inicial fica no ponto observado")
	var field := EnemyCombatProfile.field_offset(sprint, 20)
	check_near(field.length(), 2.6, 0.01, "a previsão da área mágica é curta")
	check_near(field.y, 0.0, 0.01, "a área mágica é projetada no chão")
	check_eq(EnemyCombatProfile.field_offset(Vector3.ZERO, 20), Vector3.ZERO, "alvo parado mantém ponto original")


func test_mars_projectile_and_magic_use_scaled_damage_with_existing_counterplay() -> void:
	var saved := PlayerData.progression_section.capture_state()
	PlayerData.progression.set_total_xp(PlayerProgression.total_xp_for_level(11))
	var field := Node3D.new()
	field.add_child(make_floor(Vector2(60, 60)))
	add_node(field)
	var target := CharacterBody3D.new()
	target.position = Vector3(0, 0, -9.0)
	target.add_to_group(&"player")
	target.collision_layer = PhysicsLayers.PLAYER
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var hitbox := CollisionShape3D.new()
	hitbox.shape = capsule
	hitbox.position.y = 0.9
	target.add_child(hitbox)
	var health := HealthComponent.new()
	target.add_child(health)
	field.add_child(target)
	var actor_script := load("res://world/mars/mars_enemies_actor.gd") as Script
	for id: StringName in [&"mars_helium_watch", &"mars_dust_weaver"]:
		var actor := CRAWLER.instantiate() as Enemy
		actor.set_script(actor_script)
		actor.enemy_id = id
		field.add_child(actor)
		actor.set_physics_process(false)
		actor.set_target(target)
		await wait_physics_frames(4)
		var damage := actor.definition.attack_damage * 1.30
		actor.call(&"_begin_attack")
		actor.call(&"_strike")
		check_near(health.current_health, 100.0, 0.01, "disparo ou magia não acerta instantaneamente")
		await wait_physics_frames(84)
		check_near(health.current_health, 100.0 - damage, 0.01, "Vigia/Tecelão aplicam o dano escalado uma vez")
		if id == &"mars_helium_watch":
			health.revive()
			var wall := StaticBody3D.new()
			wall.collision_layer = PhysicsLayers.WORLD
			wall.position = Vector3(0, 1.5, -4)
			var slab := BoxShape3D.new()
			slab.size = Vector3(5, 3, 0.35)
			var collider := CollisionShape3D.new()
			collider.shape = slab
			wall.add_child(collider)
			field.add_child(wall)
			await wait_physics_frames(4)
			check(not actor.call(&"_can_reach_target", 15.0), "o Vigia não escolhe tiro através da parede")
			actor.call(&"_begin_attack")
			actor.call(&"_strike")
			await wait_physics_frames(40)
			check_near(health.current_health, 100.0, 0.01, "cobertura bloqueia o disparo no nível 11")
			wall.queue_free()
		if id == &"mars_dust_weaver":
			health.revive()
			actor.call(&"_begin_attack")
			actor.call(&"_strike")
			await wait_physics_frames(10)
			target.position.x = 5.0
			await wait_physics_frames(76)
			check_near(health.current_health, 100.0, 0.01, "o aviso e a esquiva continuam válidos no nível 11")
		health.revive()
		actor.queue_free()
		await wait_physics_frames(2)
	PlayerData.progression_section.restore_state(saved, PlayerData.progression_section.get_section_version())
