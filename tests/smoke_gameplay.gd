extends SceneTree
## Teste de fumaça do jogo de verdade, do boot até o combate (headless).
##
## Diferente da suíte (`test_runner.gd`), começa pela cena principal do projeto
## (`run/main_scene`), passa pelo menu e usa só entradas de jogador:
## boot -> menu -> Novo jogo -> Arena Zênite -> andar e correr -> atirar ->
## recarregar -> trocar 1ª/3ª pessoa (ida e volta) -> pausar e voltar -> pular ->
## voltar ao menu. O roteiro fica em `smoke_gameplay_flow.gd`.
##
## Uso:
##   xvfb-run -a godot --headless --path . --script res://tests/smoke_gameplay.gd
## Saída: linhas `SMOKE_OK`/`SMOKE_FALHA` e `SMOKE_RESUMO`. Código de saída 0 só
## sem falhas E sem erro do motor (`SCRIPT ERROR`, `push_error`, ...) no caminho.
##
## Aviso: "Novo jogo" apaga o progresso salvo em `user://` desta máquina.
## Este script não cita classes nem autoloads do jogo: ele é compilado antes de
## os autoloads existirem (mesma limitação do `--check-only`).

const ErrorLogger := preload("res://tests/test_error_logger.gd")
const FLOW_SCRIPT := "res://tests/smoke_gameplay_flow.gd"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var logger := ErrorLogger.new()
	OS.add_logger(logger)
	await process_frame
	var failures := 0
	var checks := 0
	var main_scene := str(ProjectSettings.get_setting("application/run/main_scene"))
	if change_scene_to_file(main_scene) == OK:
		print("SMOKE_OK abre a cena principal ", main_scene)
		checks += 1
		var flow: Object = (load(FLOW_SCRIPT) as GDScript).new()
		await flow.call("run", self)
		failures += int(flow.get("failures"))
		checks += int(flow.get("checks"))
	else:
		printerr("SMOKE_FALHA não abriu a cena principal ", main_scene)
		failures += 1
	var engine_errors: Dictionary = logger.take()
	OS.remove_logger(logger)
	var error_count := int(engine_errors["count"])
	if error_count == 0:
		print("SMOKE_OK nenhum erro do motor no caminho")
		checks += 1
	else:
		printerr("SMOKE_FALHA %d erro(s) do motor no caminho" % error_count)
		failures += 1
		for message: String in engine_errors["messages"] as PackedStringArray:
			printerr("    ", message)
	print("SMOKE_RESUMO falhas=%d verificacoes=%d erros_motor=%d" % [failures, checks, error_count])
	quit(1 if failures > 0 else 0)
