extends VBoxContainer
## Dossiê de operações: definições registradas, vistas reais das missões e
## confirmação antes de viajar, mantendo os pré-requisitos e recompensas reais.
const GROUPS: Array[StringName] = [&"campaign", &"assaults", &"patrols", &"training"]
const HEADINGS := {
	&"campaign": ["Campanha", "Siga os sinais da expedição e avance pela história.", LobbyIcon.EMBLEM],
	&"assaults": ["Assaltos", "Operações de combate com objetivos encadeados.", LobbyIcon.ACTIVITIES],
	&"patrols": ["Patrulhas", "Tarefas e investigações que começam no próprio mundo.", LobbyIcon.MAP],
	&"training": ["Treino", "Campo para praticar movimento, mira e combate.", LobbyIcon.ABILITIES],
}
const CARD_FILL := Color(0.029, 0.038, 0.051, 0.86)
const ART_DIR := "res://assets/ui/activities/"
const BACKDROP := "res://assets/ui/activities/entre_mundos.webp"
const ORDER := {
	&"earth_campaign_broken_signal": 1,
	&"earth_cobalto_echo": 2,
	&"collector_calibration": 3,
	&"quarantine_archive": 4,
}

var _panel: LobbyPanel
var _training_scene_id := &""
var _data: PlayerDataService
var _launch: Callable
var _tabs: Dictionary = {}
var _grids: Dictionary = {}
var _groups: Dictionary = {}
var _buttons: Array[Button] = []
var _card_buttons: Dictionary = {}
var _confirmation: Control
var _confirm_start: Button
var _confirm_cancel: Button
var _confirm_title: Label
var _confirm_details: Label
var _confirm_source: Button
var _confirm_scene := &""
var _confirm_mission := &""
var _stills: Array[TextureRect] = []
var _glyphs: Array[LobbyIcon] = []
var _rails: Dictionary = {}
var _main_badge: LobbyIcon
var _heading: Label
var _caption: Label
var _selected: StringName = &"campaign"


func setup(panel: LobbyPanel, data: PlayerDataService, launch: Callable, training_scene_id: StringName) -> void:
	name = "ActivityDossier"
	_panel = panel
	_data = data
	_launch = launch
	_training_scene_id = training_scene_id
	add_theme_constant_override(&"separation", 10)
	var top := HBoxContainer.new()
	top.name = "ActivityTabs"
	top.add_theme_constant_override(&"separation", 6)
	add_child(top)
	for group: StringName in GROUPS:
		var tab := _button(str(HEADINGS[group][0]), 16)
		tab.name = "Tab_%s" % group
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_select.bind(group))
		top.add_child(tab)
		_tabs[group] = tab

	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 20)
	add_child(body)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override(&"separation", 12)
	rail.custom_minimum_size.x = 42.0
	body.add_child(rail)
	for group: StringName in GROUPS:
		var mark := _glyph(HEADINGS[group][2], 25)
		mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rail.add_child(mark)
		_rails[group] = mark
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 9)
	body.add_child(right)
	_heading = LobbyStyle.label("", 25, MenuPalette.TEXT, LobbyStyle.FONT_LIGHT)
	right.add_child(_heading)
	_caption = LobbyStyle.label("", 15, MenuPalette.MUTED)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_caption)
	for group: StringName in GROUPS:
		_groups[group] = []
		_card_buttons[group] = []
		var grid := GridContainer.new()
		grid.name = "Cards_%s" % group
		grid.add_theme_constant_override(&"h_separation", 14)
		grid.add_theme_constant_override(&"v_separation", 14)
		right.add_child(grid)
		_grids[group] = grid

	# MissionDefinition and SceneDefinition remain the authorities for launch,
	# levels, objectives and rewards. Only sort and present things here.
	for definition: GameDefinition in DataRegistry.get_all(MissionDefinition.CATEGORY):
		var mission := definition as MissionDefinition
		if mission == null or _scene(mission) == null:
			continue
		if mission is EarthActivityDefinition and (mission as EarthActivityDefinition).cache_pickup:
			continue
		(_groups[classify(mission)] as Array).append(mission)
	for group: StringName in GROUPS:
		var entries := _groups[group] as Array
		entries.sort_custom(_mission_before)
		var grid := _grids[group] as GridContainer
		for index: int in entries.size():
			grid.add_child(_mission_card(entries[index], group, index))
		# Empty when data is missing, not mock or coming-soon cards.
		if entries.is_empty() and group != &"training":
			grid.add_child(LobbyStyle.label("Nenhuma operação registrada nesta categoria.", 17, MenuPalette.MUTED))
	(_grids[&"training"] as GridContainer).add_child(_training_card())

	var frame := panel.enable_fullscreen_layout()
	var scroll := panel.get_content().get_parent() as ScrollContainer
	var main_column := frame.get_child(0) as VBoxContainer
	# As categorias ficam fixas no topo enquanto os cartões rolam.
	top.reparent(main_column, false)
	main_column.move_child(top, scroll.get_index())
	var header := main_column.get_child(0) as HBoxContainer
	_main_badge = header.get_child(0) as LobbyIcon
	var title := header.find_child("Title", true, false) as Label
	title.add_theme_color_override(&"font_color", MenuPalette.TEXT)
	var subtitle := header.find_child("Subtitle", true, false) as Label
	subtitle.add_theme_color_override(&"font_color", MenuPalette.MUTED)
	(main_column.get_child(1) as ColorRect).color = MenuPalette.EDGE
	panel.get_close_button().custom_minimum_size.y = 44
	_buttons.append(panel.get_close_button())
	_mount_backdrop(panel)
	_build_confirmation()
	scroll.resized.connect(_fit_width)
	_fit_width()
	_select(&"campaign")
	panel.set_initial_focus(_tabs[&"campaign"])
	GameSettings.setting_changed.connect(_on_setting_changed)


static func classify(mission: MissionDefinition) -> StringName:
	if mission is EarthActivityDefinition:
		return &"campaign" if (mission as EarthActivityDefinition).campaign else &"patrols"
	if String(mission.id).begins_with("assault_"):
		return &"assaults"
	if mission.scene_id == ActivityLaunch.AURORA:
		return &"patrols"
	return &"campaign"


static func _scene(mission: MissionDefinition) -> SceneDefinition:
	return DataRegistry.get_definition(SceneDefinition.CATEGORY, mission.scene_id) as SceneDefinition


static func _mission_before(left: MissionDefinition, right: MissionDefinition) -> bool:
	var left_rank := int(ORDER.get(left.id, 100 + left.recommended_level))
	var right_rank := int(ORDER.get(right.id, 100 + right.recommended_level))
	return left_rank < right_rank if left_rank != right_rank else String(left.id) < String(right.id)


func _mission_card(mission: MissionDefinition, group: StringName, index: int) -> PanelContainer:
	var scene := _scene(mission)
	var card := _card_shell(mission.id)
	var column := _card_column(card, group, index, _sector(scene), mission.id, scene.id)
	var title := mission.display_name.trim_prefix("Assalto: ").trim_prefix("Campanha: ")
	_card_title(column, title, mission.description)
	var recommends := "Nível %d recomendado · %d objetivos" % [mission.recommended_level, mission.get_objective_count()]
	var level_hint := LobbyStyle.label(recommends, 14, MenuPalette.TEXT)
	level_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(level_hint)
	var reward := HBoxContainer.new()
	reward.add_theme_constant_override(&"separation", 8)
	reward.add_child(_glyph(LobbyIcon.SHARD, 18))
	var label := LobbyStyle.label("%d XP" % mission.reward_xp, 15, MenuPalette.TEXT, LobbyStyle.FONT_MEDIUM)
	reward.add_child(label)
	column.add_child(reward)
	if not mission.reward_items.is_empty():
		var rewards := PackedStringArray()
		for id: StringName in mission.reward_items:
			var item := _data.catalog.get_item(id) if _data != null else null
			rewards.append(item.display_name if item != null else String(id))
		var loot := LobbyStyle.label(", ".join(rewards), 14, MenuPalette.MUTED)
		loot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(loot)
	_card_spacer(column)

	var status := ActivityLaunch.block_reason(mission)
	var info := LobbyStyle.label("Selecionar missão" if status.is_empty() else status, 14, MenuPalette.MUTED)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(info)
	_wire_card(card, group, scene.id, mission.id, title)
	return card


static func has_direct_launch(mission: MissionDefinition) -> bool:
	return ActivityLaunch.supports(mission)


func _training_card() -> PanelContainer:
	var card := _card_shell(&"training")
	var column := _card_column(card, &"training", 0, "SIMULAÇÃO", &"training", _training_scene_id)
	_card_title(column, "Arena Zênite", "Inimigos reaparecem para você treinar com o próprio equipamento.")
	_card_spacer(column)
	column.add_child(LobbyStyle.label("Selecionar treino", 14, MenuPalette.MUTED))
	_wire_card(card, &"training", _training_scene_id, &"", "Arena Zênite")
	return card


func _wire_card(card: PanelContainer, group: StringName, scene_id: StringName,
		mission_id: StringName, title: String) -> void:
	# A foto e todo o cartão são clicáveis; o foco fica na parte visível
	# do cartão, não em um botão abaixo da dobra ou de uma área sem ações.
	var target := Button.new()
	target.name = "Start_%s" % (mission_id if mission_id != &"" else &"training")
	target.flat = true
	target.focus_mode = Control.FOCUS_ALL
	target.mouse_filter = Control.MOUSE_FILTER_PASS
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		target.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	target.tooltip_text = title
	var focus := _box(Color.TRANSPARENT, MenuPalette.accent(), 2, 0.0, 0.0)
	focus.draw_center = false
	target.add_theme_stylebox_override(&"focus", focus)
	target.pressed.connect(_open_confirmation.bind(target, scene_id, mission_id, title))
	card.add_child(target)
	(_card_buttons[group] as Array).append(target)


func _build_confirmation() -> void:
	var curtain := ColorRect.new()
	curtain.name = "ActivityConfirmation"
	curtain.color = Color(0.006, 0.009, 0.016, 0.82)
	_panel.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centered := CenterContainer.new()
	curtain.add_child(centered)
	centered.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	box.custom_minimum_size.x = 380
	box.add_theme_stylebox_override(&"panel", _box(Color("#0e131a"), MenuPalette.accent(), 1, 22, 18))
	centered.add_child(box)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 12)
	box.add_child(stack)
	stack.add_child(LobbyStyle.label("CONFIRMAR OPERAÇÃO", 14, MenuPalette.MUTED, LobbyStyle.FONT_MEDIUM))
	_confirm_title = LobbyStyle.label("", 28, MenuPalette.TEXT, LobbyStyle.FONT_LIGHT)
	_confirm_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_confirm_title)
	_confirm_details = LobbyStyle.label("", 16, MenuPalette.MUTED)
	_confirm_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_confirm_details)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override(&"separation", 12)
	stack.add_child(actions)
	_confirm_cancel = _button("Cancelar", 17)
	_confirm_cancel.name = "CancelActivity"
	_confirm_cancel.pressed.connect(_cancel_confirmation)
	actions.add_child(_confirm_cancel)
	_confirm_start = _button("Começar", 17)
	_confirm_start.name = "ConfirmActivity"
	_confirm_start.pressed.connect(_confirm_activity)
	actions.add_child(_confirm_start)
	_confirmation = curtain
	_confirmation.hide()


func _open_confirmation(source: Button, scene_id: StringName, mission_id: StringName, title: String) -> void:
	if _confirmation.visible or SceneManager.is_changing_scene():
		return
	_confirm_source = source
	_confirm_scene = scene_id
	_confirm_mission = mission_id
	_confirm_title.text = title
	var mission: MissionDefinition
	if mission_id != &"":
		mission = DataRegistry.get_definition(MissionDefinition.CATEGORY, mission_id) as MissionDefinition
	var reason := ActivityLaunch.block_reason(mission) if mission != null else ""
	var destination := DataRegistry.get_definition(SceneDefinition.CATEGORY, scene_id) as SceneDefinition
	if destination == null:
		reason = "O local desta atividade não está disponível."
	var place := destination.display_name if destination != null else ""
	_confirm_details.text = reason if not reason.is_empty() else (
		"Destino: %s. A missão começa na chegada." % place if mission != null else "Destino: %s." % place)
	_confirm_start.disabled = not reason.is_empty()
	for button: Button in [_confirm_cancel, _confirm_start]:
		var next := _confirm_cancel if button == _confirm_start or _confirm_start.disabled else _confirm_start
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			_set_neighbor(button, side, next)
		button.focus_next = button.get_path_to(next)
		button.focus_previous = button.focus_next
	_confirmation.show()
	GameManager.push_back_handler(_cancel_confirmation)
	(_confirm_cancel if _confirm_start.disabled else _confirm_start).grab_focus()


func _cancel_confirmation() -> void:
	if not _confirmation.visible:
		return
	_close_confirmation()
	if is_instance_valid(_confirm_source):
		_confirm_source.grab_focus()


func _confirm_activity() -> void:
	if not _confirmation.visible or _confirm_start.disabled:
		return
	_close_confirmation()
	_launch.call(_confirm_scene, _confirm_mission)


func _close_confirmation() -> void:
	_confirmation.hide()
	GameManager.remove_back_handler(_cancel_confirmation)


func _exit_tree() -> void:
	GameManager.remove_back_handler(_cancel_confirmation)


static func _sector(scene: SceneDefinition) -> String:
	match scene.id:
		&"earth_frontier", &"estacao_aurora", &"varzea_collector", &"quarantine_archive":
			return "TERRA"
		&"mars":
			return "MARTE"
		_:
			return "OPERAÇÕES NOVA"


func _card_shell(id: StringName) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_%s" % id
	# Leave drag gestures on the photo/card available to the ScrollContainer.
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(210.0, 343.0)
	card.add_theme_stylebox_override(&"panel", _box(CARD_FILL, Color(0.49, 0.58, 0.65, 0.38), 1, 14, 13))
	return card


func _card_column(card: PanelContainer, group: StringName, index: int, place: String,
		mission_id: StringName, scene_id: StringName) -> VBoxContainer:
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override(&"separation", 6)
	card.add_child(inner)
	var serial := LobbyStyle.label("%02d   /   %s" % [index + 1, place], 13, MenuPalette.MUTED, LobbyStyle.FONT_MEDIUM)
	inner.add_child(serial)
	var still := _picture(_location_art(mission_id, scene_id))
	still.name = "LocationStill"
	still.custom_minimum_size.y = 172.0
	_stills.append(still)
	inner.add_child(still)
	if still.texture == null:
		var no_still := LobbyStyle.label("SEM IMAGEM DO LOCAL", 13, MenuPalette.MUTED)
		no_still.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_still.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		no_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
		still.add_child(no_still)
		no_still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.add_child(LobbyStyle.label(str(HEADINGS[group][0]).to_upper(), 13, MenuPalette.MUTED, LobbyStyle.FONT_MEDIUM))
	return inner


static func _location_art(mission_id: StringName, scene_id: StringName) -> Texture2D:
	# Missões no mesmo mapa podem ter enquadramentos próprios, sem mudar o destino.
	for id: StringName in [mission_id, scene_id]:
		var path := ART_DIR + String(id) + ".webp"
		if ResourceLoader.exists(path, "Texture2D"):
			return load(path) as Texture2D
	return null


static func _picture(texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


static func _mount_backdrop(panel: LobbyPanel) -> void:
	var panorama := _picture(load(BACKDROP) as Texture2D)
	panorama.name = "ActivitiesBackdrop"
	panel.add_child(panorama)
	panel.move_child(panorama, 1)
	panorama.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.024, 0.043, 0.28)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panorama.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func _card_title(column: VBoxContainer, text: String, summary: String) -> void:
	var title := LobbyStyle.label(text, 22, MenuPalette.TEXT, LobbyStyle.FONT_MEDIUM)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)
	var description := LobbyStyle.label(summary, 15, MenuPalette.MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)


static func _card_spacer(column: VBoxContainer) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)


func _glyph(icon: StringName, side: int) -> LobbyIcon:
	var node := LobbyIcon.new()
	node.icon = icon
	node.tint = MenuPalette.accent()
	node.custom_minimum_size = Vector2(side, side)
	_glyphs.append(node)
	return node


func _button(title: String, font_size: int) -> Button:
	var button := NovaButton.new()
	button.text = title
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size.y = 44
	button.add_theme_font_override(&"font", LobbyStyle.FONT_MEDIUM)
	button.add_theme_font_size_override(&"font_size", font_size)
	_buttons.append(button)
	return button


func _select(group: StringName) -> void:
	_selected = group
	for key: StringName in GROUPS:
		(_tabs[key] as Button).set_pressed_no_signal(key == group)
		(_grids[key] as GridContainer).visible = key == group
	_heading.text = str(HEADINGS[group][0])
	_caption.text = str(HEADINGS[group][1])
	var scroll := _panel.get_content().get_parent() as ScrollContainer
	scroll.set_deferred(&"scroll_vertical", 0)
	_wire_navigation()
	_refresh_accent()


func _wire_navigation() -> void:
	var cards := _card_buttons[_selected] as Array
	var columns := maxi(1, (_grids[_selected] as GridContainer).columns)
	var close := _panel.get_close_button()
	var anchor := _tabs[_selected] as Button
	for index: int in GROUPS.size():
		var tab := _tabs[GROUPS[index]] as Button
		var left := _tabs[GROUPS[maxi(index - 1, 0)]] as Button
		var right := _tabs[GROUPS[mini(index + 1, GROUPS.size() - 1)]] as Button
		_set_neighbor(tab, SIDE_LEFT, left)
		_set_neighbor(tab, SIDE_RIGHT, right)
		_set_neighbor(tab, SIDE_TOP, tab)
		_set_neighbor(tab, SIDE_BOTTOM, cards[mini(index, mini(columns, cards.size()) - 1)] if not cards.is_empty() else close)
	for i: int in cards.size():
		var card := cards[i] as Button
		_set_neighbor(card, SIDE_LEFT, cards[i - 1] if i % columns > 0 else card)
		_set_neighbor(card, SIDE_RIGHT, cards[i + 1] if i % columns < columns - 1 and i + 1 < cards.size() else card)
		_set_neighbor(card, SIDE_TOP, cards[i - columns] if i >= columns else anchor)
		_set_neighbor(card, SIDE_BOTTOM, cards[mini(i + columns, cards.size() - 1)]
			if int(i / float(columns)) < int((cards.size() - 1) / float(columns)) else close)
		card.focus_previous = card.get_path_to(cards[i - 1] if i > 0 else anchor)
		card.focus_next = card.get_path_to(cards[i + 1] if i + 1 < cards.size() else close)
	_set_neighbor(close, SIDE_TOP, cards.back() if not cards.is_empty() else anchor)
	close.focus_previous = close.get_path_to(cards.back() if not cards.is_empty() else anchor)
	close.focus_next = close.get_path_to(anchor)
	for index: int in GROUPS.size():
		var tab := _tabs[GROUPS[index]] as Button
		var next := _tabs[GROUPS[index + 1]] as Button if index + 1 < GROUPS.size() else (
			cards[0] as Button if not cards.is_empty() else close)
		tab.focus_next = tab.get_path_to(next)
		tab.focus_previous = tab.get_path_to(_tabs[GROUPS[index - 1]] if index > 0 else close)


static func _set_neighbor(source: Control, side: Side, target: Control) -> void:
	source.set_focus_neighbor(side, source.get_path_to(target))


func _fit_width() -> void:
	var scroll := _panel.get_content().get_parent() as ScrollContainer
	var available := scroll.size.x if scroll.size.x > 0.0 else _panel.size.x - 48.0
	var columns := 3 if available >= 855.0 else (2 if available >= 565.0 else 1)
	var photo_height := clampf(scroll.size.y * 0.46, 144.0, 252.0)
	for still: TextureRect in _stills:
		still.custom_minimum_size.y = photo_height
	for grid: GridContainer in _grids.values():
		var count := maxi(grid.get_child_count(), 1)
		grid.columns = mini(columns, count)
		# Em tela larga, o único cartão do treino mantém a largura de uma coluna.
		if count == 1 and grid.get_child_count() > 0 and grid.get_child(0) is PanelContainer:
			grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if available >= 565.0 else Control.SIZE_FILL
			grid.get_child(0).custom_minimum_size.x = clampf((available - 90.0) / float(columns), 210.0, 465.0)

	_wire_navigation()

func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.INTERFACE_ICON_ACCENT:
		_refresh_accent()


func _refresh_accent() -> void:
	var accent := MenuPalette.accent()
	for button: Button in _buttons:
		_skin_button(button, accent)
	for cards: Array in _card_buttons.values():
		for button: Button in cards:
			var outline := button.get_theme_stylebox(&"focus") as StyleBoxFlat
			outline.border_color = accent
	for glyph: LobbyIcon in _glyphs:
		glyph.tint = accent
	for group: StringName in GROUPS:
		(_rails[group] as LobbyIcon).tint = accent if group == _selected else MenuPalette.MUTED
	if _main_badge != null:
		_main_badge.tint = accent


static func _skin_button(button: Button, accent: Color) -> void:
	button.add_theme_stylebox_override(&"normal", _box(Color("#101010"), Color("#333333"), 1, 12, 7))
	button.add_theme_stylebox_override(&"hover", _box(Color("#1d1d1d"), Color(accent, .64), 1, 12, 7))
	var active := _box(Color("#1c1c1c"), accent, 1, 12, 7)
	active.border_width_bottom = 2
	button.add_theme_stylebox_override(&"pressed", active)
	button.add_theme_stylebox_override(&"hover_pressed", active)
	var focus := _box(Color.TRANSPARENT, accent, 2, 12, 7)
	focus.draw_center = false
	button.add_theme_stylebox_override(&"focus", focus)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(state, MenuPalette.TEXT)


static func _box(fill: Color, edge: Color, width: int, x: float, y: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.content_margin_left = x
	style.content_margin_right = x
	style.content_margin_top = y
	style.content_margin_bottom = y
	style.corner_radius_top_left = 5
	style.corner_radius_bottom_right = 5
	return style
