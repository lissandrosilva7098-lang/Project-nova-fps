class_name HudStyle
extends RefCounted
## Identidade visual do HUD de combate (Fase 3): painéis escuros translúcidos com
## cantos chanfrados, acento ciano (informação) e violeta (habilidades, chefe).
##
## Os chanfros usam `StyleBoxFlat` com `corner_detail = 1` (o canto vira um corte
## reto de 45°), sem textura nem shader: barato no celular.

const CYAN := Color(0.208, 0.839, 1.0)
const VIOLET := Color(0.62, 0.42, 1.0)
const WHITE := Color(0.92, 0.97, 1.0)
const DIM := Color(0.6, 0.68, 0.78)
const DANGER := Color(1.0, 0.32, 0.36)
const WARNING := Color(1.0, 0.75, 0.25)
const SUCCESS := Color(0.36, 1.0, 0.62)
const PANEL_BG := Color(0.02, 0.04, 0.08, 0.66)
const PANEL_BG_STRONG := Color(0.02, 0.035, 0.07, 0.86)
const BAR_BG := Color(0.01, 0.02, 0.04, 0.88)
## Tamanho do chanfro grande (canto superior esquerdo e inferior direito).
const CHAMFER := 10
const CHAMFER_SMALL := 3


## Painel chanfrado: corte grande em dois cantos opostos, pequeno nos outros.
static func panel(border: Color = CYAN, background: Color = PANEL_BG, chamfer: int = CHAMFER,
		margin_h: float = 12.0, margin_v: float = 8.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = Color(border, 0.42)
	box.set_border_width_all(1)
	box.border_width_left = 3
	box.corner_detail = 1
	box.corner_radius_top_left = chamfer
	box.corner_radius_bottom_right = chamfer
	box.corner_radius_top_right = CHAMFER_SMALL
	box.corner_radius_bottom_left = CHAMFER_SMALL
	box.content_margin_left = margin_h + 2.0
	box.content_margin_right = margin_h
	box.content_margin_top = margin_v
	box.content_margin_bottom = margin_v
	box.anti_aliasing = true
	return box


## Mantém espaço ao redor dos elementos sem desenhar o cartão do HUD.
static func clear_panel(margin_h: float = 12.0, margin_v: float = 8.0) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_left = margin_h + 2.0
	box.content_margin_right = margin_h
	box.content_margin_top = margin_v
	box.content_margin_bottom = margin_v
	return box


## Contraste no próprio texto, não em um retângulo atrás dele.
static func outline_label(label: Label) -> void:
	label.add_theme_color_override(&"font_outline_color", Color(0.01, 0.02, 0.04, 0.94))
	label.add_theme_constant_override(&"outline_size", 3)


## Trilha vazia: apenas o contorno fino indica a capacidade que falta.
static func style_open_bar(bar: ProgressBar, fill: Color = Color.WHITE) -> void:
	style_bar(bar, fill)
	var track := StyleBoxFlat.new()
	track.draw_center = false
	track.set_border_width_all(1)
	track.border_color = Color(0.08, 0.12, 0.17, 0.9)
	bar.add_theme_stylebox_override(&"background", track)


## Fundo das barras (vida, chefe, recarga).
static func bar_background() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = BAR_BG
	box.border_color = Color(CYAN, 0.18)
	box.set_border_width_all(1)
	box.corner_detail = 1
	box.corner_radius_top_left = 4
	box.corner_radius_bottom_right = 4
	return box


## Preenchimento das barras: branco (a cor vem do `self_modulate` da barra).
static func bar_fill(color: Color = Color.WHITE) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.corner_detail = 1
	box.corner_radius_top_left = 4
	box.corner_radius_bottom_right = 4
	return box


## Aplica o estilo de barra a um `ProgressBar`.
static func style_bar(bar: ProgressBar, fill: Color = Color.WHITE) -> void:
	bar.add_theme_stylebox_override(&"background", bar_background())
	bar.add_theme_stylebox_override(&"fill", bar_fill(fill))
	bar.show_percentage = false


## Pontos de um octógono (botões e espaços de habilidade): círculo "chanfrado".
static func octagon(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 8:
		var angle := TAU * (float(i) + 0.5) / 8.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


## Contorno fechado de um polígono (para `draw_polyline`).
static func closed(points: PackedVector2Array) -> PackedVector2Array:
	var result := points.duplicate()
	if not points.is_empty():
		result.append(points[0])
	return result


## Setor (pizza) de `from_angle` até `to_angle`, para a recarga radial.
static func sector(center: Vector2, radius: float, from_angle: float, to_angle: float, segments: int = 24) -> PackedVector2Array:
	var points := PackedVector2Array([center])
	var count := maxi(segments, 2)
	for i in count + 1:
		var angle := lerpf(from_angle, to_angle, float(i) / float(count))
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
