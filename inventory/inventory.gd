class_name Inventory
extends RefCounted
## Inventário do jogador: quantidades por id de item.
##
## - Cada id ocupa UMA entrada; `capacity` limita o número de entradas.
## - Materiais empilham até `ItemDefinition.max_stack`; equipamentos têm
##   `max_stack = 1` (uma cópia de cada: os atributos são fixos por id, uma
##   segunda cópia não teria utilidade — quem dá itens converte a repetição em
##   material, ver `PlayerDataService.grant_item`).
## - Ids que o catálogo não conhece (conteúdo removido, save de versão mais
##   nova) não aparecem no jogo, mas são preservados e regravados no save.
##
## Sinais locais; o `PlayerData` repassa ao `EventBus` (`item_acquired`).

signal item_added(item_id: StringName, amount: int)
signal item_removed(item_id: StringName, amount: int)
signal cleared

enum ExchangeResult { OK, INVALID, EXISTING_ITEM, INSUFFICIENT_MATERIALS, NO_CAPACITY }

const DEFAULT_CAPACITY := 80
const SAVE_KEY_ID := "id"
const SAVE_KEY_AMOUNT := "amount"

var capacity: int = DEFAULT_CAPACITY
var catalog: ItemCatalog

## id -> quantidade (a ordem de inserção é a ordem de exibição)
var _amounts: Dictionary = {}
## Entradas de ids desconhecidos, regravadas intactas.
var _preserved_entries: Array[Dictionary] = []


func _init(item_catalog: ItemCatalog = null, max_entries: int = DEFAULT_CAPACITY) -> void:
	catalog = item_catalog if item_catalog != null else ItemCatalog.new()
	capacity = maxi(max_entries, 1)


func get_amount(item_id: StringName) -> int:
	return int(_amounts.get(item_id, 0))


func has_item(item_id: StringName, amount: int = 1) -> bool:
	return get_amount(item_id) >= maxi(amount, 1)


## Pilha máxima do item (0 se o catálogo não o conhece).
func get_max_stack(item_id: StringName) -> int:
	var item := catalog.get_item(item_id)
	return item.max_stack if item != null else 0


## Quanto de `amount` caberia agora.
func get_addable_amount(item_id: StringName, amount: int = 1, ignore_capacity: bool = false) -> int:
	if amount <= 0:
		return 0
	var max_stack := get_max_stack(item_id)
	if max_stack <= 0:
		return 0
	if not _amounts.has(item_id) and is_full() and not ignore_capacity:
		return 0
	return clampi(max_stack - get_amount(item_id), 0, amount)


## Acrescenta até `amount` unidades. Devolve quanto entrou de fato (0 se o
## item não existe, a pilha está cheia ou não há espaço para uma entrada nova).
## `ignore_capacity` é para devolver equipamento em uso (nunca se perde).
func add_item(item_id: StringName, amount: int = 1, ignore_capacity: bool = false) -> int:
	var added := get_addable_amount(item_id, amount, ignore_capacity)
	if added <= 0:
		return 0
	_amounts[item_id] = get_amount(item_id) + added
	item_added.emit(item_id, added)
	return added


## Remove até `amount` unidades. Devolve quanto saiu.
func remove_item(item_id: StringName, amount: int = 1) -> int:
	var current := get_amount(item_id)
	var removed := clampi(amount, 0, current)
	if removed <= 0:
		return 0
	if removed == current:
		_amounts.erase(item_id)
	else:
		_amounts[item_id] = current - removed
	item_removed.emit(item_id, removed)
	return removed


## Valida a troca antes de alterar o inventário. Uma pilha consumida por
## inteiro abre espaço para o produto, inclusive se o inventário estava cheio.
func get_exchange_result(item_id: StringName, material_id: StringName, amount: int) -> ExchangeResult:
	if item_id == material_id or amount < 1 or get_max_stack(item_id) != 1 or get_max_stack(material_id) <= 1:
		return ExchangeResult.INVALID
	if has_item(item_id):
		return ExchangeResult.EXISTING_ITEM
	var available := get_amount(material_id)
	if available < amount:
		return ExchangeResult.INSUFFICIENT_MATERIALS
	if get_entry_count() - int(available == amount) >= capacity:
		return ExchangeResult.NO_CAPACITY
	return ExchangeResult.OK


## Registra ambos os lados antes de sinalizar aquisição/consumo. Nenhuma pilha
## é modificada se a troca falhar; observadores veem o estado final completo.
func exchange_for_item(item_id: StringName, material_id: StringName, amount: int) -> ExchangeResult:
	var result := get_exchange_result(item_id, material_id, amount)
	if result != ExchangeResult.OK:
		return result
	var remaining := get_amount(material_id) - amount
	if remaining == 0:
		_amounts.erase(material_id)
	else:
		_amounts[material_id] = remaining
	_amounts[item_id] = 1
	item_removed.emit(material_id, amount)
	item_added.emit(item_id, 1)
	return ExchangeResult.OK


func get_item_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for item_id: StringName in _amounts.keys():
		result.append(item_id)
	return result


## Ids do inventário que ocupam o espaço `slot` do loadout.
func get_item_ids_for_slot(slot: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for item_id: StringName in _amounts.keys():
		var item := catalog.get_item(item_id)
		if item != null and item.slot == slot:
			result.append(item_id)
	return result


func get_entry_count() -> int:
	return _amounts.size()


func is_full() -> bool:
	return _amounts.size() >= capacity


func clear() -> void:
	_amounts.clear()
	_preserved_entries.clear()
	cleared.emit()


# --- Save ----------------------------------------------------------------------

## Lista JSON: [{ "id": "...", "amount": n }, ...].
func to_save_data() -> Array:
	var entries: Array = []
	for item_id: StringName in _amounts.keys():
		entries.append({SAVE_KEY_ID: String(item_id), SAVE_KEY_AMOUNT: int(_amounts[item_id])})
	for preserved: Dictionary in _preserved_entries:
		entries.append(preserved.duplicate())
	return entries


## Restaura a partir de `to_save_data()`, ignorando entradas malformadas.
## Não emite `item_added`. Devolve quantas entradas foram descartadas.
func load_save_data(entries: Variant) -> int:
	_amounts.clear()
	_preserved_entries.clear()
	if not (entries is Array):
		return 0 if entries == null else 1
	var discarded := 0
	for raw: Variant in entries:
		if not (raw is Dictionary):
			discarded += 1
			continue
		var entry: Dictionary = raw
		var item_id := SaveValues.to_id(entry.get(SAVE_KEY_ID))
		var amount := SaveValues.to_int(entry.get(SAVE_KEY_AMOUNT), 0)
		if item_id == &"" or amount <= 0:
			discarded += 1
			continue
		if not catalog.has_item(item_id):
			_preserved_entries.append({SAVE_KEY_ID: String(item_id), SAVE_KEY_AMOUNT: amount})
			continue
		# A capacidade não descarta nada ao carregar: um limite menor numa
		# versão futura não pode apagar itens de quem já os tinha.
		if _amounts.has(item_id):
			discarded += 1
			continue
		_amounts[item_id] = mini(amount, get_max_stack(item_id))
	return discarded

