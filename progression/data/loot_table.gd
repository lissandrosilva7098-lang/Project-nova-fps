class_name LootTable
extends GameDefinition
## Tabela de drop, orientada a dados (`.tres` em
## `res://resources/definitions/items/loot_tables/`).
##
## O inimigo aponta para a tabela por `EnemyDefinition.loot_table_id`. Cada
## derrota faz `rolls` sorteios; cada sorteio cai com chance `drop_chance`,
## escolhe a raridade pelos pesos (só entre raridades que têm algum item
## elegível) e depois um item dessa raridade com chance igual. Elegível =
## está em `item_pool` (ou é `droppable`, se o pool estiver vazio), cabe no
## inventário (equipamento repetido não cai) e exige nível até
## `nível do jogador + level_margin`. Sem item elegível, o sorteio rende o
## material `fallback_item_id`. Não há pagamento, energia ou limite diário.

const CATEGORY := &"loot_table"

## Sorteios por derrota.
@export_range(0, 10, 1) var rolls: int = 1
## Chance de cada sorteio render algo (0..1).
@export_range(0.0, 1.0, 0.01) var drop_chance: float = 0.2
## Pesos por raridade que substituem `RarityDefinition.drop_weight`
## (vazio = usa os pesos das raridades).
@export var rarity_weights: Dictionary[StringName, float] = {}
## Itens candidatos (vazio = todos os itens `droppable` do catálogo).
@export var item_pool: Array[StringName] = []
## Itens sempre entregues, além dos sorteios (ex.: troféu de chefe).
@export var guaranteed_items: Array[StringName] = []
## Folga de nível: itens com `required_level` acima de nível + folga não caem.
@export_range(0, 20, 1) var level_margin: int = 2
## Material entregue quando o sorteio cai mas não há equipamento elegível.
@export var fallback_item_id: StringName = &"ion_shard"
@export_range(0, 999, 1) var fallback_min_amount: int = 1
@export_range(0, 999, 1) var fallback_max_amount: int = 2


func get_category() -> StringName:
	return CATEGORY


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if drop_chance < 0.0 or drop_chance > 1.0:
		problems.append("drop_chance fora de 0..1")
	if fallback_max_amount < fallback_min_amount:
		problems.append("fallback_max_amount menor que fallback_min_amount")
	for rarity_id: StringName in rarity_weights.keys():
		if float(rarity_weights[rarity_id]) < 0.0:
			problems.append("peso negativo para a raridade '%s'" % rarity_id)
	for list: Array[StringName] in [item_pool, guaranteed_items]:
		for item_id: StringName in list:
			if not is_valid_id(String(item_id)):
				problems.append("id de item inválido '%s'" % item_id)
	return problems
