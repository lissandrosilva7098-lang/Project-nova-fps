class_name SettingRow
extends HBoxContainer
## Linha do menu de configurações, gerada a partir de um `SettingSpec`.
##
## O tipo da configuração decide o controle: BOOL vira chave liga/desliga,
## INT e FLOAT viram controle deslizante e OPTION vira lista de opções.
## A linha grava direto em `GameSettings` e se atualiza por `refresh()`.

const _ROW_HEIGHT := 60.0
const _CONTROL_WIDTH := 280.0
const _VALUE_LABEL_WIDTH := 84.0
const _PERCENT := 100.0
const _SEPARATION := 16

var _spec: SettingSpec = null
var _toggle: CheckButton = null
var _slider: HSlider = null
var _value_label: Label = null
var _option_button: OptionButton = null


## Monta a linha para a configuração informada.
func setup(spec: SettingSpec) -> void:
	_spec = spec
	custom_minimum_size = Vector2(0.0, _ROW_HEIGHT)
	add_theme_constant_override(&"separation", _SEPARATION)
	var title := Label.new()
	title.text = spec.label
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(title)
	match spec.kind:
		SettingSpec.Kind.BOOL:
			_build_toggle()
		SettingSpec.Kind.INT, SettingSpec.Kind.FLOAT:
			_build_slider()
		SettingSpec.Kind.OPTION:
			_build_option_button()
	refresh()


## Primeiro alvo editável para navegar da barra de categorias à lista.
func primary_control() -> Control:
	if _toggle != null:
		return _toggle
	if _slider != null:
		return _slider
	return _option_button


## Sincroniza o controle com o valor atual de `GameSettings`, sem emitir
## sinais (evita laço entre a interface e o serviço).
func refresh() -> void:
	if _spec == null:
		return
	var value: Variant = GameSettings.get_value(_spec.key)
	if _toggle != null:
		_toggle.set_pressed_no_signal(value is bool and value)
	elif _slider != null:
		if value is float or value is int:
			_slider.set_value_no_signal(float(value))
			_value_label.text = _format_number(float(value))
	elif _option_button != null:
		var index := _find_option_index(value)
		_option_button.select(index)
		_option_button.tooltip_text = _option_button.get_item_text(index) if index >= 0 else ""


func _build_toggle() -> void:
	_toggle = CheckButton.new()
	_toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toggle.toggled.connect(_on_toggled)
	add_child(_toggle)


func _build_slider() -> void:
	_slider = HSlider.new()
	_slider.custom_minimum_size = Vector2(_CONTROL_WIDTH - _VALUE_LABEL_WIDTH, _ROW_HEIGHT)
	_slider.min_value = _spec.min_value
	_slider.max_value = _spec.max_value
	_slider.step = _spec.step if _spec.step > 0.0 else 1.0
	_slider.value_changed.connect(_on_slider_changed)
	add_child(_slider)
	_value_label = Label.new()
	_value_label.custom_minimum_size = Vector2(_VALUE_LABEL_WIDTH, 0.0)
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_value_label)


func _build_option_button() -> void:
	_option_button = OptionButton.new()
	_option_button.custom_minimum_size = Vector2(_CONTROL_WIDTH, 48.0)
	_option_button.fit_to_longest_item = false
	_option_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_option_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for option: Dictionary in _spec.options:
		_option_button.add_item(str(option.get("label", "")))
	_option_button.item_selected.connect(_on_option_selected)
	add_child(_option_button)


func _find_option_index(value: Variant) -> int:
	for index in _spec.options.size():
		var option: Dictionary = _spec.options[index]
		if SettingSpec.values_match(option.get("value"), value):
			return index
	return -1


func _format_number(value: float) -> String:
	if _spec.show_as_percent:
		return "%d%%" % roundi(value * _PERCENT)
	if _spec.kind == SettingSpec.Kind.INT or _spec.step >= 1.0:
		return "%d" % roundi(value)
	return "%.2f" % value


func _on_toggled(is_pressed: bool) -> void:
	AudioManager.play_ui(UiToneFactory.CLICK)
	GameSettings.set_value(_spec.key, is_pressed)


func _on_slider_changed(value: float) -> void:
	_value_label.text = _format_number(value)
	if _spec.kind == SettingSpec.Kind.INT:
		GameSettings.set_value(_spec.key, roundi(value))
	else:
		GameSettings.set_value(_spec.key, value)


func _on_option_selected(index: int) -> void:
	if index < 0 or index >= _spec.options.size():
		return
	AudioManager.play_ui(UiToneFactory.CLICK)
	var option: Dictionary = _spec.options[index]
	GameSettings.set_value(_spec.key, option.get("value"))
