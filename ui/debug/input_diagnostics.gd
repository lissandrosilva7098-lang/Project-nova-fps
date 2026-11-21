extends CanvasLayer
## Autoload `InputDiagnostics` — diagnóstico de entrada (controle, mouse e toque).
##
## Serve para descobrir, no aparelho, se um problema de entrada está na
## detecção do dispositivo, no mapeamento ou na ação do jogo. Mostra o que o
## Godot realmente recebeu: controles detectados (nome, id, guid, se o mapeamento
## é conhecido), eixos e botões já mapeados, ações de gameplay, o estado da
## captura do mouse, pedidos de "voltar" do Android e os últimos eventos brutos
## (controle, teclado, mouse e toque).
##
## Fase 02.3: à esquerda, o desenho do controle em tempo real (`GamepadDiagram`)
## e, no texto, o veredito por CAMADA (Android → Godot → mapeamento → ação), com
## a lista de dispositivos que o próprio Android enxerga (`AndroidInputDevices`).
##
## Opcional e desligado por padrão: Opções → Depuração → "Diagnóstico de entrada"
## (ou F9). Desligado, não processa nada. "Copiar relatório" põe o texto na área
## de transferência e grava `user://input_diagnostics.txt`.

const REFRESH_SECONDS := 0.1
const MAX_EVENTS := 40
const SHOWN_EVENTS := 12
const MOTION_LOG_SECONDS := 0.25
const AXIS_LOG_STEP := 0.15
const REPORT_PATH := "user://input_diagnostics.txt"
const ANDROID_REFRESH_SECONDS := 2.0
const AXIS_NAMES: Array[String] = ["LX", "LY", "RX", "RY", "LT", "RT"]
const BUTTON_NAMES: Array[String] = [
	"A", "B", "X", "Y", "Back", "Guide", "Start", "L3", "R3", "LB", "RB",
	"Cima", "Baixo", "Esq", "Dir", "Misc1/L2", "Paddle1/R2", "Paddle2", "Paddle3", "Paddle4", "Touchpad",
]
const ACTION_LABELS := {
	InputActions.FIRE: "fogo", InputActions.AIM: "mira", InputActions.JUMP: "pular",
	InputActions.SPRINT: "correr", InputActions.RELOAD: "recarregar", InputActions.INTERACT: "interagir",
	InputActions.TOGGLE_CAMERA: "câmera", InputActions.PAUSE: "pausa", InputActions.OPTIONS: "opções",
}

var _events: Array[String] = []
var _elapsed: float = 0.0
var _refresh_accumulator: float = 0.0
var _last_motion_log: float = -10.0
var _axis_last: Dictionary = {}
var _back_requests: int = 0
var _panel: PanelContainer = null
var _label: Label = null
var _status: Label = null
var _diagram: GamepadDiagram = null
var _android_devices: Array[Dictionary] = []
var _android_refresh: float = ANDROID_REFRESH_SECONDS
var _unknown_keys: int = 0
var _touches: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 95
	_build_ui()
	GameSettings.setting_changed.connect(_on_setting_changed)
	_apply_enabled()


func _build_ui() -> void:
	_diagram = GamepadDiagram.new()
	_diagram.position = Vector2(16.0, 16.0)
	_diagram.size = Vector2(560.0, 500.0)
	add_child(_diagram)
	_panel = PanelContainer.new()
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -640.0
	_panel.offset_right = -16.0
	_panel.offset_top = 16.0
	_panel.offset_bottom = 640.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 14)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(600.0, 0.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_label)
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	var copy := Button.new()
	copy.text = "Copiar relatório"
	copy.add_theme_font_size_override(&"font_size", 16)
	copy.pressed.connect(copy_report)
	buttons.add_child(copy)
	var close := Button.new()
	close.text = "Fechar"
	close.add_theme_font_size_override(&"font_size", 16)
	close.pressed.connect(func() -> void: GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, false))
	buttons.add_child(close)
	_status = Label.new()
	_status.add_theme_font_size_override(&"font_size", 14)
	buttons.add_child(_status)


func is_enabled() -> bool:
	return GameSettings.get_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS)


func _apply_enabled() -> void:
	var enabled := is_enabled()
	visible = enabled
	set_process(enabled)
	set_process_input(true)
	if not enabled:
		_events.clear()
		_axis_last.clear()
		_android_devices.clear()
		_android_refresh = ANDROID_REFRESH_SECONDS
		_unknown_keys = 0
		_touches = 0
		if _diagram != null:
			_diagram.reset()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.DEBUG_INPUT_DIAGNOSTICS:
		_apply_enabled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_enabled():
		_back_requests += 1
		_log("Android: pedido de VOLTAR (ignorados até agora: %d)" % InputService.get_ignored_back_requests())


func _process(delta: float) -> void:
	_elapsed += delta
	_refresh_accumulator += delta
	_android_refresh += delta
	if _android_refresh >= ANDROID_REFRESH_SECONDS and AndroidInputDevices.is_available():
		_android_refresh = 0.0
		_android_devices = AndroidInputDevices.list_devices()
	if _refresh_accumulator >= REFRESH_SECONDS:
		_refresh_accumulator = 0.0
		_label.text = build_text()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_F9:
			GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, not is_enabled())
			return
	if is_enabled():
		_record(event)


## Texto curto de um evento de entrada, ou "" se não vale registrar.
static func describe_event(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		var name := BUTTON_NAMES[button.button_index] if button.button_index >= 0 and button.button_index < BUTTON_NAMES.size() else "?"
		return "Controle id %d botão %d (%s) %s" % [button.device, button.button_index, name, "PRESSIONADO" if button.pressed else "solto"]
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		var axis_name := AXIS_NAMES[motion.axis] if motion.axis >= 0 and motion.axis < AXIS_NAMES.size() else "?"
		return "Controle id %d eixo %d (%s) %+.2f" % [motion.device, motion.axis, axis_name, motion.axis_value]
	if event is InputEventKey:
		var key := event as InputEventKey
		return "Tecla %s (física %s, código %d) dispositivo %d %s" % [
			OS.get_keycode_string(key.keycode), OS.get_keycode_string(key.physical_keycode),
			int(key.physical_keycode), key.device, "pressionada" if key.pressed else "solta"]
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		return "Mouse botão %d %s dispositivo %d máscara %d" % [mouse.button_index, "pressionado" if mouse.pressed else "solto", mouse.device, mouse.button_mask]
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		return "Toque id %d %s dispositivo %d" % [touch.index, "ENCOSTOU" if touch.pressed else "soltou", touch.device]
	return ""


func _record(event: InputEvent) -> void:
	_diagram.feed_event(event)
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_UNKNOWN and (event as InputEventKey).physical_keycode == KEY_UNKNOWN:
		_unknown_keys += 1
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_touches += 1
	if event is InputEventMouseMotion:
		if _elapsed - _last_motion_log >= MOTION_LOG_SECONDS:
			_last_motion_log = _elapsed
			var motion := event as InputEventMouseMotion
			_log("Mouse mov relativo(%.0f,%.0f) posição(%.0f,%.0f) dispositivo %d máscara %d" % [
				motion.screen_relative.x, motion.screen_relative.y, motion.position.x, motion.position.y,
				motion.device, motion.button_mask])
		return
	if event is InputEventScreenDrag:
		return
	if event is InputEventJoypadMotion:
		var axis_event := event as InputEventJoypadMotion
		var key := "%d:%d" % [axis_event.device, axis_event.axis]
		var previous := float(_axis_last.get(key, 0.0))
		if absf(axis_event.axis_value - previous) < AXIS_LOG_STEP and not (axis_event.axis_value == 0.0 and previous != 0.0):
			return
		_axis_last[key] = axis_event.axis_value
	var text := describe_event(event)
	if not text.is_empty():
		_log(text)


func _log(text: String) -> void:
	_events.push_front("%6.1fs %s" % [_elapsed, text])
	if _events.size() > MAX_EVENTS:
		_events.resize(MAX_EVENTS)


## Eventos registrados, do mais novo para o mais antigo (testes).
func get_events() -> Array[String]:
	return _events


func build_text(include_all_events: bool = false) -> String:
	var lines := PackedStringArray()
	lines.append("== DIAGNÓSTICO DE ENTRADA ==  (F9 liga/desliga)")
	lines.append("Esquema: %s   Gameplay: %s   Janela com foco: %s" % [
		InputService.get_scheme_label(), "sim" if GameManager.state == GameState.Id.GAMEPLAY else "não",
		"sim" if DisplayServer.window_is_focused() else "não"])
	var capture := InputService.get_capture_info()
	lines.append("Cursor: quer capturar=%s  motor confirma=%s  tentativas=%d  reafirmações=%d" % [
		_yes_no(capture["wanted"]), _yes_no(capture["confirmed"]), capture["attempts"], capture["reasserts"]])
	lines.append("Mouse: botões pressionados=%s   Voltar do Android: recebidos=%d ignorados=%d" % [
		str(InputService.get_mouse_buttons_down()), _back_requests, InputService.get_ignored_back_requests()])
	var pads := Input.get_connected_joypads()
	lines.append("Controles detectados pelo Godot: %d" % pads.size())
	for device: int in pads:
		lines.append(_describe_pad(device))
	if pads.is_empty():
		lines.append("  (nenhum: o Android não entregou o controle ao Godot, ou ele está em modo teclado/outro)")
	lines.append("Dispositivos que o ANDROID enxerga:")
	if not AndroidInputDevices.is_available():
		lines.append("  (só no Android)")
	elif _android_devices.is_empty():
		lines.append("  (lista vazia: a API do Android não respondeu)")
	for info: Dictionary in _android_devices:
		if bool(info.get("external", false)) or AndroidInputDevices.looks_like_gamepad(info):
			lines.append("  " + AndroidInputDevices.describe_device(info))
	lines.append("VEREDITO POR CAMADA: " + layer_verdict(
		AndroidInputDevices.is_available(), count_android_gamepads(_android_devices), pads.size(),
		_diagram.get_joypad_event_count(), _unknown_keys, _touches, DisplayServer.window_is_focused()))
	lines.append("Ações: " + _describe_actions())
	lines.append("Movimento (%.2f, %.2f)  Olhar (%.2f, %.2f)" % [
		Input.get_axis(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT), Input.get_axis(InputActions.MOVE_FORWARD, InputActions.MOVE_BACK),
		Input.get_axis(InputActions.LOOK_LEFT, InputActions.LOOK_RIGHT), Input.get_axis(InputActions.LOOK_UP, InputActions.LOOK_DOWN)])
	lines.append("Últimos eventos brutos:")
	var shown := _events.size() if include_all_events else mini(SHOWN_EVENTS, _events.size())
	for index in shown:
		lines.append("  " + _events[index])
	if _events.is_empty():
		lines.append("  (nada recebido ainda: mexa o mouse, aperte um botão do controle ou toque na tela)")
	return "\n".join(lines)


func _describe_pad(device: int) -> String:
	var lines := PackedStringArray()
	lines.append(" id %d '%s'  guid=%s" % [device, Input.get_joy_name(device), Input.get_joy_guid(device)])
	lines.append("   mapeamento conhecido=%s  layout=%s  vibração=%s" % [
		_yes_no(Input.is_joy_known(device)), GamepadMapping.describe(GameSettings.get_string(SettingKeys.CONTROLS_GAMEPAD_LAYOUT)),
		_yes_no(InputService.can_rumble())])
	var axes := PackedStringArray()
	for axis in AXIS_NAMES.size():
		axes.append("%s %+.2f" % [AXIS_NAMES[axis], Input.get_joy_axis(device, axis as JoyAxis)])
	lines.append("   eixos (já mapeados): " + "  ".join(axes))
	var pressed := PackedStringArray()
	for button in BUTTON_NAMES.size():
		if Input.is_joy_button_pressed(device, button as JoyButton):
			pressed.append(BUTTON_NAMES[button])
	lines.append("   botões: " + (", ".join(pressed) if not pressed.is_empty() else "(nenhum)"))
	return "\n".join(lines)


func _describe_actions() -> String:
	var active := PackedStringArray()
	for action: StringName in ACTION_LABELS:
		if Input.is_action_pressed(action):
			active.append(ACTION_LABELS[action])
	return ", ".join(active) if not active.is_empty() else "(nenhuma)"


## Controles que o Godot registraria, entre os dispositivos do Android.
static func count_android_gamepads(devices: Array[Dictionary]) -> int:
	var count := 0
	for info: Dictionary in devices:
		if AndroidInputDevices.godot_would_register(info):
			count += 1
	return count


## Em que camada a entrada do controle para, a partir do que já foi observado.
static func layer_verdict(android_available: bool, android_gamepads: int, godot_gamepads: int,
		joypad_events: int, unknown_keys: int, touches: int, window_focused: bool) -> String:
	if joypad_events > 0:
		return "camada 4 (jogo): eventos do controle chegando (%d). Confira no desenho se o botão certo acende e se a ação marca verde; se o botão errado acender, troque o Layout do controle." % joypad_events
	if android_available and android_gamepads == 0:
		if unknown_keys > 0:
			return "camada 1 (Android): nenhum dispositivo se declara controle, mas chegaram teclas desconhecidas — o controle está em modo teclado/mapeamento. Troque o modo do G5 Pro (modo Android/Xbox/PC) e desligue o mapeamento de teclas do app Machenike ou do Game Space."
		return "camada 1 (Android): o Android não vê nenhum controle. Confira o pareamento/cabo/receptor e o modo do G5 Pro; veja acima como cada dispositivo se apresenta."
	if android_gamepads > 0 and godot_gamepads == 0:
		return "camada 2 (Godot): o Android vê um controle mas o Godot não o registrou. Desconecte e reconecte o controle com o jogo aberto."
	if godot_gamepads == 0:
		return "camada 2 (Godot): nenhum controle registrado pelo motor."
	if joypad_events == 0:
		if not window_focused:
			return "camada 3 (foco): o controle está registrado, mas a janela do jogo está SEM FOCO — os botões vão para outra janela/tela. Toque ou clique na janela do jogo."
		if touches > 0:
			return "camada 3 (sistema): controle registrado, nenhum evento dele chegou, mas chegaram TOQUES. Um app de mapeamento (Game Space/Machenike) pode estar convertendo os botões em toques: desligue o mapeamento para o NOVA."
	return "camada 3 (eventos): controle registrado, mas nenhum botão/eixo chegou ainda. Aperte botões; se nada acender, o sistema está retendo os eventos (app de mapeamento, modo do controle)."


static func _yes_no(value: bool) -> String:
	return "sim" if value else "NÃO"


## Relatório completo (para colar em uma conversa): sistema, estado e todos os eventos guardados.
func build_report() -> String:
	var header := PackedStringArray()
	header.append("Projeto NOVA — relatório de entrada")
	header.append("Aparelho: %s  Sistema: %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()])
	header.append("Godot: %s  Renderizador: %s" % [Engine.get_version_info().get("string", "?"), RenderCapabilities.get_rendering_method()])
	header.append("Janela: %s  Taxa da tela: %.0f Hz" % [str(DisplayServer.window_get_size()), FramePacing.get_display_refresh_rate()])
	header.append("Layout do controle: %s   Modo de mira: %s" % [
		GameSettings.get_string(SettingKeys.CONTROLS_GAMEPAD_LAYOUT), GameSettings.get_string(SettingKeys.CONTROLS_AIM_MODE)])
	header.append("")
	return "\n".join(header) + build_text(true)


func copy_report() -> void:
	var report := build_report()
	DisplayServer.clipboard_set(report)
	var written := false
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(report)
		file.close()
		written = true
	_status.text = " copiado%s" % (" e salvo" if written else "")
