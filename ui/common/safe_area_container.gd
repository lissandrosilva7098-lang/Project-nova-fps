class_name SafeAreaContainer
extends MarginContainer
## Margens que respeitam a área segura da tela (recortes, câmeras frontais e
## cantos arredondados dos celulares) e as bordas de monitores externos.
##
## Coloque o conteúdo de cada tela dentro deste contêiner. No desktop apenas
## a margem mínima é aplicada.
##
## Monitor externo: o jogador pode somar uma margem às quatro bordas
## (`graphics/hud_margin`), e no Android com teclado/mouse ou controle (modo
## desktop, com barra de tarefas) uma folga extra é somada embaixo para o HUD
## não ficar por trás da barra.

## Margem mínima, em unidades do viewport lógico (base 1280x720).
@export var minimum_margin: int = 24

## Folga extra embaixo no Android quando não se usa toque (barra de tarefas).
const DESKTOP_TASKBAR_MARGIN := 40


func _ready() -> void:
	get_viewport().size_changed.connect(_update_margins)
	GameSettings.setting_changed.connect(_on_setting_changed)
	InputService.scheme_changed.connect(_on_scheme_changed)
	_update_margins()


## Folga extra embaixo, em unidades: só no Android fora do esquema de toque.
static func get_auto_bottom_margin(is_android: bool, scheme: int) -> int:
	if is_android and scheme != InputService.Scheme.TOUCH:
		return DESKTOP_TASKBAR_MARGIN
	return 0


## Margens atuais (esquerda, cima, direita, baixo), em unidades do viewport lógico.
func get_margins() -> Vector4i:
	return Vector4i(
		get_theme_constant(&"margin_left"), get_theme_constant(&"margin_top"),
		get_theme_constant(&"margin_right"), get_theme_constant(&"margin_bottom"))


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
	var extra := roundi(GameSettings.get_float(SettingKeys.GRAPHICS_HUD_MARGIN))
	left += extra
	top += extra
	right += extra
	bottom += extra + get_auto_bottom_margin(OS.get_name() == "Android", InputService.current_scheme)
	add_theme_constant_override(&"margin_left", left)
	add_theme_constant_override(&"margin_top", top)
	add_theme_constant_override(&"margin_right", right)
	add_theme_constant_override(&"margin_bottom", bottom)


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_HUD_MARGIN:
		_update_margins()


func _on_scheme_changed(_scheme: int) -> void:
	_update_margins()
