extends Control
## Indicadores passivos. O Véu e os outros medidores vêm do jogador real;
## nenhuma área daqui captura toque nem executa uma habilidade.

const PAPER := Color(0.94, 0.99, 1.0)
const GOLD := Color(1.0, 0.86, 0.44)
const ICE := Color(0.60, 0.91, 0.98)
const VIOLET := Color(0.76, 0.55, 1.0)

var _active := false
var _energy := 0.0
var _veil_seconds := ""
var _throw_seconds := 0
var _air := false
var _strike := false
var _usable := false
var _gravity_active := false
var _gravity_ready := false
var _gravity_seconds := ""
var _gravity_icon: Texture2D


func update_readout(veil_active: bool, veil_energy: float, veil_seconds: String,
		throw_seconds: int, air: bool, striking: bool, usable: bool, gravity: AbilityCooldown = null) -> void:
	var gravity_active := gravity != null and gravity.is_active()
	var gravity_ready := gravity != null and not gravity.is_empty() and not gravity.is_timing()
	var gravity_seconds := gravity.get_countdown_text() if gravity != null else ""
	var gravity_icon: Texture2D = gravity.icon if gravity != null else null
	if _active == veil_active and _energy == veil_energy and _veil_seconds == veil_seconds \
			and _throw_seconds == throw_seconds and _air == air and _strike == striking and _usable == usable \
			and _gravity_active == gravity_active and _gravity_ready == gravity_ready \
			and _gravity_seconds == gravity_seconds and _gravity_icon == gravity_icon:
		return
	_gravity_active = gravity_active
	_gravity_ready = gravity_ready
	_gravity_seconds = gravity_seconds
	_gravity_icon = gravity_icon
	_active = veil_active
	_energy = veil_energy
	_veil_seconds = veil_seconds
	_throw_seconds = throw_seconds
	_air = air
	_strike = striking
	_usable = usable
	queue_redraw()


func _draw() -> void:
	var c := Vector2(33, 24)
	var diamond := PackedVector2Array([c+Vector2(0,-31), c+Vector2(31,0), c+Vector2(0,31), c+Vector2(-31,0)])
	var ready := _usable and _energy >= 0.999
	var accent := ICE if _active else GOLD
	var fill := Color(0.25, 0.60, 0.74, 0.88) if _active else (
		Color(0.79, 0.60, 0.20, 0.85) if ready else Color(0.15, 0.18, 0.22, 0.85))
	draw_colored_polygon(diamond, fill)
	draw_polyline(HudStyle.closed(diamond), Color(accent, 0.95 if _active or ready else 0.52), 1.5, true)
	# Olho interrompido por uma diagonal: o Véu de invisibilidade, não
	# o símbolo de uma super de outro jogo. O ícone permanece durante a recarga.
	var v := c + (Vector2.UP*7 if not _veil_seconds.is_empty() else Vector2.ZERO)
	var top := PackedVector2Array([v+Vector2(-13,0), v+Vector2(-8,-4), v+Vector2(-3,-7), v+Vector2(3,-7), v+Vector2(8,-4), v+Vector2(13,0)])
	var low := PackedVector2Array([v+Vector2(-13,0), v+Vector2(-8,4), v+Vector2(-3,7), v+Vector2(3,7), v+Vector2(8,4), v+Vector2(13,0)])
	draw_polyline(top, PAPER, 1.6, true)
	draw_polyline(low, PAPER, 1.6, true)
	draw_circle(v, 2.5, PAPER, true, -1.0, true)
	draw_line(v+Vector2(-10,11), v+Vector2(10,-11), fill, 4.5, true)
	draw_line(v+Vector2(-10,11), v+Vector2(10,-11), PAPER, 1.4, true)
	if not _veil_seconds.is_empty():
		_number(_veil_seconds, c+Vector2(0,16), 14)

	for i in 3:
		var tile := Rect2(Vector2(67 + 41*i, 22), Vector2(37, 36))
		var lit := _usable and (i == 0 and _throw_seconds == 0 or i == 1 and _air or i == 2 and not _strike)
		draw_rect(tile, Color(0.34, 0.65, 0.68, 0.82) if lit else Color(0.10, 0.18, 0.24, 0.86))
		draw_rect(tile, Color(ICE, 0.88 if lit else 0.35), false, 1.0)
		var icon := tile.get_center()
		var tint := Color(PAPER, 0.96 if lit else 0.57)
		match i:
			0:
				if _throw_seconds > 0:
					_number(str(_throw_seconds), icon, 17)
				else:
					draw_arc(icon+Vector2(0,2), 7.0, 0, TAU, 20, tint, 1.8, true)
					draw_line(icon+Vector2(0,-6), icon+Vector2(0,-11), tint, 1.5, true)
					draw_line(icon+Vector2(-3,-11), icon+Vector2(5,-11), tint, 1.5, true)
					draw_circle(icon+Vector2(0,2), 2.0, tint)
			1:
				for y in [-4, 4]:
					draw_polyline(PackedVector2Array([icon+Vector2(-8,y+3), icon+Vector2(0,y-4), icon+Vector2(8,y+3)]), tint, 1.8, true)
			2:
				draw_polyline(PackedVector2Array([icon+Vector2(-10,-7), icon+Vector2(4,-7), icon+Vector2(11,0),
					icon+Vector2(4,7), icon+Vector2(-7,7), icon+Vector2(-10,3), icon+Vector2(-10,-7)]), tint, 1.8, true)
				for x in [-5, 0, 5]:
					draw_line(icon+Vector2(x,-6), icon+Vector2(x,-2), tint, 1.4, true)

	if _gravity_icon != null:
		_draw_gravity(Rect2(Vector2(190, 22), Vector2(37, 36)))


func _draw_gravity(tile: Rect2) -> void:
	var ready := _usable and _gravity_ready
	var lit := _gravity_active or ready
	var fill := Color(0.43, 0.24, 0.67, 0.95) if _gravity_active else (
		Color(0.28, 0.18, 0.43, 0.89) if ready else Color(0.10, 0.12, 0.21, 0.88))
	draw_rect(tile, fill)
	draw_rect(tile, Color(VIOLET, 0.95 if lit else 0.52), false, 1.0)
	var center := tile.get_center()
	var icon_center := center if _gravity_seconds.is_empty() else center + Vector2(0, -7)
	var icon_size := Vector2.ONE * (23.0 if _gravity_seconds.is_empty() else 17.0)
	draw_texture_rect(_gravity_icon, Rect2(icon_center - icon_size * 0.5, icon_size), false,
		Color(PAPER, 1.0 if lit else 0.72))
	if not _gravity_seconds.is_empty():
		_number(_gravity_seconds, center + Vector2(0, 9), 13)


func _number(value: String, center: Vector2, px: int) -> void:
	var font := get_theme_default_font()
	var v := center + Vector2(-font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, px*0.30)
	draw_string_outline(font, v, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, Color(0.02,0.04,0.07,0.95))
	draw_string(font, v, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, PAPER)
