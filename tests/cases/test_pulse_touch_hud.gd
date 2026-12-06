extends TestCase

const PLAYER := preload("res://player/player.tscn")
const TOUCH := preload("res://ui/hud/touch/touch_controls.tscn")
const LOBBY := preload("res://ui/lobby/lobby_hud.tscn")


func test_touch_pulse_uses_actual_player_cooldown_and_is_hidden_in_orion() -> void:
	var previous_mode := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, InputService.TOUCH_MODE_ALWAYS)
	add_node(make_floor())
	var player := PLAYER.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	var touch_controls := TOUCH.instantiate() as TouchControls
	add_node(touch_controls)
	await wait_frames(2)
	var button := touch_controls.get_elements().get(TouchControls.ELEMENT_PULSE) as TouchButton
	check(button != null and button.is_visible_in_tree(), "Pulso disponível no HUD de combate")
	check(button.action == InputActions.PULSE_GRENADE, "o botão usa a ação real de Pulso")
	check(player.is_pulse_ready(), "a granada está pronta")
	var tap := InputEventScreenTouch.new()
	tap.index = 12
	tap.pressed = true
	button._gui_input(tap)
	tap.pressed = false
	button._gui_input(tap)
	await wait_physics_frames(3)
	await wait_frames(1)
	check(not button.is_held(), "toque rápido solta seu botão")
	check(player.get_pulse_cooldown_remaining() > 0, "o toque acionou a granada de verdade")
	check(button._pulse_seconds == ceili(player.get_pulse_cooldown_remaining()), "a leitura vem do relógio real do jogador")

	var hud := LOBBY.instantiate() as LobbyHud
	add_node(hud)
	await wait_frames(2)
	var lobby_touch := hud.get_node("TouchHost/TouchControls") as TouchControls
	var lobby_pulse := lobby_touch.get_elements().get(TouchControls.ELEMENT_PULSE) as TouchButton
	check(not lobby_pulse.visible, "o botão de combate fica oculto no Órion")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, previous_mode)
