extends SceneTree
## Executor dos testes automatizados do Projeto NOVA.
##
## Roda em modo headless, com os autoloads do jogo ativos:
##   godot --headless --path . --script res://tests/test_runner.gd
## Filtro opcional por nome de arquivo ou de teste:
##   godot --headless --path . --script res://tests/test_runner.gd -- --only=weapon
## Outra pasta de casos (autoteste do executor, ver `tests/runner_self_check/`):
##   godot --headless --path . --script res://tests/test_runner.gd -- --cases-dir=res://tests/runner_self_check
##
## Saída: uma linha `TEST_OK`/`TEST_FALHA` por teste e a linha final
## `TESTES_RESUMO`. O código de saída é 0 somente se todos passarem.
##
## Erros do motor (`SCRIPT ERROR`, `push_error`, `ERR_FAIL_*`, erro de shader)
## registrados durante um teste contam como falha desse teste, mesmo que todas
## as verificações tenham passado (ver `test_error_logger.gd`). Erros fora de
## qualquer teste (entre arquivos, ao carregar um caso) também contam.

const CASES_DIR := "res://tests/cases"
## Tempo máximo da suíte inteira (trava = falha). Subiu de 300 para 600 s na Fase 3/L1:
## os fluxos do lobby carregam o hub 3D várias vezes (a suíte passou de ~5 min no
## computador). Continua abaixo do limite de 900 s do passo no CI.
const WATCHDOG_SECONDS := 600.0
const ONLY_PREFIX := "--only="
const SHARD_PREFIX := "--shard=" # posição/total, 1-based, por arquivo
const CASES_DIR_PREFIX := "--cases-dir="
const EXIT_FAILED := 1
const EXIT_TIMEOUT := 2
const ErrorLogger := preload("res://tests/test_error_logger.gd")

var _tests_passed: int = 0
var _tests_failed: int = 0
var _checks_passed: int = 0
var _is_finished: bool = false
var _error_logger: ErrorLogger = null


func _initialize() -> void:
	_run_all()


func _run_all() -> void:
	# Os autoloads só estão prontos depois do primeiro quadro.
	await process_frame
	create_timer(WATCHDOG_SECONDS).timeout.connect(_on_watchdog_timeout)
	_error_logger = ErrorLogger.new()
	OS.add_logger(_error_logger)
	_record_engine_errors("inicialização (autoloads, antes dos testes)")
	var filter := _read_filter()
	var shard := _read_shard()
	if shard.y == 0:
		_record_failure("shard", "use --shard=posição/total; posição começa em 1")
		_finish()
		return
	var paths := _list_case_files()
	for file_index in range(shard.x - 1, paths.size(), shard.y):
		var path := paths[file_index]
		# O filtro vale para o arquivo OU para o nome do teste (decidido em
		# `_run_case_file`); por isso nenhum arquivo é pulado aqui.
		await _run_case_file(path, filter)
		_record_engine_errors("%s (fora dos testes: carga do arquivo ou limpeza)" % path.get_file())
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
	# A suíte histórica verifica o gatilho nativo; testes do modo contínuo ligam a opção explicitamente.
	root.get_node("GameSettings").set_value(SettingKeys.CONTROLS_AUTO_FIRE, false)
	var label := "%s::%s" % [path.get_file().get_basename(), method_name]
	case_object.current_test = label
	var failures_before := case_object.failures.size()
	var checks_before := case_object.checks_passed
	_record_engine_errors("antes de %s" % label)
	await case_object.call(method_name)
	case_object.cleanup()
	await process_frame
	_checks_passed += case_object.checks_passed - checks_before
	var engine_errors := _take_engine_errors()
	if case_object.failures.size() == failures_before and int(engine_errors["count"]) == 0:
		_tests_passed += 1
		print("TEST_OK ", label)
		return
	_tests_failed += 1
	for index in range(failures_before, case_object.failures.size()):
		printerr("TEST_FALHA ", case_object.failures[index])
	if int(engine_errors["count"]) > 0:
		printerr("TEST_FALHA %s: %d erro(s) do motor durante o teste" % [label, int(engine_errors["count"])])
		for message: String in engine_errors["messages"] as PackedStringArray:
			printerr("    ", message)


func _list_case_files() -> PackedStringArray:
	var result := PackedStringArray()
	var cases_dir := CASES_DIR
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(CASES_DIR_PREFIX):
			cases_dir = argument.trim_prefix(CASES_DIR_PREFIX)
	var dir := DirAccess.open(cases_dir)
	if dir == null:
		_record_failure(cases_dir, "pasta de casos de teste ausente")
		return result
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir() and entry.begins_with("test_") and entry.ends_with(".gd"):
			result.append(cases_dir.path_join(entry))
		entry = dir.get_next()
	dir.list_dir_end()
	result.sort()
	return result


func _read_filter() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ONLY_PREFIX):
			return argument.trim_prefix(ONLY_PREFIX)
	return ""


func _read_shard() -> Vector2i:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with(SHARD_PREFIX):
			continue
		var parts := argument.trim_prefix(SHARD_PREFIX).split("/", false)
		if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			return Vector2i.ZERO
		var index := int(parts[0])
		var count := int(parts[1])
		if index < 1 or count < index or count > 100:
			return Vector2i.ZERO
		return Vector2i(index, count)
	return Vector2i.ONE


## Erros do motor coletados desde a última leitura (`{count, messages}`).
func _take_engine_errors() -> Dictionary:
	if _error_logger == null:
		return {"count": 0, "messages": PackedStringArray()}
	return _error_logger.take()


## Conta como uma falha os erros do motor ocorridos fora de um teste.
func _record_engine_errors(where: String) -> void:
	var engine_errors := _take_engine_errors()
	if int(engine_errors["count"]) == 0:
		return
	_record_failure(where, "%d erro(s) do motor" % int(engine_errors["count"]))
	for message: String in engine_errors["messages"] as PackedStringArray:
		printerr("    ", message)


func _record_failure(where: String, message: String) -> void:
	_tests_failed += 1
	printerr("TEST_FALHA ", where, ": ", message)


func _finish() -> void:
	if _is_finished:
		return
	_is_finished = true
	_record_engine_errors("fim da execução")
	if _error_logger != null:
		OS.remove_logger(_error_logger)
	print("TESTES_RESUMO passaram=%d falharam=%d verificacoes=%d" % [
		_tests_passed, _tests_failed, _checks_passed])
	quit(EXIT_FAILED if _tests_failed > 0 or _tests_passed == 0 else 0)


func _on_watchdog_timeout() -> void:
	if _is_finished:
		return
	_is_finished = true
	printerr("TEST_FALHA watchdog: os testes excederam %d s" % int(WATCHDOG_SECONDS))
	quit(EXIT_TIMEOUT)
