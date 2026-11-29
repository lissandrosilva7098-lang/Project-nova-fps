class_name HudPortrait
extends Control
## Retrato do HUD: o elmo da protagonista em traço vetorial (orelhas angulares de
## lobo, viseira azul), numa moldura chanfrada. Desenhado por código: nítido em
## qualquer escala e sem textura. Escurece e fica vermelho com a vida baixa.

const FRAME_COLOR := Color(0.208, 0.839, 1.0, 0.55)
const HELMET_COLOR := Color(0.88, 0.92, 0.97)
const VISOR_COLOR := Color(0.25, 0.65, 1.0)
const ACCENT_COLOR := Color(0.95, 0.25, 0.3)

## 0..1: quanto o retrato está "em alerta" (vida baixa).
var alert: float = 0.0:
	set(value):
		alert = clampf(value, 0.0, 1.0)
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	var c := 8.0 * s / 56.0
	var frame := PackedVector2Array([
		o + Vector2(c, 0), o + Vector2(s, 0), o + Vector2(s, s - c), o + Vector2(s - c, s),
		o + Vector2(0, s), o + Vector2(0, c)])
	draw_colored_polygon(frame, Color(0.02, 0.04, 0.08, 0.8).lerp(Color(0.25, 0.02, 0.04, 0.8), alert))
	draw_polyline(HudStyle.closed(frame), FRAME_COLOR.lerp(Color(ACCENT_COLOR, 0.8), alert), 1.5, true)
	# Elmo (coordenadas numa grade 0..1 dentro da moldura).
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	var helmet := PackedVector2Array([
		p.call(0.22, 0.86), p.call(0.2, 0.48), p.call(0.27, 0.16), p.call(0.37, 0.36),
		p.call(0.5, 0.3), p.call(0.63, 0.36), p.call(0.73, 0.16), p.call(0.8, 0.48),
		p.call(0.78, 0.86), p.call(0.5, 0.94)])
	draw_colored_polygon(helmet, HELMET_COLOR.lerp(Color(0.7, 0.6, 0.62), alert))
	var visor := PackedVector2Array([
		p.call(0.28, 0.52), p.call(0.72, 0.52), p.call(0.66, 0.64), p.call(0.5, 0.68), p.call(0.34, 0.64)])
	draw_colored_polygon(visor, VISOR_COLOR.lerp(ACCENT_COLOR, alert))
	# Placa frontal estreita e faixa vermelha (identidade da referência).
	draw_line(p.call(0.5, 0.7), p.call(0.5, 0.9), Color(0.1, 0.12, 0.16), maxf(1.5, s * 0.035), true)
	draw_line(p.call(0.3, 0.44), p.call(0.4, 0.4), ACCENT_COLOR, maxf(1.5, s * 0.03), true)
