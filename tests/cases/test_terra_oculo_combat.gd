extends TestCase

const OCULO := preload("res://enemies/terra_oculo/terra_oculo.tscn")
const DEFINITION := preload("res://resources/definitions/enemies/terra_oculo.tres")


func _dummy(position: Vector3) -> Node3D:
	var dummy := Node3D.new()
	dummy.position = position
	dummy.add_child(HealthComponent.new())
	add_node(dummy)
	return dummy


func _enemy(target: Node3D) -> Enemy:
	add_node(make_floor())
	var actor := OCULO.instantiate() as Enemy
	actor.position.y = 0.08
	add_node(actor)
	var tuning := DEFINITION.duplicate() as EnemyDefinition
	tuning.patrol_radius = 0.0
	actor.apply_definition(tuning)
	actor.set_target(target)
	await wait_physics_frames(16)
	return actor


func test_oculo_registered_grounded_and_vulnerable_to_weapon_raycast() -> void:
	var actor := await _enemy(null)
	check_eq(DataRegistry.get_definition(EnemyDefinition.CATEGORY, &"terra_oculo"), DEFINITION, "definição descoberta")
	check_eq(DEFINITION.validate().size(), 0, "parâmetros de reconhecimento válidos")
	check_eq(actor.get_health().current_health, 48.0, "vida real")
	check(actor.is_on_floor(), "segue o chão")
	check(is_equal_approx(actor.get_node("Model").position.y, 0.94), "flutuação ancorada sem passada genérica")
	var from := actor.global_position + Vector3(0, 0.94, -2)
	var to := actor.global_position + Vector3(0, 0.94, 2)
	var ray := PhysicsRayQueryParameters3D.create(from, to, PhysicsLayers.ENEMIES)
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	check_eq(hit.get("collider"), actor, "raio encontra a cápsula na altura do modelo")
	check_eq(actor.get_node("Model").get_current_animation(), &"idle", "decoração virou criatura animada")


func test_oculo_charges_hits_once_and_retreats_without_leaving_the_floor() -> void:
	var dummy := _dummy(Vector3(0, 0, -3.8))
	var actor := await _enemy(dummy)
	var health := HealthComponent.find_on(dummy)
	var anim := actor.get_node("Model") as CharacterVisual
	check(await wait_until(func() -> bool: return actor.state == Enemy.State.ATTACK, 60), "inicia preparação")
	check_eq(anim.get_current_animation(), &"charge", "telegráfica abre a íris")
	check_eq(health.current_health, 100.0, "sem dano instantâneo")
	check(await wait_until(func() -> bool: return health.current_health < 100.0, 70), "pulso realmente causa dano")
	check_eq(health.current_health, 91.0, "aplica só um pulso")
	check_eq(anim.get_current_animation(), &"pulse", "clipe do impacto")
	var pulse_distance := actor.global_position.distance_to(dummy.global_position)
	check(await wait_until(func() -> bool: return anim.get_current_animation() == &"evade", 50), "recua com clipe real")
	await wait_physics_frames(31)
	check(actor.global_position.distance_to(dummy.global_position) > pulse_distance + 0.45, "recuou e ganhou distância")
	check(actor.is_on_floor(), "recuo continua seguindo o chão")
	check_eq(health.current_health, 91.0, "cooldown sem pulso duplicado")


func test_oculo_cover_blocks_perception_and_an_attack_already_charging() -> void:
	var dummy := _dummy(Vector3(0, 0, -3.7))
	var wall := make_block(Vector3(0, 1.0, -1.9), Vector3(20, 2.6, 0.35))
	add_node(wall)
	await wait_physics_frames(3)
	var actor := await _enemy(dummy)
	await wait_physics_frames(25)
	check_eq(actor.state, Enemy.State.IDLE, "não enxerga através do cenário")
	wall.queue_free()
	check(await wait_until(func() -> bool: return actor.state == Enemy.State.ATTACK, 70), "sem cobertura, ataca")
	add_node(make_block(Vector3(0, 1.0, -1.9), Vector3(20, 2.6, 0.35)))
	await wait_physics_frames(46)
	check_eq(HealthComponent.find_on(dummy).current_health, 100.0, "cobertura no momento do impacto bloqueia dano")


func test_oculo_death_uses_real_loot_event_and_does_not_leave_a_collider() -> void:
	var player := _dummy(Vector3(0, 0, -3.7))
	var actor := await _enemy(player)
	var events: Array[StringName] = []
	EventBus.enemy_defeated.connect(func(id: StringName, _at: Vector3, _boss: bool) -> void: events.append(id), CONNECT_ONE_SHOT)
	var health := actor.get_health()
	check_eq(health.apply_damage(DamageInfo.create(12.0, player, actor.global_position)), 12.0, "dano real recebido")
	check(health.apply_damage(DamageInfo.create(100.0, player, actor.global_position)) > 0.0, "foi abatido")
	check(actor.is_dead(), "estado morto")
	check_eq(events, [&"terra_oculo"], "evento real, tabela e XP pela infraestrutura existente")
	check_eq(health.apply_damage(DamageInfo.create(100.0, player, actor.global_position)), 0.0, "sem segundo abate")
	var loot := LootService.new(ItemCatalog.from_registry(), 311)
	check_eq(loot.get_table_for_enemy(&"terra_oculo", false).id, &"enemy_common", "drop real usa tabela existente")
	await wait_physics_frames(3)
	check_eq(actor.collision_layer, 0, "morto não bloqueia")
	var actor_id := actor.get_instance_id()
	check(await wait_until(func() -> bool: return not is_instance_id_valid(actor_id), 60), "efeito termina e remove o corpo")
