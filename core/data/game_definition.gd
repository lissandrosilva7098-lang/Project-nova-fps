class_name GameDefinition
extends Resource
## Base de toda definição de conteúdo orientada a dados.
##
## Uma definição é um arquivo `.tres` em `res://resources/definitions/` que
## descreve um elemento do jogo (arma, poder, inimigo, cena, preset...). O
## autoload `DataRegistry` encontra e indexa todas elas por categoria e `id`.
##
## Regras:
## - `id` é estável e único dentro da categoria; saves guardam ids, nunca
##   caminhos de arquivo.
## - Definições são leves. Recursos pesados (cenas, malhas, texturas, áudio)
##   são referenciados por caminho (`String`) e carregados sob demanda, para
##   que indexar o catálogo não carregue o jogo inteiro na memória.

## Identificador estável: minúsculas, números e sublinhado.
@export var id: StringName = &""
## Nome exibido ao jogador.
@export var display_name: String = ""
## Descrição exibida ao jogador.
@export_multiline var description: String = ""
## Ícone (caminho; carregado sob demanda).
@export_file("*.png", "*.svg", "*.webp") var icon_path: String = ""
## Marcadores livres para filtros e regras (ex.: &"example", &"starter").
@export var tags: Array[StringName] = []


## Categoria da definição. Cada subclasse devolve a sua constante `CATEGORY`.
func get_category() -> StringName:
	return &""


## Valida a definição. Devolve a lista de problemas (vazia quando está ok).
## Subclasses estendem chamando `super()` e acrescentando as suas regras.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if id == &"":
		problems.append("id vazio")
	elif not is_valid_id(String(id)):
		problems.append("id '%s' inválido (use minúsculas, números e '_')" % id)
	if get_category() == &"":
		problems.append("categoria não definida (sobrescreva get_category)")
	return problems


func has_tag(tag: StringName) -> bool:
	return tags.has(tag)


## Verdadeiro quando o texto segue o padrão de ids: [a-z0-9_]+.
static func is_valid_id(value: String) -> bool:
	if value.is_empty():
		return false
	for index in value.length():
		var code := value.unicode_at(index)
		var is_lowercase := code >= 97 and code <= 122
		var is_digit := code >= 48 and code <= 57
		if not (is_lowercase or is_digit or code == 95):
			return false
	return true
