extends TestCase
## Testes do disparo pela entrada: toque rápido, toque prolongado, soltar e
## apertar de novo, cadência, multitoque e isolamento do toque emulado como
## mouse (causa do disparo contínuo observado no celular).
##
## Os eventos são SIMULADOS (`Input.parse_input_event`). Isso valida a lógica
## do jogo, não o hardware: o toque real continua precisando de teste no aparelho.

const PLAYER_SCENE := preload("res://player/player.tscn")
const TOUCH_SCENE := preload("res://ui/hud/touch/touch_controls.tscn")
const TARGET_DISTANCE := 10.0
const TARGET_HEALTH := 5000.0


## Conta quantas vezes a ação de disparo foi PRESSIONADA (bordas de subida).
class PressCounter extends Node:
	var presses: int = 0

	func _input(event: InputEvent) -> void:
		if event.is_action_pressed(InputActions.FIRE):
			presses += 1


func _spawn() -> Dictionary:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	var target := StaticBody3D.new()
	target.collision_layer = PhysicsLayers.ENEMIES
	target.collision_mask = 0
	target.position = Vector3(0.45, 1.0, -TARGET_DISTANCE)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.0, 1.0)
	shape.shape = box
	target.add_child(shape)
	var health := HealthComponent.new()
	health.max_health = TARGET_HEALTH
	target.add_child(health)
	add_node(target)
	await wait_physics_frames(40)
	return {"player": player, "weapon": player.get_weapon(), "health": health}


func _send_fire(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = InputActions.FIRE
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)


func _touch(index: int, pressed: bool, position: Vector2 = Vector2.ZERO) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = position
	return event


func _emulated_mouse(pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.device = InputEvent.DEVICE_ID_EMULATION
	event.position = Vector2(300.0, 300.0)
	return event


func _automatic_definition(weapon: WeaponController) -> WeaponDefinition:
	var automatic := weapon.definition.duplicate() as WeaponDefinition
	automatic.fire_mode = WeaponDefinition.FireMode.FULL_AUTO
	automatic.spread_degrees = 0.0
	return automatic


func test_the_real_weapon_is_semi_automatic() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	check_eq(weapon.definition.id, &"zephyr_pulse", "arma inicial")
	check_eq(weapon.definition.fire_mode, WeaponDefinition.FireMode.SEMI_AUTO, "a Pulso Zéfiro é semiautomática")
	check(weapon.definition.fire_rate_rpm > 0.0, "cadência definida na arma")


func test_quick_tap_shorter_than_a_physics_tick_fires_exactly_once() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	_send_fire(true)
	_send_fire(false)
	await wait_physics_frames(8)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "um toque rápido = um único disparo")
	await wait_physics_frames(30)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "e nenhum disparo extra depois")


func test_holding_the_button_does_not_repeat_a_semi_automatic_weapon() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, false)
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	_send_fire(true)
	await wait_physics_frames(90)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "segurar por 1,5 s dispara uma vez")
	_send_fire(false)
	await wait_physics_frames(10)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "soltar não dispara")
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, true)


func test_release_and_press_again_fires_again() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	for _tap in 3:
		_send_fire(true)
		await wait_physics_frames(3)
		_send_fire(false)
		await wait_physics_frames(15)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 3, "cada novo toque dispara de novo")


func test_cadence_limits_rapid_taps() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	var frames := 30
	for _tap in 15:
		_send_fire(true)
		await wait_physics_frames(1)
		_send_fire(false)
		await wait_physics_frames(1)
	var elapsed := float(frames) / 60.0
	var maximum := int(elapsed / weapon.definition.get_fire_interval()) + 2
	var fired := weapon.definition.magazine_size - weapon.magazine
	check(fired >= 2, "toques rápidos ainda disparam (%d)" % fired)
	check(fired <= maximum, "a cadência da arma limita os disparos (%d <= %d)" % [fired, maximum])


func test_automatic_weapons_still_repeat_while_held_and_tap_fires_once() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	weapon.equip(_automatic_definition(weapon))
	_send_fire(true)
	await wait_physics_frames(60)
	_send_fire(false)
	await wait_physics_frames(5)
	var held_shots := weapon.definition.magazine_size - weapon.magazine
	var expected := weapon.definition.fire_rate_rpm / 60.0
	check(absf(float(held_shots) - expected) <= 2.0, "segurar dispara na cadência da arma (%d, esperado ~%.1f)" % [held_shots, expected])
	weapon.refill_ammo()
	_send_fire(true)
	_send_fire(false)
	await wait_physics_frames(20)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "um toque curto em arma automática = um disparo")


func test_touch_button_tap_and_hold_with_the_real_button() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, false)
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	var host := Control.new()
	host.size = Vector2(1280.0, 720.0)
	add_node(host)
	var controls := TOUCH_SCENE.instantiate() as TouchControls
	host.add_child(controls)
	await wait_frames(3)
	var fire := controls.get_elements()[TouchControls.ELEMENT_FIRE] as TouchButton
	fire._gui_input(_touch(0, true))
	await wait_physics_frames(3)
	fire._gui_input(_touch(0, false))
	await wait_physics_frames(15)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "um toque no botão da tela = um disparo")
	fire._gui_input(_touch(0, true))
	await wait_physics_frames(90)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 2, "segurar o botão não repete a arma semiautomática")
	fire._gui_input(_touch(0, false))
	await wait_physics_frames(10)
	check(not Input.is_action_pressed(InputActions.FIRE), "soltar o dedo encerra o estado de disparo")
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, true)


func test_second_finger_on_the_fire_button_does_not_double_fire() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, false)
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	var counter := PressCounter.new()
	add_node(counter)
	var host := Control.new()
	host.size = Vector2(1280.0, 720.0)
	add_node(host)
	var controls := TOUCH_SCENE.instantiate() as TouchControls
	host.add_child(controls)
	await wait_frames(3)
	var fire := controls.get_elements()[TouchControls.ELEMENT_FIRE] as TouchButton
	fire._gui_input(_touch(1, true))
	fire._gui_input(_touch(2, true))
	await wait_physics_frames(6)
	check_eq(counter.presses, 1, "dois dedos no mesmo botão geram uma única ação de disparo")
	fire._gui_input(_touch(2, false))
	await wait_physics_frames(3)
	check(Input.is_action_pressed(InputActions.FIRE), "soltar o dedo que não iniciou o toque não solta o botão")
	fire._gui_input(_touch(1, false))
	await wait_physics_frames(15)
	check(not Input.is_action_pressed(InputActions.FIRE), "soltar o dedo original solta o botão")
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "um único disparo no total")
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, true)


func test_emulated_mouse_from_touch_never_fires() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	Input.parse_input_event(_emulated_mouse(true))
	await wait_physics_frames(10)
	check(not Input.is_action_pressed(InputActions.FIRE), "clique emulado pelo toque não aciona 'fire'")
	check_eq(weapon.magazine, weapon.definition.magazine_size, "nenhum disparo por toque emulado")
	Input.parse_input_event(_emulated_mouse(false))
	await wait_physics_frames(3)


func test_resting_finger_on_the_stick_does_not_cause_continuous_fire() -> void:
	# Reproduz o bug do celular: o primeiro dedo (analógico) vira "mouse esquerdo
	# pressionado" no Godot. Com o mapeamento por dispositivo isso não dispara.
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	weapon.equip(_automatic_definition(weapon))
	Input.parse_input_event(_emulated_mouse(true))
	await wait_physics_frames(60)
	check_eq(weapon.magazine, weapon.definition.magazine_size, "1 s com o dedo no analógico: nenhum disparo, nem em arma automática")
	var host := Control.new()
	host.size = Vector2(1280.0, 720.0)
	add_node(host)
	var controls := TOUCH_SCENE.instantiate() as TouchControls
	host.add_child(controls)
	await wait_frames(3)
	var fire := controls.get_elements()[TouchControls.ELEMENT_FIRE] as TouchButton
	fire._gui_input(_touch(1, true))
	await wait_physics_frames(3)
	fire._gui_input(_touch(1, false))
	await wait_physics_frames(30)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "tocar no botão com o outro dedo apoiado = um disparo")
	Input.parse_input_event(_emulated_mouse(false))
	await wait_physics_frames(3)


func test_physical_mouse_button_fires_even_with_shift_held() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.shift_pressed = true
	check_eq(press.device, InputEvent.DEVICE_ID_MOUSE, "o evento de mouse físico usa DEVICE_ID_MOUSE")
	Input.parse_input_event(press)
	await wait_physics_frames(3)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	await wait_physics_frames(15)
	check_eq(weapon.magazine, weapon.definition.magazine_size - 1, "clique do mouse físico com Shift (correndo) dispara uma vez")


func test_losing_focus_releases_the_trigger() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	weapon.equip(_automatic_definition(weapon))
	_send_fire(true)
	await wait_physics_frames(10)
	check(weapon.magazine < weapon.definition.magazine_size, "estava disparando")
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_physics_frames(3)
	var after_focus_loss := weapon.magazine
	await wait_physics_frames(30)
	check_eq(weapon.magazine, after_focus_loss, "ao perder o foco o disparo é encerrado")
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_send_fire(false)
