extends TestCase

const ACTOR_PATH := "res://enemies/terra_coletor_guardiao/terra_coletor_guardiao.tscn"
const PROFILE := preload("res://resources/definitions/enemies/terra_coletor_guardiao.tres")


func _spawn(target: Node3D) -> Enemy:
	add_node(make_floor())
	var scene := load(ACTOR_PATH) as PackedScene
	var enemy := scene.instantiate() as Enemy
	enemy.position.y = 0.07
	add_node(enemy)
	var config := PROFILE.duplicate() as EnemyDefinition
	config.patrol_radius = 0.0
	enemy.apply_definition(config)
	enemy.set_target(target)
	await wait_physics_frames(17)
	return enemy


func _player(at: Vector3) -> Node3D:
	var player := Node3D.new()
	player.position = at
	player.add_child(HealthComponent.new())
	add_node(player)
	return player


func test_guardiao_has_visible_animated_armor_and_pbr_material() -> void:
	var enemy := await _spawn(null)
	var model := enemy.get_node("Model") as CharacterVisual
	var rig := model.get_skeleton()
	check(rig != null and model.has_animation(&"walk"), "rig original animado")
	check(enemy.is_on_floor(), "blindado apoiado no chão")
	if rig == null:
		return
	var mount := rig.get_node_or_null(^"CrownMount") as BoneAttachment3D
	check(mount != null and mount.bone_idx == rig.find_bone("Body"), "placas acompanham o osso do corpo")
	if mount == null:
		return
	var plates := mount.find_children("*", "MeshInstance3D", true, false)
	check_eq(plates.size(), 4, "quatro lotes de material com geometria real")
	var camera := Camera3D.new()
	add_node(camera)
	camera.position = Vector3(3.2, 2.2, -4.5)
	camera.look_at(enemy.global_position + Vector3.UP)
	var metals := 0
	var emissions := 0
	for piece: Node in plates:
		var mesh := piece as MeshInstance3D
		var material := mesh.get_active_material(0) as StandardMaterial3D
		check(mesh.is_visible_in_tree() and camera.is_position_in_frustum(mesh.to_global(mesh.get_aabb().get_center())), "placa visível no enquadramento de combate")
		if material != null and material.metallic > 0.5:
			metals += 1
		if material != null and material.emission_enabled:
			emissions += 1
	check(metals >= 2 and emissions == 1, "acabamentos distintos e células visíveis")


func test_guardiao_ring_attack_full_recovery_and_real_kill() -> void:
	var target := _player(Vector3(0, 0, -4.65))
	var health := HealthComponent.find_on(target)
	var enemy := await _spawn(target)
	var warning := enemy.get_node("PulseWarning") as MeshInstance3D
	check(await wait_until(func() -> bool: return warning.visible, 70), "antecipação visível")
	check(is_equal_approx(warning.scale.x, PROFILE.attack_range), "anel marca o alcance real")
	check_eq(health.current_health, 100.0, "sem dano antes do pulso")
	check(await wait_until(func() -> bool: return health.current_health < 100.0, 95), "pulso atinge alvo exposto")
	check_eq(health.current_health, 77.0, "dano único")
	await wait_physics_frames(85)
	check(not warning.visible and enemy.state == Enemy.State.ATTACK, "janela de recuperação sem reutilizar o anel")
	check_eq(health.current_health, 77.0, "não causa dano repetido durante a recuperação")
	var defeated: Array[StringName] = []
	Signal(Engine.get_main_loop().root.get_node(^"EventBus"), &"enemy_defeated").connect(func(id: StringName, _point: Vector3, _boss: bool) -> void: defeated.append(id), CONNECT_ONE_SHOT)
	var hp := enemy.get_health()
	hp.apply_damage(DamageInfo.create(200.0, target, enemy.global_position))
	check(enemy.is_dead() and not warning.visible, "derrota real e anel retirado")
	check_eq(defeated, [&"terra_coletor_guardiao"], "evento usa o ID que a missão aguarda")
	var loot := LootService.new(ItemCatalog.from_registry(), 17)
	check_eq(loot.get_table_for_enemy(PROFILE.id, false).id, &"aurora_guard", "usa tabela real de guardas")
	await wait_physics_frames(3)
	check_eq(enemy.collision_layer, 0, "corpo derrotado não veda a passagem")
	var id := enemy.get_instance_id()
	check(await wait_until(func() -> bool: return not is_instance_id_valid(id), 60), "corpo removido após a animação")


func test_guardiao_sheltered_room_blocks_detection_and_the_armed_pulse() -> void:
	var target := _player(Vector3(0, 0, -4.4))
	var health := HealthComponent.find_on(target)
	var shelter := make_block(Vector3(0.0, 1.35, -2.5), Vector3(12.0, 2.7, 0.32))
	add_node(shelter)
	await wait_physics_frames(4)
	var enemy := await _spawn(target)
	var warning := enemy.get_node("PulseWarning") as MeshInstance3D
	await wait_physics_frames(30)
	check_eq(enemy.state, Enemy.State.IDLE, "sala fechada não causa perseguição ou ataque")
	check(not warning.visible, "nenhum alerta por ver através da parede")
	shelter.queue_free()
	check(await wait_until(func() -> bool: return warning.visible, 80), "contato direto permite preparar golpe")
	add_node(make_block(Vector3(0.0, 1.35, -2.5), Vector3(12.0, 2.7, 0.32)))
	await wait_physics_frames(85)
	check_eq(health.current_health, 100.0, "cobertura acessada durante a preparação bloqueia dano")


func test_guardiao_respects_ring_edge_and_returns_when_lured_far() -> void:
	var target := _player(Vector3(0, 0, -4.6))
	var enemy := await _spawn(target)
	var warning := enemy.get_node("PulseWarning") as MeshInstance3D
	check(await wait_until(func() -> bool: return warning.visible, 65), "prepara ataque")
	target.position.z = -5.1
	await wait_physics_frames(83)
	check_eq(HealthComponent.find_on(target).current_health, 100.0, "sem alcance injusto além do anel")
	# Exercise outbound tether on a retained line of sight, with player beyond
	# the point where the guard can select a new target from its home.
	target.position.z = -22.0
	enemy.position.z = -14.0
	enemy._set_state(Enemy.State.CHASE)
	check(await wait_until(func() -> bool: return enemy.position.z > -11.5, 120), "interrompe a perseguição e recua à máquina")
