class_name NovaNavigationPanel
extends CanvasLayer
## The player chooses a real destination, then explicitly confirms the flight.

signal canceled
signal confirmed(port: TravelPortDefinition)

const SUBTEXT := MenuPalette.MUTED

var _origin: TravelPortDefinition
var _ports: Array[TravelPortDefinition] = []
var _selected: TravelPortDefinition
var _chart: NovaStarmapView
var _destination_name: Label
var _info: Label
var _confirm: Button
var _first_button: Button

func configure(origin: TravelPortDefinition, ports: Array[TravelPortDefinition]) -> void:
	_origin = origin
	_ports = ports

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 80
	var shade := ColorRect.new()
	add_child(shade)
	shade.color = MenuPalette.BLACK
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preload("res://ui/common/menu_backdrop.gd").mount(shade, &"navigation")
	var frame := MarginContainer.new()
	shade.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 28)
	var column := VBoxContainer.new()
	frame.add_child(column)
	column.add_theme_constant_override(&"separation", 12)
	var banner := HBoxContainer.new()
	banner.add_theme_constant_override(&"separation", 10)
	var symbol := LobbyIcon.new()
	symbol.icon = LobbyIcon.MAP
	symbol.follow_menu_accent = true
	symbol.custom_minimum_size = Vector2(26.0, 26.0)
	banner.add_child(symbol)
	banner.add_child(_label("NOVA   /   CONTROLE ORBITAL", 17, MenuPalette.TEXT))
	column.add_child(banner)
	var title := HBoxContainer.new()
	column.add_child(title)
	var heading := _label("Carta de navegação", 33, MenuPalette.TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(heading)
	var close := _button("Voltar")
	title.add_child(close)
	close.pressed.connect(func() -> void: canceled.emit())
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override(&"separation", 14)
	column.add_child(content)
	_chart = NovaStarmapView.new()
	_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chart.ports = _ports.duplicate()
	_chart.ports.append(_origin)
	_chart.origin = _origin
	content.add_child(_chart)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 335.0
	content.add_child(card)
	var skin := _skin(MenuPalette.BLACK, MenuPalette.EDGE, 17)
	card.add_theme_stylebox_override(&"panel", skin)
	var route := VBoxContainer.new()
	route.add_theme_constant_override(&"separation", 9)
	card.add_child(route)
	route.add_child(_label("ORIGEM   /   " + _origin.display_name.to_upper(), 16, SUBTEXT))
	if _ports.is_empty():
		route.add_child(_label("Nenhuma rota disponível.", 19, SUBTEXT))
	for port: TravelPortDefinition in _ports:
		var chip := _button(port.display_name)
		chip.name = String(port.id)
		chip.pressed.connect(_select.bind(port))
		route.add_child(chip)
		if _first_button == null:
			_first_button = chip
	var rule := HSeparator.new()
	route.add_child(rule)
	_destination_name = _label("Selecione um destino", 21, MenuPalette.TEXT)
	_destination_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route.add_child(_destination_name)
	_info = _label("Selecione uma rota para ver os detalhes do pouso.", 17, SUBTEXT)
	_info.custom_minimum_size.y = 72
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route.add_child(_info)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	route.add_child(spacer)
	_confirm = _button("Confirmar decolagem")
	_confirm.name = "ConfirmFlight"
	_confirm.disabled = true
	_confirm.pressed.connect(_on_confirm)
	route.add_child(_confirm)
	if _first_button != null:
		_first_button.grab_focus.call_deferred()
	else:
		close.grab_focus.call_deferred()

func _select(port: TravelPortDefinition) -> void:
	_selected = port
	_destination_name.text = port.display_name + "\n" + port.region
	_destination_name.add_theme_color_override(&"font_color", MenuPalette.TEXT)
	_info.text = port.description
	_confirm.disabled = false
	_confirm.grab_focus()
	_chart.active = port
	_chart.queue_redraw()

func _on_confirm() -> void:
	if _selected != null and not _confirm.disabled:
		_confirm.disabled = true
		confirmed.emit(_selected)

static func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", font_size)
	return label

static func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 43
	button.add_theme_stylebox_override(&"normal", _skin(MenuPalette.SURFACE, MenuPalette.EDGE, 9))
	button.add_theme_stylebox_override(&"hover", _skin(MenuPalette.HOVER, MenuPalette.MUTED, 9))
	button.add_theme_stylebox_override(&"pressed", _skin(MenuPalette.PRESSED, MenuPalette.MUTED, 9))
	button.add_theme_stylebox_override(&"focus", _skin(Color.TRANSPARENT, MenuPalette.TEXT, 9))
	button.add_theme_stylebox_override(&"disabled", _skin(MenuPalette.BLACK, MenuPalette.EDGE, 9))
	button.add_theme_font_size_override(&"font_size", 18)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(state, MenuPalette.TEXT)
	return button

static func _skin(bg: Color, line: Color, padding: int) -> StyleBoxFlat:
	var theme := StyleBoxFlat.new()
	theme.bg_color = bg
	theme.border_color = line
	theme.set_border_width_all(1)
	theme.set_corner_radius_all(3)
	theme.content_margin_left = padding
	theme.content_margin_right = padding
	theme.content_margin_top = padding
	theme.content_margin_bottom = padding
	return theme
