class_name Crosshair
extends Control
## Mira no centro da tela, dinâmica, com marcadores de acerto e de abate.
##
## A mira fica sempre no centro porque o disparo parte do centro da câmera,
## tanto em primeira quanto em terceira pessoa.
##
## Dinâmica (Fase 3): a abertura dos traços segue `set_spread_pixels()`. O HUD
## calcula o valor pelo cone REAL da arma (`spread_degrees`) convertido em pixels
## pelo campo de visão, mais um "florescer" visual ao disparar e ao andar/correr
## (só leitura: a precisão da arma não muda com o movimento). Mirar fecha a mira.
## Acerto: quatro traços brancos curtos. Abate: um X vermelho maior com um anel
## que se abre, por mais tempo.

const HIT_MARKER_SECONDS := 0.18
const KILL_MARKER_SECONDS := 0.45
const TICK_GAP := 8.0
const TICK_LENGTH := 9.0
const LINE_WIDTH := 2.0
const DOT_RADIUS := 1.8
const HIT_MARKER_SIZE := 11.0
const KILL_MARKER_SIZE := 16.0
## Abertura máxima dos traços, em pixels além de `TICK_GAP`.
const MAX_SPREAD_PIXELS := 46.0
## Quão rápido a abertura acompanha o alvo (maior = mais rápido).
const SPREAD_FOLLOW_SPEED := 14.0
const NORMAL_COLOR := Color(0.9, 0.97, 1.0, 0.85)
const HIT_COLOR := Color(1.0, 1.0, 1.0, 1.0)
const KILL_COLOR := Color(1.0, 0.32, 0.36, 1.0)
const OUTLINE_COLOR := Color(0.0, 0.0, 0.0, 0.45)

var _hit_time_left: float = 0.0
var _hit_was_kill: bool = false
var _target_spread: float = 0.0
var _spread: float = 0.0
var _weapon_sight_active: bool = false
var _sight_style: int = 0
var _sight_color: Color = NORMAL_COLOR


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	_hit_time_left -= delta
	_spread = lerpf(_spread, _target_spread, 1.0 - exp(-SPREAD_FOLLOW_SPEED * delta))
	if absf(_spread - _target_spread) < 0.05:
		_spread = _target_spread
	if _hit_time_left <= 0.0 and _spread == _target_spread:
		set_process(false)
	queue_redraw()


## Mostra o marcador de acerto (vermelho e maior quando o disparo derrubou o alvo).
func flash_hit(killed: bool) -> void:
	_hit_time_left = KILL_MARKER_SECONDS if killed else HIT_MARKER_SECONDS
	_hit_was_kill = killed
	set_process(true)
	queue_redraw()


func is_showing_hit() -> bool:
	return _hit_time_left > 0.0


func is_showing_kill() -> bool:
	return _hit_time_left > 0.0 and _hit_was_kill


## Abertura pedida dos traços, em pixels (0 = fechada). Limitada a `MAX_SPREAD_PIXELS`.
func set_spread_pixels(pixels: float) -> void:
	var clamped := clampf(pixels, 0.0, MAX_SPREAD_PIXELS)
	if is_equal_approx(clamped, _target_spread):
		return
	_target_spread = clamped
	set_process(true)


## Distância atual do centro até o início de cada traço.
func get_gap() -> float:
	return TICK_GAP + _spread


func get_target_gap() -> float:
	return TICK_GAP + _target_spread


## Perfil de mira da arma em mãos. Geometria vetorial, sem texturas extras.
func set_weapon_sight(definition: WeaponDefinition, active: bool) -> void:
	var style := int(definition.sight_style) if definition != null else 0
	var color := definition.sight_color if definition != null else NORMAL_COLOR
	if active == _weapon_sight_active and style == _sight_style and color == _sight_color:
		return
	_weapon_sight_active = active
	_sight_style = style
	_sight_color = color
	queue_redraw()


func is_weapon_sight_active() -> bool:
	return _weapon_sight_active


func get_sight_style() -> int:
	return _sight_style


func _draw_weapon_sight(center: Vector2) -> void:
	if _sight_style == WeaponDefinition.SightStyle.CHEVRON:
		# Zéfiro: visor aberto com chevron, sem bloquear a visão periférica.
		for side in [-1.0, 1.0]:
			draw_line(center + Vector2(side * 58, -36), center + Vector2(side * 58, 36), OUTLINE_COLOR, 5.0, true)
			draw_line(center + Vector2(side * 58, -36), center + Vector2(side * 58, 36), _sight_color, 2.0, true)
			draw_line(center + Vector2(side * 58, -36), center + Vector2(side * 34, -46), _sight_color, 2.0, true)
			draw_line(center + Vector2(side * 9, 8), center, _sight_color, 2.0, true)
	else:
		# Nêmesis: anel de energia interrompido e ponto central.
		for quadrant in 4:
			var start := quadrant * PI * 0.5 + 0.12
			draw_arc(center, 62.0, start, start + PI * 0.5 - 0.24, 24, OUTLINE_COLOR, 5.0, true)
			draw_arc(center, 62.0, start, start + PI * 0.5 - 0.24, 24, _sight_color, 2.0, true)
		draw_circle(center, 3.0, _sight_color)


func _draw() -> void:
	var center := size * 0.5
	if _weapon_sight_active:
		_draw_weapon_sight(center)
	else:
		var gap := get_gap()
		for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var from := center + direction * gap
			var to := center + direction * (gap + TICK_LENGTH)
			draw_line(from, to, OUTLINE_COLOR, LINE_WIDTH + 2.0, true)
			draw_line(from, to, NORMAL_COLOR, LINE_WIDTH, true)
		draw_circle(center, DOT_RADIUS + 1.0, OUTLINE_COLOR)
		draw_circle(center, DOT_RADIUS, NORMAL_COLOR)
	if _hit_time_left <= 0.0:
		return
	if _hit_was_kill:
		var progress := 1.0 - _hit_time_left / KILL_MARKER_SECONDS
		var alpha := clampf(_hit_time_left / KILL_MARKER_SECONDS * 1.6, 0.0, 1.0)
		var color := Color(KILL_COLOR, alpha)
		for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(center + corner * 5.0, center + corner * KILL_MARKER_SIZE, OUTLINE_COLOR, LINE_WIDTH + 3.0, true)
			draw_line(center + corner * 5.0, center + corner * KILL_MARKER_SIZE, color, LINE_WIDTH + 1.5, true)
		draw_arc(center, lerpf(14.0, 30.0, progress), 0.0, TAU, 32, Color(KILL_COLOR, alpha * 0.7), 2.0, true)
	else:
		for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(center + corner * 4.0, center + corner * HIT_MARKER_SIZE, OUTLINE_COLOR, LINE_WIDTH + 2.5, true)
			draw_line(center + corner * 4.0, center + corner * HIT_MARKER_SIZE, HIT_COLOR, LINE_WIDTH + 0.5, true)
