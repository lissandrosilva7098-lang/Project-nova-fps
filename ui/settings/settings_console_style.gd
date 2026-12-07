extends RefCounted
## Console local: mantém as outras telas e o tema global intactos.

const TEXT := Color("#efece4")
const MUTED := Color("#aaa49a")
const COPPER := Color("#e0ae76")
const BACK := Color("#10100f")
const EDGE := Color("#5f5346")
const SURFACE := Color("#201e1b")
const CHOICE := Color("#312c25")
const FACE := preload("res://ui/title/title_font_medium.tres")

static var _theme: Theme


static func plate(fill: Color, edge: Color, x: int = 14, y: int = 9,
		left: int = 1, bottom: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.border_width_left = left
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = bottom
	style.content_margin_left = x
	style.content_margin_right = x
	style.content_margin_top = y
	style.content_margin_bottom = y
	return style


static func apply_to(root: Control) -> void:
	if _theme != null:
		root.theme = _theme
		return
	var console := Theme.new()
	console.default_font = FACE
	console.default_font_size = 19
	for kind: StringName in [&"Button", &"OptionButton", &"CheckButton", &"PopupMenu"]:
		console.set_color(&"font_color", kind, TEXT)
		console.set_color(&"font_hover_color", kind, TEXT)
		console.set_color(&"font_pressed_color", kind, COPPER)
		console.set_color(&"font_focus_color", kind, TEXT)
		console.set_color(&"font_disabled_color", kind, MUTED.darkened(0.35))
		console.set_stylebox(&"normal", kind, plate(SURFACE, EDGE))
		console.set_stylebox(&"hover", kind, plate(CHOICE, COPPER))
		console.set_stylebox(&"pressed", kind, plate(CHOICE, COPPER, 14, 9, 3))
		console.set_stylebox(&"disabled", kind, plate(BACK, EDGE.darkened(0.5)))
		console.set_stylebox(&"focus", kind, plate(Color.TRANSPARENT, COPPER, 14, 9, 2, 2))
	console.set_color(&"font_color", &"Label", TEXT)
	console.set_color(&"default_color", &"RichTextLabel", TEXT)
	console.set_stylebox(&"panel", &"PanelContainer", plate(BACK, EDGE, 18, 14, 3))
	console.set_stylebox(&"panel", &"PopupMenu", plate(BACK, EDGE))
	console.set_constant(&"v_separation", &"PopupMenu", 12)
	console.set_icon(&"checked", &"CheckButton", _icon('<svg xmlns="http://www.w3.org/2000/svg" width="48" height="26" viewBox="0 0 48 26"><path d="M5 1h42v19l-5 5H1V6z" fill="#33281d" stroke="#e0ae76" stroke-width="1.5"/><path d="M28 6h13v14H28z" fill="#e0ae76"/><path d="M8 13h11" stroke="#897158" stroke-width="2"/></svg>'))
	console.set_icon(&"unchecked", &"CheckButton", _icon('<svg xmlns="http://www.w3.org/2000/svg" width="48" height="26" viewBox="0 0 48 26"><path d="M5 1h42v19l-5 5H1V6z" fill="#181714" stroke="#706458" stroke-width="1.5"/><path d="M7 6h13v14H7z" fill="#a9a096"/><path d="M29 13h11" stroke="#5f5346" stroke-width="2"/></svg>'))
	console.set_icon(&"arrow", &"OptionButton", _icon('<svg xmlns="http://www.w3.org/2000/svg" width="20" height="14" viewBox="0 0 20 14"><path d="M3 4l7 7 7-7" fill="none" stroke="#e0ae76" stroke-width="2" stroke-linecap="round"/></svg>'))
	var grip := _icon('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="22" viewBox="0 0 16 22"><path d="M1 4l4-3h10v17l-4 3H1z" fill="#e0ae76" stroke="#211c17" stroke-width="1.5"/><path d="M6 6v10M9 6v10" stroke="#5f4936" stroke-width="1.2"/></svg>')
	console.set_icon(&"grabber", &"HSlider", grip)
	console.set_icon(&"grabber_highlight", &"HSlider", grip)
	console.set_stylebox(&"slider", &"HSlider", plate(BACK, EDGE, 0, 3))
	console.set_stylebox(&"grabber_area", &"HSlider", plate(EDGE, EDGE, 0, 2))
	console.set_stylebox(&"grabber_area_highlight", &"HSlider", plate(COPPER, COPPER, 0, 2))
	for kind: StringName in [&"TabBar", &"TabContainer"]:
		console.set_color(&"font_selected_color", kind, TEXT)
		console.set_color(&"font_unselected_color", kind, MUTED)
		console.set_color(&"font_hovered_color", kind, TEXT)
		console.set_stylebox(&"tab_selected", kind, plate(CHOICE, COPPER, 15, 10, 1, 3))
		console.set_stylebox(&"tab_unselected", kind, plate(SURFACE, EDGE, 15, 10))
		console.set_stylebox(&"tab_hovered", kind, plate(CHOICE, EDGE, 15, 10))
		console.set_stylebox(&"tab_focus", kind, plate(Color.TRANSPARENT, COPPER, 15, 10))
		console.set_stylebox(&"panel", kind, plate(Color("#171613"), EDGE, 12, 10))
	console.set_stylebox(&"scroll", &"VScrollBar", plate(BACK, BACK, 6, 0))
	console.set_stylebox(&"grabber", &"VScrollBar", plate(EDGE, EDGE, 6, 0))
	console.set_stylebox(&"grabber_highlight", &"VScrollBar", plate(COPPER, COPPER, 6, 0))
	console.set_stylebox(&"grabber_pressed", &"VScrollBar", plate(COPPER, COPPER, 6, 0))
	_theme = console
	root.theme = console


static func _icon(svg: String) -> ImageTexture:
	var bitmap := Image.new()
	if bitmap.load_svg_from_string(svg) != OK:
		return null
	return ImageTexture.create_from_image(bitmap)
