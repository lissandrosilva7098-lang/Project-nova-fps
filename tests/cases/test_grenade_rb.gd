extends TestCase

const ACTOR := preload("res://player/player.tscn")


func test_grenade_rb_launches_without_spending_ammo_and_rt_still_fires() -> void:
	add_node(make_floor())
	var player := add_node(ACTOR.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.06))
	await wait_physics_frames(18)
	var rifle := player.get_weapon()
	var rounds := rifle.magazine
	check(rounds > 0, "começa com arma carregada")
	var rb := InputEventJoypadButton.new()
	rb.device = 0
	rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	rb.pressed = true
	rb.pressure = 1.0
	Input.parse_input_event(rb)
	Input.flush_buffered_events()
	await wait_physics_frames(4)
	check_eq(tree.get_nodes_in_group(&"nova_pulse_grenades").size(), 1, "RB cria a granada real")
	check(player.get_pulse_cooldown_remaining() > 0.0, "o arremesso entra em recarga")
	check_eq(rifle.magazine, rounds, "RB não gasta munição")
	check(not Input.is_action_pressed(InputActions.FIRE), "a ação de disparar permanece solta")
	check(not Input.is_action_pressed(InputActions.ABILITY_2), "RB não aciona uma segunda ação de combate")
	var release := rb.duplicate() as InputEventJoypadButton
	release.pressed = false
	release.pressure = 0.0
	Input.parse_input_event(release)
	var rt := InputEventJoypadMotion.new()
	rt.device = 0
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	Input.parse_input_event(rt)
	Input.flush_buffered_events()
	await wait_physics_frames(4)
	check(rifle.magazine < rounds, "RT dispara a mesma arma")
	var idle := rt.duplicate() as InputEventJoypadMotion
	idle.axis_value = 0.0
	Input.parse_input_event(idle)
	Input.flush_buffered_events()


func test_grenade_rb_android_fallback_maps_the_same_button() -> void:
	var event := GamepadMapping.bridge_event_for_android_key(103, AndroidInputDevices.SOURCE_KEYBOARD,
		5, AndroidInputBridge.KEY_ACTION_DOWN, 0, [])
	check(event is InputEventJoypadButton, "caso Android em que RB é recebido como tecla")
	if event != null:
		check(InputMap.event_is_action(event, InputActions.PULSE_GRENADE, true), "saída da ponte lança granada")
		check(not InputMap.event_is_action(event, InputActions.FIRE, true), "a ponte também não duplica o disparo")
