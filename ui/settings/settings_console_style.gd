extends RefCounted
## Console local: mantém as outras telas e o tema global intactos.

const TEXT := MenuPalette.TEXT
const MUTED := MenuPalette.MUTED
const BACK := MenuPalette.BLACK
const EDGE := MenuPalette.EDGE
const SURFACE := MenuPalette.SURFACE
const CHOICE := MenuPalette.HOVER
const FACE := preload("res://ui/title/title_font_medium.tres")

static var _theme: Theme
static var _last_tone := Color.TRANSPARENT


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
	var accent := MenuPalette.accent()
	if _theme != null and _last_tone == accent:
		root.theme = _theme
		return
	var console := Theme.new()
	console.default_font = FACE
	console.default_font_size = 19
	for kind: StringName in [&"Button", &"OptionButton", &"CheckButton", &"PopupMenu"]:
		console.set_color(&"font_color", kind, TEXT)
		console.set_color(&"font_hover_color", kind, TEXT)
		console.set_color(&"font_pressed_color", kind, TEXT)
		console.set_color(&"font_focus_color", kind, TEXT)
		console.set_color(&"font_disabled_color", kind, MUTED.darkened(0.35))
		console.set_stylebox(&"normal", kind, plate(SURFACE, EDGE))
		console.set_stylebox(&"hover", kind, plate(CHOICE, EDGE))
		console.set_stylebox(&"pressed", kind, plate(CHOICE, EDGE, 14, 9, 3))
		console.set_stylebox(&"disabled", kind, plate(BACK, EDGE.darkened(0.5)))
		console.set_stylebox(&"focus", kind, plate(Color.TRANSPARENT, accent, 14, 9, 2, 2))
	console.set_color(&"font_color", &"Label", TEXT)
	console.set_color(&"default_color", &"RichTextLabel", TEXT)
	console.set_stylebox(&"panel", &"PanelContainer", plate(BACK, EDGE, 18, 14, 3))
	console.set_stylebox(&"panel", &"PopupMenu", plate(BACK, EDGE))
	console.set_constant(&"v_separation", &"PopupMenu", 12)
	var checked := '<path d="M5 1h42v19l-5 5H1V6z" fill="#181818" stroke="@tone" stroke-width="1.5"/>' \
		+ '<path d="M28 6h13v14H28z" fill="@tone"/><path d="M8 13h11" stroke="#555555" stroke-width="2"/>'
	var clear := '<path d="M5 1h42v19l-5 5H1V6z" fill="#0b0b0b" stroke="#666666" stroke-width="1.5"/>' \
		+ '<path d="M7 6h13v14H7z" fill="#b8b8b8"/><path d="M29 13h11" stroke="#454545" stroke-width="2"/>'
	var arrow := '<path d="M3 4l7 7 7-7" fill="none" stroke="@tone" stroke-width="2" stroke-linecap="round"/>'
	var handle := '<path d="M1 4l4-3h10v17l-4 3H1z" fill="@tone" stroke="#111111" stroke-width="1.5"/>' \
		+ '<path d="M6 6v10M9 6v10" stroke="#242424" stroke-width="1.2"/>'
	console.set_icon(&"checked", &"CheckButton", _icon(Vector2i(48, 26), checked, accent))
	console.set_icon(&"unchecked", &"CheckButton", _icon(Vector2i(48, 26), clear, accent))
	console.set_icon(&"arrow", &"OptionButton", _icon(Vector2i(20, 14), arrow, accent))
	var grip := _icon(Vector2i(16, 22), handle, accent)
	console.set_icon(&"grabber", &"HSlider", grip)
	console.set_icon(&"grabber_highlight", &"HSlider", grip)
	console.set_stylebox(&"slider", &"HSlider", plate(BACK, EDGE, 0, 3))
	console.set_stylebox(&"grabber_area", &"HSlider", plate(EDGE, EDGE, 0, 2))
	console.set_stylebox(&"grabber_area_highlight", &"HSlider", plate(EDGE, EDGE, 0, 2))
	for kind: StringName in [&"TabBar", &"TabContainer"]:
		console.set_color(&"font_selected_color", kind, TEXT)
		console.set_color(&"font_unselected_color", kind, MUTED)
		console.set_color(&"font_hovered_color", kind, TEXT)
		console.set_stylebox(&"tab_selected", kind, plate(CHOICE, EDGE, 15, 10, 1, 3))
		console.set_stylebox(&"tab_unselected", kind, plate(SURFACE, EDGE, 15, 10))
		console.set_stylebox(&"tab_hovered", kind, plate(CHOICE, EDGE, 15, 10))
		console.set_stylebox(&"tab_focus", kind, plate(Color.TRANSPARENT, accent, 15, 10))
		console.set_stylebox(&"panel", kind, plate(BACK, EDGE, 12, 10))
	console.set_stylebox(&"scroll", &"VScrollBar", plate(BACK, BACK, 6, 0))
	console.set_stylebox(&"grabber", &"VScrollBar", plate(EDGE, EDGE, 6, 0))
	console.set_stylebox(&"grabber_highlight", &"VScrollBar", plate(MUTED, MUTED, 6, 0))
	console.set_stylebox(&"grabber_pressed", &"VScrollBar", plate(MUTED, MUTED, 6, 0))
	_theme = console
	_last_tone = accent
	root.theme = console


static func _icon(bounds: Vector2i, path: String, accent: Color) -> ImageTexture:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % [
		bounds.x, bounds.y, path.replace("@tone", "#" + accent.to_html(false)),
	]
	var bitmap := Image.new()
	if bitmap.load_svg_from_string(svg) != OK:
		return null
	return ImageTexture.create_from_image(bitmap)
