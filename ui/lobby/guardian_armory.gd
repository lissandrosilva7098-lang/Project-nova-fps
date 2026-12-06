extends VBoxContainer
## Uma bancada para pesquisar o arsenal e agir sobre o inventário existente.

const Preview = preload("res://ui/lobby/weapon_workbench_preview.gd")
const POSITIVE := Color(0.54, 0.92, 0.68)
const NEGATIVE := Color(1.0, 0.63, 0.58)
const TYPES := ["Todos", "Armas", "Armaduras", "Materiais", "Recursos", "Especiais"]
enum Filter { ALL, WEAPON, ARMOR, MATERIAL, RESOURCE, SPECIAL }

var _data: PlayerDataService
var _inventory_only := false
var _filter_type := Filter.ALL
var _filter_rarity: StringName
var _rarity_ids: Array[StringName] = [&""]
var _selected: StringName
var _list: VBoxContainer
var _details: VBoxContainer
var _detail_content: VBoxContainer
var _status: Label
var _count: Label
var _preview: Preview
var _category: Button
var _rarity: Button
var _dirty := false
var _selected_buttons: Dictionary = {}


func setup(owner_data: PlayerDataService, inventory_only: bool) -> void:
	_data = owner_data
	_inventory_only = inventory_only
	name = "InventoryWorkbench" if _inventory_only else "ArsenalWorkbench"
	add_theme_constant_override(&"separation", 10)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override(&"separation", 10)
	add_child(filters)
	if _inventory_only:
		_category = LobbyStyle.button("Categoria: Todos", LobbyStyle.ICE, 16)
		_category.name = "CycleInventoryCategory"
		_category.pressed.connect(_next_category)
		filters.add_child(_category)
	_rarity_ids.append_array(_data.catalog.get_rarity_ids())
	_rarity = LobbyStyle.button("Raridade: Todas", LobbyStyle.ICE, 16)
	_rarity.name = "CycleItemRarity"
	_rarity.pressed.connect(_next_rarity)
	filters.add_child(_rarity)
	_count = LobbyStyle.label("", 15, LobbyStyle.MUTED)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	filters.add_child(_count)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	add_child(row)
	var browser := VBoxContainer.new()
	browser.custom_minimum_size.x = 274
	browser.add_child(LobbyStyle.label("CATÁLOGO // EQUIPAMENTO" if not _inventory_only else "REGISTRO // POSSE", 15, LobbyStyle.GOLD, LobbyStyle.FONT_MEDIUM))
	row.add_child(browser)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 6)
	browser.add_child(_list)
	var inspect := PanelContainer.new()
	inspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspect.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(LobbyStyle.ICE, true, 14.0, 12.0))
	row.add_child(inspect)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override(&"separation", 7)
	inspect.add_child(_details)
	_preview = Preview.new()
	_details.add_child(_preview)
	_detail_content = VBoxContainer.new()
	_detail_content.add_theme_constant_override(&"separation", 6)
	_details.add_child(_detail_content)
	_status = _wrap_label("", 15, LobbyStyle.ICE)
	_details.add_child(_status)
	_data.loadout.equipped_changed.connect(_on_data_changed)
	_data.inventory.item_added.connect(_on_data_changed)
	_data.inventory.item_removed.connect(_on_data_changed)
	_data.inventory.cleared.connect(_defer_refresh)
	_refresh()


func get_entry_focus() -> Control:
	return _category if _category != null else _rarity


func _next_category() -> void:
	_filter_type = ((_filter_type + 1) % TYPES.size()) as Filter
	_category.text = "Categoria: %s" % TYPES[_filter_type]
	_status.text = ""
	_refresh()


func _next_rarity() -> void:
	var next := (_rarity_ids.find(_filter_rarity) + 1) % _rarity_ids.size()
	_filter_rarity = _rarity_ids[next]
	var rarity := _data.catalog.get_rarity(_filter_rarity)
	_rarity.text = "Raridade: %s" % (rarity.display_name if rarity != null else "Todas")
	_status.text = ""
	_refresh()


func _on_data_changed(_id: StringName, _value: Variant) -> void:
	_defer_refresh()


func _defer_refresh() -> void:
	if not _dirty:
		_dirty = true
		_refresh.call_deferred()


func _refresh() -> void:
	_dirty = false
	var focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var focus_name: StringName = focus.name if focus != null and is_ancestor_of(focus) else &""
	var ids := _data.inventory.get_item_ids() if _inventory_only else _data.catalog.get_item_ids()
	var displayed: Array[ItemDefinition] = []
	for id: StringName in ids:
		var item := _data.catalog.get_item(id)
		if item == null:
			continue
		if not _inventory_only and _definition(item) == null and item.inspection_scene_path.is_empty():
			continue
		if _filter_rarity != &"" and _filter_rarity != item.rarity:
			continue
		if not matches_category(item, _filter_type):
			continue
		displayed.append(item)
	displayed.sort_custom(func(a: ItemDefinition, b: ItemDefinition) -> bool:
		var equipped_a := _data.loadout.is_equipped(a.id)
		var equipped_b := _data.loadout.is_equipped(b.id)
		return equipped_a if equipped_a != equipped_b else a.display_name.naturalnocasecmp_to(b.display_name) < 0
	)
	_count.text = "%d / %d espaços  ·  %d resultados" % [_data.inventory.get_entry_count(), _data.inventory.capacity, displayed.size()] \
		if _inventory_only else "%d armas registradas" % displayed.size()
	var selected_is_shown := false
	for item: ItemDefinition in displayed:
		if item.id == _selected:
			selected_is_shown = true
			break
	if not selected_is_shown:
		_selected = displayed[0].id if not displayed.is_empty() else &""
	_remove_contents(_list)
	_selected_buttons.clear()
	for item: ItemDefinition in displayed:
		var tint := _data.catalog.get_rarity_color(item.rarity)
		var status := "  ·  EQUIPADO" if _data.loadout.is_equipped(item.id) else ""
		if _inventory_only:
			status = "  x%d%s" % [_data.inventory.get_amount(item.id), status]
		var button := LobbyStyle.button(item.display_name + status, tint, 15)
		button.name = "Inspect_%s" % item.id
		button.custom_minimum_size.y = 44
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.toggle_mode = true
		button.set_pressed_no_signal(item.id == _selected)
		button.pressed.connect(_pick.bind(item.id))
		_list.add_child(button)
		_selected_buttons[item.id] = button
	if displayed.is_empty():
		_list.add_child(_wrap_label("Nada encontrado com estes filtros.", 16, LobbyStyle.MUTED))
	_select_details()
	if focus_name != &"" and (focus == null or focus.is_queued_for_deletion() or not focus.is_inside_tree()):
		var replacement := find_child(focus_name, true, false) as Control
		if replacement == null or (replacement is BaseButton and replacement.disabled):
			replacement = _selected_buttons.get(_selected, get_entry_focus()) as Control
		if replacement != null:
			replacement.grab_focus.call_deferred()


func _pick(id: StringName) -> void:
	_selected = id
	_status.text = ""
	for key: StringName in _selected_buttons:
		(_selected_buttons[key] as Button).set_pressed_no_signal(key == id)
	_select_details()


func _select_details() -> void:
	_remove_contents(_detail_content)
	var item := _data.catalog.get_item(_selected)
	var weapon := _definition(item)
	var inspection_only := item != null and weapon == null and not item.inspection_scene_path.is_empty()
	_preview.visible = not _inventory_only or weapon != null or inspection_only
	_preview.show_weapon(weapon, item)
	if item == null:
		_detail_content.add_child(_wrap_label("Nenhum item para inspecionar", 23, LobbyStyle.TEXT))
		return
	var rarity := _data.catalog.get_rarity(item.rarity)
	var title := _wrap_label(item.display_name, 26, LobbyStyle.TEXT)
	title.name = "SelectedItemTitle"
	_detail_content.add_child(title)
	_detail_content.add_child(_wrap_label("%s  /  %s%s" % [
		rarity.display_name if rarity != null else String(item.rarity).capitalize(),
		category_name(item, weapon),
		"  /  Nível mínimo %d" % item.required_level if item.is_equippable() else "",
	], 15, _data.catalog.get_rarity_color(item.rarity)))
	if not item.description.is_empty():
		_detail_content.add_child(_wrap_label(item.description, 16, LobbyStyle.MUTED))
	if weapon != null:
		_build_comparison(item, weapon)
	elif inspection_only:
		_add_head("INSPEÇÃO VISUAL")
		_detail_content.add_child(_wrap_label("Modelo 3D disponível; combate ainda não implementado.", 15, LobbyStyle.MUTED))
	elif item.is_armor():
		_add_head("ATRIBUTOS DA PEÇA")
		for stat: StringName in EquipmentStats.ALL:
			var points := item.get_stat_points(stat)
			if points > 0:
				_detail_content.add_child(_wrap_label("%s  +%d" % [EquipmentStats.get_display_name(stat), points], 15, LobbyStyle.ICE))
	if item.is_equippable():
		_add_equip(item)
	else:
		_detail_content.add_child(_wrap_label("Em estoque: %d" % _data.inventory.get_amount(item.id), 17, LobbyStyle.ICE))


func _add_head(line: String) -> void:
	_detail_content.add_child(_wrap_label(line, 15, LobbyStyle.GOLD))


func _build_comparison(item: ItemDefinition, weapon: WeaponDefinition) -> void:
	var current := _data.loadout.get_equipped_item(item.slot)
	var against := _definition(current) if current != null and current.id != item.id else null
	_add_head("COMPARAÇÃO // MESMO ESPAÇO")
	var summary := "Atualmente equipada" if current != null and current.id == item.id else "Espaço sem arma equipada"
	if against != null:
		summary = "Em uso: %s" % current.display_name
	_detail_content.add_child(_wrap_label(summary, 16, LobbyStyle.MUTED))
	for metric: Dictionary in stat_rows(weapon, against):
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		var title := LobbyStyle.label(metric["label"], 15, LobbyStyle.MUTED)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		row.add_child(LobbyStyle.label(metric["value"], 16))
		var marker := ""
		if metric["tint"] == POSITIVE:
			marker = "↑ "
		elif metric["tint"] == NEGATIVE:
			marker = "↓ "
		var delta := LobbyStyle.label(marker + str(metric["delta"]), 15, metric["tint"])
		delta.custom_minimum_size.x = 84
		delta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(delta)
		_detail_content.add_child(row)
	_add_head("VANTAGENS E MODIFICAÇÕES")
	var mode := "Golpe corpo a corpo · sem munição" if weapon.is_melee() else (
		"Fogo automático" if weapon.fire_mode == WeaponDefinition.FireMode.FULL_AUTO else "Um tiro por acionamento")
	if weapon.pellets > 1:
		mode += " · %d projéteis por disparo" % weapon.pellets
	_detail_content.add_child(_wrap_label(mode + "\nSem sistema de mods nesta versão.", 14, LobbyStyle.MUTED))


func _add_equip(item: ItemDefinition) -> void:
	var equip := LobbyStyle.button("Equipar", LobbyStyle.GOLD, 17)
	equip.name = "EquipInspectedItem"
	equip.custom_minimum_size.y = 46
	var check := _data.loadout.check_equip(item.slot, item.id)
	if _data.loadout.is_equipped(item.id):
		equip.text = "Equipada" if item.is_weapon() else "Equipado"
		equip.disabled = true
	elif check != Loadout.Result.OK:
		equip.text = "Requer Síntese no Farol" if check == Loadout.Result.NOT_OWNED and _data.get_synthesis_cost(item.id) > 0 \
			else Loadout.result_to_text(check).capitalize()
		equip.disabled = true
	equip.pressed.connect(_equip.bind(item))
	_detail_content.add_child(equip)


func _equip(item: ItemDefinition) -> void:
	var result := _data.equip_item(item.id)
	if result == Loadout.Result.OK:
		_status.text = "%s: equipamento atualizado." % item.display_name
		GameManager.save_progress()
	else:
		_status.text = Loadout.result_to_text(result).capitalize()
	_defer_refresh()


static func _definition(item: ItemDefinition) -> WeaponDefinition:
	if item == null or not item.is_weapon():
		return null
	return DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition


static func matches_category(item: ItemDefinition, filter: Filter) -> bool:
	match filter:
		Filter.WEAPON:
			return item.is_weapon()
		Filter.ARMOR:
			return item.is_armor()
		Filter.MATERIAL:
			return not item.is_equippable() and not _is_currency(item) and item.is_stackable()
		Filter.RESOURCE:
			return not item.is_equippable() and _is_currency(item)
		Filter.SPECIAL:
			return not item.is_equippable() and not _is_currency(item) and not item.is_stackable()
	return true


static func _is_currency(item: ItemDefinition) -> bool:
	return item.id == &"nova_crystal" or item.has_tag(&"currency")


static func category_name(item: ItemDefinition, weapon: WeaponDefinition) -> String:
	if weapon != null:
		return ["Pistola", "Fuzil automático", "Fuzil de pulso", "Espingarda", "Fuzil de precisão", "Corpo a corpo"][weapon.weapon_category]
	if item.is_weapon() and item.slot == LoadoutSlots.GLAIVE:
		return "Arma de haste"
	if item.is_armor():
		return LoadoutSlots.get_display_name(item.slot)
	if matches_category(item, Filter.RESOURCE):
		return "Recurso"
	if matches_category(item, Filter.SPECIAL):
		return "Especial"
	return "Material"


static func stat_rows(weapon: WeaponDefinition, against: WeaponDefinition) -> Array[Dictionary]:
	var comparable := against != null and against.is_melee() == weapon.is_melee()
	var rows: Array[Dictionary] = [
		_metric("Dano por golpe" if weapon.is_melee() else "Dano por disparo", weapon.damage * weapon.pellets,
			against.damage * against.pellets if comparable else null, "%.0f", true),
		_metric("Cadência", weapon.fire_rate_rpm, against.fire_rate_rpm if comparable else null,
			"%.0f golpes/min" if weapon.is_melee() else "%.0f disp./min", true),
	]
	if weapon.is_melee():
		rows.append(_metric("Alcance", weapon.melee_reach_meters, against.melee_reach_meters if comparable else null, "%.2f m", true))
		return rows
	rows.append(_metric("Precisão · dispersão", weapon.spread_degrees, against.spread_degrees if comparable else null, "%.2f°", false))
	rows.append(_metric("Alcance", weapon.range_meters, against.range_meters if comparable else null, "%.0f m", true))
	rows.append({"label": "Estabilidade", "value": "Recuo visual comum", "delta": "—", "tint": LobbyStyle.MUTED})
	rows.append(_metric("Carregador", float(weapon.magazine_size), float(against.magazine_size) if comparable else null, "%.0f", true))
	rows.append(_metric("Recarga", weapon.reload_seconds, against.reload_seconds if comparable else null, "%.2f s", false))
	return rows


static func _metric(label_text: String, value: float, other: Variant, format: String, higher_is_better: bool) -> Dictionary:
	var shown := "—"
	var tint := LobbyStyle.MUTED
	if other != null:
		var diff := value - float(other)
		shown = "%+.2f" % diff if not is_zero_approx(diff) else "="
		if not is_zero_approx(diff):
			tint = POSITIVE if (diff > 0.0) == higher_is_better else NEGATIVE
	return {"label": label_text, "value": format % value, "delta": shown, "tint": tint}


static func _remove_contents(container: Control) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


static func _wrap_label(line: String, font_size: int, tint: Color = LobbyStyle.TEXT) -> Label:
	var label := LobbyStyle.label(line, font_size, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
