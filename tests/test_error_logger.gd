extends Logger
## Coletor dos erros do motor durante os testes (usado por `test_runner.gd`).
##
## Sem ele, um `SCRIPT ERROR` dentro de um teste (ex.: chamar método em `null`)
## só interrompe a função do teste: o `await` do executor volta normalmente e o
## teste aparecia como `TEST_OK`. Agora o executor registra este coletor com
## `OS.add_logger()` e conta como falha do teste em execução todo erro de script,
## de shader ou do motor (`push_error`, `ERR_FAIL_*`). Avisos não contam.
##
## O motor pode chamar `_log_error` de outras threads (importação, áudio): o
## acesso à lista é protegido por `Mutex`.

## Máximo de erros guardados por teste (o resto só é contado).
const MAX_STORED := 20

var _mutex := Mutex.new()
var _messages: PackedStringArray = PackedStringArray()
var _count: int = 0


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var kind := "SCRIPT ERROR" if error_type == ERROR_TYPE_SCRIPT else (
		"SHADER ERROR" if error_type == ERROR_TYPE_SHADER else "ERROR")
	var text := rationale if not rationale.is_empty() else code
	var where := "%s:%d, %s" % [file, line, function]
	# `push_error` e erros do motor apontam para o C++: mostra a linha do GDScript.
	for backtrace: ScriptBacktrace in script_backtraces:
		if backtrace != null and backtrace.get_frame_count() > 0:
			where = "%s:%d, %s" % [backtrace.get_frame_file(0), backtrace.get_frame_line(0),
				backtrace.get_frame_function(0)]
			break
	var message := "%s: %s (em %s)" % [kind, text, where]
	_mutex.lock()
	_count += 1
	if _messages.size() < MAX_STORED:
		_messages.append(message)
	_mutex.unlock()


## Devolve os erros coletados desde a última chamada e zera o coletor.
## `messages` pode ter menos itens que `count` (ver `MAX_STORED`).
func take() -> Dictionary:
	_mutex.lock()
	var result := {"count": _count, "messages": _messages}
	_count = 0
	_messages = PackedStringArray()
	_mutex.unlock()
	return result
