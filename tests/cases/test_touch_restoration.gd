extends TestCase

class CountingWeapon extends WeaponController:
	var count: int = 0
	func _fire_once() -> void:
		magazine -= 1
		count += 1

func test_hold_repeats_preserving_weapon_definition_and_release_stops() -> void:
	var weapon := CountingWeapon.new()
	weapon.auto_advance = false
	add_node(weapon)
	var definition := WeaponDefinition.new()
	definition.fire_mode = WeaponDefinition.FireMode.SEMI_AUTO
	definition.fire_rate_rpm = 300.0
	definition.pellets = 3
	weapon.definition = definition
	weapon.magazine = 30
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, true)
	weapon.set_trigger(true)
	for tick in 60:
		weapon.advance(1.0 / 60.0)
	check(absi(weapon.count - 5) <= 1, "segurar respeita 300 RPM")
	check_eq(definition.pellets, 3, "quantidade de projéteis preservada")
	check_eq(definition.fire_mode, WeaponDefinition.FireMode.SEMI_AUTO, "dados originais intactos")
	weapon.set_trigger(false)
	var before := weapon.count
	for tick in 30:
		weapon.advance(1.0 / 60.0)
	check_eq(weapon.count, before, "soltar para os tiros")
	weapon.set_trigger(true)
	weapon.advance(0.05)
	check(weapon.count > before, "novo toque retoma")

func test_drag_on_fire_aims_only_with_the_owning_finger() -> void:
	var button := TouchButton.new()
	button.action = InputActions.FIRE
	add_node(button)
	var touch := InputEventScreenTouch.new()
	touch.index = 5
	touch.pressed = true
	button._gui_input(touch)
	InputService.clear_look_delta()
	var drag := InputEventScreenDrag.new()
	drag.index = 5
	drag.screen_relative = Vector2(20, -10)
	button._gui_input(drag)
	check(not InputService.consume_look_delta().is_zero_approx(), "arrastar no tiro gira a mira")
	drag.index = 6
	button._gui_input(drag)
	check(InputService.consume_look_delta().is_zero_approx(), "outro dedo não gira pelo botão")
	button.release()

func test_sprint_lock_survives_finger_release_and_cancels_on_new_touch() -> void:
	var stick := VirtualStick.new()
	add_node(stick)
	var touch := InputEventScreenTouch.new()
	touch.index = 2
	touch.position = Vector2(100, 100)
	touch.pressed = true
	stick._gui_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = touch.position + Vector2(0, -stick.radius)
	stick._gui_input(drag)
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.SPRINT), "dentro do círculo só anda")
	drag.position = touch.position + Vector2(0, -stick.radius * 1.3)
	stick._gui_input(drag)
	touch.pressed = false
	stick._gui_input(touch)
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.SPRINT), "corrida continua sem dedo")
	check(Input.is_action_pressed(InputActions.MOVE_FORWARD), "movimento continua sem dedo")
	touch.pressed = true
	stick._gui_input(touch)
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.SPRINT), "novo toque cancela trava")
	stick.release()
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.MOVE_FORWARD), "limpeza cancela movimento")
