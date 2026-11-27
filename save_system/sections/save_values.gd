class_name SaveValues
extends RefCounted
## Conversões tolerantes para dados lidos do save (JSON).
##
## Uma seção corrompida ou editada à mão não pode derrubar o carregamento:
## todo valor lido passa por aqui e, se tiver o tipo errado, vira o padrão.
## (JSON devolve números como `float`; textos numéricos também são aceitos.)


static func to_int(value: Variant, default_value: int) -> int:
	if value is int:
		return value
	if value is float:
		var number: float = value
		if is_nan(number) or is_inf(number):
			return default_value
		return int(number)
	if value is String or value is StringName:
		var text := str(value).strip_edges()
		if text.is_valid_int():
			return text.to_int()
		if text.is_valid_float():
			return int(text.to_float())
	return default_value


static func to_dictionary(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value
	return {}


## Texto de id válido (`[a-z0-9_]+`) ou `&""`.
static func to_id(value: Variant) -> StringName:
	if not (value is String or value is StringName):
		return &""
	var text := str(value)
	return StringName(text) if GameDefinition.is_valid_id(text) else &""
