extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")


func _button(index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = index
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _axis(index: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = index
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _player() -> Player:
	var outdoor := Node3D.new()
	add_node(outdoor)
	outdoor.add_to_group(ExplorationRover.WORLD_GROUP)
	outdoor.add_child(make_floor(Vector2(130, 130)))
	var actor := PLAYER_SCENE.instantiate() as Player
	outdoor.add_child(actor)
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.04))
	await wait_physics_frames(14)
	return actor


func test_sabia_gamepad_uses_context_buttons_and_independent_pedals() -> void:
	var actor := await _player()
	var aim_before := InputService.current_scheme
	var weapon := actor.get_weapon()
	check(actor.summon_exploration_vehicle(), "Sabiá chamado em solo aberto")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	await wait_physics_frames(7)
	var rounds := weapon.magazine
	var initial_id := weapon.definition.id
	# Encosta na lateral olhando para fora: Y não exige alinhar a mira ao carro.
	actor.global_position = rover.global_position + Vector3(1.55, 0.08, 0)
	actor.rotation.y = -PI * 0.5
	await wait_physics_frames(14)
	_button(JOY_BUTTON_Y, true)
	_button(JOY_BUTTON_Y, false)
	await wait_physics_frames(3)
	check(actor.is_riding_exploration_vehicle(), "Y embarca pela lateral, sem virar a mira para o carro")
	check_eq(weapon.definition.id, initial_id, "Y de embarque não inicia a troca de arma")
	check_eq(GameplayHud.rover_interact_key_for(InputService.Scheme.GAMEPAD, false), "Y", "HUD de embarque")
	check_eq(GameplayHud.rover_interact_key_for(InputService.Scheme.GAMEPAD, true), "B", "HUD de desembarque")
	var origin := rover.global_position
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait_physics_frames(18)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	check(rover.global_position.distance_to(origin) < 0.20, "analógico longitudinal não substitui o RT")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.88)
	_axis(JOY_AXIS_LEFT_X, 0.52)
	await wait_physics_frames(55)
	check(rover.speed > 4.0 and rover.global_position.distance_to(origin) > 2.0, "RT acelera e move o veículo")
	check(absf(rover.global_rotation.y) > 0.23, "analógico esquerdo dirige enquanto RT acelera")
	check_eq(weapon.magazine, rounds, "RT não atira enquanto sentado")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.91)
	await wait_physics_frames(32)
	check_near(rover.speed, 0.0, 0.15, "LT vence RT simultâneo e freia até parar")
	check(not actor.is_aiming(), "LT não usa ADS de combate no veículo")
	await wait_physics_frames(14)
	check(rover.speed >= -0.001, "segurar LT não vira ré")
	_button(JOY_BUTTON_B, true)
	_button(JOY_BUTTON_B, false)
	await wait_physics_frames(10)
	check(not actor.is_riding_exploration_vehicle(), "B desembarca em local livre")
	check(not tree.paused, "B é consumido em condução e não abre menu")
	check_eq(weapon.magazine, rounds, "nem RT ainda segurado dispara ao sair")
	check(not actor.is_aiming(), "nem LT ainda segurado liga a mira ao sair")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait_physics_frames(4)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait_physics_frames(8)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check(weapon.magazine < rounds, "nova pressão de RT a pé dispara normalmente")
	InputService.call(&"_set_scheme", aim_before)


func test_sabia_gamepad_y_out_of_range_remains_weapon_swap() -> void:
	var actor := await _player()
	var weapon := actor.get_weapon()
	var scheme := InputService.current_scheme
	weapon.set_loadout([&"nemesis_vortex", &"lumen"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "primeira arma equipada para verificar gesto")
	await wait_physics_frames(22)
	check(actor.summon_exploration_vehicle(), "veículo existe mas ficará estacionado longe")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	rover.global_position += Vector3(-9.0, 0.0, -10.0)
	_button(JOY_BUTTON_Y, true)
	await wait_physics_frames(4)
	_button(JOY_BUTTON_Y, false)
	await wait_physics_frames(35)
	check(not actor.is_riding_exploration_vehicle(), "Y não teletransporta até um veículo distante")
	check_eq(weapon.definition.id, &"lumen", "Y longe do veículo alterna arma")
	InputService.call(&"_set_scheme", scheme)


func test_sabia_gamepad_android_trigger_fallback_matches_the_rover_pedals() -> void:
	var source := AndroidInputDevices.SOURCE_KEYBOARD
	var down := AndroidInputBridge.KEY_ACTION_DOWN
	for binding: Array in [[105, InputActions.ROVER_THROTTLE, InputActions.ROVER_BRAKE], [104, InputActions.ROVER_BRAKE, InputActions.ROVER_THROTTLE]]:
		var event := GamepadMapping.bridge_event_for_android_key(binding[0], source, 5, down, 0, [])
		check(event is InputEventJoypadMotion, "gatilho digital Android vira eixo de pressão")
		if event != null:
			check(InputMap.event_is_action(event, binding[1], true), "a ponte usa o pedal esperado")
			check(not InputMap.event_is_action(event, binding[2], true), "sem trocar acelerador e freio")
