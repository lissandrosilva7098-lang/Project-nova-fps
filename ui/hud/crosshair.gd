class_name Crosshair
extends Control
## Mira no centro da tela, com marcador de acerto.
##
## A mira fica sempre no centro porque o disparo parte do centro da câmera,
## tanto em primeira quanto em terceira pessoa.

const HIT_MARKER_SECONDS := 0.18
const TICK_GAP := 8.0
const TICK_LENGTH := 9.0
const LINE_WIDTH := 2.0
const DOT_RADIUS := 1.8
const HIT_MARKER_SIZE := 11.0
const NORMAL_COLOR := Color(0.9, 0.97, 1.0, 0.85)
const HIT_COLOR := Color(1.0, 1.0, 1.0, 1.0)
const KILL_COLOR := Color(1.0, 0.32, 0.36, 1.0)

var _hit_time_left: float = 0.0
var _hit_was_kill: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	_hit_time_left -= delta
	if _hit_time_left <= 0.0:
		set_process(false)
	queue_redraw()


## Mostra o marcador de acerto (vermelho quando o disparo derrubou o alvo).
func flash_hit(killed: bool) -> void:
	_hit_time_left = HIT_MARKER_SECONDS
	_hit_was_kill = killed
	set_process(true)
	queue_redraw()


func is_showing_hit() -> bool:
	return _hit_time_left > 0.0


func _draw() -> void:
	var center := size * 0.5
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + direction * TICK_GAP, center + direction * (TICK_GAP + TICK_LENGTH), NORMAL_COLOR, LINE_WIDTH, true)
	draw_circle(center, DOT_RADIUS, NORMAL_COLOR)
	if _hit_time_left > 0.0:
		var color := KILL_COLOR if _hit_was_kill else HIT_COLOR
		for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(center + corner * 4.0, center + corner * HIT_MARKER_SIZE, color, LINE_WIDTH + 0.5, true)
