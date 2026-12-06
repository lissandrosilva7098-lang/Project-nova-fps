class_name ItemDefinition
extends GameDefinition
## Definição de item (arma, armadura ou material), orientada a dados.
##
## Um item novo é um `.tres` em `res://resources/definitions/items/`. Saves,
## inventário, loadout e recompensas guardam só o `id`.
##
## - Arma: `slot` = `kinetic`/`energy`/`glaive` e `weapon_id` = id da
##   `WeaponDefinition` (o item e a arma podem ter o mesmo id: categorias
##   diferentes). O `WeaponController` equipa por `weapon_id`.
## - Armadura: `slot` = `helmet`/`arms`/`chest`/`legs`/`class_item`, com
##   `stats` dentro da faixa da raridade (`RarityDefinition`).
## - Material: `slot` vazio, empilhável (`max_stack` > 1), sem atributos.
##
## `visual_part` e `material_variant` preparam a personalização do
## protagonista: o visual escolhe a peça/variação pelo id; nada aqui carrega
## modelos.

const CATEGORY := &"item"
## Itens marcados assim apontam para uma arma que ainda não existe no
## catálogo (ex.: glaive antes da onda B). Remova a marca quando ela existir.
const TAG_PENDING_WEAPON := &"pending_weapon"

## Raridade (`RarityDefinition.id`).
@export var rarity: StringName = &"common"
## Espaço do loadout (`LoadoutSlots`); vazio = não equipável (material).
@export var slot: StringName = &""
## Arma correspondente (`WeaponDefinition.id`) quando `slot` é de arma.
@export var weapon_id: StringName = &""
## Modelo de inspeção opcional, sem aparição no combate ou concessão do item.
@export_file("*.tscn") var inspection_scene_path: String = ""
## Pontos de atributo (`EquipmentStats`): id do atributo -> pontos.
@export var stats: Dictionary[StringName, int] = {}
## Nível mínimo do jogador para equipar.
@export_range(1, 20, 1) var required_level: int = 1
## Quantidade máxima por pilha (equipamentos = 1).
@export_range(1, 9999, 1) var max_stack: int = 1
## Pode cair de inimigos. Kit inicial e recompensas exclusivas ficam `false`.
@export var droppable: bool = true
## Peça visual do protagonista (id da peça; vazio = sem troca visual).
@export var visual_part: StringName = &""
## Variação de material/cor da peça visual.
@export var material_variant: StringName = &""


func get_category() -> StringName:
	return CATEGORY


func is_equippable() -> bool:
	return slot != &""


func is_weapon() -> bool:
	return LoadoutSlots.is_weapon_slot(slot)


func is_armor() -> bool:
	return LoadoutSlots.is_armor_slot(slot)


func is_stackable() -> bool:
	return max_stack > 1


func get_stat_points(stat: StringName) -> int:
	return int(stats.get(stat, 0))


## Soma de todos os pontos de atributo da peça.
func get_stat_total() -> int:
	var total := 0
	for value: int in stats.values():
		total += value
	return total


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if rarity == &"" or not is_valid_id(String(rarity)):
		problems.append("raridade '%s' inválida" % rarity)
	if slot != &"" and not LoadoutSlots.is_valid_slot(slot):
		problems.append("espaço '%s' inexistente" % slot)
	if is_weapon():
		if weapon_id == &"" or not is_valid_id(String(weapon_id)):
			problems.append("item de arma sem weapon_id válido")
	elif weapon_id != &"":
		problems.append("weapon_id só vale para espaços de arma")
	if is_equippable() and max_stack != 1:
		problems.append("equipamento não empilha (max_stack deve ser 1)")
	if not is_equippable() and not stats.is_empty():
		problems.append("material não tem atributos")
	for stat: StringName in stats.keys():
		if not EquipmentStats.is_valid_stat(stat):
			problems.append("atributo '%s' inexistente" % stat)
			continue
		var points := int(stats[stat])
		if points < 0 or points > EquipmentStats.MAX_POINTS_PER_ITEM:
			problems.append("atributo '%s' fora de 0..%d" % [stat, EquipmentStats.MAX_POINTS_PER_ITEM])
	if visual_part != &"" and not is_valid_id(String(visual_part)):
		problems.append("visual_part '%s' inválido" % visual_part)
	if material_variant != &"" and not is_valid_id(String(material_variant)):
		problems.append("material_variant '%s' inválido" % material_variant)
	return problems
