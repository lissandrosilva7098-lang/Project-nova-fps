extends TestCase
## Fase 02.3: cursor escondido no gameplay, painel de desempenho desligado,
## diagnóstico do controle por camadas e desenho do controle em tempo real.
## Tudo aqui é SIMULAÇÃO: prova a lógica do jogo, não o Android real.

const GAME_SETTINGS_SCRIPT := preload("res://core/settings/game_settings.gd")
const OLD_SETTINGS_PATH := "user://teste_settings_antigo.cfg"

## Backend que não toca no motor e registra o estado do cursor.
class RecordingBackend extends MouseModeBackend:
	var mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
	var hidden_changes: Array[bool] = []

	func get_mode() -> Input.MouseMode:
		return mode

	func set_mode(new_mode: Input.MouseMode) -> void:
		mode = new_mode

	func _apply_cursor_hidden(hidden: bool) -> void:
		hidden_changes.append(hidden)


func _set_state(new_state: GameState.Id, previous_state: GameState.Id = GameState.Id.MAIN_MENU) -> void:
	EventBus.game_state_changed.emit(previous_state, new_state)


func _use_mouse() -> void:
	var event := InputEventMouseMotion.new()
	event.device = InputEvent.DEVICE_ID_MOUSE
	event.position = Vector2(300.0, 300.0)
	event.relative = Vector2(1.0, 0.0)
	event.screen_relative = event.relative
	Input.parse_input_event(event)


# --- Cursor ---------------------------------------------------------------------

func test_cursor_icon_is_transparent_during_mouse_gameplay_and_back_in_menus() -> void:
	var backend := RecordingBackend.new()
	InputService.set_mouse_backend(backend)
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	check(backend.is_cursor_hidden(), "no gameplay com mouse o ícone do cursor é transparente (mesmo se a captura falhar)")
	check(InputService.get_capture_info()["cursor_hidden"], "o diagnóstico mostra o cursor escondido")
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	await wait_frames(1)
	check(not backend.is_cursor_hidden(), "na pausa o cursor normal volta")
	_set_state(GameState.Id.GAMEPLAY, GameState.Id.PAUSED)
	await wait_frames(1)
	check(backend.is_cursor_hidden(), "ao voltar ao jogo, escondido de novo")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	await wait_frames(1)
	check(not backend.is_cursor_hidden(), "no menu principal o cursor aparece")
	check(backend.hidden_changes.size() >= 4, "cada troca chegou ao motor")
	InputService.set_mouse_backend(null)


func test_cursor_stays_hidden_while_android_keeps_refusing_the_capture() -> void:
	var backend := RecordingBackend.new()
	InputService.set_mouse_backend(backend)
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	# O Android recusa: o modo nunca vira CAPTURADO. Movimentos com posição andando.
	for index in 20:
		backend.mode = Input.MOUSE_MODE_VISIBLE
		var event := InputEventMouseMotion.new()
		event.device = InputEvent.DEVICE_ID_MOUSE
		event.position = Vector2(300.0 + index * 5.0, 300.0)
		event.relative = Vector2(5.0, 0.0)
		event.screen_relative = event.relative
		Input.parse_input_event(event)
		await wait_frames(1)
	check(backend.is_cursor_hidden(), "sem captura o ícone continua transparente: nada aparece ao mover o mouse")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	InputService.set_mouse_backend(null)


func test_hidden_cursor_texture_is_fully_transparent_and_saved_for_android() -> void:
	var texture := MouseModeBackend.get_hidden_cursor_texture()
	check(texture != null, "textura do cursor transparente criada")
	check_eq(texture.resource_path, MouseModeBackend.HIDDEN_CURSOR_PATH, "a textura tem caminho em user:// (o Android carrega o arquivo pelo caminho)")
	check(FileAccess.file_exists(MouseModeBackend.HIDDEN_CURSOR_PATH), "o PNG foi gravado em disco")
	var image := texture.get_image()
	var opaque := 0
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				opaque += 1
	check_eq(opaque, 0, "nenhum pixel visível")


# --- Painel de desempenho -------------------------------------------------------

func test_performance_overlay_is_off_by_default_even_in_debug_builds() -> void:
	var spec := GameSettings.get_spec(SettingKeys.DEBUG_PERFORMANCE_OVERLAY)
	check(spec != null, "configuração existe (opcional, nas opções)")
	check_eq(spec.default_value, false, "padrão desligado: não aparece no gameplay")


func test_old_saved_overlay_value_is_discarded_once_and_new_ones_are_kept() -> void:
	var config := ConfigFile.new()
	config.set_value("debug", "performance_overlay", true)
	config.set_value("audio", "master_volume", 0.4)
	config.save(OLD_SETTINGS_PATH)
	var settings: Node = GAME_SETTINGS_SCRIPT.new()
	settings._register_specs(SettingsSchema.build(DataRegistry.get_all(GraphicsPreset.CATEGORY)))
	settings._load_from_disk(OLD_SETTINGS_PATH)
	check_eq(settings.get_bool(SettingKeys.DEBUG_PERFORMANCE_OVERLAY), false, "valor 'ligado' gravado pela Fase 02.2 é descartado")
	settings.free()
	config.set_value("meta", "schema_version", 3)
	config.save(OLD_SETTINGS_PATH)
	settings = GAME_SETTINGS_SCRIPT.new()
	settings._register_specs(SettingsSchema.build(DataRegistry.get_all(GraphicsPreset.CATEGORY)))
	settings._load_from_disk(OLD_SETTINGS_PATH)
	check_eq(settings.get_bool(SettingKeys.DEBUG_PERFORMANCE_OVERLAY), true, "se o jogador ligar de novo (versão 3), a escolha é mantida")
	settings.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OLD_SETTINGS_PATH))


func test_f10_toggles_the_performance_overlay() -> void:
	var before := GameSettings.get_bool(SettingKeys.DEBUG_PERFORMANCE_OVERLAY)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F10
	key.keycode = KEY_F10
	key.pressed = true
	Input.parse_input_event(key)
	await wait_frames(2)
	check_eq(GameSettings.get_bool(SettingKeys.DEBUG_PERFORMANCE_OVERLAY), not before, "F10 liga/desliga o painel")
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	GameSettings.set_value(SettingKeys.DEBUG_PERFORMANCE_OVERLAY, before)
	await wait_frames(1)


# --- Camada Android -------------------------------------------------------------

func test_android_sources_decide_if_godot_registers_a_controller() -> void:
	var gamepad := {"name": "Machenike G5 Pro", "sources": AndroidInputDevices.SOURCE_GAMEPAD | AndroidInputDevices.SOURCE_JOYSTICK | AndroidInputDevices.SOURCE_KEYBOARD}
	check(AndroidInputDevices.godot_would_register(gamepad), "controle com GAMEPAD|JOYSTICK é registrado pelo Godot")
	check(AndroidInputDevices.describe_sources(int(gamepad["sources"])).contains("GAMEPAD"), "fontes legíveis")
	var keyboard_mode := {"name": "Machenike G5 Pro", "sources": AndroidInputDevices.SOURCE_KEYBOARD | AndroidInputDevices.SOURCE_MOUSE, "external": true}
	check(not AndroidInputDevices.godot_would_register(keyboard_mode), "em modo teclado/mouse o Godot NÃO registra como controle")
	check(AndroidInputDevices.looks_like_gamepad(keyboard_mode), "mas o diagnóstico destaca o dispositivo pelo nome")
	var fingerprint := {"name": "uinput-goodix", "sources": AndroidInputDevices.SOURCE_JOYSTICK}
	check(not AndroidInputDevices.godot_would_register(fingerprint), "leitor de digital é ignorado como o motor faz")
	check(AndroidInputDevices.describe_device(gamepad).contains("REGISTRA"), "texto de uma linha")
	if OS.get_name() != "Android":
		check(AndroidInputDevices.list_devices().is_empty(), "fora do Android a lista é vazia (sem erro)")


func test_layer_verdict_points_to_the_right_layer() -> void:
	var verdict := InputDiagnostics_verdict(true, 0, 0, 0, 0, 0, true)
	check(verdict.begins_with("camada 1"), "Android sem controle → camada 1")
	check(InputDiagnostics_verdict(true, 0, 0, 0, 5, 0, true).contains("modo teclado"), "teclas desconhecidas → modo teclado/mapeamento")
	check(InputDiagnostics_verdict(true, 1, 0, 0, 0, 0, true).begins_with("camada 2"), "Android vê, Godot não → camada 2")
	check(InputDiagnostics_verdict(true, 1, 1, 0, 0, 0, false).contains("SEM FOCO"), "sem eventos e sem foco → foco")
	check(InputDiagnostics_verdict(true, 1, 1, 0, 0, 3, true).contains("TOQUES"), "só toques → app de mapeamento")
	check(InputDiagnostics_verdict(true, 1, 1, 0, 0, 0, true).begins_with("camada 3"), "registrado sem eventos → camada 3")
	check(InputDiagnostics_verdict(true, 1, 1, 12, 0, 0, true).begins_with("camada 4"), "eventos chegando → jogo")
	check(InputDiagnostics_verdict(false, 0, 1, 2, 0, 0, true).begins_with("camada 4"), "fora do Android pula a camada 1")


func InputDiagnostics_verdict(a: bool, b: int, c: int, d: int, e: int, f: int, g: bool) -> String:
	var script: GDScript = load("res://ui/debug/input_diagnostics.gd")
	return script.layer_verdict(a, b, c, d, e, f, g)


# --- Desenho do controle --------------------------------------------------------

func test_gamepad_diagram_lights_buttons_axes_and_actions_in_real_time() -> void:
	var diagram := GamepadDiagram.new()
	add_node(diagram)
	var button := InputEventJoypadButton.new()
	button.device = 0
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	diagram.feed_event(button)
	check(diagram.is_button_lit(JOY_BUTTON_A), "A acende ao chegar o evento")
	check(not diagram.is_button_lit(JOY_BUTTON_B), "B continua apagado")
	var motion := InputEventJoypadMotion.new()
	motion.device = 0
	motion.axis = JOY_AXIS_TRIGGER_RIGHT
	motion.axis_value = 0.9
	diagram.feed_event(motion)
	check_near(diagram.get_axis_value(JOY_AXIS_TRIGGER_RIGHT), 0.9, 0.001, "gatilho direito mostrado")
	check_eq(diagram.get_joypad_event_count(), 2, "eventos contados")
	Input.action_press(InputActions.JUMP)
	check(diagram.get_active_action_labels().has("A pular"), "ação 'pular' marcada como ativa")
	Input.action_release(InputActions.JUMP)
	button.pressed = false
	diagram.feed_event(button)
	check(not diagram.is_button_lit(JOY_BUTTON_A), "soltar apaga")
	await wait_frames(1)
	for row: Array in GamepadDiagram.ACTION_ROWS:
		check(InputMap.has_action(row[0]), "ação '%s' do mapeamento esperado existe" % row[0])


func test_expected_controller_mapping_matches_the_game_actions() -> void:
	var expected := {
		InputActions.JUMP: JOY_BUTTON_A, InputActions.RELOAD: JOY_BUTTON_X, InputActions.INTERACT: JOY_BUTTON_Y,
		InputActions.SPRINT_TOGGLE: JOY_BUTTON_RIGHT_STICK, InputActions.TOGGLE_CAMERA: JOY_BUTTON_LEFT_STICK,
		InputActions.PAUSE: JOY_BUTTON_START, InputActions.OPTIONS: JOY_BUTTON_BACK,
	}
	for action: StringName in expected:
		var found := false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == expected[action]:
				found = true
		check(found, "'%s' no botão esperado" % action)
	var axes := {InputActions.FIRE: JOY_AXIS_TRIGGER_RIGHT, InputActions.AIM: JOY_AXIS_TRIGGER_LEFT,
		InputActions.MOVE_FORWARD: JOY_AXIS_LEFT_Y, InputActions.LOOK_RIGHT: JOY_AXIS_RIGHT_X}
	for action: StringName in axes:
		var found_axis := false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion and (event as InputEventJoypadMotion).axis == axes[action]:
				found_axis = true
		check(found_axis, "'%s' no eixo esperado" % action)
	for ui_action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
		var dpad := false
		for event: InputEvent in InputMap.action_get_events(ui_action):
			if event is InputEventJoypadButton:
				dpad = true
		check(dpad, "'%s' responde ao D-pad nos menus" % ui_action)


func test_input_diagnostics_shows_diagram_and_layer_verdict() -> void:
	var before := GameSettings.get_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS)
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, true)
	await wait_frames(2)
	var diagnostics: Node = tree.root.get_node("InputDiagnostics")
	var diagram: GamepadDiagram = null
	for child: Node in diagnostics.get_children():
		if child is GamepadDiagram:
			diagram = child
	check(diagram != null and diagram.visible, "o desenho do controle aparece com o diagnóstico")
	var text: String = diagnostics.build_text()
	check(text.contains("VEREDITO POR CAMADA"), "o texto traz o veredito por camada")
	check(text.contains("ANDROID enxerga"), "e a lista de dispositivos do Android")
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, before)
	await wait_frames(1)
