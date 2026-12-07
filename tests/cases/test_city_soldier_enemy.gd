extends TestCase

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const ROSTER := preload("res://enemies/earth_patrol_roster.gd")


func test_batedor_has_own_rig_and_does_not_change_player() -> void:
	var definition := DataRegistry.get_definition(EnemyDefinition.CATEGORY, &"city_soldier") as EnemyDefinition
	check(definition != null and definition.validate().is_empty(), "definição de inimigo válida")
	if definition == null:
		return
	check_eq(definition.loot_table_id, &"aurora_guard", "usa loot existente")
	var count := 0
	for squad: Array in ROSTER.ROSTER.values():
		for slot: Array in squad:
			if slot[1] == &"city_soldier":
				count += 1
	check_eq(count, 1, "um batedor na patrulha da Terra")
	var player := PLAYER_SCENE.instantiate()
	var body := player.get_node("BodyMesh") as CharacterVisual
	check_eq(body.model_scene.resource_path, "res://assets/models/characters/nova_protagonist.glb", "protagonista original preservado")
	player.free()
	add_node(make_floor())
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.enemy_id = &"city_soldier"
	add_node(enemy)
	var visual := enemy.get_node("Model") as CharacterVisual
	check(visual.model_scene.resource_path.ends_with("/city_soldier_enemy.glb"), "modelo importado e montado no inimigo")
	check(visual.get_skeleton() != null, "esqueleto importado")
	for clip: StringName in [&"idle", &"walk", &"run", &"attack", &"hurt", &"hurt_heavy"]:
		check(visual.has_animation(clip), "animação: %s" % clip)
	var distinct := 0
	for child: Node in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.get_active_material(0) is StandardMaterial3D:
			distinct += 1
	check(distinct > 1, "malhas preservam o material por peça")


func test_batedor_chases_and_hits_using_nova_combat() -> void:
	add_node(make_floor())
	var dummy := Node3D.new()
	dummy.add_to_group(&"player")
	dummy.position = Vector3(0.0, 0.0, -4.8)
	var health := HealthComponent.new()
	health.max_health = 100.0
	dummy.add_child(health)
	add_node(dummy)
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.enemy_id = &"city_soldier"
	enemy.position.y = 0.05
	add_node(enemy)
	var chased := await wait_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 90)
	check(chased, "detecta e persegue")
	var pulled_attack := await wait_until(func() -> bool: return enemy.state == Enemy.State.ATTACK, 240)
	check(pulled_attack, "alcança e prepara o golpe")
	if not pulled_attack:
		return
	var visual := enemy.get_node("Model") as CharacterVisual
	check_eq(visual.get_current_animation(), &"attack", "o golpe reproduz o clipe retargetado")
	check_eq(health.current_health, 100.0, "o preparo não causa dano instantâneo")
	await wait_physics_frames(45)
	check_eq(health.current_health, 87.0, "o golpe aplica dano real após o preparo")
