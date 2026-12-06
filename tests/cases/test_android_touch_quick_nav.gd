extends TestCase
## Android publishes device presence through the native probe, which is simulated
## here while exercising the same policy and instantiated LobbyHud buttons.

const LOBBY := preload("res://ui/lobby/lobby_hud.tscn")
const IDS := [LobbyPanels.CHARACTER, LobbyPanels.ARSENAL, LobbyPanels.INVENTORY, LobbyPanels.ABILITIES]


func _expect(hud: LobbyHud, shown: bool, context: String) -> void:
	for id: StringName in IDS:
		check(hud.get_bar_button(id).is_visible_in_tree() == shown, "%s: %s" % [context, id])
	check(hud.get_bar_button(LobbyPanels.ACTIVITIES).is_visible_in_tree(), "%s: Atividades preservadas" % context)
	check(hud.get_menu_button().is_visible_in_tree(), "%s: menu preservado" % context)


func test_only_four_shortcuts_follow_android_presence_and_input_fallback() -> void:
	var hud := LOBBY.instantiate() as LobbyHud
	add_node(hud)
	await wait_frames(2)
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	InputService._update_quick_nav_presence(false)
	InputService._note_quick_nav_input(touch)
	_expect(hud, true, "somente toque")

	var mouse := InputEventMouseMotion.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	InputService._note_quick_nav_input(mouse)
	var key := InputEventKey.new()
	key.keycode = KEY_VOLUMEUP
	key.physical_keycode = KEY_VOLUMEUP
	key.pressed = true
	InputService._note_quick_nav_input(key)
	_expect(hud, true, "mouse emulado e volume não mudam a barra")

	var previous_touch_controls := InputService.are_touch_controls_shown()
	InputService._update_quick_nav_presence(true)
	_expect(hud, false, "teclado ou controle conectado sem primeiro uso")
	InputService._note_quick_nav_input(touch)
	_expect(hud, false, "toque não vence dispositivo ainda conectado")
	check(InputService.are_touch_controls_shown() == previous_touch_controls, "a política não altera controles de movimento ou combate")
	InputService._update_quick_nav_presence(false)
	_expect(hud, true, "último dispositivo desconectado")

	key.keycode = KEY_I
	key.physical_keycode = KEY_I
	InputService._note_quick_nav_input(key)
	_expect(hud, false, "primeira tecla real antes da enumeração/DeskPad")
	InputService._note_quick_nav_input(touch)
	_expect(hud, true, "volta ao toque sem dispositivo enumerado")

	var joy := InputEventJoypadButton.new()
	joy.button_index = JOY_BUTTON_A
	joy.pressed = true
	InputService._note_quick_nav_input(joy)
	_expect(hud, false, "primeiro botão do controle antes da enumeração")
	InputService._note_quick_nav_input(touch)
	_expect(hud, true, "retorno do controle ao toque")
