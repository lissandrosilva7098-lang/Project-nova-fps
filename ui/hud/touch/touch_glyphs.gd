class_name TouchGlyphs
extends RefCounted
## Ícones vetoriais dos botões de toque, desenhados por código (nítidos em
## qualquer escala, sem textura e sem depender de símbolos da fonte).
##
## `draw_glyph(item, glyph, center, size, color)`: `size` é o meio-lado da área do
## ícone, em pixels locais do botão.

const FIRE := &"fire"
const AIM := &"aim"
const JUMP := &"jump"
const RELOAD := &"reload"
const SWAP := &"swap"
const MELEE := &"melee"
const ABILITY := &"ability"
const INTERACT := &"interact"
const CAMERA := &"camera"
const PAUSE := &"pause"
const SPRINT := &"sprint"

const ALL: Array[StringName] = [FIRE, AIM, JUMP, RELOAD, SWAP, MELEE, ABILITY, INTERACT, CAMERA, PAUSE, SPRINT]


static func draw_glyph(item: CanvasItem, glyph: StringName, center: Vector2, size: float, color: Color) -> void:
	var w := maxf(2.0, size * 0.16)
	match glyph:
		FIRE:
			# Projétil apontando para cima, com o estojo.
			var body := PackedVector2Array([
				center + Vector2(-0.28, 0.8) * size, center + Vector2(-0.28, -0.25) * size,
				center + Vector2(0.0, -0.85) * size, center + Vector2(0.28, -0.25) * size,
				center + Vector2(0.28, 0.8) * size])
			item.draw_colored_polygon(body, color)
			item.draw_line(center + Vector2(-0.42, 0.55) * size, center + Vector2(0.42, 0.55) * size, Color(0, 0, 0, 0.55), w * 0.7, true)
		AIM:
			# Luneta: anel com cruz interrompida e ponto.
			item.draw_arc(center, size * 0.62, 0.0, TAU, 28, color, w, true)
			for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				item.draw_line(center + direction * size * 0.28, center + direction * size * 0.95, color, w, true)
			item.draw_circle(center, w * 0.7, color)
		JUMP:
			# Seta para cima saindo do chão.
			item.draw_line(center + Vector2(0.0, 0.45) * size, center + Vector2(0.0, -0.7) * size, color, w, true)
			item.draw_polyline(PackedVector2Array([center + Vector2(-0.5, -0.2) * size, center + Vector2(0.0, -0.75) * size,
				center + Vector2(0.5, -0.2) * size]), color, w, true)
			item.draw_line(center + Vector2(-0.7, 0.75) * size, center + Vector2(0.7, 0.75) * size, color, w, true)
		RELOAD:
			# Seta circular.
			item.draw_arc(center, size * 0.6, deg_to_rad(-60.0), deg_to_rad(220.0), 26, color, w, true)
			var tip := center + Vector2(cos(deg_to_rad(-60.0)), sin(deg_to_rad(-60.0))) * size * 0.6
			item.draw_colored_polygon(PackedVector2Array([tip + Vector2(-0.38, -0.12) * size,
				tip + Vector2(0.18, -0.42) * size, tip + Vector2(0.22, 0.2) * size]), color)
		SWAP:
			# Duas setas em sentidos opostos.
			item.draw_line(center + Vector2(-0.7, -0.3) * size, center + Vector2(0.55, -0.3) * size, color, w, true)
			item.draw_colored_polygon(PackedVector2Array([center + Vector2(0.8, -0.3) * size,
				center + Vector2(0.4, -0.6) * size, center + Vector2(0.4, 0.0) * size]), color)
			item.draw_line(center + Vector2(0.7, 0.35) * size, center + Vector2(-0.55, 0.35) * size, color, w, true)
			item.draw_colored_polygon(PackedVector2Array([center + Vector2(-0.8, 0.35) * size,
				center + Vector2(-0.4, 0.05) * size, center + Vector2(-0.4, 0.65) * size]), color)
		MELEE:
			# Lâmina curva (glaive) em diagonal.
			var blade := PackedVector2Array([
				center + Vector2(-0.75, 0.75) * size, center + Vector2(-0.2, 0.05) * size,
				center + Vector2(0.55, -0.8) * size, center + Vector2(0.25, -0.05) * size,
				center + Vector2(-0.5, 0.82) * size])
			item.draw_colored_polygon(blade, color)
			item.draw_line(center + Vector2(-0.85, 0.35) * size, center + Vector2(-0.35, 0.9) * size, color, w, true)
		ABILITY:
			# Losango com núcleo (espaço de habilidade sem ícone próprio).
			var diamond := PackedVector2Array([center + Vector2(0.0, -0.8) * size, center + Vector2(0.65, 0.0) * size,
				center + Vector2(0.0, 0.8) * size, center + Vector2(-0.65, 0.0) * size])
			item.draw_polyline(HudStyle.closed(diamond), color, w, true)
			item.draw_circle(center, size * 0.2, color)
		INTERACT:
			# Hexágono com ponto: "ativar".
			var hexagon := PackedVector2Array()
			for i in 6:
				var angle := TAU * float(i) / 6.0 - PI * 0.5
				hexagon.append(center + Vector2(cos(angle), sin(angle)) * size * 0.72)
			item.draw_polyline(HudStyle.closed(hexagon), color, w, true)
			item.draw_circle(center, size * 0.22, color)
		CAMERA:
			# Olho.
			var top := PackedVector2Array()
			var bottom := PackedVector2Array()
			for i in 13:
				var x := lerpf(-0.85, 0.85, float(i) / 12.0)
				var y := 0.5 * (1.0 - (x / 0.85) * (x / 0.85))
				top.append(center + Vector2(x, -y) * size)
				bottom.append(center + Vector2(x, y) * size)
			item.draw_polyline(top, color, w, true)
			item.draw_polyline(bottom, color, w, true)
			item.draw_circle(center, size * 0.24, color)
		PAUSE:
			item.draw_rect(Rect2(center + Vector2(-0.45, -0.6) * size, Vector2(0.3, 1.2) * size), color)
			item.draw_rect(Rect2(center + Vector2(0.15, -0.6) * size, Vector2(0.3, 1.2) * size), color)
		SPRINT:
			# Dupla divisa para cima.
			for offset: float in [-0.05, 0.45]:
				item.draw_polyline(PackedVector2Array([center + Vector2(-0.55, offset + 0.25) * size,
					center + Vector2(0.0, offset - 0.3) * size, center + Vector2(0.55, offset + 0.25) * size]), color, w, true)
