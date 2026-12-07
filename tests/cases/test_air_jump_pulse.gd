extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const Pulse := preload("res://combat/pulse_grenade.gd")


func _player() -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.06))
	await wait_physics_frames(20)
	return player


func _action(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(action: StringName) -> void:
	_action(action, true)
	await wait_physics_frames(2)
	_action(action, false)
	await wait_physics_frames(2)


func test_air_jump_needs_a_second_press_and_recharges_only_on_landing() -> void:
	var player := await _player()
	await _tap(InputActions.JUMP)
	check(not player.is_on_floor() and player.has_air_jump_charge(), "primeiro pulo abre uma carga aérea")
	check(await wait_until(func() -> bool: return player.velocity.y < -0.4, 75), "começa a cair antes do segundo toque")
	var camera := player.get_camera_rig().get_camera()
	var normal_fov := camera.fov
	Input.action_press(InputActions.MOVE_RIGHT)
	await _tap(InputActions.JUMP)
	check(not player.has_air_jump_charge(), "segundo toque consome a carga")
	check(player.velocity.y > 4.8, "segundo toque aplica empuxo mesmo na descida")
	check(player.velocity.x > 2.0, "analógico/tecla orienta impulso lateral")
	check(await wait_until(func() -> bool: return camera.fov > normal_fov + 0.35, 8), "propulsão também aparece na câmera")
	Input.action_release(InputActions.MOVE_RIGHT)
	var before := player.velocity.y
	await _tap(InputActions.JUMP)
	check(player.velocity.y < before, "terceiro toque não concede impulso nem voo")
	check(await wait_until(func() -> bool: return player.is_on_floor(), 180), "força e gravidade levam de volta ao piso")
	await _tap(InputActions.JUMP)
	check(player.has_air_jump_charge(), "novo pulo real depois de aterrissar abre nova carga")


func test_holding_jump_or_teleporting_never_adds_an_extra_lift() -> void:
	var player := await _player()
	_action(InputActions.JUMP, true)
	var peak := 0.0
	for frame: int in 76:
		await wait_physics_frames(1)
		peak = maxf(peak, player.global_position.y)
	_action(InputActions.JUMP, false)
	check(peak > 1.2 and peak < 1.8, "manter pressionado preserva somente o salto primário")
	await _tap(InputActions.JUMP)
	check(player.has_air_jump_charge(), "nova decolagem concede carga")
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 5.0))
	await wait_physics_frames(3)
	check(not player.has_air_jump_charge(), "respawn cancela carga anterior")
	await _tap(InputActions.JUMP)
	check(player.velocity.y < 0.0, "aparecer em queda não concede salto extra gratuito")


func test_aimed_pulse_launch_has_independent_cooldown_and_combat_guard() -> void:
	var player := await _player()
	var mapping := InputActions.gamepad_events_for(InputActions.PULSE_GRENADE)
	check(mapping.size() == 1 and (mapping[0] as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER,
		"RB é o atalho exclusivo do controle para a granada")
	var start := player.get_camera_rig().get_camera().global_position
	await _tap(InputActions.PULSE_GRENADE)
	var pulses := tree.get_nodes_in_group(&"nova_pulse_grenades")
	check_eq(pulses.size(), 1, "pressionar ação realmente lança um orbe")
	if pulses.is_empty():
		return
	var pulse := pulses[0] as Node3D
	check(pulse.global_position.z < start.z - 0.18, "trajetória avança na mira")
	check(player.get_pulse_cooldown_remaining() > 7.7 and not player.is_pulse_ready(), "relógio vem do lançador")
	var cooldown := player.get_pulse_cooldown_remaining()
	await _tap(InputActions.PULSE_GRENADE)
	check_eq(tree.get_nodes_in_group(&"nova_pulse_grenades").size(), 1, "cooldown impede lançamento repetido")
	check(player.get_pulse_cooldown_remaining() < cooldown, "tempo continua avançando")
	check_eq(player.super_energy(), 1.0, "Véu anterior não perde a carga com o pulso")
	player.set_combat_enabled(false)
	await wait_physics_frames(3)
	check(tree.get_nodes_in_group(&"nova_pulse_grenades").is_empty(), "desligar combate cancela o orbe pendente")
	await _tap(InputActions.PULSE_GRENADE)
	check(not player.is_pulse_ready(), "não se arremessa no Bastião")
	player.set_combat_enabled(true)
	check(await wait_until(func() -> bool: return player.is_pulse_ready(), 530), "recarga termina pelo relógio de física")
	await _tap(InputActions.PULSE_GRENADE)
	check_eq(tree.get_nodes_in_group(&"nova_pulse_grenades").size(), 1, "habilidade realmente reutilizável")


func _dummy(at: Vector3, layer: int) -> HealthComponent:
	var body := make_block(at, Vector3(0.36, 0.85, 0.36))
	body.collision_layer = layer
	add_node(body)
	var health := HealthComponent.new()
	body.add_child(health)
	health.setup(100.0)
	return health


func test_pulse_warns_then_only_hits_exposed_enemies_once() -> void:
	add_node(make_floor())
	add_node(make_block(Vector3(0.85, 0.95, 0.0), Vector3(0.22, 1.9, 2.3)))
	var exposed := _dummy(Vector3(-0.80, 0.43, -1.10), PhysicsLayers.ENEMIES)
	var covered := _dummy(Vector3(1.36, 0.43, 0.0), PhysicsLayers.ENEMIES)
	var friendly := _dummy(Vector3(-0.76, 0.43, 1.05), PhysicsLayers.PLAYER)
	var pulse := Pulse.new()
	pulse.position = Vector3(0.0, 0.45, 0.0)
	add_node(pulse)
	check(await wait_until(func() -> bool: return pulse.phase == Pulse.Phase.CHARGING, 90), "contato com o piso inicia sinal")
	check((pulse.get_node("AvisoDeArea") as MeshInstance3D).visible, "círculo de aviso aparece antes do pulso")
	check_near(exposed.current_health, 100.0, 0.001, "sem dano antes do aviso")
	check(await wait_until(func() -> bool: return pulse.phase == Pulse.Phase.DISCHARGED, 90), "sinal termina com onda")
	check((pulse.get_node("FrenteDaOnda") as MeshInstance3D).visible, "explosão tem frente de onda volumétrica")
	check(exposed.current_health < 86.0, "inimigo visível recebe pressão iônica")
	check_eq(covered.current_health, 100.0, "parede protege o inimigo")
	check_eq(friendly.current_health, 100.0, "sem arremessador, não atinge outros corpos do jogador")
	var after := exposed.current_health
	# Descarte após a nova cauda de fumaça/áudio. O contrato é a
	# duração do efeito e não o antigo valor fixo de 32 quadros.
	var expiration := ceili(Pulse.DECAY_SECONDS * Engine.physics_ticks_per_second) + 8
	var pulse_id := pulse.get_instance_id()
	check(await wait_until(func() -> bool: return not is_instance_id_valid(pulse_id), expiration),
		"orbe some dentro da duração do efeito")
	check_eq(exposed.current_health, after, "efeito visual final não repete dano")


func test_keyboard_hud_reads_real_pulse_seconds_without_using_veil_slot() -> void:
	var player := await _player()
	var prior_scheme := InputService.current_scheme
	var prior_touch := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, "auto")
	InputService._set_scheme(InputService.Scheme.KEYBOARD_MOUSE)
	var layer := preload("res://ui/hud/game_hud.tscn").instantiate()
	add_node(layer)
	var hud := layer.get_node("GameplayHud") as GameplayHud
	await wait_frames(2)
	var indicator := hud.get_node("%PowerStrip") as Control
	check(indicator.visible and indicator.get("_throw_seconds") == 0,
		"ícone da granada pronta usa seu próprio espaço")
	await _tap(InputActions.PULSE_GRENADE)
	await wait_frames(2)
	var seconds := ceili(player.get_pulse_cooldown_remaining())
	check_eq(indicator.get("_throw_seconds"), seconds, "o ícone lê a recarga real")
	check(not hud.get_ability_state(1).is_timing(), "HUD do Véu continua pronto")
	InputService._set_scheme(InputService.Scheme.GAMEPAD)
	await wait_frames(2)
	check(indicator.visible, "a faixa de ícones permanece com controle")
	InputService._set_scheme(InputService.Scheme.TOUCH)
	await wait_frames(2)
	check(not indicator.is_visible_in_tree(),
		"HUD móvel usa o contador do botão dedicado, sem duplicação")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, prior_touch)
	InputService._set_scheme(prior_scheme)
