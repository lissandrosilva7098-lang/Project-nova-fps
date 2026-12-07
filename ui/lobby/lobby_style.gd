class_name LobbyStyle
extends RefCounted
## Identidade visual da interface do lobby (Bastião Órion): vidro escuro azulado,
## filetes ciano e destaques dourados (zonas frias/quentes do cenário). Reaproveita
## `HudStyle` e as fontes da tela de entrada.

const GOLD := Color(1.0, 0.74, 0.32)
const GOLD_DIM := Color(0.86, 0.66, 0.36, 0.8)
const ICE := Color(0.55, 0.82, 1.0)
const TEXT := Color(0.93, 0.96, 1.0)
const MUTED := Color(0.64, 0.71, 0.82)
const GLASS := Color(0.02, 0.035, 0.07, 0.72)
const GLASS_STRONG := Color(0.015, 0.025, 0.055, 0.94)
const FONT_MEDIUM := preload("res://ui/title/title_font_medium.tres")
const FONT_LIGHT := preload("res://ui/title/title_font_light.tres")


static func glass_panel(border: Color = ICE, strong: bool = false, margin_h: float = 16.0, margin_v: float = 10.0) -> StyleBoxFlat:
	return HudStyle.panel(border, GLASS_STRONG if strong else GLASS, HudStyle.CHAMFER, margin_h, margin_v)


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


## Botão do lobby: vidro, filete à esquerda e foco dourado bem visível (controle e teclado).
static func style_button(button: Button, accent: Color = ICE, font_size: int = 20) -> void:
	var normal := HudStyle.panel(accent, Color(0.03, 0.05, 0.1, 0.78), 6, 14.0, 8.0)
	var hover := HudStyle.panel(accent, Color(0.06, 0.1, 0.18, 0.9), 6, 14.0, 8.0)
	hover.border_color = Color(accent, 0.8)
	var pressed := HudStyle.panel(GOLD, Color(0.12, 0.09, 0.04, 0.92), 6, 14.0, 8.0)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = GOLD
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
	button.add_theme_color_override(&"font_focus_color", GOLD)
	button.add_theme_color_override(&"font_hover_color", Color.WHITE)
	button.add_theme_color_override(&"font_pressed_color", GOLD)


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
		style.bg_color = Color(0.78, 0.74, 0.67, 0.085 if hot else (0.045 if filled else 0.0))
		style.border_width_bottom = 2 if selected else 1
		style.border_color = Color(accent, 0.92 if selected else (0.53 if hot else 0.31))
		style.content_margin_left = 10.0
		style.content_margin_right = 10.0
		style.content_margin_top = 4.0
		style.content_margin_bottom = 4.0
		button.add_theme_stylebox_override(state, style)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(1)
	focus.border_color = Color("#ecd4a7")
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_color_override(&"font_color", Color("#efebe2"))
	button.add_theme_color_override(&"font_focus_color", Color("#ffe5af"))
	button.add_theme_color_override(&"font_pressed_color", Color("#efdcac"))
	button.add_theme_color_override(&"font_disabled_color", Color("#928f89"))
