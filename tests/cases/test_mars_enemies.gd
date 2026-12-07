extends TestCase

const ROSTER := preload("res://world/mars/mars_enemies.gd")
const ACTOR := preload("res://world/mars/mars_enemies_actor.gd")
const ENEMY := preload("res://enemies/enemy.tscn")

class TestRange extends Node3D:
	func surface_point(planar: Vector2, offset: float = 0.0) -> Vector3:
		return Vector3(planar.x, offset, planar.y)


func _field() -> Node3D:
	var field := TestRange.new()
	field.add_child(make_floor(Vector2(270, 270)))
	add_node(field)
	return field


func _actor(field: Node3D, id: StringName) -> Enemy:
	var actor := ENEMY.instantiate() as Enemy
	actor.set_script(ACTOR)
	actor.enemy_id = id
	field.add_child(actor)
	actor.set_physics_process(false)
	return actor


func _target(field: Node3D, pos: Vector3) -> CharacterBody3D:
	var target := CharacterBody3D.new()
	target.position = pos
	target.add_to_group(&"player")
	target.collision_layer = PhysicsLayers.PLAYER
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.40
	capsule.height = 1.8
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.9
	target.add_child(shape)
	target.add_child(HealthComponent.new())
	field.add_child(target)
	return target


func test_mars_roster_and_main_reward_pipeline() -> void:
	var field := _field()
	var roster := ROSTER.mount(field)
	check_eq(ROSTER.mount(field), roster, "uma única instalação por mapa")
	check_eq(roster.get_child_count(), 7, "três vigias e quatro semeadores")
	for unit: Enemy in roster.get_children():
		check(is_instance_valid(unit.definition) and unit.global_position.length() > 35.0,
			"encontro válido longe da nave")
		check(unit.is_in_group(&"radar_hostiles"), "hostil no radar original")
	var actor := roster.get_child(1) as Enemy
	check_eq(actor.enemy_id, &"mars_flint_sower", "semear Sílex usa definição própria de Marte")
	var shards := PlayerData.inventory.to_save_data()
	var progress := PlayerData.progression_section.capture_state()
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	var applied := actor.get_health().apply_damage(DamageInfo.create(999.0))
	check(applied > 0.0 and actor.is_dead(), "a morte normal aciona o loot")
	check(PlayerData.inventory.get_amount(&"ion_shard") >= 1, "loot de Sílex entra no inventário real")
	check(PlayerData.progression_section.capture_state() != progress, "XP real registrado")
	PlayerData.inventory.load_save_data(shards)
	PlayerData.progression_section.restore_state(progress, PlayerData.progression_section.get_section_version())


func test_helium_bolt_has_flight_time_and_obeys_cover_and_dodge() -> void:
	var field := _field()
	var actor := _actor(field, &"mars_helium_watch")
	var target := _target(field, Vector3(0, 0, -10))
	var health := HealthComponent.find_on(target)
	actor.set_target(target)
	await wait_physics_frames(4)
	check(actor.call(&"_can_reach_target", 15.0), "Vigia pode atacar a distância")
	actor.call(&"_begin_attack")
	actor.call(&"_strike")
	check(is_equal_approx(health.current_health, 100.0), "não é dano instantâneo")
	await wait_physics_frames(51)
	check(is_equal_approx(health.current_health, 85.0), "projétil aplica só um dano")
	health.revive()
	var wall := StaticBody3D.new()
	wall.collision_layer = PhysicsLayers.WORLD
	wall.position = Vector3(0, 1.0, -4)
	var plate := BoxShape3D.new()
	plate.size = Vector3(4, 3, 0.34)
	var collider := CollisionShape3D.new()
	collider.shape = plate
	wall.add_child(collider)
	field.add_child(wall)
	await wait_physics_frames(3)
	check(not actor.call(&"_can_reach_target", 15.0), "parede bloqueia visão de ataque")
	actor.call(&"_begin_attack")
	actor.call(&"_strike")
	await wait_physics_frames(30)
	check(is_equal_approx(health.current_health, 100.0), "parede bloqueia o pulso já lançado")
	wall.queue_free()
	await wait_physics_frames(3)
	actor.call(&"_begin_attack")
	actor.call(&"_strike")
	target.position.x = 2.2
	await wait_physics_frames(55)
	check(is_equal_approx(health.current_health, 100.0), "pulso sem homing permite esquiva")


func test_flint_requires_facing_and_real_melee_range() -> void:
	var field := _field()
	var actor := _actor(field, &"mars_flint_sower")
	var target := _target(field, Vector3(0, 0, -2))
	actor.set_target(target)
	var health := HealthComponent.find_on(target)
	await wait_physics_frames(3)
	actor.call(&"_begin_attack")
	actor.call(&"_strike")
	check(is_equal_approx(health.current_health, 80.0), "lâmina acerta na curta distância")
	health.revive()
	actor.call(&"_begin_attack")
	target.position.z = -3.3
	await wait_physics_frames(3)
	actor.call(&"_strike")
	check(is_equal_approx(health.current_health, 100.0), "recuo antes da lâmina evita o golpe")
	target.position.z = -2.0
	actor.call(&"_begin_attack")
	target.position = Vector3(2.0, 0.0, 0.0)
	await wait_physics_frames(3)
	actor.call(&"_strike")
	check(is_equal_approx(health.current_health, 100.0), "movimento lateral sai do arco")


func test_real_mars_roster_lands_outside_solids() -> void:
	var map := load("res://world/mars/mars.tscn") as PackedScene
	check(map != null, "existência do mapa em vez de cena de teste")
	if map == null:
		return
	var world := map.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(65)
	var roster := world.get_node_or_null(^"PatrulhasMarcianas")
	check(roster != null and world.player != null, "mundo incorpora patrulha e jogador real")
	if roster == null or world.player == null:
		return
	for actor: Enemy in roster.get_children():
		check(actor.is_on_floor(), "apoio no terreno: %s" % actor.name)
		check(actor.global_position.distance_to(world.player.global_position) >= 31.0,
			"chegada deixa espaço para exploração: %s" % actor.name)


func test_polyy_assets_have_distinct_shapes_and_combat_arm_binding() -> void:
	var field := _field()
	var shooter := _actor(field, &"mars_helium_watch")
	var melee := _actor(field, &"mars_flint_sower")
	melee.global_position.x = 6.0
	var target := _target(field, Vector3(6, 0, -2.0))
	var scout_model := shooter.get_node(^"Model") as CharacterVisual
	var soldier_model := melee.get_node(^"Model") as CharacterVisual
	check(scout_model.model_scene.resource_path.ends_with("mars_alien_scout.glb"), "vigia usa import real do Alien Scout")
	check(soldier_model.model_scene.resource_path.ends_with("mars_alien_soldier.glb"), "semeador usa import real do Alien Soldier")
	check(scout_model.has_animation(&"hover_move") and soldier_model.has_animation(&"signal"),
		"cenas importam flutuação e sinalizador originais")
	var rig := soldier_model.get_skeleton()
	var modifier := rig.get_node_or_null(^"GestoDeArmaMarciano") as SkeletonModifier3D if rig != null else null
	check(modifier != null, "movimento de ataque ligado ao esqueleto original")
	if modifier == null:
		return
	melee.set_target(target)
	melee.set_physics_process(true)
	melee.call(&"_begin_attack")
	await wait_physics_frames(22)
	check(melee.state == Enemy.State.ATTACK and float(modifier.get(&"blend")) > 0.98,
		"braço arma o golpe enquanto combate real processa")
	var before := rig.get_bone_global_pose(int(modifier.get(&"wrist"))).origin
	await wait_physics_frames(24)
	var after := rig.get_bone_global_pose(int(modifier.get(&"wrist"))).origin
	check(before.distance_to(after) > 0.10, "mão muda de posição durante a lâmina, sem congelar o rig")
