class_name PlayerDataService
extends Node
## Autoload `PlayerData` — dados persistentes do jogador: inventário, loadout,
## progressão (xp/nível) e loot. Registrar em `project.godot` DEPOIS de
## `EventBus`, `DataRegistry` e `SaveManager`:
##   PlayerData="*res://progression/player_data.gd"
##
## Agrega serviços pequenos e testáveis sozinhos (`Inventory`, `Loadout`,
## `PlayerProgression`, `LootService`, `ItemCatalog`) e faz a ponte com o
## resto do jogo:
## - registra as seções `inventory`, `loadout` e `progression` no `SaveManager`
##   e reconcilia o loadout depois de carregar um slot;
## - escuta `EventBus.enemy_defeated` (xp + loot) e `EventBus.mission_completed`
##   (recompensas `{"xp": int, "items": Array[StringName]}`);
## - repassa ao `EventBus`: `item_acquired`, `xp_gained`, `level_up`,
##   `loadout_changed`.
##
## Para a gameplay (leitura; o jogador não é alterado por este módulo):
## - `get_stat_modifier(stat)` → multiplicador de `EquipmentStats`;
## - `get_weapon_loadout()` / `get_equipped_weapon_id(slot)` → ids de arma para
##   `WeaponController.equip_by_id()`; ouça `EventBus.loadout_changed` e
##   `data_restored` para reequipar.
##
## Testes criam a própria instância (`PlayerDataService.new()`) e desligam as
## ligações globais com os três sinalizadores abaixo antes de `add_child`.

## Itens entregues por uma derrota (para efeito/aviso no local).
signal loot_granted(grants: Array[Dictionary], position: Vector3)
## Recompensas de missão aplicadas (só o que foi entregue de fato).
signal rewards_applied(mission_id: StringName, xp: int, item_ids: Array[StringName])
## Estado trocado de uma vez (jogo novo, save carregado): releia o loadout.
signal data_restored

## Material que substitui equipamento repetido (ou sem espaço no inventário).
const SALVAGE_ITEM_ID := &"ion_shard"
## Receitas de serviço em Fragmentos Iônicos (drop e reciclagem existentes).
## O produto é o item de arma do catálogo, não uma cópia ou moeda de loja.
const WEAPON_SYNTHESIS_COSTS := {
	&"lumen": 6,
	&"vesper": 8,
	&"relay": 10,
	&"meridian": 13,
	&"caldera": 16,
	WeaponDefinition.CRIMSON_KATANA_ID: 8,
	&"vestigio_ion": 5,
	&"fio_boreal": 18,
}
## Estoque fixo de Brann-7; sem moedas premium, giro aleatório ou reposição simulada.
const WEAPON_VENDOR_COSTS := {
	&"lumen": 7,
	&"vesper": 9,
	&"relay": 11,
	&"point": 8,
	&"hitpoints": 18,
	&"codreanu": 20,
	&"quaternius_arco": 8,
	&"quaternius_siroco": 13,
	&"quaternius_rubra": 16,
	&"quaternius_pulsar": 15,
	&"quaternius_vigilia": 12,
	&"quaternius_vertice": 24,
	&"quaternius_indice": 24,
}

## Loadout de um jogo novo; os itens também entram no inventário.
const STARTER_LOADOUT := {
	LoadoutSlots.KINETIC: WeaponController.DEFAULT_WEAPON_ID,
	LoadoutSlots.ENERGY: &"zephyr_pulse",
	LoadoutSlots.HELMET: &"vigil_helmet",
	LoadoutSlots.ARMS: &"vigil_gauntlets",
	LoadoutSlots.CHEST: &"vigil_chest",
	LoadoutSlots.LEGS: &"vigil_legs",
	LoadoutSlots.CLASS_ITEM: &"vigil_cloak",
}
## Itens do kit inicial que não começam equipados.
const STARTER_EXTRA_ITEMS: Array[StringName] = [&"nemesis_vortex"]
const REWARD_KEY_XP := "xp"
const REWARD_KEY_ITEMS := "items"
const _TAG := "PlayerData"

## Registra as seções no `SaveManager` ao entrar na árvore.
var register_save_sections: bool = true
## Escuta `enemy_defeated` e `mission_completed` no `EventBus`.
var listen_global_events: bool = true
## Repassa os sinais dos serviços ao `EventBus`.
var emit_global_events: bool = true

var catalog := ItemCatalog.new()
var progression := PlayerProgression.new()
var inventory := Inventory.new(catalog)
var loadout := Loadout.new(catalog, inventory, progression)
var loot := LootService.new(catalog)
var _ammo_rng := RandomNumberGenerator.new()
var inventory_section: InventorySaveSection
var loadout_section: LoadoutSaveSection
var progression_section: ProgressionSaveSection

var _save_manager: Node = null
## Silencia os repasses ao `EventBus` durante jogo novo/carregamento.
var _muted: bool = false


func _init() -> void:
	inventory_section = InventorySaveSection.new(inventory, _apply_starter_inventory)
	loadout_section = LoadoutSaveSection.new(loadout, _apply_starter_loadout)
	progression_section = ProgressionSaveSection.new(progression)
	inventory.item_added.connect(_on_item_added)
	loadout.equipped_changed.connect(_on_equipped_changed)
	progression.xp_gained.connect(_on_xp_gained)
	progression.level_up.connect(_on_level_up)


func _ready() -> void:
	_ammo_rng.randomize()
	catalog.load_from_registry()
	# Estado válido antes de qualquer save (cenas de teste, sandbox).
	reset_to_new_game()
	DataRegistry.reloaded.connect(_on_registry_reloaded)
	if register_save_sections:
		attach_to_save_manager(SaveManager)
	if listen_global_events:
		EventBus.enemy_defeated.connect(_on_enemy_defeated)
		EventBus.mission_completed.connect(_on_mission_completed)


func _exit_tree() -> void:
	if _save_manager != null and is_instance_valid(_save_manager):
		detach_from_save_manager()


# --- Save --------------------------------------------------------------------

## Ordem de registro = ordem em que o `SaveManager` restaura/zera: o loadout
## por último, para que `data_restored` de um jogo novo já veja o resto pronto.
func get_save_sections() -> Array[SaveSection]:
	return [progression_section, inventory_section, loadout_section]


## Registra as seções em `manager` (o autoload `SaveManager` ou, nos testes,
## uma instância própria) e reconcilia a cada slot carregado.
func attach_to_save_manager(manager: Node) -> void:
	if _save_manager != null and _save_manager != manager:
		detach_from_save_manager()
	_save_manager = manager
	for section: SaveSection in get_save_sections():
		manager.call(&"register_section", section)
	if not manager.is_connected(&"slot_loaded", _on_slot_loaded):
		manager.connect(&"slot_loaded", _on_slot_loaded)


func detach_from_save_manager() -> void:
	if _save_manager == null:
		return
	for section: SaveSection in get_save_sections():
		_save_manager.call(&"unregister_section", section.get_section_id())
	if _save_manager.is_connected(&"slot_loaded", _on_slot_loaded):
		_save_manager.disconnect(&"slot_loaded", _on_slot_loaded)
	_save_manager = null


## Volta ao estado de um jogo novo (kit inicial, nível 1).
func reset_to_new_game() -> void:
	for section: SaveSection in get_save_sections():
		section.reset_to_defaults()


## Deixa o loadout coerente com o catálogo, o inventário e o nível (depois de
## carregar um save, principalmente se uma seção veio corrompida):
## item inexistente ou fora do espaço sai; item equipado que não está no
## inventário volta para ele (equipamento nunca se perde); nível insuficiente
## desequipa; sem arma cinética, equipa a inicial. Devolve quantas mudanças fez.
func reconcile() -> int:
	var changes := 0
	_muted = true
	# As armas que estavam equipadas no save continuam pertencendo ao jogador
	# até quando o slot de destino já tem outra arma e o inventário foi truncado.
	for legacy_item_id: StringName in loadout.relocated_legacy_weapons:
		if not inventory.has_item(legacy_item_id):
			inventory.add_item(legacy_item_id, 1, true)
			changes += 1
	loadout.relocated_legacy_weapons.clear()
	for slot: StringName in LoadoutSlots.ALL:
		var item_id := loadout.get_equipped(slot)
		if item_id == &"":
			continue
		var item := catalog.get_item(item_id)
		if item == null or item.slot != slot:
			Log.warn(_TAG, "Item '%s' não serve no espaço '%s'; desequipado." % [item_id, slot])
			loadout.unequip(slot)
			changes += 1
			continue
		if not inventory.has_item(item_id):
			inventory.add_item(item_id, 1, true)
			changes += 1
		if progression.get_level() < item.required_level:
			loadout.unequip(slot)
			changes += 1
	var starter_weapon: StringName = STARTER_LOADOUT[LoadoutSlots.KINETIC]
	if catalog.has_item(starter_weapon):
		var current := loadout.get_equipped(LoadoutSlots.KINETIC)
		var new_to_profile := not inventory.has_item(starter_weapon)
		if new_to_profile:
			inventory.add_item(starter_weapon, 1, true)
			changes += 1
		# Atualiza uma vez o equipamento ativo da arma inicial anterior. Não
		# altera outros slots nem os conjuntos salvos pela interface de builds.
		if current == &"" or (new_to_profile and current == &"nemesis_vortex"):
			loadout.set_slot_unchecked(LoadoutSlots.KINETIC, starter_weapon)
			changes += 1
	_muted = false
	data_restored.emit()
	return changes


# --- Itens, xp e recompensas ---------------------------------------------------

## Entrega `amount` unidades. Equipamento repetido (ou sem espaço no
## inventário) vira Fragmentos Iônicos pela raridade (`duplicate_salvage`).
## Devolve quanto do item pedido entrou.
func grant_item(item_id: StringName, amount: int = 1) -> int:
	var item := catalog.get_item(item_id)
	if item == null or amount <= 0:
		Log.warn(_TAG, "Item inexistente ou quantidade inválida: %s x%d" % [item_id, amount])
		return 0
	var added := inventory.add_item(item_id, amount)
	var leftover := amount - added
	if leftover > 0 and item_id != SALVAGE_ITEM_ID:
		var rarity := catalog.get_rarity(item.rarity)
		var salvage := (rarity.duplicate_salvage if rarity != null else 1) * leftover
		if salvage > 0:
			inventory.add_item(SALVAGE_ITEM_ID, salvage, true)
	return added


func get_synthesis_recipe_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(WEAPON_SYNTHESIS_COSTS.keys())
	if not WeaponDefinition.crimson_katana_is_available():
		ids.erase(WeaponDefinition.CRIMSON_KATANA_ID)
	return ids


func get_synthesis_cost(item_id: StringName) -> int:
	return int(WEAPON_SYNTHESIS_COSTS.get(item_id, 0))


func get_synthesis_result(item_id: StringName) -> Inventory.ExchangeResult:
	var item := catalog.get_item(item_id)
	var cost := get_synthesis_cost(item_id)
	if item_id == WeaponDefinition.CRIMSON_KATANA_ID and not WeaponDefinition.crimson_katana_is_available():
		return Inventory.ExchangeResult.INVALID
	if cost <= 0 or item == null or not item.is_weapon() or not DataRegistry.has_definition(WeaponDefinition.CATEGORY, item.weapon_id):
		return Inventory.ExchangeResult.INVALID
	return inventory.get_exchange_result(item_id, SALVAGE_ITEM_ID, cost)


func synthesize_weapon(item_id: StringName) -> Inventory.ExchangeResult:
	var result := get_synthesis_result(item_id)
	if result != Inventory.ExchangeResult.OK:
		return result
	result = inventory.exchange_for_item(item_id, SALVAGE_ITEM_ID, get_synthesis_cost(item_id))
	if result == Inventory.ExchangeResult.OK:
		_save_if_active()
	return result


func get_weapon_vendor_stock() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(WEAPON_VENDOR_COSTS.keys())
	return ids


func get_weapon_vendor_cost(item_id: StringName) -> int:
	return int(WEAPON_VENDOR_COSTS.get(item_id, 0))


func get_weapon_vendor_result(item_id: StringName) -> Inventory.ExchangeResult:
	var item := catalog.get_item(item_id)
	var cost := get_weapon_vendor_cost(item_id)
	if cost <= 0 or item == null or not item.is_weapon() or not DataRegistry.has_definition(WeaponDefinition.CATEGORY, item.weapon_id):
		return Inventory.ExchangeResult.INVALID
	return inventory.get_exchange_result(item_id, SALVAGE_ITEM_ID, cost)


func buy_weapon_from_vendor(item_id: StringName) -> Inventory.ExchangeResult:
	var result := get_weapon_vendor_result(item_id)
	if result != Inventory.ExchangeResult.OK:
		return result
	result = inventory.exchange_for_item(item_id, SALVAGE_ITEM_ID, get_weapon_vendor_cost(item_id))
	if result == Inventory.ExchangeResult.OK:
		_save_if_active()
	return result


func grant_xp(amount: int) -> int:
	return progression.add_xp(amount)


## Aplica `rewards = {"xp": int, "items": Array[StringName]}` (contrato do
## `MissionRunner`). Valores malformados são ignorados. Grava o slot ativo.
func apply_mission_rewards(mission_id: StringName, rewards: Dictionary) -> void:
	var xp := maxi(SaveValues.to_int(rewards.get(REWARD_KEY_XP), 0), 0)
	var granted: Array[StringName] = []
	var items: Variant = rewards.get(REWARD_KEY_ITEMS, [])
	if items is Array:
		for raw: Variant in items:
			var item_id := SaveValues.to_id(raw)
			if item_id == &"" or not catalog.has_item(item_id):
				Log.warn(_TAG, "Recompensa de '%s' com item inexistente: %s" % [mission_id, str(raw)])
				continue
			grant_item(item_id, 1)
			granted.append(item_id)
	progression.add_xp(xp)
	rewards_applied.emit(mission_id, xp, granted)
	_save_if_active()


## xp e loot de uma derrota. Devolve os itens sorteados.
func handle_enemy_defeated(enemy_id: StringName, position: Vector3, is_boss: bool) -> Array[Dictionary]:
	var rolled := loot.roll_for_enemy(enemy_id, is_boss, progression.get_level(), inventory)
	var actual: Array[Dictionary] = []
	var previous_shards := inventory.get_amount(SALVAGE_ITEM_ID)
	for grant: Dictionary in rolled:
		var item_id: StringName = grant[LootService.KEY_ITEM_ID]
		var added := grant_item(item_id, int(grant[LootService.KEY_AMOUNT]))
		if added > 0 and item_id != SALVAGE_ITEM_ID:
			actual.append({LootService.KEY_ITEM_ID: item_id, LootService.KEY_AMOUNT: added})
	var gained_shards := inventory.get_amount(SALVAGE_ITEM_ID) - previous_shards
	if gained_shards > 0:
		actual.append({LootService.KEY_ITEM_ID: SALVAGE_ITEM_ID, LootService.KEY_AMOUNT: gained_shards})
	progression.add_xp(loot.get_xp_reward(enemy_id, is_boss))
	if not actual.is_empty():
		_save_if_active()
		loot_granted.emit(actual, position)
	return actual


## Coleta de inimigo em jogo. Retorna quantas unidades do chão foram
## consumidas por posse ou por conversão integral. O resto fica coletável.
func collect_ground_loot(item_id: StringName, amount: int, position: Vector3) -> int:
	var item := catalog.get_item(item_id)
	if item == null or amount <= 0:
		return 0
	var added := inventory.add_item(item_id, amount)
	var consumed := added
	var actual: Array[Dictionary] = []
	if added > 0:
		actual.append({LootService.KEY_ITEM_ID: item_id, LootService.KEY_AMOUNT: added})
	if consumed < amount and item_id != SALVAGE_ITEM_ID:
		var rarity := catalog.get_rarity(item.rarity)
		var ratio := rarity.duplicate_salvage if rarity != null else 1
		if ratio > 0:
			var possible := inventory.get_addable_amount(SALVAGE_ITEM_ID, (amount - consumed) * ratio, true)
			@warning_ignore("integer_division")
			var units: int = possible / ratio
			if units > 0:
				var salvage := inventory.add_item(SALVAGE_ITEM_ID, units * ratio, true)
				consumed += units
				actual.append({LootService.KEY_ITEM_ID: SALVAGE_ITEM_ID, LootService.KEY_AMOUNT: salvage})
	if consumed > 0:
		_save_if_active()
		loot_granted.emit(actual, position)
	return consumed


## Descarta itens do inventário. Equipamento em uso não sai.
func discard_item(item_id: StringName, amount: int = 1) -> int:
	if loadout.is_equipped(item_id):
		return 0
	return inventory.remove_item(item_id, amount)


# --- Loadout e atributos (leitura da gameplay) ---------------------------------

func equip_item(item_id: StringName) -> Loadout.Result:
	return loadout.equip(item_id)


## Esvazia um espaço. A arma cinética não pode ficar vazia.
func unequip_slot(slot: StringName) -> bool:
	if slot == LoadoutSlots.KINETIC:
		return false
	return loadout.unequip(slot)


## Multiplicador do atributo (1,0 = neutro): `mobility` × velocidade,
## `resilience` × dano recebido, `recovery` × regeneração, `focus` × recarga
## de habilidade, `strength` × dano corpo a corpo.
func get_stat_modifier(stat: StringName) -> float:
	return loadout.get_stat_modifier(stat)


func get_stat_points(stat: StringName) -> int:
	return loadout.get_stat_points(stat)


func get_equipped_weapon_id(slot: StringName) -> StringName:
	return loadout.get_equipped_weapon_id(slot)


## [cinética, energia, glaive] → ids de `WeaponDefinition` (`&""` = vazio).
func get_weapon_loadout() -> Array[StringName]:
	return loadout.get_weapon_ids()


func get_level() -> int:
	return progression.get_level()


# --- Interno -------------------------------------------------------------------

## Padrão da seção `inventory`: esvazia e entrega o kit inicial (sem avisos).
func _apply_starter_inventory() -> void:
	var was_muted := _muted
	_muted = true
	inventory.clear()
	for item_id: StringName in STARTER_LOADOUT.values():
		if catalog.has_item(item_id):
			inventory.add_item(item_id, 1, true)
	for item_id: StringName in STARTER_EXTRA_ITEMS:
		if catalog.has_item(item_id):
			inventory.add_item(item_id, 1, true)
	_muted = was_muted


## Padrão da seção `loadout`: esvazia e equipa o loadout inicial. É a última
## seção zerada (jogo novo), então avisa `data_restored`.
func _apply_starter_loadout() -> void:
	var was_muted := _muted
	_muted = true
	loadout.clear()
	for slot: StringName in STARTER_LOADOUT.keys():
		var item_id: StringName = STARTER_LOADOUT[slot]
		if catalog.has_item(item_id):
			loadout.set_slot_unchecked(slot, item_id)
	_muted = was_muted
	data_restored.emit()


func _save_if_active() -> void:
	if _save_manager == null or not is_instance_valid(_save_manager):
		return
	if int(_save_manager.call(&"get_active_slot")) >= 1:
		_save_manager.call(&"save_active_slot")


func _on_slot_loaded(_slot: int, success: bool) -> void:
	if success:
		reconcile()


func _on_registry_reloaded(_total: int) -> void:
	catalog.load_from_registry()
	reconcile()


func _on_enemy_defeated(enemy_id: StringName, position: Vector3, is_boss: bool) -> void:
	var world := get_tree().current_scene as Node3D
	if world == null:
		handle_enemy_defeated(enemy_id, position, is_boss)
		return
	# XP continua sendo recompensa da derrota; itens só entram no inventário
	# quando o personagem alcança o saque físico no mapa.
	var rolled := loot.roll_for_enemy(enemy_id, is_boss, progression.get_level(), inventory)
	progression.add_xp(loot.get_xp_reward(enemy_id, is_boss))
	_save_if_active()
	if not rolled.is_empty():
		LootDropDisplay.present.call_deferred(world, position, rolled, self)
	var table := loot.get_table_for_enemy(enemy_id, is_boss)
	var elite := table != null and table.id != LootService.DEFAULT_ENEMY_TABLE
	var ammo_kind := LootService.ammo_kind_for_roll(_ammo_rng.randf(), elite, is_boss)
	if ammo_kind != WeaponDefinition.AmmoKind.NONE:
		var pickup := preload("res://combat/ammo_pickup.tscn").instantiate() as Area3D
		pickup.position = world.to_local(position + Vector3.UP * 0.35)
		pickup.set(&"ammo_kind", ammo_kind)
		world.add_child.call_deferred(pickup)


func _on_mission_completed(mission_id: StringName, rewards: Dictionary) -> void:
	apply_mission_rewards(mission_id, rewards)


func _on_item_added(item_id: StringName, amount: int) -> void:
	if emit_global_events and not _muted:
		EventBus.item_acquired.emit(item_id, catalog.get_item_rarity(item_id), amount)


func _on_equipped_changed(slot: StringName, item_id: StringName) -> void:
	if emit_global_events and not _muted:
		EventBus.loadout_changed.emit(slot, item_id)


func _on_xp_gained(amount: int, total: int) -> void:
	if emit_global_events and not _muted:
		EventBus.xp_gained.emit(amount, total)


func _on_level_up(new_level: int) -> void:
	if emit_global_events and not _muted:
		EventBus.level_up.emit(new_level)

