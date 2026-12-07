class_name LootService
extends RefCounted
## Sorteio de loot e de xp por inimigo derrotado (regras em `LootTable`).
##
## Só sorteia: quem entrega os itens e a xp é o `PlayerData`. O gerador
## aleatório é próprio (`rng`); com a mesma semente, o mesmo catálogo e o
## mesmo estado do inventário, a sequência de drops é sempre a mesma (testes
## fixam `set_seed`). No jogo a semente é aleatória.
##
## Resultado de um sorteio: `Array[Dictionary]` com
## `{ "item_id": StringName, "amount": int }` (um por item entregue).

const DEFAULT_ENEMY_TABLE := &"enemy_common"
const DEFAULT_BOSS_TABLE := &"boss_common"
## xp quando a definição do inimigo não diz (`EnemyDefinition.xp_reward`).
const DEFAULT_ENEMY_XP := 10
const DEFAULT_BOSS_XP := 250
## Categorias consultadas para achar a definição do inimigo derrotado.
const ENEMY_CATEGORY := &"enemy"
const BOSS_CATEGORY := &"boss"
const KEY_ITEM_ID := "item_id"
const KEY_AMOUNT := "amount"

var catalog: ItemCatalog
var rng := RandomNumberGenerator.new()


## `seed_value` 0 = semente aleatória.
func _init(item_catalog: ItemCatalog = null, seed_value: int = 0) -> void:
	catalog = item_catalog if item_catalog != null else ItemCatalog.new()
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


## Fixa a semente (reinicia a sequência).
func set_seed(seed_value: int) -> void:
	rng.seed = seed_value


## Definição do inimigo (ou chefe) pelo id, ou `null`.
func find_enemy_definition(enemy_id: StringName, is_boss: bool) -> GameDefinition:
	var order: Array[StringName] = [ENEMY_CATEGORY, BOSS_CATEGORY]
	if is_boss:
		order.reverse()
	for category: StringName in order:
		var definition := DataRegistry.get_definition(category, enemy_id)
		if definition != null:
			return definition
	return null


## xp por derrotar o inimigo (`xp_reward` da definição; padrão por tipo).
func get_xp_reward(enemy_id: StringName, is_boss: bool) -> int:
	var definition := find_enemy_definition(enemy_id, is_boss)
	var value: Variant = definition.get(&"xp_reward") if definition != null else null
	if value is int:
		return maxi(value, 0)
	return DEFAULT_BOSS_XP if is_boss else DEFAULT_ENEMY_XP


## Tabela de drop do inimigo (`loot_table_id` da definição; padrão por tipo).
func get_table_for_enemy(enemy_id: StringName, is_boss: bool) -> LootTable:
	var definition := find_enemy_definition(enemy_id, is_boss)
	var value: Variant = definition.get(&"loot_table_id") if definition != null else null
	var table_id: StringName = value if value is StringName and value != &"" else (
		DEFAULT_BOSS_TABLE if is_boss else DEFAULT_ENEMY_TABLE)
	return catalog.get_loot_table(table_id)


## Uma tentativa por derrota, independente dos itens do inimigo. Pesada é
## sempre mais frequente que especial: 24/5 comum, 42/12 elite, 65/21 chefe.
static func ammo_kind_for_roll(value: float, elite: bool, boss: bool) -> WeaponDefinition.AmmoKind:
	var special := 0.21 if boss else (0.12 if elite else 0.05)
	var heavy := 0.65 if boss else (0.42 if elite else 0.24)
	if value < special:
		return WeaponDefinition.AmmoKind.SPECIAL
	if value < special + heavy:
		return WeaponDefinition.AmmoKind.HEAVY
	return WeaponDefinition.AmmoKind.NONE


func roll_for_enemy(enemy_id: StringName, is_boss: bool, player_level: int,
		inventory: Inventory = null) -> Array[Dictionary]:
	var table := get_table_for_enemy(enemy_id, is_boss)
	if table == null:
		return []
	return roll_table(table, player_level, inventory)


## Sorteia uma derrota na tabela. `inventory` (opcional) exclui o que não
## caberia (equipamento já obtido). Não altera o inventário.
func roll_table(table: LootTable, player_level: int, inventory: Inventory = null) -> Array[Dictionary]:
	var grants: Array[Dictionary] = []
	# O que já foi sorteado nesta derrota conta como obtido (sem repetir peça).
	var reserved: Dictionary = {}
	for item_id: StringName in table.guaranteed_items:
		if catalog.has_item(item_id):
			_append_grant(grants, item_id, 1)
			reserved[item_id] = true
	for _roll in table.rolls:
		if rng.randf() >= table.drop_chance:
			continue
		var candidates := _eligible_by_rarity(table, player_level, inventory, reserved)
		var rarity_id := pick_rarity(_weights_for(table, candidates.keys()))
		if rarity_id == &"":
			_grant_fallback(table, grants)
			continue
		var pool: Array = candidates[rarity_id]
		var chosen: StringName = pool[rng.randi_range(0, pool.size() - 1)]
		_append_grant(grants, chosen, 1)
		reserved[chosen] = true
	return grants


## Sorteia uma raridade pelos pesos (raridade -> peso). `&""` se a soma for 0.
func pick_rarity(weights: Dictionary) -> StringName:
	var ordered := catalog.get_rarity_ids()
	var total := 0.0
	for rarity_id: StringName in ordered:
		total += maxf(float(weights.get(rarity_id, 0.0)), 0.0)
	if total <= 0.0:
		return &""
	var target := rng.randf() * total
	var last := &""
	for rarity_id: StringName in ordered:
		var weight := maxf(float(weights.get(rarity_id, 0.0)), 0.0)
		if weight <= 0.0:
			continue
		last = rarity_id
		if target < weight:
			return rarity_id
		target -= weight
	return last


## Peso efetivo de cada raridade da tabela (o da tabela ou o da raridade).
func get_effective_weights(table: LootTable) -> Dictionary:
	return _weights_for(table, catalog.get_rarity_ids())


func _weights_for(table: LootTable, rarity_ids: Array) -> Dictionary:
	var weights := {}
	for rarity_id: StringName in rarity_ids:
		var rarity := catalog.get_rarity(rarity_id)
		if rarity == null:
			continue
		weights[rarity_id] = float(table.rarity_weights.get(rarity_id, rarity.drop_weight))
	return weights


## raridade -> Array de ids elegíveis (ordem estável por id).
func _eligible_by_rarity(table: LootTable, player_level: int, inventory: Inventory,
		reserved: Dictionary) -> Dictionary:
	var source: Array[StringName] = table.item_pool if not table.item_pool.is_empty() else catalog.get_item_ids()
	var by_rarity := {}
	for item_id: StringName in source:
		var item := catalog.get_item(item_id)
		if item == null or reserved.has(item_id) or item.id == table.fallback_item_id:
			continue
		if table.item_pool.is_empty() and not item.droppable:
			continue
		if item.required_level > player_level + table.level_margin:
			continue
		if inventory != null and inventory.get_addable_amount(item_id, 1, true) <= 0:
			continue
		if not by_rarity.has(item.rarity):
			by_rarity[item.rarity] = []
		(by_rarity[item.rarity] as Array).append(item_id)
	return by_rarity


func _grant_fallback(table: LootTable, grants: Array[Dictionary]) -> void:
	if table.fallback_item_id == &"" or not catalog.has_item(table.fallback_item_id):
		return
	var amount := rng.randi_range(table.fallback_min_amount, table.fallback_max_amount)
	if amount > 0:
		_append_grant(grants, table.fallback_item_id, amount)


static func _append_grant(grants: Array[Dictionary], item_id: StringName, amount: int) -> void:
	for grant: Dictionary in grants:
		if grant[KEY_ITEM_ID] == item_id:
			grant[KEY_AMOUNT] = int(grant[KEY_AMOUNT]) + amount
			return
	grants.append({KEY_ITEM_ID: item_id, KEY_AMOUNT: amount})
