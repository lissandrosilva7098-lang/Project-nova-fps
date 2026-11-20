extends SceneTree
## Executor dos testes automatizados do Projeto NOVA.
##
## Roda em modo headless, com os autoloads do jogo ativos:
##   godot --headless --path . --script res://tests/test_runner.gd
## Filtro opcional por nome de arquivo ou de teste:
##   godot --headless --path . --script res://tests/test_runner.gd -- --only=weapon
##
## Saída: uma linha `TEST_OK`/`TEST_FALHA` por teste e a linha final
## `TESTES_RESUMO`. O código de saída é 0 somente se todos passarem.

const CASES_DIR := "res://tests/cases"
const WATCHDOG_SECONDS := 300.0
const ONLY_PREFIX := "--only="
const EXIT_FAILED := 1
const EXIT_TIMEOUT := 2

var _tests_passed: int = 0
var _tests_failed: int = 0
var _checks_passed: int = 0
var _is_finished: bool = false


func _initialize() -> void:
	_run_all()


func _run_all() -> void:
	# Os autoloads só estão prontos depois do primeiro quadro.
	await process_frame
	create_timer(WATCHDOG_SECONDS).timeout.connect(_on_watchdog_timeout)
	var filter := _read_filter()
	for path: String in _list_case_files():
		if not filter.is_empty() and not path.contains(filter):
			continue
		await _run_case_file(path, filter)
	_finish()


func _run_case_file(path: String, filter: String) -> void:
	var script := load(path) as GDScript
	if script == null:
		_record_failure(path, "não foi possível carregar o arquivo de teste")
		return
	var instance: Variant = script.new()
	var case_object := instance as TestCase
	if case_object == null:
		_record_failure(path, "o arquivo não estende TestCase")
		return
	case_object.tree = self
	var method_names: Array[String] = []
	for method: Dictionary in case_object.get_method_list():
		var method_name := str(method["name"])
		if method_name.begins_with("test_"):
			method_names.append(method_name)
	method_names.sort()
	for method_name: String in method_names:
		if not filter.is_empty() and not path.contains(filter) and not method_name.contains(filter):
			continue
		await _run_test(case_object, path, method_name)


func _run_test(case_object: TestCase, path: String, method_name: String) -> void:
	var label := "%s::%s" % [path.get_file().get_basename(), method_name]
	case_object.current_test = label
	var failures_before := case_object.failures.size()
	var checks_before := case_object.checks_passed
	await case_object.call(method_name)
	case_object.cleanup()
	await process_frame
	_checks_passed += case_object.checks_passed - checks_before
	if case_object.failures.size() == failures_before:
		_tests_passed += 1
		print("TEST_OK ", label)
		return
	_tests_failed += 1
	for index in range(failures_before, case_object.failures.size()):
		printerr("TEST_FALHA ", case_object.failures[index])


func _list_case_files() -> PackedStringArray:
	var result := PackedStringArray()
	var dir := DirAccess.open(CASES_DIR)
	if dir == null:
		_record_failure(CASES_DIR, "pasta de casos de teste ausente")
		return result
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir() and entry.begins_with("test_") and entry.ends_with(".gd"):
			result.append(CASES_DIR.path_join(entry))
		entry = dir.get_next()
	dir.list_dir_end()
	result.sort()
	return result


func _read_filter() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ONLY_PREFIX):
			return argument.trim_prefix(ONLY_PREFIX)
	return ""


func _record_failure(where: String, message: String) -> void:
	_tests_failed += 1
	printerr("TEST_FALHA ", where, ": ", message)


func _finish() -> void:
	if _is_finished:
		return
	_is_finished = true
	print("TESTES_RESUMO passaram=%d falharam=%d verificacoes=%d" % [
		_tests_passed, _tests_failed, _checks_passed])
	quit(EXIT_FAILED if _tests_failed > 0 or _tests_passed == 0 else 0)


func _on_watchdog_timeout() -> void:
	if _is_finished:
		return
	_is_finished = true
	printerr("TEST_FALHA watchdog: os testes excederam %d s" % int(WATCHDOG_SECONDS))
	quit(EXIT_TIMEOUT)
