extends Control
## Tela de configurações.
##
## As abas e linhas são geradas a partir de `SettingsSchema`: declarar uma
## configuração nova no esquema já a faz aparecer aqui, sem editar esta tela.
## Abre como sobreposição, tanto no menu principal quanto na pausa.

## Emitido quando a tela é fechada pelo jogador.
signal closed

const _LIST_SEPARATION := 6
const CONSOLE = preload("res://ui/settings/settings_console_style.gd")
const SECTION_NOTES := {
	&"graphics": "Resolução, nitidez e desempenho",
	&"audio": "Volumes e mixagem",
	&"controls": "Sensibilidade, comandos e HUD de toque",
	&"interface": "Personalização dos ícones, sem alterar o HUD de combate",
	&"camera": "Campo de visão, conforto e perspectiva",
	&"debug": "Ferramentas de diagnóstico",
	&"credits": "Autoria e licenças dos recursos",
}
const HUD_EDITOR = preload("res://ui/settings/hud_layout_editor.gd")

## Seção de cada aba, na ordem das abas.
var _tab_sections: Array[StringName] = []
## chave da configuração (StringName) -> SettingRow
var _rows: Dictionary = {}
var _section_entry: Dictionary = {}
var _is_closing: bool = false
var _analog_note: Label
var _edit_hud: Button
var _hud_editor: Control

@onready var _section_note: Label = %SectionNote
@onready var _input_note: Label = %InputNote
@onready var _tabs: TabContainer = %Tabs
@onready var _close_button: Button = %CloseButton
@onready var _reset_button: Button = %ResetButton


func _ready() -> void:
	CONSOLE.apply_to(self)
	preload("res://ui/common/menu_backdrop.gd").mount(self, &"settings", 0.48)
	$SafeArea/Panel.add_theme_stylebox_override(&"panel",
		CONSOLE.plate(Color(0.016, 0.021, 0.031, 0.24), CONSOLE.EDGE, 18, 14, 3))
	_tabs.add_theme_stylebox_override(&"panel",
		CONSOLE.plate(Color(0.016, 0.021, 0.031, 0.33), CONSOLE.EDGE, 12, 10))
	var header := $SafeArea/Panel/Root/Header
	var emblem := LobbyIcon.new()
	emblem.name = "SettingsGlyph"
	emblem.icon = LobbyIcon.SETTINGS
	emblem.follow_menu_accent = true
	emblem.custom_minimum_size = Vector2(42, 42)
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(emblem)
	header.move_child(emblem, 0)
	resized.connect(queue_redraw)
	InputService.scheme_changed.connect(_update_input_note)
	_update_input_note(InputService.current_scheme)
	_build_tabs()
	_close_button.pressed.connect(close)
	_reset_button.pressed.connect(_on_reset_pressed)
	GameSettings.setting_changed.connect(_on_setting_changed)
	_refresh_analog_note()
	GameManager.push_back_handler(close)
	if InputService.current_scheme != InputService.Scheme.TOUCH:
		_tabs.get_tab_bar().grab_focus.call_deferred()


func _draw() -> void:
	# Fundo de contingência: as marcações ficam visíveis se a arte não estiver disponível.
	draw_rect(Rect2(Vector2.ZERO, size), MenuPalette.BLACK)
	for x: int in range(42, int(size.x), 64):
		draw_line(Vector2(x, 0.0), Vector2(x - 14.0, 14.0), CONSOLE.EDGE, 1.0)
		draw_line(Vector2(x, size.y), Vector2(x + 14.0, size.y - 14.0), CONSOLE.EDGE, 1.0)


func _update_input_note(scheme: int) -> void:
	match scheme:
		InputService.Scheme.TOUCH:
			_input_note.text = "TOQUE  /  ARRASTE PARA ROLAR"
		InputService.Scheme.GAMEPAD:
			_input_note.text = "DIRECIONAL  /  NAVEGAR"
		_:
			_input_note.text = "ESC  /  VOLTAR"


func _exit_tree() -> void:
	GameManager.remove_back_handler(close)


## Fecha a tela e grava as configurações em disco.
func close() -> void:
	if _is_closing:
		return
	_is_closing = true
	GameManager.remove_back_handler(close)
	GameSettings.save_now()
	closed.emit()
	queue_free()


func _build_tabs() -> void:
	for section: StringName in SettingsSchema.SECTION_ORDER:
		var specs := _get_section_specs(section)
		if specs.is_empty():
			continue
		var scroll := ScrollContainer.new()
		scroll.name = String(section)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override(&"separation", _LIST_SEPARATION)
		scroll.add_child(list)
		_tabs.add_child(scroll)
		_tabs.set_tab_title(_tabs.get_tab_count() - 1, str(SettingsSchema.SECTION_TITLES.get(section, section)))
		_tab_sections.append(section)
		if section == &"controls":
			_add_hud_entry(list)
			_section_entry[section] = _edit_hud
		for spec: SettingSpec in specs:
			var plate := PanelContainer.new()
			plate.add_theme_stylebox_override(&"panel",
				CONSOLE.plate(Color(CONSOLE.SURFACE, 0.72), CONSOLE.EDGE.darkened(0.35), 12, 1, 2))
			list.add_child(plate)
			var row := SettingRow.new()
			plate.add_child(row)
			row.setup(spec)
			_rows[spec.key] = row
			if not _section_entry.has(section):
				_section_entry[section] = row.primary_control()
			if spec.key == SettingKeys.CONTROLS_TOUCH_SHOW_STICK:
				_analog_note = Label.new()
				_analog_note.text = "Esconder o desenho não desativa o movimento por toque."
				_analog_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_analog_note.add_theme_color_override(&"font_color", MenuPalette.TEXT)
				list.add_child(_analog_note)
	_add_credits_tab()
	_tabs.tab_changed.connect(_on_tab_changed)
	_on_tab_changed(_tabs.current_tab)


func _add_credits_tab() -> void:
	var credits := VBoxContainer.new()
	credits.name = &"AssetCredits"
	credits.add_theme_constant_override(&"separation", 12)
	var headline := LobbyStyle.label("CRÉDITOS E LICENÇAS", 23, MenuPalette.TEXT)
	credits.add_child(headline)
	var body := RichTextLabel.new()
	body.name = &"AssetCreditText"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.focus_mode = Control.FOCUS_ALL
	body.selection_enabled = true
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override(&"normal_font_size", 17)
	# Texto puro: nenhuma string de licença é tratada como comando ou link
	# ativo. O mesmo conteúdo fica empacotado no APK para consulta.
	body.text = FileAccess.get_file_as_string("res://ASSET_CREDITS.md")
	credits.add_child(body)
	_tabs.add_child(credits)
	_tabs.set_tab_title(_tabs.get_tab_count() - 1, "Créditos")
	_tab_sections.append(&"credits")
	_section_entry[&"credits"] = body


func _on_tab_changed(index: int) -> void:
	if index >= 0 and index < _tab_sections.size():
		var section := _tab_sections[index]
		_section_note.text = str(SECTION_NOTES.get(section, ""))
		var bar := _tabs.get_tab_bar()
		var entry := _section_entry.get(section) as Control
		if entry != null:
			bar.focus_neighbor_bottom = bar.get_path_to(entry)
			entry.focus_neighbor_top = entry.get_path_to(bar)
	_reset_button.disabled = index >= 0 and index < _tab_sections.size() \
		and _tab_sections[index] == &"credits"


## Abre a aba pelo identificador do esquema, independente da ordem dos títulos.
func select_category(section: StringName) -> bool:
	var index := _tab_sections.find(section)
	if index < 0:
		return false
	_tabs.current_tab = index
	if section == &"controls" and _edit_hud != null and InputService.current_scheme != InputService.Scheme.TOUCH:
		_edit_hud.grab_focus.call_deferred()
	return true


func _add_hud_entry(list: VBoxContainer) -> void:
	_edit_hud = Button.new()
	_edit_hud.text = "Editar HUD de toque"
	_edit_hud.name = "EditHudButton"
	_edit_hud.custom_minimum_size = Vector2(0, 54)
	_edit_hud.pressed.connect(_open_hud_editor)
	_edit_hud.pressed.connect(func() -> void: AudioManager.play_ui(UiToneFactory.CLICK))
	list.add_child(_edit_hud)
	var explanation := LobbyStyle.label("Mova, redimensione, remova ou traga de volta qualquer botão de toque.", 16, CONSOLE.MUTED)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(explanation)


func _open_hud_editor() -> void:
	if is_instance_valid(_hud_editor) or _is_closing:
		return
	$SafeArea.hide()
	_hud_editor = HUD_EDITOR.new()
	_hud_editor.connect(&"closed", _on_hud_editor_closed)
	add_child(_hud_editor)


func _on_hud_editor_closed() -> void:
	_hud_editor = null
	if not _is_closing:
		$SafeArea.show()
		if InputService.current_scheme != InputService.Scheme.TOUCH:
			_edit_hud.grab_focus.call_deferred()


func _get_section_specs(section: StringName) -> Array[SettingSpec]:
	var result: Array[SettingSpec] = []
	for spec: SettingSpec in GameSettings.get_specs():
		if spec.get_section() == section:
			result.append(spec)
	return result


func _on_reset_pressed() -> void:
	var tab_index := _tabs.current_tab
	if tab_index < 0 or tab_index >= _tab_sections.size() or _tab_sections[tab_index] == &"credits":
		return
	GameSettings.reset_section(_tab_sections[tab_index])


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.INTERFACE_ICON_ACCENT:
		CONSOLE.apply_to(self)
	var row := _rows.get(key) as SettingRow
	if row != null:
		row.refresh()
	if key == SettingKeys.CONTROLS_TOUCH_SHOW_STICK:
		_refresh_analog_note()


func _refresh_analog_note() -> void:
	if _analog_note == null:
		return
	_analog_note.visible = not GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK)
	_analog_note.text = "Analógico invisível. A área de movimento continua ativa."
