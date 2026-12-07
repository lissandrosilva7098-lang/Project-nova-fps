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
	var visitor := _target(field, Vector3(0.0, 0.0, 0.0))
	var no_wait := func() -> void: pass
	var models: Array[Resource] = []
	var roster: Node3D = await ROSTER.mount(field, visitor, field.surface_point, models, no_wait)
	check_eq(await ROSTER.mount(field, visitor, field.surface_point, models, no_wait), roster, "uma única instalação por mapa")
	check_eq(roster.get_child_count(), 5, "cinco bases fixas em vez de uma patrulha dispersa")
	check_eq(roster.living_at(&"EscutaDaGarganta").size(), 0, "não carrega vigias enquanto longe")
	visitor.position = Vector3(-10.0, 0.0, -38.0)
	var ready := func() -> bool: return roster.living_at(&"EscutaDaGarganta").size() == 3
	check(await wait_until(ready, 65), "três ocupantes no posto ao aproximar")
	var actor: Enemy
	for unit: Enemy in roster.living_at(&"EscutaDaGarganta"):
		check(is_instance_valid(unit.definition) and unit.global_position.length() > 35.0,
			"encontro válido longe da nave")
		check(unit.is_in_group(&"radar_hostiles"), "hostil no radar original")
		if unit.enemy_id == &"mars_flint_sower":
			actor = unit
	check(actor != null, "semear Sílex usa definição própria de Marte")
	if actor == null:
		return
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
	for site: Node3D in roster.get_children():
		check_eq(roster.living_at(site.name).size(), 0, "pouso deixa sem ativos: %s" % site.name)
	var new_models := {}
	for site: Node3D in roster.get_children():
		# Cada guarnição nasce só ao aproximar, apoiada fora das paredes.
		var center: Vector3 = site.global_position
		var approach := Vector2(center.x + 16.0, center.z + 15.0)
		var spot: Vector3 = world.call(&"_surface_mesh_point", approach, 0.17)
		world.player.place_at_spawn(Transform3D(Basis.IDENTITY, spot))
		var expected: int = roster.capacity_at(site.name)
		check(await wait_until(func() -> bool:
			return roster.living_at(site.name).size() == expected, 115), "saídas livres: %s" % site.name)
		await wait_physics_frames(20)
		for actor: Enemy in roster.living_at(site.name):
			check(actor.is_on_floor(), "apoio no terreno: %s" % actor.name)
			if actor.enemy_id in [ROSTER.BOUNTY, ROSTER.SCAVENGER]:
				var imported := actor.get_node(^"Model") as CharacterVisual
				var move_clip := ROSTER.POLYY_ROLES.clip(imported.get_animation_player(), "Float Forward")
				check(imported.model_scene.resource_path.contains("polyy_native"), "malha nativa da expansão de Marte")
				check(imported.get_skeleton() != null and move_clip != &"", "variante tem rig e locomoção nativa")
				new_models[actor.enemy_id] = imported.model_scene.resource_path
		world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.33, 0)))
		await wait_physics_frames(8)
	check_eq(new_models.size(), 2, "as duas variantes extras aparecem em campo com GLBs distintos")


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


func test_dust_power_warns_then_pulses_only_once_and_can_be_evaded() -> void:
	var field := _field()
	var caster := _actor(field, &"mars_dust_weaver")
	var target := _target(field, Vector3(0, 0, -9.0))
	caster.set_target(target)
	var hp := HealthComponent.find_on(target)
	await wait_physics_frames(3)
	caster.call(&"_begin_attack")
	caster.call(&"_strike")
	var power := field.get_node_or_null(^"CampoDaPoeira") as Node3D
	check(power != null, "o gesto pousa o campo no chão real")
	if power == null:
		return
	await wait_physics_frames(35)
	check_eq(hp.current_health, 100.0, "aviso violeta sem dano durante a formação")
	var origin := power.global_position
	target.position.x = 4.1
	await wait_physics_frames(32)
	check_eq(power.global_position, origin, "o círculo não segue o alvo")
	await wait_physics_frames(25)
	check_eq(hp.current_health, 100.0, "dodge para fora não leva o pulso")
	target.position.x = 0.0
	await wait_physics_frames(6)
	caster.call(&"_begin_attack")
	caster.call(&"_strike")
	await wait_physics_frames(77)
	check_eq(hp.current_health, 72.0, "ficar no círculo causa dano normal")
	await wait_physics_frames(32)
	check_eq(hp.current_health, 72.0, "um campo aplica dano apenas uma vez")
	check_eq(field.get_node_or_null(^"CampoDaPoeira"), null, "o efeito acaba")


func test_dust_caster_cancellation_and_asset() -> void:
	var field := _field()
	var caster := _actor(field, &"mars_dust_weaver")
	var target := _target(field, Vector3(0, 0, -9.0))
	caster.set_target(target)
	var hp := HealthComponent.find_on(target)
	await wait_physics_frames(3)
	var visual := caster.get_node(^"Model") as CharacterVisual
	check(visual.model_scene.resource_path.ends_with("mars_alien_enforcer.glb"), "usa a terceira malha Polyy distinta")
	check(visual.has_animation(&"hover_move") and visual.get_skeleton() != null,
		"locomoção nativa importada e novo gesto sobre o rig")
	caster.call(&"_begin_attack")
	caster.call(&"_strike")
	check(field.get_node_or_null(^"CampoDaPoeira") != null, "campo realmente existe antes do cancelamento")
	var inventory := PlayerData.inventory.to_save_data()
	var progress := PlayerData.progression_section.capture_state()
	caster.get_health().apply_damage(DamageInfo.create(999.0))
	await wait_physics_frames(88)
	check_eq(hp.current_health, 100.0, "morte do conjurador cancela a descarga em formação")
	check(not is_instance_valid(field.get_node_or_null(^"CampoDaPoeira")), "limpa a habilidade quando o conjurador morre")
	PlayerData.inventory.load_save_data(inventory)
	PlayerData.progression_section.restore_state(progress, PlayerData.progression_section.get_section_version())


func test_dust_field_does_not_pass_through_solid_cover() -> void:
	var field := _field()
	var caster := _actor(field, &"mars_dust_weaver")
	var target := _target(field, Vector3(0, 0, -9.0))
	caster.set_target(target)
	await wait_physics_frames(4)
	caster.call(&"_begin_attack")
	caster.call(&"_strike")
	check(field.get_node_or_null(^"CampoDaPoeira") != null, "campo começa no lado aberto")
	var barricade := StaticBody3D.new()
	barricade.position = Vector3(1.08, 0.91, -9.0)
	barricade.collision_layer = PhysicsLayers.WORLD
	var profile := BoxShape3D.new()
	profile.size = Vector3(0.18, 1.8, 2.7)
	var geometry := CollisionShape3D.new()
	geometry.shape = profile
	barricade.add_child(geometry)
	field.add_child(barricade)
	target.position.x = 2.25
	await wait_physics_frames(84)
	check_eq(HealthComponent.find_on(target).current_health, 100.0,
		"uma parede protege mesmo dentro do raio horizontal")


const REAL_PLAYER := preload("res://player/player.tscn")


func test_mars_first_live_patrol_notices_and_hurts_real_player() -> void:
	var map := load("res://world/mars/mars.tscn") as PackedScene
	var world := add_node(map.instantiate()) as WorldRoot
	await wait_physics_frames(12)
	var player := world.player
	var height: Vector3 = world.call(&"surface_point", Vector2(-22.0, -36.5), 0.07)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, height))
	var hp := HealthComponent.find_on(player)
	var starting_hp := hp.current_health
	var sources: Array[StringName] = []
	hp.damaged.connect(func(info: DamageInfo, _amount: float) -> void:
		if info.source is Enemy:
			sources.append(info.source.enemy_id))
	check(await wait_until(func() -> bool: return not sources.is_empty(), 185),
		"patrulha integrada detecta e acerta sem chamar métodos privados")
	check(hp.current_health < starting_hp, "o resultado é vida perdida no jogador normal")
	if not sources.is_empty():
		check(sources[0] in [&"mars_helium_watch", &"mars_flint_sower", &"mars_dust_weaver"],
			"a origem registrada é um dos patrulheiros genuínos")


func test_mars_flint_can_catch_walk_but_not_a_head_start_sprint() -> void:
	var field := _field()
	var actor := _actor(field, &"mars_flint_sower")
	var player := REAL_PLAYER.instantiate() as Player
	player.position = Vector3(0.0, 0.05, -5.65)
	field.add_child(player)
	player.place_at_spawn(player.global_transform)
	await wait_physics_frames(9)
	var hp := HealthComponent.find_on(player)
	var starting_hp := hp.current_health
	var hunter_start := actor.position.z
	actor.set_physics_process(true)
	Input.action_press(InputActions.MOVE_FORWARD)
	Input.action_press(InputActions.SPRINT)
	await wait_physics_frames(68)
	check(hp.current_health == starting_hp, "correr reto com vantagem ainda permite escapar")
	check(actor.position.z < hunter_start - 5.3, "Semeador acelera depressa em perseguição real")
	Input.action_release(InputActions.SPRINT)
	var struck := await wait_until(func() -> bool: return hp.current_health < starting_hp, 215)
	check(struck, "Semeador alcança e acerta quem reduz para caminhada: jogador %s, perseguidor %s, estado %s" % [
		player.position, actor.position, actor.state])
	Input.action_release(InputActions.MOVE_FORWARD)


func test_mars_local_squad_flanks_a_wall_without_hitting_through_it() -> void:
	var field := _field()
	var blade := _actor(field, &"mars_flint_sower")
	var lookout := _actor(field, &"mars_helium_watch")
	lookout.position = Vector3(5.8, 0.02, -0.8)
	field.add_child(make_block(Vector3(0.0, 1.28, -2.4), Vector3(4.0, 2.56, 0.7)))
	var target := _target(field, Vector3(0.0, 0.0, -7.4))
	var hp := HealthComponent.find_on(target)
	var hits: Array[StringName] = []
	hp.damaged.connect(func(info: DamageInfo, _amount: float) -> void:
		if info.source is Enemy:
			hits.append(info.source.enemy_id))
	blade.set_physics_process(true)
	lookout.set_physics_process(true)
	await wait_physics_frames(9)
	check_eq(blade.state, Enemy.State.CHASE, "vigia alerta aliado que ainda não enxerga o jogador")
	check_near(hp.current_health, 100.0, 0.01, "contato compartilhado não acerta de imediato nem através da parede")
	var bypassed := await wait_until(func() -> bool: return blade.position.z < -3.06, 195)
	check(bypassed, "perseguidor ultrapassa parede pela lateral, sem ficar girando na frente")
	if bypassed:
		check(absf(blade.position.x) >= 2.04, "passa por fora da largura da parede sólida")
	check(await wait_until(func() -> bool: return &"mars_flint_sower" in hits, 120),
		"depois do desvio o Semeador encontra e golpeia o alvo")


func test_mars_watch_hits_a_player_walking_sideways() -> void:
	var field := _field()
	var lookout := _actor(field, &"mars_helium_watch")
	var player := REAL_PLAYER.instantiate() as Player
	player.position = Vector3(0.0, 0.05, -10.0)
	field.add_child(player)
	player.place_at_spawn(player.global_transform)
	await wait_physics_frames(10)
	var hp := HealthComponent.find_on(player)
	var starting_hp := hp.current_health
	var start := player.global_position
	Input.action_press(InputActions.MOVE_RIGHT)
	lookout.set_physics_process(true)
	check(await wait_until(func() -> bool: return hp.current_health < starting_hp, 85),
		"Vigia prevê caminhada lateral o bastante para acertar um disparo visível")
	check(player.global_position.x > start.x + 2.0, "movimento lateral aconteceu de verdade")
	Input.action_release(InputActions.MOVE_RIGHT)


func test_mars_flint_steps_up_safe_curb_then_descends() -> void:
	var field := _field()
	var actor := _actor(field, &"mars_flint_sower")
	field.add_child(make_block(Vector3(0.0, 0.24, -2.05), Vector3(5.4, 0.48, 1.28)))
	var target := _target(field, Vector3(0.0, 0.0, -7.2))
	var health := HealthComponent.find_on(target)
	actor.set_physics_process(true)
	var tallest := 0.0
	for index in 115:
		await wait_physics_frames(1)
		tallest = maxf(tallest, actor.position.y)
	check(tallest > 0.42 and tallest < 0.56, "passa pelo topo real do degrau de 0,48 m")
	check(actor.position.z < -3.10 and actor.is_on_floor() and actor.position.y < 0.08,
		"desce do outro lado e recupera apoio")
	check(health.current_health < health.max_health, "continua a perseguição depois do desnível")


func test_mars_flint_flanks_waist_high_barrier_even_if_target_visible_over_it() -> void:
	var field := _field()
	var actor := _actor(field, &"mars_flint_sower")
	field.add_child(make_block(Vector3(0.0, 0.47, -2.1), Vector3(5.0, 0.94, 0.66)))
	var target := _target(field, Vector3(0.0, 0.0, -7.5))
	var hp := HealthComponent.find_on(target)
	actor.set_physics_process(true)
	var max_height := 0.0
	var far_side := false
	for index in 155:
		await wait_physics_frames(1)
		max_height = maxf(max_height, actor.position.y)
		if actor.position.z < -2.78 and absf(actor.position.x) > 2.55:
			far_side = true
	check(max_height < 0.33, "não sobe automaticamente a barreira de cintura")
	check(far_side, "rota usa o espaço exterior da barreira em vez de empurrá-la")
	var hit := await wait_until(func() -> bool: return hp.current_health < hp.max_health, 110)
	check(hit, "retoma o golpe depois de contornar: %s, estado %s" % [actor.position, actor.state])


func test_mars_live_flint_pursues_out_of_regraded_argyre_cut() -> void:
	var map := load("res://world/mars/mars.tscn") as PackedScene
	var world := add_node(map.instantiate()) as WorldRoot
	await wait_physics_frames(10)
	var patrol := world.get_node_or_null(^"PatrulhasMarcianas")
	if patrol != null:
		patrol.queue_free()
	var player := world.player
	var health := HealthComponent.find_on(player)
	health.invulnerable = true
	for cut: float in [-57.0, -78.0]:
		var bank := 1.0 if cut == -57.0 else -1.0
		var center := -9.0 + sin(cut * 0.078) * 6.0
		var actor := ENEMY.instantiate() as Enemy
		actor.set_script(ACTOR)
		actor.enemy_id = &"mars_flint_sower"
		var bottom: Vector3 = world.call(&"_surface_mesh_point", Vector2(center - bank, cut), 0.11)
		var bait: Vector3 = world.call(&"_surface_mesh_point", Vector2(center + bank * 2.9, cut), 0.09)
		actor.position = bottom
		world.add_child(actor)
		var yaw := -PI * bank * 0.5
		player.place_at_spawn(Transform3D(Basis(Vector3.UP, yaw), bait))
		check(await wait_until(func() -> bool: return actor.state in [Enemy.State.CHASE, Enemy.State.ATTACK], 35),
			"reconhece o jogador dentro da vala no corte %.0f" % cut)
		var finished := func() -> bool: return (player.position.x - center) * bank >= 12.3
		Input.action_press(InputActions.MOVE_FORWARD)
		check(await wait_until(finished, 185), "jogador usa a rampa real da margem %.0f" % cut)
		Input.action_release(InputActions.MOVE_FORWARD)
		var climbed := func() -> bool:
			return (actor.position.x - center) * bank > 8.0 and actor.position.y > bottom.y + 1.7 \
				and actor.is_on_floor()
		check(await wait_until(climbed, 165),
			"deixa o fundo da vala pela margem %.0f, com cápsula apoiada: %s" % [cut, actor.position])
		actor.queue_free()
		await wait_physics_frames(4)
