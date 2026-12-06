extends TestCase

const ENEMY := preload("res://enemies/enemy.tscn")


func _enemy(variant: StringName = &"crawler") -> Enemy:
	var enemy := ENEMY.instantiate() as Enemy
	enemy.enemy_id = variant
	enemy.position = Vector3.UP * 0.06
	add_node(enemy)
	var custom := enemy.definition.duplicate() as EnemyDefinition
	custom.patrol_radius = 0.0
	enemy.apply_definition(custom)
	return enemy


func _target(pos: Vector3) -> Node3D:
	var dummy := Node3D.new()
	dummy.position = pos
	add_node(dummy)
	var health := HealthComponent.new()
	health.name = "Health"
	dummy.add_child(health)
	health.setup(100.0)
	return dummy


func test_climbs_low_platform_without_phasing() -> void:
	add_node(make_floor())
	add_node(make_block(Vector3(0.0, 0.225, -3.25), Vector3(4.0, 0.45, 4.0)))
	var target := _target(Vector3(0.0, 0.45, -4.55))
	var crawler := _enemy()
	crawler.set_target(target)
	var climbed := await wait_until(func() -> bool: return crawler.global_position.y > 0.42, 180)
	check(climbed, "sobe plataforma de 45 cm durante perseguição")
	check(crawler.global_position.z < -1.18, "posição na borda suportada, não no vazio")
	check(await wait_until(func() -> bool: return crawler.state == Enemy.State.ATTACK, 200),
		"em cima do piso alcança distância e linha de ataque")


func test_low_overhang_prevents_step() -> void:
	add_node(make_floor())
	add_node(make_block(Vector3(0.0, 0.22, -2.85), Vector3(5.0, 0.44, 3.2)))
	# A cápsula em pé passa sob o teto no piso baixo, não sobre o degrau.
	add_node(make_block(Vector3(0.0, 2.1, -2.55), Vector3(5.0, 0.22, 5.0)))
	var target := _target(Vector3(0.0, 0.44, -4.0))
	var crawler := _enemy()
	crawler.set_target(target)
	var peaked := 0.0
	for i: int in 12:
		await wait_physics_frames(8)
		peaked = maxf(peaked, crawler.global_position.y)
	check(peaked < 0.22, "passo não atravessa teto baixo")
	check(crawler.global_position.z > -1.30, "cápsula não atravessou a frente do degrau")


func test_a_wall_blocks_a_strike_after_telegraph_starts() -> void:
	add_node(make_floor())
	var target := _target(Vector3(0.0, 0.0, -1.3))
	var crawler := _enemy()
	crawler.set_target(target)
	check(await wait_until(func() -> bool: return crawler.state == Enemy.State.ATTACK, 65), "inicia golpe visível")
	add_node(make_block(Vector3(0.0, 1.1, -0.72), Vector3(6.0, 2.2, 0.25)))
	await wait_physics_frames(40)
	check_near(HealthComponent.find_on(target).current_health, 100.0, 0.001, "golpe não acerta através da parede")


func test_handles_simple_wall_flank() -> void:
	add_node(make_floor())
	var target := _target(Vector3(0.0, 0.0, -7.0))
	var crawler := _enemy()
	crawler.set_target(target)
	check(await wait_until(func() -> bool: return crawler.state == Enemy.State.CHASE, 65), "vê alvo antes de aparecer a parede")
	add_node(make_block(Vector3(0.0, 1.2, -2.75), Vector3(2.6, 2.4, 0.48)))
	check(await wait_until(func() -> bool: return absf(crawler.global_position.x) >= 1.25, 145), "replaneja lateralmente")
	check(await wait_until(func() -> bool: return crawler.global_position.z < -3.25, 170), "dá a volta sem atravessar obstáculo")


func test_new_scouts_load_distinct_models_and_native_clips() -> void:
	for id: StringName in [&"carapaca", &"trilobita"]:
		var enemy := _enemy(id)
		var visual := enemy.get_node("%Model") as CharacterVisual
		check(visual.model_scene.resource_path.ends_with("%s.glb" % id), "visual GLB da variante %s usado no jogo" % id)
		check(visual.get_skeleton() != null, "esqueleto autoral importado")
		var mesh := visual.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var material := mesh.get_active_material(0) as StandardMaterial3D
		check(material.albedo_texture != null and material.normal_enabled and material.emission_enabled,
			"modelo tem albedo, normal e emissivo reais")
		for clip: StringName in [&"idle", &"walk", &"run", &"attack", &"hurt", &"hurt_heavy"]:
			check(visual.has_animation(clip), "%s tem clipe %s" % [id, clip])
		check_eq(visual.get_current_animation(), &"idle", "repouso toca em runtime")



func test_mantles_one_meter_platform_then_attacks() -> void:
	add_node(make_floor())
	add_node(make_block(Vector3(0.0, 0.51, -3.5), Vector3(4.4, 1.02, 4.0)))
	var target := _target(Vector3(0.0, 1.02, -4.9))
	var crawler := _enemy()
	crawler.set_target(target)
	var jumped := await wait_until(func() -> bool: return crawler.global_position.y > 0.70, 190)
	check(jumped, "avança sobre um desnível de 1.02 m")
	var landed := await wait_until(func() -> bool: return crawler.is_on_floor() and crawler.global_position.y > 0.99 and crawler.global_position.z < -1.90, 190)
	check(landed, "aterrissa acima com suporte")
	check(await wait_until(func() -> bool: return crawler.state == Enemy.State.ATTACK, 190),
		"continua perseguindo e alcança o alvo")


func test_mantle_rejects_a_roof_and_a_narrow_rail() -> void:
	add_node(make_floor())
	var ledge := make_block(Vector3(0.0, 0.50, -3.5), Vector3(6.0, 1.0, 4.0))
	add_node(ledge)
	var ceiling := make_block(Vector3(0.0, 2.30, -2.55), Vector3(6.0, 0.16, 6.0))
	add_node(ceiling)
	var target := _target(Vector3(0.0, 1.0, -4.9))
	var crawler := _enemy()
	crawler.set_target(target)
	var highest := 0.0
	for _i: int in 15:
		await wait_physics_frames(8)
		highest = maxf(highest, crawler.global_position.y)
	check(highest < 0.12, "sem espaço para a cápsula sob o teto, não sobe")
	ledge.queue_free()
	ceiling.queue_free()
	add_node(make_block(Vector3(0.0, 0.50, -1.65), Vector3(6.0, 1.0, 0.32)))
	crawler.position = Vector3.UP * 0.06
	crawler.velocity = Vector3.ZERO
	highest = 0.0
	for _i: int in 15:
		await wait_physics_frames(8)
		highest = maxf(highest, crawler.global_position.y)
	check(highest < 0.12, "topo estreito sem apoio seguro não vira plataforma")


func _elevated_crawler(height: float) -> Enemy:
	var crawler := _enemy()
	crawler.position = Vector3.UP * (height + 0.06)
	await wait_physics_frames(14)
	return crawler


func test_descends_one_meter_ledge_and_reengages_below() -> void:
	add_node(make_floor())
	add_node(make_block(Vector3(0.0, 0.56, 0.5), Vector3(6.0, 1.12, 3.4)))
	var target := _target(Vector3(0.0, 0.0, -4.3))
	var crawler := await _elevated_crawler(1.12)
	check(crawler.is_on_floor(), "começa apoiado na plataforma")
	crawler.set_target(target)
	check(await wait_until(func() -> bool: return crawler.is_on_floor() and crawler.global_position.y < 0.15, 225),
		"cruza a borda de 1,12 m e aterrissa no piso inferior")
	check(crawler.global_position.z < -1.55, "o corpo fica fora da lateral sólida da plataforma")
	check(await wait_until(func() -> bool: return crawler.state == Enemy.State.ATTACK, 165),
		"retoma a perseguição e ataca no nível inferior")


func test_chase_does_not_commit_to_unsafe_drops() -> void:
	# Tem chão de verdade lá embaixo, mas a altura excede o limite.
	add_node(make_floor())
	add_node(make_block(Vector3(0.0, 1.75, 0.5), Vector3(12.0, 3.5, 3.4)))
	var target := _target(Vector3(0.0, 0.0, -7.0))
	var crawler := await _elevated_crawler(3.5)
	crawler.set_target(target)
	check(await wait_until(func() -> bool: return crawler.state == Enemy.State.CHASE, 80),
		"alvo no piso de baixo realmente atrai o inimigo")
	var minimum := crawler.global_position.y
	for _i: int in 24:
		await wait_physics_frames(8)
		minimum = minf(minimum, crawler.global_position.y)
	check(minimum > 3.36, "inimigo não se joga de uma altura insegura")
