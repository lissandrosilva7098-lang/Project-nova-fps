class_name SceneDefinition
extends GameDefinition
## Definição de uma cena navegável (menu, mundo ou missão).
##
## O `SceneManager` troca de cena pelo `id` desta definição, nunca por caminho
## de arquivo. Registrar uma cena nova é criar um `.tres` em
## `res://resources/definitions/scenes/`.

enum Kind {
	## Tela de menu (fora do gameplay).
	MENU,
	## Mundo explorável; passa a ser o local salvo do jogador.
	WORLD,
	## Missão instanciada; ao continuar o jogo, volta-se ao último mundo.
	MISSION,
}

const CATEGORY := &"scene"

## Cena a carregar.
@export_file("*.tscn") var scene_path: String = ""
@export var kind: Kind = Kind.WORLD
## Texto exibido na tela de carregamento.
@export var loading_hint: String = ""


func get_category() -> StringName:
	return CATEGORY


## Verdadeiro para cenas em que o jogador assume o controle.
func is_gameplay_scene() -> bool:
	return kind != Kind.MENU


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if scene_path.is_empty():
		problems.append("scene_path vazio")
	elif not ResourceLoader.exists(scene_path):
		problems.append("cena inexistente: %s" % scene_path)
	return problems
