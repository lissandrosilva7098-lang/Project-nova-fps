class_name SaveSection
extends RefCounted
## Contrato de uma seção persistente do save.
##
## Cada sistema que precisa persistir estado (perfil, inventário, progressão,
## missões...) cria a sua subclasse e a registra com
## `SaveManager.register_section()`. O `SaveManager` não conhece o conteúdo
## das seções: ele apenas coleta e devolve dicionários.
##
## Regras para subclasses:
## - `capture_state()` devolve apenas tipos compatíveis com JSON (bool,
##   números, texto, Array e Dictionary). Vetores viram arrays; ids viram texto.
## - Ao restaurar, todo número vem como `float`: converta com `int()` quando
##   precisar de inteiro, e trate chaves ausentes com valores padrão.
## - Mudou o formato da seção? Aumente `get_section_version()` e converta os
##   dados antigos dentro de `restore_state()` usando o parâmetro `version`.


## Chave única da seção dentro do arquivo de save.
func get_section_id() -> StringName:
	push_error("SaveSection: get_section_id() precisa ser sobrescrito.")
	return &""


## Versão do formato desta seção.
func get_section_version() -> int:
	return 1


## Estado atual da seção, pronto para virar JSON.
func capture_state() -> Dictionary:
	push_error("SaveSection: capture_state() precisa ser sobrescrito.")
	return {}


## Restaura o estado a partir de dados gravados na versão `version`.
func restore_state(_data: Dictionary, _version: int) -> void:
	push_error("SaveSection: restore_state() precisa ser sobrescrito.")


## Volta ao estado inicial de um jogo novo.
func reset_to_defaults() -> void:
	push_error("SaveSection: reset_to_defaults() precisa ser sobrescrito.")


## Dados curtos exibidos na lista de slots (opcional).
func get_slot_summary() -> Dictionary:
	return {}
