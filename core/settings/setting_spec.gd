class_name SettingSpec
extends RefCounted
## Descrição de uma configuração: tipo, padrão, limites e rótulo.
##
## `GameSettings` usa a especificação para validar valores e o menu de
## configurações a usa para gerar o controle adequado automaticamente.

enum Kind { BOOL, INT, FLOAT, OPTION }

## Chave completa, no formato "seção/nome" (ver `SettingKeys`).
var key: StringName = &""
var kind: Kind = Kind.BOOL
## Rótulo exibido no menu.
var label: String = ""
var default_value: Variant = null
## Limites e passo, para INT e FLOAT.
var min_value: float = 0.0
var max_value: float = 1.0
var step: float = 0.0
## Para OPTION: lista de { "value": Variant, "label": String }.
var options: Array[Dictionary] = []
## Exibir como porcentagem no menu (FLOAT entre 0 e 1).
var show_as_percent: bool = false


static func create_bool(p_key: StringName, p_label: String, p_default: bool) -> SettingSpec:
	var spec := SettingSpec.new()
	spec.key = p_key
	spec.kind = Kind.BOOL
	spec.label = p_label
	spec.default_value = p_default
	return spec


static func create_int(p_key: StringName, p_label: String, p_default: int,
		p_min: int, p_max: int, p_step: int = 1) -> SettingSpec:
	var spec := SettingSpec.new()
	spec.key = p_key
	spec.kind = Kind.INT
	spec.label = p_label
	spec.default_value = p_default
	spec.min_value = float(p_min)
	spec.max_value = float(p_max)
	spec.step = float(p_step)
	return spec


static func create_float(p_key: StringName, p_label: String, p_default: float,
		p_min: float, p_max: float, p_step: float, p_show_as_percent: bool = false) -> SettingSpec:
	var spec := SettingSpec.new()
	spec.key = p_key
	spec.kind = Kind.FLOAT
	spec.label = p_label
	spec.default_value = p_default
	spec.min_value = p_min
	spec.max_value = p_max
	spec.step = p_step
	spec.show_as_percent = p_show_as_percent
	return spec


## `p_options` é uma lista de dicionários { "value": ..., "label": "..." }.
static func create_option(p_key: StringName, p_label: String, p_default: Variant,
		p_options: Array) -> SettingSpec:
	var spec := SettingSpec.new()
	spec.key = p_key
	spec.kind = Kind.OPTION
	spec.label = p_label
	spec.default_value = p_default
	for option: Dictionary in p_options:
		spec.options.append(option)
	return spec


## Seção da chave ("graphics" em "graphics/msaa").
func get_section() -> StringName:
	return StringName(String(key).get_slice("/", 0))


## Nome da chave dentro da seção ("msaa" em "graphics/msaa").
func get_config_key() -> String:
	return String(key).get_slice("/", 1)


## Devolve um valor válido para esta configuração: converte, limita e, se o
## valor recebido não servir, devolve o padrão.
func sanitize(value: Variant) -> Variant:
	match kind:
		Kind.BOOL:
			if value is bool:
				return value
		Kind.INT:
			if value is int or value is float:
				return clampi(int(value), int(min_value), int(max_value))
		Kind.FLOAT:
			if value is int or value is float:
				var clamped := clampf(float(value), min_value, max_value)
				if step > 0.0:
					clamped = clampf(snappedf(clamped, step), min_value, max_value)
				return clamped
		Kind.OPTION:
			if has_option(value):
				return value
	return default_value


func has_option(value: Variant) -> bool:
	for option: Dictionary in options:
		if values_match(option.get("value"), value):
			return true
	return false


## Compara dois valores de configuração sem erro de tipos incompatíveis
## (texto com texto, número com número).
static func values_match(a: Variant, b: Variant) -> bool:
	var a_is_text := a is String or a is StringName
	var b_is_text := b is String or b is StringName
	if a_is_text and b_is_text:
		return str(a) == str(b)
	var a_is_number := a is int or a is float
	var b_is_number := b is int or b is float
	if a_is_number and b_is_number:
		return is_equal_approx(float(a), float(b))
	if typeof(a) != typeof(b):
		return false
	return a == b
