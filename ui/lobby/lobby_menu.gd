class_name LobbyMenu
extends Control
## Menu do lobby (é o "menu de pausa" da Estação Limiar): tudo o que o antigo menu
## principal oferecia, mais os painéis.
##
## - Continuar (fecha o menu);
## - Atividades e os painéis (Personagem, Arsenal, Inventário, Habilidades, Mapa);
## - Configurações (a mesma tela do jogo, `ui/settings/settings_screen.tscn`);
## - Novo jogo, com confirmação DUPLA que avisa que apaga o progresso;
## - Informações (perfil, aparelho e "Copiar diagnóstico");
## - Sair do jogo (com confirmação; o progresso é salvo antes).
##
## "Voltar" com uma confirmação aberta fecha só a confirmação; com as configurações
## abertas, fecha as configurações (a própria tela trata); sem nada aberto, o
## `GameManager` despausa e o menu some.

signal resume_requested
signal panel_requested(panel_id: StringName)

const SETTINGS_SCENE := preload("res://ui/settings/settings_screen.tscn")
const NEW_GAME_WARNING := "Isto APAGA todo o progresso deste perfil: nível, experiência, inventário e equipamento.\nNão dá para desfazer."
const NEW_GAME_FINAL := "Última confirmação: apagar o progresso e recomeçar do zero?"
const QUIT_TEXT := "Sair do jogo? O progresso é salvo antes de fechar."
const MENU_GLYPHS := {
	&"ResumeButton": LobbyIcon.PLAY,
	&"ActivitiesButton": LobbyIcon.ACTIVITIES,
	&"SettingsButton": LobbyIcon.SETTINGS,
	&"CaptureButton": LobbyIcon.CAPTURE,
	&"InfoButton": LobbyIcon.INFO,
	&"NewGameButton": LobbyIcon.PLAY,
	&"QuitButton": LobbyIcon.RETURN,
}

var _settings_screen: Control = null
var _dialog: Control = null
var _dialog_step: int = 0
var _dialog_kind: StringName = &""
var _buttons: Dictionary = {}
var _status: Label = null

var _list: VBoxContainer = null


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = MenuPalette.BLACK
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	preload("res://ui/common/menu_backdrop.gd").mount(dim, &"lobby", 0.38)
	var safe := SafeAreaContainer.new()
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	safe.add_child(row)
	var frame := PanelContainer.new()
	frame.name = "Frame"
	frame.custom_minimum_size = Vector2(400, 0)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(LobbyStyle.GOLD, true, 24.0, 18.0))
	row.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	frame.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	column.add_child(head)
	var emblem := LobbyIcon.new()
	emblem.icon = LobbyIcon.EMBLEM
	emblem.follow_menu_accent = true
	emblem.custom_minimum_size = Vector2(40, 40)
	head.add_child(emblem)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override(&"separation", -2)
	head.add_child(titles)
	titles.add_child(LobbyStyle.label("ESTAÇÃO LIMIAR", 26, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM))
	titles.add_child(LobbyStyle.label("Menu", 16, LobbyStyle.MUTED))
	var line := ColorRect.new()
	line.color = MenuPalette.EDGE
	line.custom_minimum_size = Vector2(0, 2)
	column.add_child(line)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.add_theme_constant_override(&"separation", 6)
	column.add_child(_list)
	_add(&"ResumeButton", "Continuar", func() -> void: resume_requested.emit(), LobbyStyle.GOLD)
	_add(&"ActivitiesButton", "Atividades", func() -> void: panel_requested.emit(LobbyPanels.ACTIVITIES), LobbyStyle.GOLD)
	for id: StringName in LobbyPanels.BAR_ORDER:
		var panel_id := id
		_add(StringName("%sButton" % String(id).capitalize().replace(" ", "")), LobbyPanels.title_of(id),
			func() -> void: panel_requested.emit(panel_id))
	_add(&"SettingsButton", "Configurações", open_settings)
	_add(&"CaptureButton", "Capturar sem HUD", _on_capture_pressed)
	_add(&"InfoButton", "Informações", func() -> void: panel_requested.emit(LobbyPanels.INFO))
	_add(&"NewGameButton", "Novo jogo", request_new_game, HudStyle.DANGER)
	_add(&"QuitButton", "Sair do jogo", request_quit, HudStyle.DANGER)
	_status = LobbyStyle.label("", 16, HudStyle.WARNING)
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(360, 0)
	column.add_child(_status)


func _add(node_name: StringName, text: String, on_pressed: Callable, accent: Color = LobbyStyle.ICE) -> Button:
	var button := LobbyStyle.button(text, accent, 20)
	button.name = node_name
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var symbol := _menu_glyph(node_name)
	var icon := LobbyIcon.new()
	icon.icon = symbol
	icon.follow_menu_accent = true
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	icon.offset_left = 12
	icon.offset_top = -16
	icon.offset_right = 44
	icon.offset_bottom = 16
	button.add_child(icon)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		var plate := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		plate.content_margin_left = 55.0
		button.add_theme_stylebox_override(state, plate)
	button.custom_minimum_size = Vector2(350, 42)
	button.pressed.connect(on_pressed)
	_list.add_child(button)
	_buttons[node_name] = button
	return button


func _menu_glyph(node_name: StringName) -> StringName:
	if MENU_GLYPHS.has(node_name):
		return MENU_GLYPHS[node_name]
	for panel: StringName in LobbyPanels.BAR_ORDER:
		if node_name == StringName("%sButton" % String(panel).capitalize().replace(" ", "")):
			return LobbyPanels.ICONS[panel]
	return LobbyIcon.MENU


func _on_capture_pressed() -> void:
	GameCapture.request_capture()


func get_button(node_name: StringName) -> Button:
	return _buttons.get(node_name) as Button


func set_status(text: String) -> void:
	_status.text = text


## Ao aparecer: foco no Continuar (controle/teclado) e nada pendente.
func on_shown() -> void:
	_status.text = ""
	focus_default()


func focus_default() -> void:
	if InputService.current_scheme != InputService.Scheme.TOUCH:
		get_button(&"ResumeButton").grab_focus()


## Ao sumir: fecha confirmações e configurações abertas.
func on_hidden() -> void:
	close_dialog()
	if is_instance_valid(_settings_screen):
		_settings_screen.queue_free()
		_settings_screen = null


func is_settings_open() -> bool:
	return is_instance_valid(_settings_screen)


func get_settings_screen() -> Control:
	return _settings_screen if is_instance_valid(_settings_screen) else null


func open_settings() -> void:
	if is_settings_open():
		return
	_settings_screen = SETTINGS_SCENE.instantiate() as Control
	_settings_screen.connect(&"closed", _on_settings_closed)
	add_child(_settings_screen)


func _on_settings_closed() -> void:
	_settings_screen = null
	if visible and InputService.current_scheme != InputService.Scheme.TOUCH:
		get_button(&"SettingsButton").grab_focus()


# --- Confirmações --------------------------------------------------------------------

func is_dialog_open() -> bool:
	return is_instance_valid(_dialog)


## Passo atual da confirmação do novo jogo (0 = fechada, 1 = aviso, 2 = final).
func get_new_game_step() -> int:
	return _dialog_step if is_dialog_open() and _dialog_kind == &"NewGameDialog" else 0


func get_dialog() -> Control:
	return _dialog if is_instance_valid(_dialog) else null


## Novo jogo: 1º passo = aviso; 2º passo = confirmação final; só então apaga.
func request_new_game() -> void:
	_open_dialog(&"NewGameDialog", NEW_GAME_WARNING, "Entendi, continuar", _on_new_game_step_confirmed, 1)


func _on_new_game_step_confirmed() -> void:
	if _dialog_step == 1:
		close_dialog()
		_open_dialog(&"NewGameDialog", NEW_GAME_FINAL, "Apagar progresso e recomeçar", _on_new_game_step_confirmed, 2)
		return
	close_dialog()
	if not GameManager.start_new_game():
		set_status("Não foi possível criar o save. Verifique o armazenamento do aparelho.")


func request_quit() -> void:
	_open_dialog(&"QuitDialog", QUIT_TEXT, "Sair do jogo", _confirm_quit, 1)


func _confirm_quit() -> void:
	close_dialog()
	GameManager.quit_game()


func close_dialog() -> void:
	if is_instance_valid(_dialog):
		GameManager.remove_back_handler(close_dialog)
		if _dialog.get_parent() != null:
			_dialog.get_parent().remove_child(_dialog)
		_dialog.queue_free()
	_dialog = null
	_dialog_step = 0
	_dialog_kind = &""


func _open_dialog(dialog_name: StringName, text: String, confirm_text: String, on_confirm: Callable, step: int) -> void:
	close_dialog()
	_dialog_step = step
	_dialog_kind = dialog_name
	var cover := Control.new()
	cover.name = dialog_name
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(center)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(HudStyle.DANGER, true, 28.0, 22.0))
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	frame.add_child(column)
	if dialog_name == &"NewGameDialog":
		column.add_child(LobbyStyle.label("NOVO JOGO · PASSO %d DE 2" % step, 18, HudStyle.DANGER, LobbyStyle.FONT_MEDIUM))
	var message := LobbyStyle.label(text, 21)
	message.name = "Message"
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(560, 0)
	column.add_child(message)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override(&"separation", 14)
	column.add_child(buttons)
	var cancel := LobbyStyle.button("Cancelar", LobbyStyle.ICE, 20)
	cancel.name = "CancelButton"
	cancel.pressed.connect(close_dialog)
	buttons.add_child(cancel)
	var confirm := LobbyStyle.danger_button(confirm_text, 20)
	confirm.name = "ConfirmButton"
	confirm.pressed.connect(on_confirm)
	buttons.add_child(confirm)
	add_child(cover)
	_dialog = cover
	GameManager.push_back_handler(close_dialog)
	# O foco começa no Cancelar: um toque/botão a mais nunca apaga nada.
	if InputService.current_scheme != InputService.Scheme.TOUCH:
		cancel.grab_focus.call_deferred()
