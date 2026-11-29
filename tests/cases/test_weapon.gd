extends TestCase
## Testes da arma: definição, cadência, dano, munição, recarga, mira a partir
## da câmera (inclusive com o cano deslocado) e uso pelo jogador em 1ª e 3ª
## pessoa.

const PLAYER_SCENE := preload("res://player/player.tscn")
const TARGET_DISTANCE := 10.0
const TARGET_HEALTH := 5000.0
const TICK := 1.0 / 60.0

var _saved_perspective: String = ""


## Cenário mínimo: câmera na origem olhando para -Z, atirador e um alvo.
func _make_rig(weapon_definition: WeaponDefinition) -> Dictionary:
	var shooter := CharacterBody3D.new()
	shooter.collision_layer = PhysicsLayers.PLAYER
	shooter.collision_mask = 0
	add_node(shooter)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.6, 0.0)
	shooter.add_child(camera)
	var socket := Node3D.new()
	camera.add_child(socket)
	var weapon := WeaponController.new()
	weapon.auto_advance = false
	shooter.add_child(weapon)
	weapon.rng.seed = 12345
	weapon.setup(shooter, camera, socket)
	weapon.equip(weapon_definition)
	var target := _make_target(Vector3(0.0, 1.0, -TARGET_DISTANCE))
	# Corpos novos só entram no espaço de física no próximo tick.
	await wait_physics_frames(2)
	return {"shooter": shooter, "camera": camera, "socket": socket, "weapon": weapon, "target": target}


func _make_target(center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.ENEMIES
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.0, 1.0)
	shape.shape = box
	body.add_child(shape)
	var health := HealthComponent.new()
	health.max_health = TARGET_HEALTH
	body.add_child(health)
	add_node(body)
	return body


func _record_hit(hit_target: Node, damage: float, killed: bool, store: Array[Dictionary]) -> void:
	store.append({"target": hit_target, "damage": damage, "killed": killed})


func _record_angle(_origin: Vector3, end_point: Vector3, _did_hit: bool, camera: Camera3D, store: Array[float]) -> void:
	store.append(rad_to_deg((end_point - camera.global_position).angle_to(Vector3(0.0, 0.0, -1.0))))


func _definition(overrides: Dictionary = {}) -> WeaponDefinition:
	var base := DataRegistry.get_definition(WeaponDefinition.CATEGORY, &"zephyr_pulse") as WeaponDefinition
	var copy := base.duplicate() as WeaponDefinition
	copy.spread_degrees = 0.0
	# A arma real é semiautomática; estes testes exercitam o controlador também no
	# modo automático, então partem de FULL_AUTO (e cada teste pode sobrescrever).
	copy.fire_mode = WeaponDefinition.FireMode.FULL_AUTO
	for property: String in overrides:
		copy.set(property, overrides[property])
	return copy


func _run_seconds(weapon: WeaponController, seconds: float, tick: float = TICK) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		weapon.advance(tick)
		elapsed += tick


func _shots_fired_in(seconds: float, tick: float) -> int:
	var rig := await _make_rig(_definition({"magazine_size": 500, "reserve_ammo": 0}))
	var weapon := rig["weapon"] as WeaponController
	var counter: Array[int] = [0]
	weapon.shot_fired.connect(func(_origin: Vector3, _end: Vector3, _hit: bool) -> void: counter[0] += 1)
	weapon.set_trigger(true)
	_run_seconds(weapon, seconds, tick)
	weapon.set_trigger(false)
	return counter[0]


func test_definition_is_registered_and_valid() -> void:
	var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, &"zephyr_pulse") as WeaponDefinition
	check(definition != null, "a arma provisória está no DataRegistry")
	if definition == null:
		return
	check_eq(definition.validate().size(), 0, "a definição é válida")
	check_eq(definition.weapon_category, WeaponDefinition.Category.PULSE_RIFLE, "categoria de fuzil de pulso")
	check(not definition.has_tag(&"unknown"), "tags consultáveis")


func test_invalid_definition_reports_problems() -> void:
	var broken := WeaponDefinition.new()
	broken.id = &"broken"
	broken.damage = 0.0
	broken.magazine_size = 0
	check(broken.validate().size() >= 2, "dano e pente inválidos são apontados")


func test_equip_loads_model_ammo_and_muzzle() -> void:
	var rig := await _make_rig(_definition())
	var weapon := rig["weapon"] as WeaponController
	var socket := rig["socket"] as Node3D
	check_eq(weapon.magazine, 30, "pente cheio ao equipar")
	check_eq(weapon.reserve, 180, "reserva cheia ao equipar")
	check(weapon.get_muzzle() != null, "o modelo tem um cano (Muzzle)")
	check_eq(socket.get_child_count(), 1, "o modelo foi encaixado no socket")


func test_equip_by_id_and_unknown_id() -> void:
	var rig := await _make_rig(_definition())
	var weapon := rig["weapon"] as WeaponController
	check(weapon.equip_by_id(&"zephyr_pulse"), "equipa pelo id")
	check(not weapon.equip_by_id(&"arma_que_nao_existe"), "id desconhecido é recusado sem travar")
	check(weapon.definition != null, "a arma anterior permanece equipada")


func test_automatic_fire_matches_fire_rate() -> void:
	var rig := await _make_rig(_definition())
	var weapon := rig["weapon"] as WeaponController
	var counter: Array[int] = [0]
	weapon.shot_fired.connect(func(_origin: Vector3, _end: Vector3, _hit: bool) -> void: counter[0] += 1)
	weapon.set_trigger(true)
	_run_seconds(weapon, 1.0)
	var expected := weapon.definition.fire_rate_rpm / 60.0
	check(absi(counter[0] - int(expected)) <= 1, "%d rpm = cerca de %d tiros em 1 s (obtido %d)" % [int(weapon.definition.fire_rate_rpm), int(expected), counter[0]])
	check_eq(weapon.magazine, 30 - counter[0], "cada tiro gasta uma munição")


func test_fire_rate_is_independent_of_frame_rate() -> void:
	var at_30 := await _shots_fired_in(2.0, 1.0 / 30.0)
	var at_60 := await _shots_fired_in(2.0, 1.0 / 60.0)
	var at_144 := await _shots_fired_in(2.0, 1.0 / 144.0)
	var rpm := _definition().fire_rate_rpm
	var expected := int(2.0 * rpm / 60.0)
	check(absi(at_30 - at_60) <= 1 and absi(at_144 - at_60) <= 1,
		"mesmo número de tiros em 30/60/144 quadros por segundo (%d, %d, %d)" % [at_30, at_60, at_144])
	check(absi(at_60 - expected) <= 1, "2 s a %d rpm = %d tiros (obtido %d)" % [int(rpm), expected, at_60])


func test_hit_applies_damage_and_reports_kill() -> void:
	var rig := await _make_rig(_definition({"damage": 40.0, "magazine_size": 10}))
	var weapon := rig["weapon"] as WeaponController
	var target := rig["target"] as StaticBody3D
	var health := HealthComponent.find_on(target)
	health.setup(100.0)
	var hits: Array[Dictionary] = []
	weapon.target_hit.connect(_record_hit.bind(hits))
	var bus_hits: Array[bool] = []
	EventBus.target_hit.connect(func(_node: Node, _damage: float, killed: bool) -> void: bus_hits.append(killed))
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.35)
	weapon.set_trigger(false)
	check_eq(health.current_health, 0.0, "3 tiros de 40 derrubam 100 de vida")
	check(health.is_dead, "alvo morto")
	check_eq(hits.size(), 3, "um evento de acerto por tiro")
	check(hits.size() == 3 and hits[2]["killed"] and not hits[0]["killed"], "só o último tiro mata")
	check(hits.size() == 3 and hits[0]["target"] == target, "o evento aponta o alvo")
	check_eq(bus_hits.size(), 3, "EventBus.target_hit também é emitido")
	var shots_spent := 10 - weapon.magazine
	_run_seconds(weapon, 0.0)
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.3)
	check(health.current_health == 0.0 and hits.size() == 3, "alvo morto não recebe mais dano (gastou %d)" % shots_spent)


func test_wall_blocks_shots_before_target() -> void:
	var rig := await _make_rig(_definition({"damage": 10.0}))
	var weapon := rig["weapon"] as WeaponController
	var target := rig["target"] as StaticBody3D
	add_node(make_block(Vector3(0.0, 1.5, -4.0), Vector3(8.0, 4.0, 0.5)))
	var health := HealthComponent.find_on(target)
	var results: Array[bool] = []
	weapon.shot_fired.connect(func(_origin: Vector3, _end: Vector3, did_hit: bool) -> void: results.append(did_hit))
	await wait_physics_frames(2)
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.35)
	check_eq(health.current_health, TARGET_HEALTH, "a parede protege o alvo")
	check(results.size() > 0 and results[0], "o tiro atinge a parede")


func test_offset_muzzle_still_converges_on_the_aim_point() -> void:
	var rig := await _make_rig(_definition({"damage": 10.0}))
	var weapon := rig["weapon"] as WeaponController
	var socket := rig["socket"] as Node3D
	var target := rig["target"] as StaticBody3D
	socket.position = Vector3(0.45, -0.3, -0.5)
	weapon.equip(weapon.definition)
	var health := HealthComponent.find_on(target)
	var before := health.current_health
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.25)
	check(health.current_health < before, "tiro vindo do cano deslocado acerta o centro da mira")
	var origin_x: Array[float] = []
	weapon.shot_fired.connect(func(origin: Vector3, _end: Vector3, _hit: bool) -> void: origin_x.append(origin.x))
	_run_seconds(weapon, 0.2)
	check(origin_x.size() > 0 and origin_x[0] > 0.3, "o rastro sai do cano, não da câmera")


func test_spread_stays_inside_cone_and_varies() -> void:
	var rig := await _make_rig(_definition({"spread_degrees": 3.0, "magazine_size": 200}))
	var weapon := rig["weapon"] as WeaponController
	(rig["target"] as Node).queue_free()
	await wait_physics_frames(2)
	var camera := rig["camera"] as Camera3D
	var angles: Array[float] = []
	weapon.shot_fired.connect(_record_angle.bind(camera, angles))
	weapon.set_trigger(true)
	_run_seconds(weapon, 2.0)
	check(angles.size() >= 12, "tiros suficientes para medir (%d)" % angles.size())
	var widest := 0.0
	for angle in angles:
		widest = maxf(widest, angle)
	check(widest <= 3.6, "nenhum tiro sai do cone (maior %.2f°)" % widest)
	check(widest > 0.5, "há dispersão de fato (maior %.2f°)" % widest)


func test_empty_magazine_triggers_dry_fire_and_auto_reload() -> void:
	var rig := await _make_rig(_definition({"magazine_size": 5, "reserve_ammo": 20, "reload_seconds": 1.0}))
	var weapon := rig["weapon"] as WeaponController
	var dry: Array[int] = [0]
	weapon.dry_fired.connect(func() -> void: dry[0] += 1)
	var reloads: Array[int] = [0]
	weapon.reload_started.connect(func(_duration: float) -> void: reloads[0] += 1)
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.8)
	check_eq(weapon.magazine, 0, "pente esvaziou")
	check(weapon.is_reloading(), "recarga automática ao esvaziar com reserva")
	check_eq(reloads[0], 1, "a recarga começou uma vez")
	check(dry[0] <= 1, "clique de pente vazio não repete sem parar")


func test_reload_moves_ammo_from_reserve() -> void:
	var rig := await _make_rig(_definition({"magazine_size": 30, "reserve_ammo": 100, "reload_seconds": 1.0}))
	var weapon := rig["weapon"] as WeaponController
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.45)
	weapon.set_trigger(false)
	var used := 30 - weapon.magazine
	check(used > 0, "gastou munição (%d)" % used)
	check(weapon.request_reload(), "recarga manual aceita")
	check(weapon.is_reloading(), "recarregando")
	check(not weapon.request_reload(), "não inicia uma segunda recarga")
	_run_seconds(weapon, 0.5)
	check(weapon.is_reloading(), "ainda recarregando na metade do tempo")
	weapon.set_trigger(true)
	var before_hold := weapon.magazine
	_run_seconds(weapon, 0.1)
	check_eq(weapon.magazine, before_hold, "não dispara durante a recarga")
	weapon.set_trigger(false)
	_run_seconds(weapon, 0.6)
	check(not weapon.is_reloading(), "recarga terminou")
	check_eq(weapon.magazine, 30, "pente completo")
	check_eq(weapon.reserve, 100 - used, "a reserva paga exatamente o que foi usado")


func test_reload_refused_when_full_or_without_reserve() -> void:
	var rig := await _make_rig(_definition({"reserve_ammo": 0}))
	var weapon := rig["weapon"] as WeaponController
	check(not weapon.request_reload(), "pente cheio não recarrega")
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.3)
	weapon.set_trigger(false)
	check(not weapon.request_reload(), "sem reserva não recarrega")


func test_semi_auto_fires_once_per_press() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, false)
	var rig := await _make_rig(_definition({"fire_mode": WeaponDefinition.FireMode.SEMI_AUTO}))
	var weapon := rig["weapon"] as WeaponController
	weapon.set_trigger(true)
	_run_seconds(weapon, 1.0)
	check_eq(weapon.magazine, 29, "segurar o gatilho dispara um único tiro")
	weapon.set_trigger(false)
	_run_seconds(weapon, 0.2)
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.3)
	check_eq(weapon.magazine, 28, "novo toque dispara de novo")
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, true)


func test_continuous_fire_on_semi_auto_preserves_cadence_and_stops_on_release() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, true)
	var rig := await _make_rig(_definition({"fire_mode": WeaponDefinition.FireMode.SEMI_AUTO, "pellets": 3}))
	var weapon := rig["weapon"] as WeaponController
	var counter: Array[int] = [0]
	weapon.shot_fired.connect(func(_a: Vector3, _b: Vector3, _c: bool) -> void: counter[0] += 1)
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.5)
	check(weapon.magazine < 29, "segurar repete disparos semiautomáticos")
	check_eq(counter[0], (30 - weapon.magazine) * 3, "três projéteis por disparo preservados")
	weapon.set_trigger(false)
	var remaining := weapon.magazine
	_run_seconds(weapon, 0.5)
	check_eq(weapon.magazine, remaining, "soltar interrompe os tiros")
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.2)
	check(weapon.magazine < remaining, "novo toque volta a disparar")


func test_shotgun_fires_every_pellet() -> void:
	var rig := await _make_rig(_definition({"pellets": 5, "damage": 4.0, "fire_mode": WeaponDefinition.FireMode.SEMI_AUTO}))
	var weapon := rig["weapon"] as WeaponController
	var health := HealthComponent.find_on(rig["target"] as StaticBody3D)
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.1)
	check_eq(health.current_health, TARGET_HEALTH - 20.0, "5 projéteis de 4 de dano")
	check_eq(weapon.magazine, 29, "um disparo gasta uma munição, não uma por projétil")


func test_refill_restores_ammo_and_cancels_reload() -> void:
	var rig := await _make_rig(_definition({"reload_seconds": 5.0}))
	var weapon := rig["weapon"] as WeaponController
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.3)
	weapon.set_trigger(false)
	weapon.request_reload()
	weapon.refill_ammo()
	check(not weapon.is_reloading(), "refill cancela a recarga")
	check_eq(weapon.magazine, 30, "pente cheio")
	check_eq(weapon.reserve, 180, "reserva cheia")


func test_effects_show_tracer_and_impact() -> void:
	var rig := await _make_rig(_definition())
	var weapon := rig["weapon"] as WeaponController
	weapon.set_trigger(true)
	_run_seconds(weapon, 0.05)
	weapon.set_trigger(false)
	var counts := weapon.get_effects().get_active_counts()
	check(counts.x >= 1, "um rastro visível após o disparo")
	check(counts.y >= 1, "um impacto visível após o acerto")
	await tree.create_timer(0.4).timeout
	counts = weapon.get_effects().get_active_counts()
	check_eq(counts, Vector2i.ZERO, "os efeitos somem sozinhos")


func _spawn_player_with_target(perspective: String) -> Dictionary:
	_saved_perspective = GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE)
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, perspective)
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	var target := _make_target(Vector3(0.0, 1.0, -TARGET_DISTANCE))
	await wait_physics_frames(60)
	return {"player": player, "target": target}


func test_player_fires_with_input_in_both_perspectives() -> void:
	for perspective: String in ["first_person", "third_person"]:
		var setup := await _spawn_player_with_target(perspective)
		var player := setup["player"] as Player
		var health := HealthComponent.find_on(setup["target"] as StaticBody3D)
		var weapon := player.get_weapon()
		var ammo_before := weapon.magazine
		Input.action_press(InputActions.FIRE)
		await wait_physics_frames(30)
		release_all_input()
		check(health.current_health < TARGET_HEALTH, "%s: o disparo do jogador atinge o alvo" % perspective)
		check(weapon.magazine < ammo_before, "%s: gasta munição" % perspective)
		player.queue_free()
		(setup["target"] as Node).queue_free()
		await wait_physics_frames(3)
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, _saved_perspective)


func test_player_reload_input_and_respawn_refill() -> void:
	var setup := await _spawn_player_with_target("third_person")
	var player := setup["player"] as Player
	var weapon := player.get_weapon()
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(20)
	release_all_input()
	var spent := weapon.magazine
	check(spent < 30, "gastou munição")
	Input.action_press(InputActions.RELOAD)
	await wait_physics_frames(3)
	release_all_input()
	check(weapon.is_reloading(), "a tecla de recarga inicia a recarga")
	player.get_health().apply_damage(DamageInfo.create(Player.MAX_HEALTH * 2.0))
	check(not weapon.is_reloading(), "morrer cancela a recarga")
	var back := await wait_until(func() -> bool: return not player.is_dead(), 240)
	check(back, "o jogador reaparece")
	check_eq(weapon.magazine, 30, "reaparece com o pente cheio")
	check_eq(weapon.reserve, 180, "reaparece com a reserva cheia")
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, _saved_perspective)


func test_dead_player_cannot_fire() -> void:
	var setup := await _spawn_player_with_target("third_person")
	var player := setup["player"] as Player
	var health := HealthComponent.find_on(setup["target"] as StaticBody3D)
	player.get_health().apply_damage(DamageInfo.create(Player.MAX_HEALTH * 2.0))
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(30)
	release_all_input()
	check_eq(health.current_health, TARGET_HEALTH, "jogador morto não dispara")
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, _saved_perspective)
