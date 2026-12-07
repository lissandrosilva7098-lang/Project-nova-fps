extends WorldEnvironment
## Paleta opcional dos planetas: o Mobile faz o ajuste no tonemap que já existe.
## Não há LUT, textura, quad, CompositorEffect nem passagem de tela adicional.

enum Palette { EARTH, MARS }

@export var palette: Palette = Palette.EARTH

var _base_enabled: bool
var _base_saturation: float
var _base_contrast: float
var _base_fog: Color


func _ready() -> void:
	if environment == null:
		return
	# Só o Environment é único: materiais de céu e panoramas não são recarregados.
	environment = environment.duplicate() as Environment
	_base_enabled = environment.adjustment_enabled
	_base_saturation = environment.adjustment_saturation
	_base_contrast = environment.adjustment_contrast
	_base_fog = environment.fog_light_color
	GameSettings.setting_changed.connect(_on_setting_changed)
	_apply(GameSettings.get_bool(SettingKeys.GRAPHICS_PLANET_VIBRANCE))


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_PLANET_VIBRANCE:
		_apply(bool(value))


func _apply(enabled: bool) -> void:
	var mars := palette == Palette.MARS
	environment.adjustment_saturation = _base_saturation * (1.16 if mars else 1.27) if enabled else _base_saturation
	environment.adjustment_contrast = _base_contrast * (1.025 if mars else 1.04) if enabled else _base_contrast
	environment.adjustment_enabled = enabled or _base_enabled
	if enabled:
		# Mantém a profundidade da névoa; só aproxima a cor da atmosfera da paleta local.
		# É também a parte visível do ajuste caso o renderer caia para Compatibility.
		var atmosphere := Color("#cb8461") if mars else Color("#8ac2db")
		environment.fog_light_color = _base_fog.lerp(atmosphere, 0.22)
	else:
		environment.fog_light_color = _base_fog
