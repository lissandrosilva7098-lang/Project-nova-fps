extends VBoxContainer
## Interfaces do Farol e do Intendente, sob a mesma moldura modal do Bastião.
const Preview := preload("res://ui/lobby/weapon_workbench_preview.gd")
const ICE := Color(0.50, 0.91, 1.0)
const AMBER := Color(1.0, 0.70, 0.34)
const SUCCESS := Color(0.68, 0.95, 0.75)
const MUTED_INK := Color(0.54, 0.64, 0.74)

var _data: PlayerDataService
var _vendor: bool
var _accent: Color
var _selected: StringName
var _cards: Dictionary = {}
var _balance: Label
var _state: Label
var _requirements: Label
var _name_label: Label
var _metadata: Label
var _description: Label
var _stats: Label
var _notice: Label
var _preview: Preview
var _action: Button
var _entry: Button


func setup(data: PlayerDataService, vendor: bool) -> void:
	_data = data
	_vendor = vendor
	_accent = AMBER if _vendor else ICE
	name = "BrannCounter" if _vendor else "FarolFabricator"
	add_theme_constant_override(&"separation", 8)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override(&"separation", 12)
	add_child(strip)
	var identifier := LobbyStyle.label("04  /  GUARNIÇÃO DE ÓRION  /  BRANN-7" if _vendor else "02  /  FAROL DE ÓRION  /  FABRICAÇÃO", 16, _accent, LobbyStyle.FONT_MEDIUM)
	identifier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_child(identifier)
	_balance = LobbyStyle.label("", 17, _accent, LobbyStyle.FONT_MEDIUM)
	_balance.name = "ArmamentBalance"
	strip.add_child(_balance)

	var deck := HBoxContainer.new()
	deck.add_theme_constant_override(&"separation", 12)
	add_child(deck)
	var list := _pane(deck, 246, false)
	list.add_child(LobbyStyle.label("ESTOQUE DO BALCÃO" if _vendor else "MATRIZES DE SÍNTESE", 15, _accent, LobbyStyle.FONT_MEDIUM))
	var ids := data.get_weapon_vendor_stock() if _vendor else data.get_synthesis_recipe_ids()
	for id: StringName in ids:
		var weapon := _definition(id)
		var item := data.catalog.get_item(id)
		if item == null or weapon == null:
			continue
		var button := LobbyStyle.button("", _accent, 17)
		button.name = "SelectOffer_%s" % id if _vendor else "SelectRecipe_%s" % id
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 45
		button.toggle_mode = true
		button.button_group = _selector_group()
		button.pressed.connect(_select.bind(id))
		_cards[id] = button
		list.add_child(button)
		if _entry == null:
			_entry = button
	if _entry == null:
		list.add_child(LobbyStyle.label("Nenhuma arma disponível.", 16, MUTED_INK))
	var inspect := _pane(deck, 0, true)
	_name_label = _line(inspect, "ArmamentTitle", 27, LobbyStyle.TEXT)
	_metadata = _line(inspect, "ArmamentClassification", 15, _accent)
	_preview = Preview.new()
	_preview.name = "ArmamentInspection"
	inspect.add_child(_preview)
	_stats = _line(inspect, "ArmamentStatistics", 15, LobbyStyle.TEXT)
	_description = _line(inspect, "ArmamentDescription", 15, MUTED_INK)
	var operation := _pane(self, 0, true)
	operation.add_child(LobbyStyle.label("CONDIÇÕES DA OFERTA" if _vendor else "COMPONENTES DA RECEITA", 15, _accent, LobbyStyle.FONT_MEDIUM))
	_requirements = _line(operation, "ArmamentRequirements", 17, LobbyStyle.TEXT)
	_state = _line(operation, "ArmamentAvailability", 15, MUTED_INK)
	_notice = _line(operation, "ArmamentNotice", 16, SUCCESS)
	_notice.hide()
	_action = LobbyStyle.button("", _accent, 20)
	_action.custom_minimum_size.y = 46
	_action.pressed.connect(_transact)
	operation.add_child(_action)

	data.inventory.item_added.connect(_on_inventory_change)
	data.inventory.item_removed.connect(_on_inventory_change)
	data.inventory.cleared.connect(_refresh)
	data.data_restored.connect(_refresh)
	if _cards.is_empty():
		_refresh()
	else:
		_select(_cards.keys()[0])


var _group: ButtonGroup
func _selector_group() -> ButtonGroup:
	if _group == null:
		_group = ButtonGroup.new()
	return _group


func get_entry_focus() -> Button:
	return _entry


func get_selected_item() -> StringName:
	return _selected


func _select(id: StringName) -> void:
	if not _cards.has(id):
		return
	_selected = id
	_notice.hide()
	_refresh()


func _on_inventory_change(_id: StringName, _amount: int) -> void:
	_refresh()


func _refresh() -> void:
	var amount := _data.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID)
	_balance.text = "%03d  FRAGMENTOS IÔNICOS" % amount
	for id: StringName in _cards:
		var button := _cards[id] as Button
		var item := _data.catalog.get_item(id)
		var owned := _data.inventory.has_item(id)
		button.text = "%s   ·   %s" % [item.display_name, "NA COLEÇÃO" if owned else str(_cost(id))]
		button.set_pressed_no_signal(id == _selected)
	var selected_item := _data.catalog.get_item(_selected)
	var weapon := _definition(_selected)
	_action.name = ("%s_%s" % ["Buy" if _vendor else "Synthesize", _selected])
	if selected_item == null or weapon == null:
		_name_label.text = "Sem arma em inspeção"
		_action.text = "Indisponível"
		_action.disabled = true
		return
	_name_label.text = selected_item.display_name
	var rarity := _data.catalog.get_rarity(selected_item.rarity)
	_metadata.text = "%s  /  %s" % [(rarity.display_name if rarity != null else String(selected_item.rarity)).to_upper(), LoadoutSlots.get_display_name(selected_item.slot).to_upper()]
	_metadata.add_theme_color_override(&"font_color", _data.catalog.get_rarity_color(selected_item.rarity))
	_preview.show_weapon(weapon, selected_item)
	_stats.text = "%.0f DANO   ·   %.1f m ALCANCE" % [weapon.damage, weapon.melee_reach_meters] if weapon.is_melee() else "%.0f DANO   ·   %.0f RPM   ·   %d CARREGADOR" % [weapon.damage, weapon.fire_rate_rpm, weapon.magazine_size]
	_description.text = selected_item.description
	var cost := _cost(_selected)
	_requirements.text = ("Preço: %d fragmentos iônicos   /   saldo: %d" if _vendor else "Entrada: fragmentos iônicos  %d / %d  ·  saída: 1 arma") % ([cost, amount] if _vendor else [amount, cost])
	var result := _result(_selected)
	_state.text = _status(result, maxi(0, cost - amount))
	_action.text = ("%s  ·  %d IÔN." % ["Comprar" if _vendor else "Sintetizar", cost]) if result == Inventory.ExchangeResult.OK else "Aquisição indisponível"
	var restore_focus := _action.has_focus() and result != Inventory.ExchangeResult.OK
	_action.disabled = result != Inventory.ExchangeResult.OK
	if restore_focus and _cards.has(_selected):
		(_cards[_selected] as Button).grab_focus.call_deferred()


func _transact() -> void:
	var result := _data.buy_weapon_from_vendor(_selected) if _vendor else _data.synthesize_weapon(_selected)
	_refresh()
	_notice.text = "Arma entregue ao inventário." if result == Inventory.ExchangeResult.OK else _state.text
	_notice.visible = true


func _cost(id: StringName) -> int:
	return _data.get_weapon_vendor_cost(id) if _vendor else _data.get_synthesis_cost(id)


func _result(id: StringName) -> Inventory.ExchangeResult:
	return _data.get_weapon_vendor_result(id) if _vendor else _data.get_synthesis_result(id)


func _definition(id: StringName) -> WeaponDefinition:
	var item := _data.catalog.get_item(id)
	if item == null:
		return null
	return DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition


func _status(result: Inventory.ExchangeResult, missing: int) -> String:
	match result:
		Inventory.ExchangeResult.OK:
			return "Pronta para retirada no balcão de Brann-7." if _vendor else "Matriz calibrada. Componentes suficientes."
		Inventory.ExchangeResult.EXISTING_ITEM:
			return "Já está na sua coleção."
		Inventory.ExchangeResult.INSUFFICIENT_MATERIALS:
			return "Faltam %d fragmentos iônicos." % missing
		Inventory.ExchangeResult.NO_CAPACITY:
			return "Inventário cheio. Libere um espaço para a arma."
	return "Fora de catálogo."


func _pane(parent: Control, width: int, expand: bool) -> VBoxContainer:
	var plate := PanelContainer.new()
	plate.custom_minimum_size.x = width
	if expand:
		plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(Color(_accent, 0.64), true, 12, 8))
	parent.add_child(plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 5)
	plate.add_child(column)
	return column


func _line(parent: Control, key: String, font_size: int, tint: Color) -> Label:
	var label := LobbyStyle.label("", font_size, tint)
	label.name = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label
