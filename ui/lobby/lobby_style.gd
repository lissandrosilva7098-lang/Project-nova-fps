class_name LobbyStyle
extends RefCounted
## Superfície OLED comum dos menus, mantendo as categorias e alertas semânticos.

const GOLD := Color(1.0, 0.74, 0.32)
const GOLD_DIM := Color(0.86, 0.66, 0.36, 0.8)
const ICE := Color(0.55, 0.82, 1.0)
const TEXT := MenuPalette.TEXT
const MUTED := MenuPalette.MUTED
const GLASS := MenuPalette.SURFACE
const GLASS_STRONG := MenuPalette.BLACK
const FONT_MEDIUM := preload("res://ui/title/title_font_medium.tres")
const FONT_LIGHT := preload("res://ui/title/title_font_light.tres")


static func glass_panel(border: Color = ICE, strong: bool = false, margin_h: float = 16.0, margin_v: float = 10.0) -> StyleBoxFlat:
	return HudStyle.panel(MenuPalette.EDGE.lerp(border, 0.15), GLASS_STRONG if strong else GLASS, HudStyle.CHAMFER, margin_h, margin_v)


static func label(text: String, size: int, tint: Color = TEXT, font: Font = null) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override(&"font_size", size)
	node.add_theme_color_override(&"font_color", tint)
	node.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.65))
	node.add_theme_constant_override(&"shadow_offset_y", 2)
	if font != null:
		node.add_theme_font_override(&"font", font)
	return node


## Botão OLED; filete cinza e foco legível para controle e teclado.
static func style_button(button: Button, accent: Color = ICE, font_size: int = 20) -> void:
	var normal := HudStyle.panel(MenuPalette.EDGE.lerp(accent, 0.16), MenuPalette.SURFACE, 6, 14.0, 8.0)
	var hover := HudStyle.panel(MenuPalette.MUTED, MenuPalette.HOVER, 6, 14.0, 8.0)
	var pressed := HudStyle.panel(MenuPalette.MUTED, MenuPalette.PRESSED, 6, 14.0, 8.0)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = MenuPalette.MUTED
	focus.set_border_width_all(2)
	focus.corner_detail = 1
	focus.corner_radius_top_left = 6
	focus.corner_radius_bottom_right = 6
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"hover", hover)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"hover_pressed", pressed)
	button.add_theme_stylebox_override(&"disabled", normal)
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_font_size_override(&"font_size", font_size)
	button.add_theme_font_override(&"font", FONT_MEDIUM)
	button.add_theme_color_override(&"font_color", TEXT)
	button.add_theme_color_override(&"font_focus_color", TEXT)
	button.add_theme_color_override(&"font_hover_color", Color.WHITE)
	button.add_theme_color_override(&"font_pressed_color", TEXT)


static func button(text: String, accent: Color = ICE, font_size: int = 20) -> Button:
	var node := NovaButton.new()
	node.text = text
	node.focus_mode = Control.FOCUS_ALL
	style_button(node, accent, font_size)
	return node


## Botão de perigo (apagar progresso, sair): vermelho.
static func danger_button(text: String, font_size: int = 20) -> Button:
	var node := button(text, HudStyle.DANGER, font_size)
	node.add_theme_color_override(&"font_color", Color(1.0, 0.72, 0.7))
	return node


## ACABAMENTO DO ARSENAL: papel técnico sobre grafite, sem molduras azuis.
## Mantém foco, alvos de toque e comportamento nativo dos botões.
static func style_arsenal_button(button: Button, accent: Color, filled: bool = false) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		var style := StyleBoxFlat.new()
		var selected := state in [&"pressed", &"hover_pressed"]
		var hot := state == &"hover" or selected
		style.bg_color = MenuPalette.HOVER if hot else (MenuPalette.SURFACE if filled else Color.TRANSPARENT)
		style.border_width_bottom = 2 if selected else 1
		style.border_color = MenuPalette.MUTED.lerp(accent, 0.15) if selected else MenuPalette.EDGE
		style.content_margin_left = 10.0
		style.content_margin_right = 10.0
		style.content_margin_top = 4.0
		style.content_margin_bottom = 4.0
		button.add_theme_stylebox_override(state, style)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(1)
	focus.border_color = MenuPalette.MUTED
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_color_override(&"font_color", MenuPalette.TEXT)
	button.add_theme_color_override(&"font_focus_color", MenuPalette.TEXT)
	button.add_theme_color_override(&"font_pressed_color", MenuPalette.TEXT)
	button.add_theme_color_override(&"font_disabled_color", Color("#929292"))
