extends VBoxContainer
## Interfaces do Farol e do Intendente, sob a mesma moldura modal do Bastião.
const ProductPhoto := preload("res://ui/lobby/armament_product_photo.gd")
const ICE := Color("#b9dcd7")
const AMBER := Color("#e8c78f")
const SUCCESS := Color(0.68, 0.95, 0.75)
const MUTED_INK := Color("#bfbbb1")

var _data: PlayerDataService
var _vendor: bool
var _accent: Color
var _selected: StringName
var _cards: Dictionary = {}
var _balance: Label
var _state: Label
var _requirements: Label
var _meter: ProgressBar
var _name_label: Label
var _metadata: Label
var _description: Label
var _stats: Label
var _notice: Label
var _preview: ProductPhoto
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
	var identifier := LobbyStyle.label("INTENDÊNCIA    /    ESTOQUE LOCAL" if _vendor else "FAROL    /    MATRIZES REGISTRADAS", 13, _accent, LobbyStyle.FONT_MEDIUM)
	identifier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_child(identifier)
	_balance = LobbyStyle.label("", 15, _accent, LobbyStyle.FONT_MEDIUM)
	_balance.name = "ArmamentBalance"
	strip.add_child(_balance)

	var deck := HBoxContainer.new()
	deck.add_theme_constant_override(&"separation", 22)
	add_child(deck)
	var offers := _pane(deck, 226, false)
	_section_label(offers, "OFERTAS DISPONÍVEIS" if _vendor else "SELECIONAR RECEITA")
	# Ao focar uma receita abaixo da dobra, só a lista se desloca.
	# O título, a fotografia e a compra permanecem no mesmo lugar.
	var scroller := ScrollContainer.new()
	scroller.name = "ArmamentSelectionScroll"
	scroller.follow_focus = true
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.custom_minimum_size.y = 282.0
	offers.add_child(scroller)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 6)
	scroller.add_child(list)
	var ids := data.get_weapon_vendor_stock() if _vendor else data.get_synthesis_recipe_ids()
	for id: StringName in ids:
		var weapon := _definition(id)
		var item := data.catalog.get_item(id)
		if item == null or weapon == null:
			continue
		var button := LobbyStyle.button("", _accent, 15)
		LobbyStyle.style_arsenal_button(button, _accent, true)
		button.name = "SelectOffer_%s" % id if _vendor else "SelectRecipe_%s" % id
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 44
		button.toggle_mode = true
		button.button_group = _selector_group()
		button.pressed.connect(_select.bind(id))
		_cards[id] = button
		list.add_child(button)
		if _entry == null:
			_entry = button
	if _entry == null:
		list.add_child(LobbyStyle.label("Nenhuma arma disponível.", 16, MUTED_INK))

	var inspect := _pane(deck, 300, true)
	_section_label(inspect, "MODELO EM EXPOSIÇÃO" if _vendor else "PEÇA RESULTANTE")
	_name_label = _line(inspect, "ArmamentTitle", 29, LobbyStyle.TEXT)
	_name_label.add_theme_font_override(&"font", LobbyStyle.FONT_LIGHT)
	_metadata = _line(inspect, "ArmamentClassification", 13, _accent)
	_preview = ProductPhoto.new()
	_preview.name = "ArmamentInspection"
	inspect.add_child(_preview)
	_stats = _line(inspect, "ArmamentStatistics", 14, LobbyStyle.TEXT)

	var operation := _pane(deck, 250, false)
	_section_label(operation, "PEDIDO DE RETIRADA" if _vendor else "CICLO DE FABRICAÇÃO")
	_description = _line(operation, "ArmamentDescription", 14, MUTED_INK)
	_description.custom_minimum_size.y = 48
	_requirements = _line(operation, "ArmamentRequirements", 17, LobbyStyle.TEXT)
	_meter = ProgressBar.new()
	_meter.name = "ArmamentMaterialsMeter"
	_meter.show_percentage = false
	_meter.custom_minimum_size.y = 4
	_meter.visible = not _vendor
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(_accent, 0.15)
	_meter.add_theme_stylebox_override(&"background", rail)
	var fill := StyleBoxFlat.new()
	fill.bg_color = _accent
	_meter.add_theme_stylebox_override(&"fill", fill)
	operation.add_child(_meter)
	_state = _line(operation, "ArmamentAvailability", 15, MUTED_INK)
	_state.custom_minimum_size.y = 35
	_action = LobbyStyle.button("", _accent, 18)
	LobbyStyle.style_arsenal_button(_action, _accent, true)
	_action.custom_minimum_size.y = 46
	_action.pressed.connect(_transact)
	operation.add_child(_action)
	_wire_focus()
	_notice = _line(operation, "ArmamentNotice", 14, SUCCESS)
	_notice.hide()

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


func _wire_focus() -> void:
	var order := _cards.values()
	for i in order.size():
		var card := order[i] as Button
		card.focus_neighbor_top = card.get_path_to(order[maxi(0, i - 1)])
		card.focus_neighbor_bottom = card.get_path_to(order[mini(order.size() - 1, i + 1)])
		card.focus_neighbor_right = card.get_path_to(_action)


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
		button.text = "%s   ·   %s" % [item.display_name, "Obtida" if owned else "%d iôn." % _cost(id)]
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = "%s • %s" % [item.display_name, "Na coleção" if owned else "%d fragmentos iônicos" % _cost(id)]
		button.set_pressed_no_signal(id == _selected)
	var selected_item := _data.catalog.get_item(_selected)
	var weapon := _definition(_selected)
	_action.name = ("%s_%s" % ["Buy" if _vendor else "Synthesize", _selected])
	if selected_item == null or weapon == null:
		_name_label.text = "Sem arma em inspeção"
		_preview.show_weapon(&"")
		_action.text = "Indisponível"
		_action.disabled = true
		return
	_name_label.text = selected_item.display_name
	var rarity := _data.catalog.get_rarity(selected_item.rarity)
	_metadata.text = "%s  /  %s" % [(rarity.display_name if rarity != null else String(selected_item.rarity)).to_upper(), LoadoutSlots.get_display_name(selected_item.slot).to_upper()]
	_metadata.add_theme_color_override(&"font_color", _data.catalog.get_rarity_color(selected_item.rarity))
	_preview.show_weapon(weapon.id)
	_stats.text = "%.0f DANO   ·   %.1f m ALCANCE" % [weapon.damage, weapon.melee_reach_meters] if weapon.is_melee() else "%.0f DANO   ·   %.0f RPM   ·   %d CARREGADOR" % [weapon.damage, weapon.fire_rate_rpm, weapon.magazine_size]
	_description.text = selected_item.description
	var cost := _cost(_selected)
	_requirements.text = ("Preço: %d fragmentos iônicos\nSaldo: %d" if _vendor else "Fragmentos iônicos   %d / %d\nResultado: 1 arma") % ([cost, amount] if _vendor else [amount, cost])
	_meter.max_value = maxf(1.0, float(cost))
	_meter.value = mini(amount, cost)
	var result := _result(_selected)
	_state.text = _status(result, maxi(0, cost - amount))
	_state.add_theme_color_override(&"font_color", SUCCESS if result == Inventory.ExchangeResult.OK else MUTED_INK)
	_action.text = ("%s  ·  %d IÔN." % ["Comprar" if _vendor else "Sintetizar", cost]) if result == Inventory.ExchangeResult.OK else "Aquisição indisponível"
	var restore_focus := _action.has_focus() and result != Inventory.ExchangeResult.OK
	_action.disabled = result != Inventory.ExchangeResult.OK
	if _cards.has(_selected):
		_action.focus_neighbor_left = _action.get_path_to(_cards[_selected])
	if restore_focus and _cards.has(_selected):
		(_cards[_selected] as Button).grab_focus.call_deferred()


func _transact() -> void:
	var result := _data.buy_weapon_from_vendor(_selected) if _vendor else _data.synthesize_weapon(_selected)
	_refresh()
	if result == Inventory.ExchangeResult.OK:
		_notice.text = "Arma entregue ao inventário." if _vendor else "Síntese concluída. Arma no inventário."
	else:
		_notice.text = _state.text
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
			return "Falta 1 fragmento iônico." if missing == 1 else "Faltam %d fragmentos iônicos." % missing
		Inventory.ExchangeResult.NO_CAPACITY:
			return "Inventário cheio. Libere um espaço para a arma."
	return "Fora de catálogo."


func _pane(parent: Control, width: int, expand: bool) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = width
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL if expand else Control.SIZE_FILL
	column.add_theme_constant_override(&"separation", 6)
	parent.add_child(column)
	return column


func _section_label(parent: Control, heading: String) -> void:
	var caption := LobbyStyle.label(heading, 12, _accent, LobbyStyle.FONT_MEDIUM)
	parent.add_child(caption)
	var hairline := ColorRect.new()
	hairline.color = Color(_accent, 0.32)
	hairline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hairline.custom_minimum_size.y = 1.0
	parent.add_child(hairline)


func _line(parent: Control, key: String, font_size: int, tint: Color) -> Label:
	var label := LobbyStyle.label("", font_size, tint)
	label.name = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

