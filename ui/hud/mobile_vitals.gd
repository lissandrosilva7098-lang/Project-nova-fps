extends Control
## Medidores informativos do mobile: vida real e energia real do Véu.
## Não adiciona escudo, contador de rede, renascimentos ou outras mecânicas.

var _hp := 1.0
var _number := 0
var _energy := 0.0
var _active := false


func set_values(health: float, maximum: float, energy: float, active: bool) -> void:
	var fraction := clampf(health / maxf(maximum, 0.001), 0.0, 1.0)
	var amount := ceili(maxf(health, 0.0))
	if _hp == fraction and _number == amount and _energy == energy and _active == active:
		return
	_hp = fraction
	_number = amount
	_energy = energy
	_active = active
	queue_redraw()


func _draw() -> void:
	var w := size.x
	if w < 10.0:
		return
	var energy := Color("#a9c7fb") if _active else Color("#c1adff")
	_rail(Rect2(2, 2, w - 4, 6), _energy, energy)
	var life := Color("#f3f8ff") if _hp > 0.3 else HudStyle.DANGER
	_rail(Rect2(2, 12, w - 4, 16), _hp, life)
	var font := get_theme_default_font()
	var value := "+ %d" % _number
	var ink := Color("#142035") if _hp > .25 else Color.WHITE
	if _hp <= .25:
		draw_string_outline(font, Vector2(9,26), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color("#152239"))
	draw_string(font, Vector2(9,26), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)


func _rail(rect: Rect2, fill: float, color: Color) -> void:
	draw_rect(rect, Color(0.024, 0.05, 0.10, 0.75))
	draw_rect(rect, Color(0.73, 0.84, 0.94, 0.82), false, 1.0)
	var amount := (rect.size.x - 4.0) * fill
	if amount > 0:
		draw_rect(Rect2(rect.position + Vector2(2,2), Vector2(amount, rect.size.y - 4)), color)
