extends VBoxContainer
## Dossiê de operações: definições registradas, ícones vetoriais originais e
## acesso físico preservado nas atividades de mundo. Nenhuma recompensa do menu.
const GROUPS: Array[StringName] = [&"campaign", &"assaults", &"patrols", &"training"]
const HEADINGS := {
	&"campaign": ["Campanha", "Siga os sinais da expedição e avance pela história.", LobbyIcon.EMBLEM],
	&"assaults": ["Assaltos", "Operações de combate com objetivos encadeados.", LobbyIcon.ACTIVITIES],
	&"patrols": ["Patrulhas", "Tarefas e investigações que começam no próprio mundo.", LobbyIcon.MAP],
	&"training": ["Treino", "Campo para praticar movimento, mira e combate.", LobbyIcon.ABILITIES],
}
const CARD_FILL := Color("#080808")
const ORDER := {
	&"earth_campaign_broken_signal": 1,
	&"earth_cobalto_echo": 2,
	&"collector_calibration": 3,
	&"quarantine_archive": 4,
}
const ROUTES := {
	&"earth_campaign_broken_signal": "Na Terra, procure o terminal de campanha no Arquivo de Pesquisa.",
	&"earth_cobalto_echo": "Começa no terminal físico da Estação Cobalto, na Terra.",
	&"collector_calibration": "Conclua Eco da Várzea e desça pelo elevador do Coletor, na Terra.",
	&"estacao_aurora": "Na Terra, siga pelo ramal a leste do Arquivo e use a eclusa A–07.",
	&"quarantine_archive": "Na Terra, use o acesso de quarentena no Arquivo.",
}

var _panel: LobbyPanel
var _training_scene_id := &""
var _data: PlayerDataService
var _launch: Callable
var _tabs: Dictionary = {}
var _grids: Dictionary = {}
var _groups: Dictionary = {}
var _buttons: Array[Button] = []
var _seals: Array[Seal] = []
var _glyphs: Array[LobbyIcon] = []
var _rails: Dictionary = {}
var _main_badge: LobbyIcon
var _heading: Label
var _caption: Label
var _selected: StringName = &"campaign"


class Seal extends Control:
	var emblem: StringName = &"campaign"
	var series: int = 0
	var tint := Color.WHITE:
		set(value):
			tint = value
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(0, 150)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var center := Vector2(size.x * 0.5, size.y * 0.53)
		var radius := minf(size.x * 0.28, size.y * 0.4)
		var pale := Color(tint, 0.36)
		var faint := Color(tint, 0.11)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0c0c0c"))
		for n: int in 4:
			draw_arc(center, radius * (0.58 + n * 0.2), 0.0, TAU, 48, faint, 1.0, true)
		draw_arc(center, radius * 0.89, -0.9, 1.12, 24, pale, 1.0, true)
		draw_arc(center, radius * 0.89, 2.23, 4.23, 24, pale, 1.0, true)
		for n: int in 24:
			var direction := Vector2.RIGHT.rotated(float(n + series % 6) * TAU / 24.0)
			draw_line(center + direction * radius * 1.1, center + direction * radius * (1.22 if n % 6 == 0 else 1.15),
				pale, 1.0, true)
		var outline := PackedVector2Array()
		for n: int in 7:
			outline.append(center + Vector2.UP.rotated(float(n) * TAU / 6.0) * radius * 0.73)
		draw_polyline(outline, pale, 1.4, true)
		match emblem:
			&"campaign":
				_edge(center, radius, [Vector2(-0.40, 0.32), Vector2(0, -0.5), Vector2(0.4, 0.32), Vector2(0, 0.14), Vector2(-0.4, 0.32)])
				draw_circle(center + Vector2(0, -0.1) * radius, radius * 0.07, tint, true, -1, true)
			&"assaults":
				for shift: float in [-0.24, 0.0, 0.24]:
					_edge(center, radius, [Vector2(-0.41, shift + 0.10), Vector2(0, shift - 0.13), Vector2(0.41, shift + 0.10)])
				draw_circle(center + Vector2(0, 0.42) * radius, radius * 0.05, tint, true, -1, true)
			&"patrols":
				_edge(center, radius, [Vector2(-0.39, 0.13), Vector2(-0.06, -0.34), Vector2(0.14, 0.17), Vector2(0.43, -0.09)])
				for mark: Vector2 in [Vector2(-0.39, 0.13), Vector2(-0.06, -0.34), Vector2(0.14, 0.17), Vector2(0.43, -0.09)]:
					draw_circle(center + mark * radius, radius * 0.045, tint, true, -1, true)
			_:
				draw_arc(center, radius * 0.38, 0.0, TAU, 32, tint, 2.0, true)
				_edge(center, radius, [Vector2(-0.48, 0.0), Vector2(0.48, 0.0)])
				_edge(center, radius, [Vector2(0.0, -0.48), Vector2(0.0, 0.48)])
		# Identifier marks differ between missions in the same category.
		for n: int in (series % 5) + 1:
			var tick_pos := Vector2(12.0 + float(n) * 5.0, size.y - 12.0)
			draw_line(tick_pos, tick_pos + Vector2(0.0, -4.0), pale, 1.0, true)
		var gap := 12.0
		draw_polyline(PackedVector2Array([Vector2(5, gap), Vector2(5, 5), Vector2(gap, 5)]), pale, 1.0, true)
		draw_polyline(PackedVector2Array([size - Vector2(5, gap), size - Vector2(5, 5), size - Vector2(gap, 5)]), pale, 1.0, true)

	func _edge(center: Vector2, radius: float, points: Array[Vector2]) -> void:
		var path := PackedVector2Array()
		for point: Vector2 in points:
			path.append(center + point * radius)
		draw_polyline(path, tint, 2.2, true)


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

	var scroll := panel.get_content().get_parent() as ScrollContainer
	scroll.custom_minimum_size = Vector2(900.0, 424.0)
	var frame := panel.find_child("Frame", true, false) as PanelContainer
	frame.add_theme_stylebox_override(&"panel", _box(MenuPalette.BLACK, Color("#272727"), 1, 20, 14))
	var main_column := frame.get_child(0) as VBoxContainer
	var header := main_column.get_child(0) as HBoxContainer
	_main_badge = header.get_child(0) as LobbyIcon
	var title := header.find_child("Title", true, false) as Label
	title.add_theme_color_override(&"font_color", MenuPalette.TEXT)
	var subtitle := header.find_child("Subtitle", true, false) as Label
	subtitle.add_theme_color_override(&"font_color", MenuPalette.MUTED)
	(main_column.get_child(1) as ColorRect).color = MenuPalette.EDGE
	panel.get_close_button().custom_minimum_size.y = 44
	_buttons.append(panel.get_close_button())
	(panel.get_child(0) as ColorRect).color = MenuPalette.BLACK
	panel.resized.connect(_fit_width)
	_fit_width()
	_select(&"campaign")
	panel.set_initial_focus(_tabs[&"campaign"])
	GameSettings.setting_changed.connect(_on_setting_changed)


static func classify(mission: MissionDefinition) -> StringName:
	if mission is EarthActivityDefinition:
		return &"campaign" if (mission as EarthActivityDefinition).campaign else &"patrols"
	if String(mission.id).begins_with("assault_"):
		return &"assaults"
	if mission.scene_id == &"estacao_aurora":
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
	var column := _card_column(card, group, index, _sector(scene))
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

	# In-world objectives have access directions rather than a fake launch or
	# bypass of their terminals/exploration and saved prerequisites.
	if has_direct_launch(mission):
		var start := _button("Iniciar operação", 15)
		start.name = "Start_%s" % mission.id
		start.pressed.connect(_launch.bind(mission.scene_id))
		column.add_child(start)
	else:
		var anchor := String(mission.get("terminal_anchor")) if mission is EarthActivityDefinition else ""
		var fallback := "Inicie no terminal da operação em %s." % scene.display_name
		if anchor.contains("patrol"):
			fallback = "Na Terra, inicie no terminal de patrulha com este nome."
		var route := str(ROUTES.get(mission.id, ROUTES.get(mission.scene_id, fallback)))
		var info := LobbyStyle.label(route, 14, MenuPalette.MUTED)
		info.name = "WorldAccess"
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(info)
	return card


static func has_direct_launch(mission: MissionDefinition) -> bool:
	var scene := _scene(mission)
	return scene != null and scene.kind == SceneDefinition.Kind.MISSION and not mission is EarthActivityDefinition


func _training_card() -> PanelContainer:
	var card := _card_shell(&"training")
	var column := _card_column(card, &"training", 0, "SIMULAÇÃO")
	_card_title(column, "Arena Zênite", "Inimigos reaparecem para você treinar com o próprio equipamento.")
	_card_spacer(column)
	var start := _button("Entrar no treino", 15)
	start.name = "Start_training"
	start.pressed.connect(_launch.bind(_training_scene_id))
	column.add_child(start)
	return card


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
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(235.0, 343.0)
	card.add_theme_stylebox_override(&"panel", _box(CARD_FILL, Color("#2b2b2b"), 1, 12, 12))
	return card


func _card_column(card: PanelContainer, group: StringName, index: int, place: String) -> VBoxContainer:
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override(&"separation", 6)
	card.add_child(inner)
	var serial := LobbyStyle.label("%02d   /   %s" % [index + 1, place], 13, MenuPalette.MUTED, LobbyStyle.FONT_MEDIUM)
	inner.add_child(serial)
	var seal := Seal.new()
	seal.emblem = group
	seal.series = index
	seal.tint = MenuPalette.accent()
	_seals.append(seal)
	inner.add_child(seal)
	inner.add_child(LobbyStyle.label(str(HEADINGS[group][0]).to_upper(), 13, MenuPalette.MUTED, LobbyStyle.FONT_MEDIUM))
	return inner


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
	_refresh_accent()


func _fit_width() -> void:
	var scroll := _panel.get_content().get_parent() as ScrollContainer
	var available := clampf(_panel.size.x - 86.0, 430.0, 1110.0)
	scroll.custom_minimum_size.x = available
	var columns := 3 if available >= 860.0 else (2 if available >= 610.0 else 1)
	for grid: GridContainer in _grids.values():
		var count := maxi(grid.get_child_count(), 1)
		grid.columns = mini(columns, count)
		# One actual card need not grow into a full-width landscape slab.
		if count == 1:
			grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if available >= 610.0 else Control.SIZE_FILL
			grid.get_child(0).custom_minimum_size.x = minf(336.0, available - 68.0)


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.INTERFACE_ICON_ACCENT:
		_refresh_accent()


func _refresh_accent() -> void:
	var accent := MenuPalette.accent()
	for button: Button in _buttons:
		_skin_button(button, accent)
	for seal: Seal in _seals:
		seal.tint = accent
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
