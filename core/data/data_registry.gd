extends Node
## Autoload `DataRegistry` — catálogo de definições orientadas a dados.
##
## Na inicialização percorre `res://resources/definitions/` e indexa cada
## `GameDefinition` por categoria e `id`. Adicionar conteúdo novo (arma, poder,
## inimigo, cena, preset...) é criar um `.tres` na pasta certa: nenhum sistema
## precisa ser alterado.
##
## O registro é genérico de propósito: não conhece armas, inimigos ou qualquer
## módulo de gameplay. Cada módulo consulta a sua categoria e faz o cast para a
## sua classe de definição.

## Emitido ao final de cada (re)carregamento do catálogo.
signal reloaded(total_definitions: int)

const DEFINITIONS_ROOT := "res://resources/definitions"
const _TAG := "DataRegistry"

## categoria (StringName) -> { id (StringName) -> GameDefinition }
var _definitions: Dictionary = {}
var _problem_count: int = 0


func _ready() -> void:
	reload_all()


## Recarrega todo o catálogo a partir do disco.
func reload_all() -> void:
	_definitions.clear()
	_problem_count = 0
	var paths := _collect_resource_paths(DEFINITIONS_ROOT)
	paths.sort()
	for path: String in paths:
		_register_from_path(path)
	Log.info(_TAG, "%d definições em %d categorias (%d problemas)." % [
		get_total_count(), _definitions.size(), _problem_count])
	reloaded.emit(get_total_count())


## Devolve a definição, ou `null` se não existir.
func get_definition(category: StringName, id: StringName) -> GameDefinition:
	var bucket: Dictionary = _definitions.get(category, {})
	return bucket.get(id) as GameDefinition


func has_definition(category: StringName, id: StringName) -> bool:
	var bucket: Dictionary = _definitions.get(category, {})
	return bucket.has(id)


## Todas as definições de uma categoria (ordem estável por caminho de arquivo).
func get_all(category: StringName) -> Array[GameDefinition]:
	var result: Array[GameDefinition] = []
	var bucket: Dictionary = _definitions.get(category, {})
	for definition: GameDefinition in bucket.values():
		result.append(definition)
	return result


## Definições de uma categoria que possuem o marcador informado.
func find_by_tag(category: StringName, tag: StringName) -> Array[GameDefinition]:
	var result: Array[GameDefinition] = []
	for definition: GameDefinition in get_all(category):
		if definition.has_tag(tag):
			result.append(definition)
	return result


func get_categories() -> Array[StringName]:
	var result: Array[StringName] = []
	for category: StringName in _definitions.keys():
		result.append(category)
	return result


func get_count(category: StringName) -> int:
	var bucket: Dictionary = _definitions.get(category, {})
	return bucket.size()


func get_total_count() -> int:
	var total := 0
	for bucket: Dictionary in _definitions.values():
		total += bucket.size()
	return total


## Quantidade de definições rejeitadas ou com avisos no último carregamento.
func get_problem_count() -> int:
	return _problem_count


func _collect_resource_paths(directory: String) -> PackedStringArray:
	var result := PackedStringArray()
	var dir := DirAccess.open(directory)
	if dir == null:
		Log.warn(_TAG, "Diretório de definições ausente: %s" % directory)
		return result
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if dir.current_is_dir():
			if not entry.begins_with("."):
				result.append_array(_collect_resource_paths(directory.path_join(entry)))
		else:
			# Em builds exportadas os recursos aparecem como "arquivo.tres.remap".
			var file_name := entry.trim_suffix(".remap")
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var full_path := directory.path_join(file_name)
				if not result.has(full_path):
					result.append(full_path)
		entry = dir.get_next()
	dir.list_dir_end()
	return result


func _register_from_path(path: String) -> void:
	var resource := ResourceLoader.load(path)
	if resource == null:
		_report_problem("Falha ao carregar %s" % path)
		return
	if not (resource is GameDefinition):
		_report_problem("%s não é uma GameDefinition; ignorado." % path)
		return
	var definition := resource as GameDefinition
	var category := definition.get_category()
	var problems := definition.validate()
	if not problems.is_empty():
		_report_problem("%s: %s" % [path, "; ".join(problems)])
	if definition.id == &"" or category == &"":
		return
	if not _definitions.has(category):
		_definitions[category] = {}
	var bucket: Dictionary = _definitions[category]
	if bucket.has(definition.id):
		_report_problem("id duplicado '%s' na categoria '%s' (%s); ignorado." % [
			definition.id, category, path])
		return
	bucket[definition.id] = definition


func _report_problem(message: String) -> void:
	_problem_count += 1
	Log.warn(_TAG, message)
