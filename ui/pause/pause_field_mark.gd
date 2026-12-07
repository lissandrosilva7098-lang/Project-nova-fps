@tool
extends Control
## Purely decorative silk-screen field mark. No extra nodes or input targets.
const FRAME := Color(0.88, 0.89, 0.80, 0.28)
const TRACE := Color(0.76, 0.79, 0.65, 0.57)


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var inset := 32.0
	var a := Vector2(inset, inset)
	var b := size - a
	if b.x < a.x + 50.0 or b.y < a.y + 50.0:
		return
	var cut := 21.0
	draw_polyline(PackedVector2Array([a + Vector2(0, cut), a, a + Vector2(cut, 0)]), FRAME, 1.0, true)
	draw_polyline(PackedVector2Array([Vector2(b.x - cut, a.y), Vector2(b.x, a.y),
		Vector2(b.x, a.y + cut)]), FRAME, 1.0, true)
	draw_polyline(PackedVector2Array([b - Vector2(0, cut), b, b - Vector2(cut, 0)]), FRAME, 1.0, true)
	var c := Vector2(b.x - 68, a.y + 84)
	draw_arc(c, 38, -PI * 0.72, PI * 0.66, 40, FRAME, 1.0, true)
	draw_arc(c, 45, PI * 0.69, PI * 1.31, 24, TRACE, 1.0, true)
	for i: int in 8:
		var d := Vector2.RIGHT.rotated(float(i) * TAU / 8.0)
		draw_line(c + d * 35.0, c + d * 40.0, FRAME, 1.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(-8, 7), c + Vector2(0, -12),
		c + Vector2(8, 7), c + Vector2(0, 4), c + Vector2(-8, 7)]), TRACE, 1.8, true)
	var rule_y := b.y - 124.0
	draw_line(Vector2(a.x, rule_y), Vector2(b.x, rule_y), FRAME, 1.0, true)
	draw_line(Vector2(a.x, rule_y), Vector2(a.x + 44, rule_y), TRACE, 2.0, true)
