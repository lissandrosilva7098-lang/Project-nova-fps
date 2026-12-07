extends Control
## Editor modal. A prévia é o HUD real em modo passivo; somente Salvar altera o jogo.

signal closed

const TOUCH_SCENE := preload("res://ui/hud/touch/touch_controls.tscn")
const KNOWN_NAMES := {
	&"move_stick": "Analógico", &"fire": "Disparo direito", &"fire_left": "Disparo esquerdo",
	&"jump": "Pular", &"crouch": "Agachar", &"reload": "Recarregar",
	&"sprint": "Correr", &"pause": "Configurações", &"aim": "Mirar",
	&"weapon_swap": "Munição / trocar arma", &"melee": "Corpo a corpo", &"pulse_grenade": "Granada",
	&"ability_1": "Véu (invisibilidade)", &"ability_2": "Poder de gravidade", &"interact": "Interagir",
}
const MIN_SIZE := 65
const MAX_SIZE := 150
const NUDGE_FRACTION := 0.015
const BASE_VIEW := Vector2(1280.0, 720.0)
const CONSOLE = preload("res://ui/settings/settings_console_style.gd")
const ICE := CONSOLE.TEXT
const GOLD := MenuPalette.TEXT

var _draft: Dictionary = {}
var _draft_stick_visible := true
var _hide_stick: CheckButton
var _show_selected: CheckButton
var _selection_hint: Label
var _selection: StringName
var _ids: Array[StringName] = []
var _preview: TouchControls
var _visual_plane: Control
var _preview_host: Control
var _active_outline: SelectionOutline
var _body: BoxContainer
var _tools: VBoxContainer
var _selector: OptionButton
var _scale: HSlider
var _percent: Label
var _state: Label
var _drag_touch := -1
var _drag_mouse := false
var _grab_offset := Vector2.ZERO
var _closing := false


func _ready() -> void:
	name = "HudLayoutEditor"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_draft = GameSettings.get_touch_layout().duplicate(true)
	_draft_stick_visible = GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK)
	_build()
	GameManager.push_back_handler(cancel)
	InputService.scheme_changed.connect(_on_scheme_changed)
	_on_scheme_changed(InputService.current_scheme)
	_fit_preview.call_deferred()


func _exit_tree() -> void:
	GameManager.remove_back_handler(cancel)


func _build() -> void:
	CONSOLE.apply_to(self)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = CONSOLE.BACK
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	preload("res://ui/common/menu_backdrop.gd").mount(backdrop, &"hud_layout", 0.71)
	var safe := SafeAreaContainer.new()
	safe.name = "HudEditorSafeArea"
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 9)
	safe.add_child(content)
	var heading := HBoxContainer.new()
	content.add_child(heading)
	var header := LobbyStyle.label("EDITAR HUD", 28, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(header)
	_state = LobbyStyle.label("Rascunho", 15, GOLD)
	heading.add_child(_state)
	var hint := LobbyStyle.label("Arraste na prévia. Para retirar ou trazer de volta um botão, escolha-o na lista e alterne Exibir.", 15, LobbyStyle.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)
	_body = BoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override(&"separation", 14)
	content.add_child(_body)
	_build_preview()
	_build_tools()
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override(&"separation", 10)
	content.add_child(bar)
	bar.add_child(_button("Restaurar padrões", &"ResetHudLayoutButton", _reset_draft))
	bar.add_child(_button("Cancelar", &"CancelHudLayoutButton", cancel))
	bar.add_child(_button("Salvar", &"SaveHudLayoutButton", _save, GOLD))
	safe.resized.connect(_adapt_layout.bind(safe))
	_adapt_layout(safe)


func _build_preview() -> void:
	_preview_host = Control.new()
	_preview_host.name = "HudLayoutPreview"
	_preview_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_host.custom_minimum_size.y = 175
	_preview_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_host.clip_contents = true
	_body.add_child(_preview_host)
	_visual_plane = Control.new()
	_visual_plane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual_plane.size = BASE_VIEW
	_preview_host.add_child(_visual_plane)
	var grid := PreviewGrid.new()
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual_plane.add_child(grid)
	_preview = TOUCH_SCENE.instantiate() as TouchControls
	_preview.set_layout_preview(true)
	_preview.set_preview_stick_visible(_draft_stick_visible)
	_visual_plane.add_child(_preview)
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview.apply_layout(_draft)
	_active_outline = SelectionOutline.new()
	_active_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_active_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_visual_plane.add_child(_active_outline)
	_preview_host.resized.connect(_fit_preview)
	var elements := _preview.get_elements()
	for id: StringName in KNOWN_NAMES:
		if elements.has(id):
			_ids.append(id)
	for id: StringName in elements:
		if not _ids.has(id):
			_ids.append(id)


func _build_tools() -> void:
	_tools = VBoxContainer.new()
	_tools.name = "HudLayoutTools"
	_tools.custom_minimum_size.x = 238
	_tools.add_theme_constant_override(&"separation", 7)
	_body.add_child(_tools)
	_tools.add_child(LobbyStyle.label("ELEMENTO", 14, ICE, LobbyStyle.FONT_MEDIUM))
	_selector = OptionButton.new()
	_selector.name = "HudElementSelector"
	_selector.custom_minimum_size.y = 43
	_selector.fit_to_longest_item = false
	_selector.add_theme_font_size_override(&"font_size", 16)
	for id: StringName in _ids:
		_selector.add_item(str(KNOWN_NAMES.get(id, id)))
	_tools.add_child(_selector)
	_selector.item_selected.connect(_select_index)
	_show_selected = CheckButton.new()
	_show_selected.name = "ShowHudElement"
	_show_selected.text = "Exibir este controle"
	_show_selected.custom_minimum_size.y = 44
	_show_selected.toggled.connect(_set_selected_visible)
	_tools.add_child(_show_selected)
	_selection_hint = LobbyStyle.label("", 14, GOLD)
	_selection_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tools.add_child(_selection_hint)
	var label_row := HBoxContainer.new()
	_tools.add_child(label_row)
	var size_title := LobbyStyle.label("TAMANHO", 14, ICE, LobbyStyle.FONT_MEDIUM)
	size_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_row.add_child(size_title)
	_percent = LobbyStyle.label("100%", 16, GOLD)
	label_row.add_child(_percent)
	_scale = HSlider.new()
	_scale.name = "HudElementScale"
	_scale.min_value = MIN_SIZE
	_scale.max_value = MAX_SIZE
	_scale.step = 5
	_scale.custom_minimum_size.y = 38
	_scale.focus_mode = Control.FOCUS_ALL
	_scale.value_changed.connect(_resize_selected)
	_tools.add_child(_scale)
	_hide_stick = CheckButton.new()
	_hide_stick.name = "HideHudStick"
	_hide_stick.text = "Esconder analógico"
	_hide_stick.tooltip_text = "O polegar ainda controla o movimento na área esquerda."
	_hide_stick.custom_minimum_size.y = 42
	_hide_stick.set_pressed_no_signal(not _draft_stick_visible)
	_hide_stick.toggled.connect(_set_stick_hidden)
	_tools.add_child(_hide_stick)
	_tools.add_child(LobbyStyle.label("AJUSTE FINO", 14, ICE, LobbyStyle.FONT_MEDIUM))
	var pad := HBoxContainer.new()
	pad.add_theme_constant_override(&"separation", 4)
	_tools.add_child(pad)
	for n: Array in [[Vector2.LEFT, "←", "Left"], [Vector2.UP, "↑", "Up"],
			[Vector2.DOWN, "↓", "Down"], [Vector2.RIGHT, "→", "Right"]]:
		var key := _button(n[1], StringName("NudgeHud%s" % n[2]), _nudge.bind(n[0]))
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key.custom_minimum_size = Vector2(42, 44)
		pad.add_child(key)
	if not _ids.is_empty():
		_select_index(0)


func _button(title: String, id: StringName, on_press: Callable, tint: Color = ICE) -> Button:
	var button := Button.new()
	button.text = title
	button.add_theme_font_size_override(&"font_size", 17)
	button.add_theme_color_override(&"font_color", tint)
	button.name = id
	button.custom_minimum_size.y = 46
	button.pressed.connect(on_press)
	return button


func _adapt_layout(safe: Control) -> void:
	_body.vertical = safe.size.x > 0 and safe.size.x < 780.0
	_tools.custom_minimum_size.x = 0 if _body.vertical else 238.0
	_fit_preview.call_deferred()


func _fit_preview() -> void:
	if not is_instance_valid(_preview_host) or _preview_host.size.x < 2 or _preview_host.size.y < 2:
		return
	var window := get_viewport().get_visible_rect().size
	var ratio := clampf(window.x / maxf(window.y, 1.0), 1.25, 2.5)
	var native := Vector2(BASE_VIEW.y * ratio, BASE_VIEW.y)
	_visual_plane.size = native
	var scale_factor := minf(_preview_host.size.x / native.x, _preview_host.size.y / native.y)
	_visual_plane.scale = Vector2.ONE * scale_factor
	_visual_plane.position = (_preview_host.size - native * scale_factor) * 0.5
	_update_outline.call_deferred()


func _select_index(index: int) -> void:
	if index < 0 or index >= _ids.size():
		return
	_selection = _ids[index]
	_selector.select(index)
	var saved := _draft.get(_selection, {}) as Dictionary
	var percent := roundi(100.0 * float(saved.get("scale", 1.0)))
	_scale.set_value_no_signal(percent)
	_percent.text = "%d%%" % percent
	_refresh_visibility_toggle()
	_update_outline()


func _touch_bounds() -> Rect2:
	# O contrato do backend fornece a área útil do HUD, já no canvas.
	return _preview.get_layout_area()


func _current_position() -> Vector2:
	return _preview.get_layout_element_position(_selection)


func _resize_selected(value: float) -> void:
	if _selection == &"":
		return
	_percent.text = "%d%%" % roundi(value)
	_write(_current_position(), value * 0.01)


func _nudge(direction: Vector2) -> void:
	if _selection != &"":
		_write(_current_position() + direction * NUDGE_FRACTION, _scale.value * 0.01)


func _write(position_value: Vector2, scale_value: float) -> void:
	var entry := (_draft.get(_selection, {}) as Dictionary).duplicate()
	entry["position"] = position_value.clamp(Vector2.ZERO, Vector2.ONE)
	entry["scale"] = clampf(scale_value, MIN_SIZE * 0.01, MAX_SIZE * 0.01)
	_draft[_selection] = entry
	_apply_draft()


func _set_selected_visible(shown: bool) -> void:
	if _selection == &"":
		return
	var entry := (_draft.get(_selection, {}) as Dictionary).duplicate()
	entry[TouchControls.LAYOUT_VISIBLE] = shown
	_draft[_selection] = entry
	_apply_draft()
	_refresh_visibility_toggle()


func _refresh_visibility_toggle() -> void:
	var shown := _preview.is_layout_element_enabled(_selection)
	_show_selected.set_pressed_no_signal(shown)
	var note := ""
	match _selection:
		TouchControls.ELEMENT_PAUSE:
			if not shown:
				note = "Use Voltar do Android, Esc ou o menu do controle para reabrir."
		TouchControls.ELEMENT_MOVE_STICK:
			if not shown:
				note = "Remover desativa movimento por toque. A opção abaixo só oculta o desenho."
		TouchControls.ELEMENT_SWAP:
			if shown:
				note = "Toque para alternar armas leves; segure para pesada ou lâmina."
	_selection_hint.text = note
	_selection_hint.visible = not note.is_empty()


func _apply_draft() -> void:
	_preview.apply_layout(_draft)
	_state.text = "Alterações não salvas"
	_update_outline()
	_update_outline.call_deferred()


func _set_stick_hidden(hidden: bool) -> void:
	_draft_stick_visible = not hidden
	_preview.set_preview_stick_visible(_draft_stick_visible)
	_apply_draft()


func _reset_draft() -> void:
	_draft.clear()
	_hide_stick.set_pressed_no_signal(false)
	_set_stick_hidden(false)
	_select_index(_ids.find(_selection))


func _save() -> void:
	if _closing:
		return
	var previous := GameSettings.get_touch_layout()
	var previous_stick := GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK)
	GameSettings.set_touch_layout(_draft)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, _draft_stick_visible)
	if not GameSettings.save_now():
		GameSettings.set_touch_layout(previous)
		GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, previous_stick)
		_state.text = "Não foi possível salvar. Tente novamente."
		return
	_close()


func cancel() -> void:
	_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	GameManager.remove_back_handler(cancel)
	hide()
	closed.emit()
	queue_free()


func _on_scheme_changed(scheme: int) -> void:
	if scheme != InputService.Scheme.TOUCH and is_instance_valid(_selector):
		var current := get_viewport().gui_get_focus_owner()
		if current == null or not is_ancestor_of(current):
			_selector.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if _closing or not is_instance_valid(_preview):
		return
	var touch := event as InputEventScreenTouch
	if touch != null and touch.device != InputEvent.DEVICE_ID_EMULATION:
		if touch.pressed and _drag_touch == -1 and _begin_drag(touch.position):
			_drag_touch = touch.index
			get_viewport().set_input_as_handled()
		elif not touch.pressed and _drag_touch == touch.index:
			_drag_touch = -1
			get_viewport().set_input_as_handled()
		return
	var drag := event as InputEventScreenDrag
	if drag != null and drag.index == _drag_touch:
		_move_drag(drag.position)
		get_viewport().set_input_as_handled()
		return
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT:
		if mouse.device == InputEvent.DEVICE_ID_EMULATION and _touch_bounds().has_point(mouse.position):
			get_viewport().set_input_as_handled()
			return
		if mouse.pressed and _begin_drag(mouse.position):
			_drag_mouse = true
			get_viewport().set_input_as_handled()
		elif not mouse.pressed and _drag_mouse:
			_drag_mouse = false
			get_viewport().set_input_as_handled()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _drag_mouse:
		_move_drag(motion.position)
		get_viewport().set_input_as_handled()


func _begin_drag(point: Vector2) -> bool:
	var bounds := _touch_bounds()
	if not bounds.has_point(point):
		return false
	var nearest := INF
	var found := &""
	var elements := _preview.get_elements()
	for id: StringName in _ids:
		var control := elements.get(id) as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var rect := control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		if not rect.grow(5.0).has_point(point):
			continue
		var distance := rect.get_center().distance_squared_to(point)
		if distance < nearest:
			nearest = distance
			found = id
	if found == &"":
		return false
	_select_index(_ids.find(found))
	_grab_offset = point - (bounds.position + _current_position() * bounds.size)
	return true


func _move_drag(point: Vector2) -> void:
	var bounds := _touch_bounds()
	if bounds.size.x > 0.0 and bounds.size.y > 0.0:
		_write((point - _grab_offset - bounds.position) / bounds.size, _scale.value * 0.01)


func _update_outline() -> void:
	if not is_instance_valid(_active_outline) or _selection == &"":
		return
	var control := _preview.get_elements().get(_selection) as Control
	if control == null or not control.is_visible_in_tree():
		_active_outline.selected = Rect2()
		return
	var to_local := _active_outline.get_global_transform_with_canvas().affine_inverse()
	var from_source := control.get_global_transform_with_canvas()
	_active_outline.selected = (to_local * from_source) * Rect2(Vector2.ZERO, control.size)


class PreviewGrid extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), CONSOLE.SURFACE)
		for row: int in range(1, 8):
			var y := size.y * float(row) / 8.0
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.73, 0.73, 0.73, 0.18))
		for col: int in range(1, 12):
			var x := size.x * float(col) / 12.0
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.73, 0.73, 0.73, 0.18))
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), CONSOLE.EDGE, false, 3.0)


class SelectionOutline extends Control:
	var selected := Rect2():
		set(value):
			selected = value
			queue_redraw()

	func _draw() -> void:
		if selected.has_area():
			draw_rect(selected.grow(5.0), MenuPalette.accent(), false, 4.0, true)
