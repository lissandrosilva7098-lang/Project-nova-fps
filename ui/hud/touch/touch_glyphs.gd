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
const PULSE := &"pulse_grenade"
const VEIL := &"veil"
const INTERACT := &"interact"
const CAMERA := &"camera"
const PAUSE := &"pause"
const SPRINT := &"sprint"

const ALL: Array[StringName] = [FIRE, AIM, JUMP, RELOAD, SWAP, MELEE, ABILITY, PULSE, VEIL, INTERACT, CAMERA, PAUSE, SPRINT]


static func draw_glyph(item: CanvasItem, glyph: StringName, center: Vector2, size: float, color: Color) -> void:
	var w := maxf(2.0, size * 0.16)
	match glyph:
		FIRE:
			# Cartucho inclinado, com culote destacado por sulcos no metal.
			var slant := -0.83
			var shell := PackedVector2Array()
			for pos: Vector2 in [Vector2(-.32,.78), Vector2(-.32,-.32), Vector2(0,-.97),
					Vector2(.32,-.32), Vector2(.32,.78)]:
				shell.append(center+pos.rotated(slant)*size)
			item.draw_colored_polygon(shell,color)
			for row: float in [-.30,.60]:
				item.draw_line(center+Vector2(-.33,row).rotated(slant)*size,
					center+Vector2(.33,row).rotated(slant)*size, Color(0.06,0.11,0.17,.78), w*.70,true)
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
		&"crouch":
			item.draw_polyline(PackedVector2Array([center + Vector2(-0.55, -0.42) * size,
				center + Vector2(0.0, 0.12) * size, center + Vector2(0.55, -0.42) * size]), color, w, true)
			item.draw_line(center + Vector2(-0.68, 0.56) * size,
				center + Vector2(0.68, 0.56) * size, color, w, true)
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
			item.draw_rect(Rect2(center + Vector2(-0.57,-0.18)*size,Vector2(1.08,0.79)*size),color)
			for i in 4:
				var knuckle := center + Vector2(-0.48 + i * 0.28, -0.29 - sin(i * PI / 3.0) * 0.17) * size
				item.draw_line(knuckle, knuckle + Vector2.DOWN * size * 0.43, color, size * 0.24, true)
			item.draw_line(center + Vector2(-0.73,0.02)*size, center + Vector2(-0.36,0.57)*size,color,size*0.33,true)
		ABILITY:
			# Losango com núcleo (espaço de habilidade sem ícone próprio).
			var diamond := PackedVector2Array([center + Vector2(0.0, -0.8) * size, center + Vector2(0.65, 0.0) * size,
				center + Vector2(0.0, 0.8) * size, center + Vector2(-0.65, 0.0) * size])
			item.draw_polyline(HudStyle.closed(diamond), color, w, true)
			item.draw_circle(center, size * 0.2, color)
		PULSE:
			var shell := center + Vector2(0,0.18) * size
			item.draw_arc(shell, size * 0.52, 0, TAU, 24, color, w, true)
			item.draw_line(center+Vector2(-0.07,-0.33)*size, center+Vector2(-0.07,-0.76)*size, color, w, true)
			item.draw_line(center+Vector2(-0.36,-0.76)*size, center+Vector2(0.43,-0.76)*size, color, w, true)
			item.draw_circle(shell, size * 0.14, color)
		VEIL:
			item.draw_polyline(PackedVector2Array([center+Vector2(-0.86,0)*size,
				center+Vector2(-0.40,-0.40)*size, center+Vector2(0.16,-0.50)*size,
				center+Vector2(0.60,-0.29)*size, center+Vector2(0.86,0)*size,
				center+Vector2(0.40,0.40)*size, center+Vector2(-0.16,0.50)*size,
				center+Vector2(-0.60,0.29)*size, center+Vector2(-0.86,0)*size]), color, w, true)
			item.draw_circle(center+Vector2(-0.14,-0.10)*size, size * 0.11, color)
			item.draw_line(center+Vector2(-0.66,0.66)*size, center+Vector2(0.66,-0.66)*size, color, w, true)
		INTERACT:
			# Hexágono com ponto: "ativar".
			var hexagon := PackedVector2Array()
			for i in 6:
				var angle := TAU * float(i) / 6.0 - PI * 0.5
				hexagon.append(center + Vector2(cos(angle), sin(angle)) * size * 0.72)
			item.draw_polyline(HudStyle.closed(hexagon), color, w, true)
			item.draw_circle(center, size * 0.22, color)
		CAMERA:
			item.draw_string(ThemeDB.fallback_font, center + Vector2(-size, size*0.42), "1/3", HORIZONTAL_ALIGNMENT_CENTER, size*2, maxi(12,roundi(size)), color)
		PAUSE:
			item.draw_arc(center, size*0.5, 0, TAU, 24, color, w*1.4, true)
			for i in 8:
				var spoke := Vector2.RIGHT.rotated(TAU*i/8.0)
				item.draw_line(center+spoke*size*0.48,center+spoke*size*0.78,color,w*1.4,true)
		SPRINT:
			# Dupla divisa para cima.
			for offset: float in [-0.05, 0.45]:
				item.draw_polyline(PackedVector2Array([center + Vector2(-0.55, offset + 0.25) * size,
					center + Vector2(0.0, offset - 0.3) * size, center + Vector2(0.55, offset + 0.25) * size]), color, w, true)
