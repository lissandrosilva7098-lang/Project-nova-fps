extends TestCase
## Fase 02.4 (2B): compatibilidade dos inimigos com o protagonista novo
## (`nova_protagonist.glb`, capa com molas) e com qualquer arma.
##
## Confere: o corpo novo não tem colisão própria (a capa não bloqueia raios);
## os pontos de mira do inimigo caem no peito e na cabeça do corpo novo; a visão
## enxerga o jogador real por todos os lados (inclusive pela capa) e por cima de
## cobertura baixa; o golpe acerta o peito do jogador real; o inimigo continua
## igual com o `CharacterVisual` novo; e reage (dano, brilho, morte, gancho de
## impacto) a qualquer `WeaponDefinition`, sem presumir a Pulso Zéfiro.

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SPAWNER_SCRIPT := preload("res://enemies/enemy_spawner.gd")
const GROUND_Y := 0.05
const TICK := 1.0 / 60.0
## Raio e altura da cápsula do jogador (player.tscn) e do inimigo (enemy.tscn).
const PLAYER_RADIUS := 0.35
const PLAYER_HEIGHT := 1.8
const ENEMY_RADIUS := 0.45


func _spawn_enemy(position: Vector3, overrides: Dictionary = {}) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.position = position
	add_node(enemy)
	var base := DataRegistry.get_definition(EnemyDefinition.CATEGORY, &"crawler") as EnemyDefinition
	var copy := base.duplicate() as EnemyDefinition
	for property: String in overrides:
		copy.set(property, overrides[property])
	enemy.apply_definition(copy)
	enemy.rng.seed = 11
	return enemy


func _spawn_player(position: Vector3, yaw_degrees: float = 0.0) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), position))
	return player


func _global_aabb(mesh: MeshInstance3D) -> AABB:
	return mesh.global_transform * mesh.get_aabb()


func _part(visual: CharacterVisual, part_name: String) -> MeshInstance3D:
	for mesh: MeshInstance3D in visual.get_meshes():
		if mesh.name == part_name:
			return mesh
	return null


## Atirador mínimo (como em test_weapon): corpo na camada do jogador, câmera
## olhando para `look_at_point` e um `WeaponController` avançado à mão.
func _make_shooter(weapon_definition: WeaponDefinition, position: Vector3, look_at_point: Vector3) -> WeaponController:
	var shooter := CharacterBody3D.new()
	shooter.collision_layer = PhysicsLayers.PLAYER
	shooter.collision_mask = 0
	shooter.position = position
	add_node(shooter)
	var camera := Camera3D.new()
	shooter.add_child(camera)
	camera.look_at(look_at_point)
	var socket := Node3D.new()
	camera.add_child(socket)
	var weapon := WeaponController.new()
	weapon.auto_advance = false
	shooter.add_child(weapon)
	weapon.rng.seed = 4242
	weapon.setup(shooter, camera, socket)
	weapon.equip(weapon_definition)
	return weapon


## Um disparo (toque) e o tempo de cadência até o próximo.
func _fire_once(weapon: WeaponController) -> void:
	if weapon.magazine <= 0:
		weapon.refill_ammo()
	weapon.set_trigger(true)
	weapon.advance(TICK)
	weapon.set_trigger(false)
	weapon.advance(weapon.definition.get_fire_interval() + TICK)


## As armas registradas mais uma sintética (dano quebrado, vários projéteis,
## automática), para provar que nada depende da Pulso Zéfiro.
func _weapon_definitions() -> Array[WeaponDefinition]:
	var result: Array[WeaponDefinition] = []
	for definition: GameDefinition in DataRegistry.get_all(WeaponDefinition.CATEGORY):
		result.append(definition as WeaponDefinition)
	var synthetic := WeaponDefinition.new()
	synthetic.id = &"teste_2b_sintetica"
	synthetic.display_name = "Sintética 2B"
	synthetic.fire_mode = WeaponDefinition.FireMode.FULL_AUTO
	synthetic.damage = 7.5
	synthetic.pellets = 3
	synthetic.spread_degrees = 0.0
	synthetic.fire_rate_rpm = 300.0
	synthetic.magazine_size = 40
	synthetic.reserve_ammo = 0
	synthetic.range_meters = 60.0
	result.append(synthetic)
	return result


# --- 2. Colisão do corpo novo -------------------------------------------------------

func test_protagonist_body_has_no_collision_of_its_own() -> void:
	add_node(make_floor())
	var player := _spawn_player(Vector3(0.0, GROUND_Y, 0.0))
	await wait_physics_frames(10)
	var bodies: Array[Node] = []
	for node: Node in player.find_children("*", "CollisionObject3D", true, false):
		bodies.append(node)
	check_eq(bodies.size(), 0, "nenhum corpo/área de colisão dentro do jogador (GLB, capa, arma, câmera): %s" % [bodies])
	check(player.find_children("*", "PhysicalBone3D", true, false).is_empty(), "sem ossos físicos")
	check(player.find_children("*", "SoftBody3D", true, false).is_empty(), "capa sem SoftBody")
	check_eq(player.collision_layer, PhysicsLayers.PLAYER, "o jogador continua só na camada PLAYER")
	check_eq(player.collision_mask, PhysicsLayers.WORLD, "e colide só com o mundo")
	var shapes := player.find_children("*", "CollisionShape3D", true, false)
	check_eq(shapes.size(), 1, "uma única forma de colisão (a cápsula)")
	var body := player.get_node("%BodyMesh") as CharacterVisual
	check(body.get_cape_simulator() != null, "a capa do protagonista tem molas (só visual)")


# --- 1. Pontos de mira no corpo novo ------------------------------------------------

func test_aim_points_hit_chest_and_head_of_the_new_body() -> void:
	add_node(make_floor())
	var player := _spawn_player(Vector3(0.0, GROUND_Y, -6.0))
	var enemy := _spawn_enemy(Vector3(0.0, GROUND_Y, 0.0), {"patrol_radius": 0.0})
	enemy.set_physics_process(false)
	enemy.set_target(player)
	await wait_physics_frames(10)
	var feet := player.global_position
	var chest := enemy.get_target_point()
	var head := enemy.get_target_point(true)
	var chest_height := chest.y - feet.y
	var head_height := head.y - feet.y
	check(chest_height > 0.6 and chest_height < PLAYER_HEIGHT, "peito dentro da cápsula, longe dos pés (%.2f m)" % chest_height)
	check(head_height > chest_height and head_height < PLAYER_HEIGHT, "cabeça dentro da cápsula, abaixo do topo (%.2f m)" % head_height)
	check(Vector2(chest.x - feet.x, chest.z - feet.z).length() < 0.01, "o ponto fica no eixo da cápsula")
	var body := player.get_node("%BodyMesh") as CharacterVisual
	var torso := _part(body, "Torso")
	var helmet := _part(body, "Helmet")
	check(torso != null and helmet != null, "o corpo novo tem Torso e Helmet")
	if torso == null or helmet == null:
		return
	var torso_box := _global_aabb(torso)
	var helmet_box := _global_aabb(helmet)
	check(chest.y >= torso_box.position.y and chest.y <= torso_box.end.y,
		"o peito (%.2f) cai no tronco do protagonista (%.2f a %.2f)" % [chest.y, torso_box.position.y, torso_box.end.y])
	check(head.y >= helmet_box.position.y and head.y <= helmet_box.end.y,
		"a cabeça (%.2f) cai no capacete (%.2f a %.2f)" % [head.y, helmet_box.position.y, helmet_box.end.y])
	# O raio do olho do inimigo até cada ponto, se pudesse ver o jogador, bateria na cápsula dele
	# (e não na capa ou em outra peça): prova de que os pontos estão no corpo que colide.
	var query := PhysicsRayQueryParameters3D.create(enemy.get_eye_position(), chest + (chest - enemy.get_eye_position()).normalized() * 0.5,
		PhysicsLayers.WORLD | PhysicsLayers.PLAYER)
	var hit := enemy.get_world_3d().direct_space_state.intersect_ray(query)
	check(not hit.is_empty() and hit["collider"] == player, "o raio até o peito atinge a cápsula do jogador")
	query.to = head + (head - enemy.get_eye_position()).normalized() * 0.5
	hit = enemy.get_world_3d().direct_space_state.intersect_ray(query)
	check(not hit.is_empty() and hit["collider"] == player, "o raio até a cabeça atinge a cápsula do jogador")


# --- 2. Percepção contra o jogador real ---------------------------------------------

func test_sees_the_real_player_from_every_side_including_the_cape() -> void:
	add_node(make_floor())
	for yaw: float in [0.0, 90.0, 180.0, 270.0]:
		# Jogador a 8 m; com 0° ele olha para longe do inimigo (a capa fica de frente para o inimigo).
		var player := _spawn_player(Vector3(0.0, GROUND_Y, -8.0), yaw)
		var enemy := _spawn_enemy(Vector3(0.0, GROUND_Y, 0.0), {"patrol_radius": 0.0})
		var chasing := await wait_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 60)
		check(chasing, "vê o jogador real virado %.0f° e passa a perseguir" % yaw)
		enemy.queue_free()
		player.queue_free()
		await wait_physics_frames(2)


func test_sees_head_over_low_cover_but_not_through_a_wall() -> void:
	add_node(make_floor())
	# Mureta de 1,4 m no meio do caminho: o raio olho (1,4 m) -> peito (1,2 m) passa a
	# ~1,3 m ali e bate nela; o raio até a cabeça (1,6 m) passa a ~1,5 m, por cima.
	var low_cover := make_block(Vector3(0.0, 0.7, -4.0), Vector3(6.0, 1.4, 0.4))
	add_node(low_cover)
	await wait_physics_frames(3)
	var player := _spawn_player(Vector3(0.0, GROUND_Y, -8.0))
	var enemy := _spawn_enemy(Vector3(0.0, GROUND_Y, 0.0), {"patrol_radius": 0.0})
	var chasing := await wait_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 60)
	check(chasing, "atrás da mureta, a cabeça do protagonista aparece: o inimigo percebe")
	enemy.queue_free()
	player.queue_free()
	low_cover.queue_free()
	var wall := make_block(Vector3(0.0, 1.5, -4.0), Vector3(6.0, 3.0, 0.4))
	add_node(wall)
	await wait_physics_frames(3)
	player = _spawn_player(Vector3(0.0, GROUND_Y, -8.0))
	enemy = _spawn_enemy(Vector3(0.0, GROUND_Y, 0.0), {"patrol_radius": 0.0})
	await wait_physics_frames(60)
	check_eq(enemy.state, Enemy.State.IDLE, "parede inteira: não vê nem o peito nem a cabeça")


# --- 1. Golpe no jogador real ---------------------------------------------------------

func test_strike_hits_the_real_player_at_the_chest() -> void:
	add_node(make_floor())
	var player := _spawn_player(Vector3(0.0, GROUND_Y, -1.3))
	var enemy := _spawn_enemy(Vector3(0.0, GROUND_Y, 0.0), {"patrol_radius": 0.0,
		"attack_windup_seconds": 0.2, "attack_damage": 12.0})
	var received: Array[DamageInfo] = []
	player.get_health().damaged.connect(func(info: DamageInfo, _applied: float) -> void: received.append(info))
	var hit := await wait_until(func() -> bool: return not received.is_empty(), 90)
	check(hit, "o inimigo golpeia o jogador real")
	if not hit:
		return
	var expected := 100.0 - 12.0 * PlayerData.get_stat_modifier(EquipmentStats.RESILIENCE)
	check_near(player.get_health().current_health, expected, 0.001, "dano da definição após a resistência equipada")
	var info := received[0]
	check(info.source == enemy, "a fonte do dano é o inimigo")
	var feet := player.global_position
	var height := info.hit_position.y - feet.y
	check(height > 0.6 and height < PLAYER_HEIGHT, "o golpe acerta o peito, não os pés nem acima da cabeça (%.2f m)" % height)
	var horizontal := Vector2(info.hit_position.x - feet.x, info.hit_position.z - feet.z).length()
	check(horizontal <= PLAYER_RADIUS, "o ponto do golpe está dentro da cápsula do jogador (%.2f m do eixo)" % horizontal)
	var toward_enemy := (enemy.global_position - player.global_position)
	toward_enemy.y = 0.0
	check(info.hit_normal.dot(toward_enemy.normalized()) > 0.9, "a normal aponta para o inimigo (direção do golpe)")
	check(enemy.get_target_point().distance_to(info.hit_position) < 0.3, "o golpe sai no ponto de mira do inimigo")


# --- 3. Visual igual com o CharacterVisual novo ---------------------------------------

func test_enemy_visual_is_unchanged_by_the_new_character_visual() -> void:
	add_node(make_floor())
	var first := _spawn_enemy(Vector3(-3.0, GROUND_Y, 0.0), {"patrol_radius": 0.0})
	var second := _spawn_enemy(Vector3(3.0, GROUND_Y, 0.0), {"patrol_radius": 0.0, "body_color": Color(0.1, 0.6, 0.2)})
	await wait_physics_frames(3)
	var visual_a := first.get_node("%Model") as CharacterVisual
	var visual_b := second.get_node("%Model") as CharacterVisual
	var material_a := visual_a.get_material()
	var material_b := visual_b.get_material()
	check(material_a != null and material_b != null, "modo de material único")
	check(material_a != material_b, "cada inimigo tem a própria cópia do material")
	var source := load("res://assets/materials/enemy_red_robot.tres") as StandardMaterial3D
	check(material_a != source, "o material do arquivo não é alterado")
	check(material_a.albedo_texture == source.albedo_texture, "a cópia mantém a textura do robô")
	for mesh: MeshInstance3D in visual_a.get_meshes():
		check(mesh.material_override == material_a, "%s usa o material único" % mesh.name)
	check(material_a.albedo_color.is_equal_approx(Color.WHITE.lerp(first.definition.body_color, Enemy.BODY_TINT_WEIGHT)), "tom da definição")
	check(not material_a.albedo_color.is_equal_approx(material_b.albedo_color), "definições diferentes, tons diferentes")
	check(visual_a.get_cape_simulator() == null, "o robô não ganha molas de capa")
	for animation: StringName in [&"idle", &"walk", &"attack", &"hurt_heavy"]:
		check(visual_a.has_animation(animation), "o robô tem a animação %s" % animation)
	var animation_player := visual_a.get_animation_player()
	check(animation_player.get_animation(&"idle").loop_mode == Animation.LOOP_LINEAR, "idle continua em ciclo")
	check(animation_player.get_animation(&"walk").loop_mode == Animation.LOOP_LINEAR, "walk continua em ciclo")
	check(animation_player.get_animation(&"attack").get_track_count() > 0, "o ataque não perdeu faixas")
	check_eq(visual_a.get_current_animation(), &"idle", "parado toca idle")
	var eye := first.get_node("%EyeMesh") as MeshInstance3D
	var eye_material := eye.material_override as StandardMaterial3D
	check(eye_material != null and eye_material.emission_enabled, "o olho continua emissivo")
	check(eye_material.emission.is_equal_approx(first.definition.eye_color), "cor do olho da definição")


func test_animations_follow_the_states_against_the_real_player() -> void:
	add_node(make_floor())
	var player := _spawn_player(Vector3(0.0, GROUND_Y, -7.0), 180.0)
	var enemy := _spawn_enemy(Vector3(0.0, GROUND_Y, 0.0), {"patrol_radius": 0.0, "attack_windup_seconds": 0.6})
	var visual := enemy.get_node("%Model") as CharacterVisual
	var chasing := await wait_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 60)
	check(chasing, "persegue o jogador real")
	check_eq(visual.get_current_animation(), &"walk", "perseguindo toca walk")
	var attacking := await wait_until(func() -> bool: return enemy.state == Enemy.State.ATTACK, 180)
	check(attacking, "chega ao alcance e ataca o jogador real (cápsula 0,35 + 0,45 < alcance)")
	check_eq(visual.get_current_animation(), &"attack", "atacando toca attack")
	enemy.get_health().apply_damage(DamageInfo.create(1000.0, player))
	check(enemy.is_dead(), "morre")
	check_eq(visual.get_current_animation(), &"hurt_heavy", "morto toca hurt_heavy")


# --- 4. Reação a qualquer arma ----------------------------------------------------------

func test_each_firearm_damages_flashes_and_kills() -> void:
	add_node(make_floor())
	var definitions := _weapon_definitions()
	check(definitions.size() >= 2, "há armas registradas e a sintética (%d)" % definitions.size())
	var index := 0
	for weapon_definition: WeaponDefinition in definitions:
		# A Katana tem cobertura de golpe, alcance e colisão em test_crimson_katana.
		if weapon_definition.is_melee():
			continue
		index += 1
		# Cada arma numa faixa própria; atirador a 16 m (fora da percepção: o tiro é que chama o inimigo).
		var lane_x := float(index) * 8.0
		var enemy := _spawn_enemy(Vector3(lane_x, GROUND_Y, 0.0), {"patrol_radius": 0.0})
		var center := Vector3(lane_x, GROUND_Y + 0.9, 0.0)
		var weapon := _make_shooter(weapon_definition, Vector3(lane_x, GROUND_Y + 0.9, 16.0), center)
		await wait_physics_frames(3)
		var label := String(weapon_definition.id)
		check_eq(enemy.state, Enemy.State.IDLE, "%s: o inimigo começa parado" % label)
		var hits: Array[Dictionary] = []
		enemy.hit_received.connect(func(info: DamageInfo, applied: float) -> void:
			hits.append({"info": info, "applied": applied, "flash": (enemy.get_node("%Model") as CharacterVisual).get_flash_strength()}))
		var deaths: Array[int] = [0]
		enemy.died.connect(func(_dead: Enemy) -> void: deaths[0] += 1)
		var before := enemy.get_health().current_health
		_fire_once(weapon)
		check(not hits.is_empty(), "%s: o disparo acerta o inimigo" % label)
		if hits.is_empty():
			continue
		var total := 0.0
		for hit: Dictionary in hits:
			total += float(hit["applied"])
			check_near(float(hit["applied"]), minf(weapon_definition.damage, before), 0.001, "%s: dano por projétil vem da definição" % label)
		check_near(enemy.get_health().current_health, before - total, 0.001, "%s: a vida cai o dano somado" % label)
		var first_info := hits[0]["info"] as DamageInfo
		check(first_info.source == weapon.get_parent(), "%s: a fonte é quem atirou" % label)
		var axis_distance := Vector2(first_info.hit_position.x - lane_x, first_info.hit_position.z).length()
		check_near(axis_distance, ENEMY_RADIUS, 0.05, "%s: o ponto do acerto está na superfície da cápsula" % label)
		check(first_info.hit_normal.dot(Vector3.BACK) > 0.7, "%s: a normal aponta para o atirador" % label)
		check(float(hits[0]["flash"]) > 0.5, "%s: o inimigo pisca ao ser atingido" % label)
		check(enemy.state == Enemy.State.CHASE or enemy.is_dead(), "%s: o tiro chama o inimigo para a briga" % label)
		var shots := 0
		while not enemy.is_dead() and shots < 200:
			_fire_once(weapon)
			shots += 1
		check(enemy.is_dead(), "%s: o inimigo morre depois de %d disparos" % [label, shots + 1])
		check_eq(deaths[0], 1, "%s: died emitido uma vez" % label)
		await wait_physics_frames(2)
		check_eq(enemy.collision_layer, 0, "%s: sem colisão depois de morrer" % label)
		_fire_once(weapon)
		check(not is_instance_valid(enemy) or enemy.get_health().current_health == 0.0, "%s: o corpo morto não recebe mais dano" % label)


## Dispara uma vez com o jogador real (entrada de verdade) num inimigo parado à
## `distance` metros do eixo do jogador, alinhado à mira da câmera. Devolve o dano
## e a distância do cano ao eixo do inimigo.
func _shoot_enemy_with_real_player(perspective: CameraRig.Perspective, distance: float) -> Dictionary:
	var player := _spawn_player(Vector3(0.0, GROUND_Y, 0.0))
	player.get_camera_rig().set_preview_perspective(perspective)
	await wait_physics_frames(60)
	var camera := player.get_camera_rig().get_camera()
	var spot := Vector3(camera.global_position.x, GROUND_Y, 0.0)
	spot.z = -sqrt(maxf(distance * distance - spot.x * spot.x, 0.0))
	var enemy := _spawn_enemy(spot, {"patrol_radius": 0.0})
	enemy.set_physics_process(false)
	await wait_physics_frames(3)
	var weapon := player.get_weapon()
	var before := enemy.get_health().current_health
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(3)
	Input.action_release(InputActions.FIRE)
	await wait_physics_frames(3)
	var muzzle := weapon.get_muzzle()
	var muzzle_distance := -1.0
	if muzzle != null:
		muzzle_distance = Vector2(muzzle.global_position.x - spot.x, muzzle.global_position.z - spot.z).length()
	var result := {"damage": before - enemy.get_health().current_health, "muzzle_distance": muzzle_distance}
	enemy.queue_free()
	player.queue_free()
	await wait_physics_frames(2)
	return result


func test_enemy_stops_at_its_attack_range_where_the_player_can_shoot_it() -> void:
	add_node(make_floor())
	var player := _spawn_player(Vector3(0.0, GROUND_Y, -7.0))
	var enemy := _spawn_enemy(Vector3(0.0, GROUND_Y, 0.0), {"patrol_radius": 0.0})
	var attacking := await wait_until(func() -> bool: return enemy.state == Enemy.State.ATTACK, 240)
	check(attacking, "persegue e ataca o jogador real")
	if not attacking:
		return
	var closest := 99.0
	for _frame in 40:
		await wait_physics_frames(1)
		var offset := enemy.global_position - player.global_position
		closest = minf(closest, Vector2(offset.x, offset.z).length())
	var attack_range := enemy.definition.attack_range
	check(closest >= attack_range * 0.9 and closest <= attack_range,
		"para no alcance do golpe, sem deslizar para dentro dele (%.2f m; alcance %.2f)" % [closest, attack_range])
	check(closest > PLAYER_RADIUS + ENEMY_RADIUS, "não encosta na cápsula do jogador")
	enemy.queue_free()
	player.queue_free()
	await wait_physics_frames(2)
	# Nessa distância, o tiro do jogador real (1ª e 3ª pessoa, entrada de verdade) acerta.
	for perspective: CameraRig.Perspective in [CameraRig.Perspective.THIRD_PERSON, CameraRig.Perspective.FIRST_PERSON]:
		var result: Dictionary = await _shoot_enemy_with_real_player(perspective, closest)
		var view_label := "1ª pessoa" if perspective == CameraRig.Perspective.FIRST_PERSON else "3ª pessoa"
		check(float(result["damage"]) > 0.0, "%s: o tiro acerta o inimigo parado a %.2f m (cano a %.2f m do eixo dele)"
			% [view_label, closest, float(result["muzzle_distance"])])


# --- 3. Reaparecimento intacto -------------------------------------------------------------

func test_spawner_respawns_after_a_weapon_kill() -> void:
	add_node(make_floor())
	var holder := Node3D.new()
	add_node(holder)
	var spawner := Marker3D.new()
	spawner.set_script(SPAWNER_SCRIPT)
	spawner.position = Vector3(0.0, GROUND_Y, 0.0)
	spawner.set("respawn_delay_seconds", 0.5)
	holder.add_child(spawner)
	await wait_physics_frames(5)
	var first := spawner.get("enemy") as Enemy
	check(first != null, "o spawner cria o inimigo")
	if first == null:
		return
	var synthetic := _weapon_definitions()[-1]
	var weapon := _make_shooter(synthetic, Vector3(0.0, GROUND_Y + 0.9, 16.0), Vector3(0.0, GROUND_Y + 0.9, 0.0))
	await wait_physics_frames(3)
	var shots := 0
	while not first.is_dead() and shots < 50:
		_fire_once(weapon)
		shots += 1
	check(first.is_dead(), "a arma derruba o inimigo do spawner")
	await tree.create_timer(1.3).timeout
	var second := spawner.get("enemy") as Enemy
	check(second != null and second != first and not second.is_dead(), "um inimigo novo reaparece")
	if second == null:
		return
	await wait_physics_frames(3)
	check_eq(second.get_health().current_health, second.definition.max_health, "com vida cheia")
	check_eq(second.collision_layer, PhysicsLayers.ENEMIES, "de volta à camada de inimigos")
	var visual := second.get_node("%Model") as CharacterVisual
	check(visual.get_material() != null and visual.get_flash_strength() == 0.0, "visual novo, sem brilho de dano preso")
	# O novo inimigo pode ter começado a patrulhar: mira de novo nele.
	second.set_physics_process(false)
	weapon = _make_shooter(synthetic, Vector3(second.global_position.x, GROUND_Y + 0.9, 16.0), second.global_position + Vector3.UP * 0.9)
	await wait_physics_frames(3)
	_fire_once(weapon)
	check(second.get_health().current_health < second.definition.max_health, "e volta a receber dano da arma")


func test_wolf_reaper_uses_the_imported_model_and_combat_animations() -> void:
	var wolf := ENEMY_SCENE.instantiate() as Enemy
	wolf.enemy_id = &"wolf"
	add_node(wolf)
	var visual := wolf.get_node("%Model") as CharacterVisual
	check_eq(wolf.definition.id, &"wolf", "a definição do lobo chegou pelo registro")
	check_eq(visual.model_scene.resource_path, "res://assets/models/enemies/aurora/wolf.glb", "o encontro instancia o FBX convertido")
	for clip: StringName in [&"idle", &"walk", &"attack", &"hurt_heavy"]:
		check(visual.has_animation(clip), "o GLB importado fornece a animação %s" % clip)
	wolf._set_state(Enemy.State.PATROL)
	check_eq(visual.get_current_animation(), &"walk", "o início da patrulha toca a marcha adaptada")


func test_knight_uses_skinned_mesh_and_moves_the_upper_body() -> void:
	var knight := ENEMY_SCENE.instantiate() as Enemy
	knight.enemy_id = &"knighty"
	add_node(knight)
	var model := knight.get_node("%Model") as CharacterVisual
	var skeleton := model.get_skeleton()
	check(skeleton != null, "guarda com esqueleto importado")
	if skeleton == null:
		return
	var chest := skeleton.find_bone("chest")
	var player := model.get_animation_player()
	for clip: StringName in [&"idle", &"walk", &"run", &"attack", &"hurt", &"hurt_heavy"]:
		check(model.has_animation(clip), "clipe do guarda: %s" % clip)
		if not model.has_animation(clip):
			continue
		player.play(clip, 0)
		player.seek(0.0, true)
		var start := skeleton.get_bone_pose_rotation(chest)
		player.seek(player.current_animation_length * 0.23, true)
		check(start.angle_to(skeleton.get_bone_pose_rotation(chest)) > 0.001, "tronco animado: %s" % clip)
