extends TestCase
## Autoteste do executor (NÃO faz parte da suíte: fica fora de `tests/cases`).
##
## Prova que o executor conta como falha um erro do motor dentro de um teste,
## mesmo com todas as verificações passando. Antes da Fase 02.4 os dois
## primeiros apareciam como `TEST_OK`. Resultado esperado:
##   TESTES_RESUMO passaram=1 falharam=2 verificacoes=3  (código de saída 1)
## Executar:
##   godot --headless --path . --script res://tests/test_runner.gd -- --cases-dir=res://tests/runner_self_check
## O workflow "Validação Godot 4.7" roda isto e falha se o resultado mudar.


func test_script_error_counts_as_failure() -> void:
	check(true, "verificação antes do erro")
	var missing: Object = null
	missing.call("metodo_inexistente")
	check(true, "linha que o erro de script impede de rodar")


func test_push_error_counts_as_failure() -> void:
	check(true, "verificação antes do erro")
	push_error("autoteste do executor: erro do motor proposital")


func test_clean_test_still_passes() -> void:
	check(true, "teste sem erro continua passando")
