extends Control
## Tela de configurações.
##
## As abas e linhas são geradas a partir de `SettingsSchema`: declarar uma
## configuração nova no esquema já a faz aparecer aqui, sem editar esta tela.
## Abre como sobreposição, tanto no menu principal quanto na pausa.

## Emitido quando a tela é fechada pelo jogador.
signal closed

const _LIST_SEPARATION := 8
const HUD_EDITOR = preload("res://ui/settings/hud_layout_editor.gd")

## Seção de cada aba, na ordem das abas.
var _tab_sections: Array[StringName] = []
## chave da configuração (StringName) -> SettingRow
var _rows: Dictionary = {}
var _is_closing: bool = false
var _analog_warning: Label
var _edit_hud: Button
var _hud_editor: Control

@onready var _tabs: TabContainer = %Tabs
@onready var _close_button: Button = %CloseButton
@onready var _reset_button: Button = %ResetButton


func _ready() -> void:
	_build_tabs()
	_close_button.pressed.connect(close)
	_reset_button.pressed.connect(_on_reset_pressed)
	GameSettings.setting_changed.connect(_on_setting_changed)
	InputService.gamepad_connected.connect(_on_gamepad_connected)
	InputService.gamepad_disconnected.connect(_on_gamepad_disconnected)
	_refresh_analog_warning()
	GameManager.push_back_handler(close)
	if InputService.current_scheme != InputService.Scheme.TOUCH:
		_close_button.grab_focus()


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
		for spec: SettingSpec in specs:
			var row := SettingRow.new()
			list.add_child(row)
			row.setup(spec)
			_rows[spec.key] = row
			if spec.key == SettingKeys.CONTROLS_TOUCH_SHOW_STICK:
				_analog_warning = Label.new()
				_analog_warning.text = "Sem controle conectado, desativar o analógico impede a movimentação por toque."
				_analog_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_analog_warning.add_theme_color_override(&"font_color", Color(1.0, 0.76, 0.36))
				list.add_child(_analog_warning)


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
	_edit_hud = LobbyStyle.button("Editar HUD", LobbyStyle.GOLD, 20)
	_edit_hud.name = "EditHudButton"
	_edit_hud.custom_minimum_size = Vector2(0, 54)
	_edit_hud.pressed.connect(_open_hud_editor)
	list.add_child(_edit_hud)
	var explanation := LobbyStyle.label("Organize os botões de toque: mova, redimensione ou restaure um layout.", 16, LobbyStyle.MUTED)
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
	if tab_index < 0 or tab_index >= _tab_sections.size():
		return
	GameSettings.reset_section(_tab_sections[tab_index])


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	var row := _rows.get(key) as SettingRow
	if row != null:
		row.refresh()
	if key == SettingKeys.CONTROLS_TOUCH_SHOW_STICK:
		_refresh_analog_warning()


func _on_gamepad_connected(_device: int, _device_name: String) -> void:
	_refresh_analog_warning()


func _on_gamepad_disconnected(_device: int) -> void:
	_refresh_analog_warning()


func _refresh_analog_warning() -> void:
	if _analog_warning == null:
		return
	_analog_warning.visible = not InputService.has_gamepad()
	_analog_warning.text = ("Movimentação por toque desativada. Conecte um controle ou reative o analógico."
		if not GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK)
		else "Sem controle conectado, desativar o analógico impede a movimentação por toque.")
