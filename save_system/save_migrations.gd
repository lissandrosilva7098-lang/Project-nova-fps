class_name SaveMigrations
extends RefCounted
## Migrações do formato global do save (a estrutura do corpo do arquivo).
##
## Mudanças dentro de uma seção são tratadas pela própria seção (ver
## `SaveSection.get_section_version`). Este arquivo cuida apenas de mudanças
## estruturais no corpo, por exemplo renomear ou reorganizar seções.
##
## Para criar o formato N+1:
##   1. aumente `CURRENT_FORMAT_VERSION`;
##   2. escreva uma função estática `_migrate_N_to_N1(body) -> Dictionary`;
##   3. registre-a em `_get_steps()` com a chave N.
## Saves antigos passam por todos os passos em sequência ao serem carregados.

const CURRENT_FORMAT_VERSION := 1


## Leva `body` da versão `from_version` até a versão atual.
## Devolve { "ok": bool, "error": String, "body": Dictionary }.
static func migrate(body: Dictionary, from_version: int) -> Dictionary:
	var result := {"ok": false, "error": "", "body": body}
	if from_version < 1:
		result["error"] = "versão de formato inválida (%d)" % from_version
		return result
	if from_version > CURRENT_FORMAT_VERSION:
		result["error"] = "save criado por uma versão mais nova do jogo (formato %d)" % from_version
		return result
	var steps := _get_steps()
	var migrated: Dictionary = body
	var version := from_version
	while version < CURRENT_FORMAT_VERSION:
		if not steps.has(version):
			result["error"] = "migração ausente: formato %d -> %d" % [version, version + 1]
			return result
		var step: Callable = steps[version]
		migrated = step.call(migrated)
		version += 1
	result["ok"] = true
	result["body"] = migrated
	return result


## versão de origem (int) -> Callable(body: Dictionary) -> Dictionary.
## Vazio enquanto o formato 1 for o único existente.
static func _get_steps() -> Dictionary:
	return {}
