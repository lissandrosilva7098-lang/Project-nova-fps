class_name SafeAreaContainer
extends MarginContainer
## Margens que respeitam a área segura da tela (recortes, câmeras frontais e
## cantos arredondados dos celulares).
##
## Coloque o conteúdo de cada tela dentro deste contêiner. No desktop apenas
## a margem mínima é aplicada.

## Margem mínima, em unidades do viewport lógico (base 1280x720).
@export var minimum_margin: int = 24


func _ready() -> void:
	get_viewport().size_changed.connect(_update_margins)
	_update_margins()


func _update_margins() -> void:
	var left := minimum_margin
	var top := minimum_margin
	var right := minimum_margin
	var bottom := minimum_margin
	if PlatformInfo.is_mobile():
		var window_size := Vector2(DisplayServer.window_get_size())
		var canvas_size := get_viewport().get_visible_rect().size
		if window_size.x > 0.0 and window_size.y > 0.0:
			# A área segura vem em pixels da tela; a interface trabalha em
			# unidades do viewport lógico.
			var safe_area := DisplayServer.get_display_safe_area()
			var units_per_pixel := canvas_size / window_size
			left = maxi(left, roundi(float(safe_area.position.x) * units_per_pixel.x))
			top = maxi(top, roundi(float(safe_area.position.y) * units_per_pixel.y))
			right = maxi(right, roundi((window_size.x - float(safe_area.end.x)) * units_per_pixel.x))
			bottom = maxi(bottom, roundi((window_size.y - float(safe_area.end.y)) * units_per_pixel.y))
	add_theme_constant_override(&"margin_left", left)
	add_theme_constant_override(&"margin_top", top)
	add_theme_constant_override(&"margin_right", right)
	add_theme_constant_override(&"margin_bottom", bottom)
