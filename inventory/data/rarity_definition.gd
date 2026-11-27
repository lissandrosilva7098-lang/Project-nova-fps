class_name RarityDefinition
extends GameDefinition
## Raridade de item, orientada a dados.
##
## Ids estáveis (contrato da Fase 3): `common`, `uncommon`, `rare`,
## `legendary`, `exotic`. Os `.tres` ficam em
## `res://resources/definitions/items/rarities/`.
##
## A raridade define a cor na interface, o peso no sorteio de loot, a faixa da
## soma de atributos de uma armadura e quantos Fragmentos Iônicos uma cópia
## repetida rende. Não existe compra, sorteio pago nem limite diário: raridade
## só muda a chance de um inimigo derrubar o item.

const CATEGORY := &"rarity"

## Ordem crescente (0 = comum). Usada para ordenar e comparar raridades.
@export_range(0, 10, 1) var tier: int = 0
## Cor de destaque (nome do item, moldura, aviso de item recebido).
@export var color: Color = Color(0.8, 0.8, 0.8, 1.0)
## Peso relativo no sorteio de raridade do loot (0 = nunca cai de inimigos).
@export_range(0.0, 1000.0, 0.01) var drop_weight: float = 1.0
## Faixa da soma dos atributos de UMA peça de armadura desta raridade.
@export_range(0, 200, 1) var stat_total_min: int = 0
@export_range(0, 200, 1) var stat_total_max: int = 10
## Fragmentos Iônicos entregues no lugar de um equipamento repetido.
@export_range(0, 999, 1) var duplicate_salvage: int = 1


func get_category() -> StringName:
	return CATEGORY


func is_stat_total_in_range(total: int) -> bool:
	return total >= stat_total_min and total <= stat_total_max


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if tier < 0:
		problems.append("tier negativo")
	if drop_weight < 0.0:
		problems.append("peso de drop negativo")
	if stat_total_max < stat_total_min:
		problems.append("stat_total_max menor que stat_total_min")
	if duplicate_salvage < 0:
		problems.append("duplicate_salvage negativo")
	return problems
