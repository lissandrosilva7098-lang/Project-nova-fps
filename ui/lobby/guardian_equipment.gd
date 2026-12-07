extends VBoxContainer
## Configurações reais do NOVA. O inventário e o Loadout são a única fonte de verdade.

const Armory = preload("res://ui/lobby/guardian_armory.gd")
const Showroom = preload("res://ui/lobby/arsenal_display.gd")
const VEIL := preload("res://assets/ui/mobile/button_veil_crystal.svg")
const MUTED_METAL := Color("#b4b0a8")
const SEC := Color("#e3dfd5")
const BRASS := Color("#dfc197")
const FAINT := Color("#546878")

var data: PlayerDataService
var pickers := {}
var _cards := {}
var _names := {}
var _rarity_lines := {}
var _build_choices: Array[Button] = []
var _slot := LoadoutSlots.KINETIC
var _candidate: StringName
var _build_index := 0
var _stored: Label
var _save_button: Button
var _apply_button: Button
var _equip_button: Button
var _status: Label
var _power_choice: OptionButton
var _inspection_title: Label
var _inspection_subtitle: Label
var _description: Label
var _detail: GridContainer
var _showroom: Showroom
var _rarity_button: Button
var _rarity_index := 0
const RARITY_FILTER_NAMES := ["Todas", "Comum", "Épico", "Lendário"]
const RARITY_FILTER_IDS := [&"", &"common", &"epic", &"legendary"]
var _refresh_waiting := false


func setup(owner_data: PlayerDataService) -> void:
	data = owner_data
	name = "BuildLoadout"
	add_theme_constant_override(&"separation", 8)
	var roster := HBoxContainer.new()
	roster.add_theme_constant_override(&"separation", 12)
	add_child(roster)
	var weapons := _column(roster, "EQUIPAMENTO", "WeaponLoadoutColumn")
	weapons.custom_minimum_size.x = 223
	weapons.size_flags_horizontal = Control.SIZE_FILL
	_add_power_picker(weapons)
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		_add_slot(weapons, slot)
	_add_badge(weapons, "ÓCULO", "Companheiro", null, SEC)
	var armatures := _column(roster, "", "EquippedShowroom")
	armatures.custom_minimum_size.x = 295
	_showroom = Showroom.new()
	_showroom.name = "EquippedWeaponDisplay"
	armatures.add_child(_showroom)
	var inspection := _column(roster, "INSPEÇÃO", "WeaponBuildInspection")
	inspection.custom_minimum_size.x = 270
	inspection.size_flags_horizontal = Control.SIZE_FILL
	_build_inspector(inspection)
	_build_controls()
	add_child(_stored)
	_status = _wrap("", 15, SEC)
	add_child(_status)
	data.loadout.equipped_changed.connect(_schedule_refresh)
	data.inventory.item_added.connect(_schedule_refresh)
	data.inventory.item_removed.connect(_schedule_refresh)
	data.inventory.cleared.connect(_schedule_refresh)
	_refresh()
	_select_slot(LoadoutSlots.KINETIC, false)


func get_entry_focus() -> Control:
	return _cards[LoadoutSlots.KINETIC] as Control


func _column(parent: HBoxContainer, title: String, node_name: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = node_name
	col.custom_minimum_size.x = 203
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 5)
	parent.add_child(col)
	if not title.is_empty():
		col.add_child(LobbyStyle.label(title, 12, Color("#d5d0c6"), LobbyStyle.FONT_MEDIUM))
	return col


func _add_power_picker(col: VBoxContainer) -> void:
	col.add_child(LobbyStyle.label("PODER EQUIPADO", 12, Color("#d5d0c6")))
	_power_choice = OptionButton.new()
	_power_choice.name = "EquippedPower"
	for index in NovaPower.IDS.size():
		var suffix := " · Super" if index in [0, 3] else ""
		_power_choice.add_item(NovaPower.NAMES[index] + suffix)
		_power_choice.set_item_tooltip(index, NovaPower.DETAILS[index])
	_power_choice.custom_minimum_size.y = 42
	col.add_child(_power_choice)
	_power_choice.item_selected.connect(_select_power)
	data.loadout.power_changed.connect(_refresh_power_choice)
	_refresh_power_choice(data.loadout.equipped_power)


func _select_power(index: int) -> void:
	data.loadout.equip_power(NovaPower.IDS[index])
	GameManager.save_progress()
	_status.text = NovaPower.DETAILS[index]


func _refresh_power_choice(power: StringName) -> void:
	var index := NovaPower.IDS.find(power)
	_power_choice.select(index)
	_power_choice.tooltip_text = NovaPower.DETAILS[index]


func _add_badge(col: VBoxContainer, title: String, subtitle: String, texture: Texture2D, tint: Color) -> void:
	var panel := PanelContainer.new()
	var empty := StyleBoxEmpty.new()
	panel.add_theme_stylebox_override(&"panel", empty)
	panel.custom_minimum_size.y = 64 if texture != null else 42
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 7)
	panel.add_child(row)
	if texture != null:
		var badge := TextureRect.new()
		badge.texture = texture
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.custom_minimum_size = Vector2(62, 62)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(badge)
		var eye := LobbyIcon.new()
		eye.icon = LobbyIcon.VEIL
		eye.tint = Color("#eae3ff")
		eye.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		badge.add_child(eye)
	else:
		var glyph := LobbyIcon.new()
		glyph.icon = LobbyIcon.COMPANION
		glyph.tint = tint
		row.add_child(glyph)
	var stack := VBoxContainer.new()
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(stack)
	stack.add_child(LobbyStyle.label(title, 12, tint, LobbyStyle.FONT_MEDIUM))
	stack.add_child(LobbyStyle.label(subtitle, 15, LobbyStyle.TEXT))
	

func _build_controls() -> void:
	var controls := HBoxContainer.new()
	controls.name = "BuildControls"
	controls.add_child(LobbyStyle.label("BUILDS", 12, SEC, LobbyStyle.FONT_MEDIUM))
	controls.add_theme_constant_override(&"separation", 6)
	add_child(controls)
	for i in Loadout.BUILD_COUNT:
		var choice := LobbyStyle.button("", SEC, 14)
		LobbyStyle.style_arsenal_button(choice, BRASS)
		choice.name = "SelectBuild%d" % (i + 1)
		choice.custom_minimum_size = Vector2(86, 36)
		choice.size_flags_horizontal = Control.SIZE_FILL
		choice.toggle_mode = true
		choice.pressed.connect(_select_build.bind(i))
		controls.add_child(choice)
		_build_choices.append(choice)
	_save_button = LobbyStyle.button("Salvar build de armas", LobbyStyle.ICE, 15)
	LobbyStyle.style_arsenal_button(_save_button, SEC)
	_save_button.name = "SaveEquipmentBuild"
	_save_button.custom_minimum_size.y = 36
	_save_button.pressed.connect(_save_build)
	controls.add_child(_save_button)
	_apply_button = LobbyStyle.button("Aplicar build", BRASS, 15)
	LobbyStyle.style_arsenal_button(_apply_button, BRASS)
	_apply_button.name = "ApplyEquipmentBuild"
	_apply_button.custom_minimum_size.y = 36
	_apply_button.pressed.connect(_apply_build)
	controls.add_child(_apply_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(spacer)
	_stored = _wrap("", 14, MUTED_METAL)
	_stored.name = "BuildEquipmentPreview"


func _add_slot(col: VBoxContainer, slot: StringName) -> void:
	var card := LobbyStyle.button("", SEC, 15)
	card.name = "InspectSlot_%s" % slot
	card.clip_contents = true
	card.custom_minimum_size = Vector2(0, 66)
	card.toggle_mode = true
	card.pressed.connect(_select_slot.bind(slot, true))
	col.add_child(card)
	_cards[slot] = card
	var frame := TextureRect.new()
	frame.name = "RarityTile"
	frame.position = Vector2(3, 3)
	frame.size = Vector2(60, 60)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(frame)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.size = Vector2(56, 52)
	icon.position = Vector2(5, 7)
	icon.rotation_degrees = -13
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 75.0
	stack.offset_top = 10.0
	stack.offset_right = -10.0
	stack.offset_bottom = -2.0
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override(&"separation", -1)
	card.add_child(stack)
	var rarity := LobbyStyle.label("", 11, SEC, LobbyStyle.FONT_MEDIUM)
	rarity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rarity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stack.add_child(rarity)
	_rarity_lines[slot] = rarity
	var item_name := LobbyStyle.label("", 15)
	item_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stack.add_child(item_name)
	_names[slot] = item_name
	_style_slot(card, SEC)


func _build_inspector(section: VBoxContainer) -> void:
	var separator := ColorRect.new()
	separator.color = Color(SEC, 0.24)
	separator.custom_minimum_size.y = 1
	section.add_child(separator)
	_inspection_title = _wrap("", 24, LobbyStyle.TEXT)
	_inspection_title.add_theme_font_override(&"font", LobbyStyle.FONT_LIGHT)
	_inspection_title.name = "BuildInspectionTitle"
	section.add_child(_inspection_title)
	_inspection_subtitle = _wrap("", 13, SEC)
	_inspection_subtitle.name = "BuildInspectionSubtitle"
	section.add_child(_inspection_subtitle)
	_rarity_button = LobbyStyle.button("Raridade: Todas", SEC, 15)
	LobbyStyle.style_arsenal_button(_rarity_button, SEC)
	_rarity_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rarity_button.name = "FilterBuildRarity"
	_rarity_button.custom_minimum_size.y = 42
	_rarity_button.pressed.connect(_cycle_rarity)
	section.add_child(_rarity_button)
	var toolbar := VBoxContainer.new()
	toolbar.add_theme_constant_override(&"separation", 5)
	section.add_child(toolbar)
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		var picker := OptionButton.new()
		LobbyStyle.style_button(picker, SEC, 15)
		LobbyStyle.style_arsenal_button(picker, SEC)
		picker.name = "OwnedChoices_%s" % slot
		picker.custom_minimum_size.y = 46
		picker.fit_to_longest_item = false
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.item_selected.connect(_choose_item.bind(slot))
		picker.hide()
		pickers[slot] = picker
		toolbar.add_child(picker)
	_equip_button = LobbyStyle.button("Equipar arma", BRASS, 16)
	LobbyStyle.style_arsenal_button(_equip_button, BRASS, true)
	_equip_button.name = "EquipBuildCandidate"
	_equip_button.custom_minimum_size = Vector2(162, 46)
	_equip_button.pressed.connect(_equip_candidate)
	toolbar.add_child(_equip_button)
	_description = _wrap("", 14, MUTED_METAL)
	_description.max_lines_visible = 1
	_description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_description.mouse_filter = Control.MOUSE_FILTER_PASS
	_detail = GridContainer.new()
	_detail.columns = 2
	_detail.add_theme_constant_override(&"h_separation", 6)
	_detail.add_theme_constant_override(&"v_separation", 1)
	_detail.name = "BuildInspectionStats"
	section.add_child(_detail)
	section.add_child(_description)


func _refresh() -> void:
	_refresh_waiting = false
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		var item := data.loadout.get_equipped_item(slot)
		var tint := data.catalog.get_rarity_color(item.rarity) if item != null else FAINT
		var rarity := data.catalog.get_rarity(item.rarity) if item != null else null
		var status := _rarity_name(item.rarity, rarity).to_upper() if item != null else "VAZIO"
		var header := _rarity_lines[slot] as Label
		header.text = _slot_name(slot).to_upper()
		_refresh_card_tooltip(slot, item, status)
		header.add_theme_color_override(&"font_color", Color("#d1cbd2"))
		var line := _names[slot] as Label
		line.text = item.display_name if item != null else "Sem arma"
		var card := _cards[slot] as Button
		var weapon := _weapon(item)
		var icon := card.get_node(^"Icon") as TextureRect
		icon.texture = GameplayHud.icon_for(weapon) if weapon != null else null
		(card.get_node(^"RarityTile") as TextureRect).texture = _rarity_tile(tint)
		_style_slot(card, tint)
		_showroom.set_equipped(LoadoutSlots.WEAPON_SLOTS.find(slot), weapon, item, tint)
		_refresh_picker(slot)
	_select_build(_build_index)
	_refresh_inspection()


func _refresh_card_tooltip(slot: StringName, item: ItemDefinition, rarity: String) -> void:
	(_cards[slot] as Button).tooltip_text = "%s · %s" % [_slot_name(slot), rarity] if item == null else "%s · %s · %s" % [_slot_name(slot), item.display_name, rarity]


func _refresh_picker(slot: StringName) -> void:
	var picker := pickers[slot] as OptionButton
	var active := data.loadout.get_equipped(slot)
	var desired := _candidate if slot == _slot and _candidate != &"" else active
	picker.clear()
	var selected := -1
	for item: ItemDefinition in data.catalog.get_items_for_slot(slot):
		if _weapon(item) == null:
			continue
		var rarity := data.catalog.get_rarity(item.rarity)
		var rarity_name := _rarity_name(item.rarity, rarity)
		if _rarity_index != 0 and item.rarity != RARITY_FILTER_IDS[_rarity_index]:
			continue
		var owns := data.inventory.has_item(item.id)
		var synthesis := not owns and data.get_synthesis_cost(item.id) > 0
		if not owns and not synthesis:
			continue
		var result := data.loadout.check_equip(slot, item.id)
		var index := picker.item_count
		var suffix := " · em uso" if active == item.id else ""
		if synthesis:
			suffix = " · Síntese"
		elif result == Loadout.Result.LEVEL_TOO_LOW:
			suffix = " · nível %d" % item.required_level
		picker.add_item("%s · %s%s" % [item.display_name, rarity_name, suffix], -1)
		picker.set_item_metadata(index, item.id)
		picker.set_item_disabled(index, result != Loadout.Result.OK)
		if item.id == desired:
			selected = index
	if picker.item_count == 0:
		picker.add_item("Nenhuma arma com este filtro")
		picker.disabled = true
		if slot == _slot:
			_candidate = &""
		return
	picker.disabled = true
	for i in picker.item_count:
		if not picker.is_item_disabled(i):
			picker.disabled = false
			if selected < 0:
				selected = i
			break
	picker.select(selected)
	if slot == _slot:
		_candidate = StringName(picker.get_item_metadata(selected)) if selected >= 0 else &""


func _select_slot(slot: StringName, focus_picker: bool) -> void:
	_slot = slot
	_candidate = data.loadout.get_equipped(slot)
	_showroom.highlight(LoadoutSlots.WEAPON_SLOTS.find(slot))
	for key: StringName in LoadoutSlots.WEAPON_SLOTS:
		(_cards[key] as Button).set_pressed_no_signal(key == slot)
		(pickers[key] as OptionButton).visible = key == slot
	_refresh_picker(slot)
	_refresh_inspection()
	if focus_picker and InputService.current_scheme != InputService.Scheme.TOUCH:
		var picker := pickers[slot] as OptionButton
		if not picker.disabled:
			picker.grab_focus.call_deferred()


func _cycle_rarity() -> void:
	_rarity_index = (_rarity_index + 1) % RARITY_FILTER_NAMES.size()
	_rarity_button.text = "Raridade: %s" % RARITY_FILTER_NAMES[_rarity_index]
	_refresh_picker(_slot)
	_refresh_inspection()


func _choose_item(index: int, slot: StringName) -> void:
	if slot != _slot:
		return
	var picker := pickers[slot] as OptionButton
	if index < 0 or index >= picker.item_count:
		return
	var selected: Variant = picker.get_item_metadata(index)
	if selected is StringName:
		_candidate = selected
		_refresh_inspection()


func _refresh_inspection() -> void:
	var item := data.catalog.get_item(_candidate)
	var equipped := data.loadout.get_equipped_item(_slot)
	_inspection_title.text = item.display_name if item != null else "Espaço sem arma"
	_inspection_subtitle.text = _slot_name(_slot).to_upper()
	_description.text = item.description if item != null else "Selecione uma arma para inspecionar ou equipar."
	_description.tooltip_text = _description.text
	for child: Node in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	_equip_button.disabled = true
	_equip_button.text = "Indisponível"
	if item != null:
		var rarity := data.catalog.get_rarity(item.rarity)
		if rarity != null:
			_inspection_subtitle.text += "  /  %s%s" % [_rarity_name(item.rarity, rarity).to_upper(),
				"  /  NV %d" % item.required_level if item.required_level > 1 else ""]
		var result := data.loadout.check_equip(item.slot, item.id)
		if item == equipped:
			_equip_button.text = "Em uso"
		elif result == Loadout.Result.OK:
			_equip_button.text = "Equipar"
			_equip_button.disabled = false
		elif result == Loadout.Result.NOT_OWNED and data.get_synthesis_cost(item.id) > 0:
			_equip_button.text = "Requer Síntese"
		else:
			_equip_button.text = Loadout.result_to_text(result).capitalize()
	var weapon := _weapon(item)
	if weapon != null:
		_inspection_subtitle.text += "  ·  %s" % _ammo_line(weapon)
		var reference := _weapon(equipped) if item != equipped else null
		for entry: Dictionary in Armory.stat_rows(weapon, reference):
			var caption := str(entry["label"])
			if caption == "Estabilidade":
				continue
			if caption.begins_with("Dano"):
				caption = "Dano / golpe" if weapon.is_melee() else "Dano / tiro"
			if caption.begins_with("Precisão"):
				caption = "Dispersão"
			var column := VBoxContainer.new()
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			column.add_theme_constant_override(&"separation", -3)
			_detail.add_child(column)
			column.add_child(LobbyStyle.label(caption, 11, MUTED_METAL))
			var diff := str(entry["delta"])
			var label := LobbyStyle.label(entry["value"] + ("  %s" % diff if diff not in ["—", "="] else ""),
				13, entry["tint"] if diff not in ["—", "="] else LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM)
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			column.add_child(label)


func _equip_candidate() -> void:
	var item := data.catalog.get_item(_candidate)
	if item == null or item.slot != _slot:
		return
	var result := data.equip_item(_candidate)
	if result == Loadout.Result.OK:
		var persisted := GameManager.save_progress()
		_status.text = "%s equipado.%s" % [item.display_name, "" if persisted else " Perfil sem gravação ativa."]
		_refresh()
		var picker := pickers[_slot] as OptionButton
		if InputService.current_scheme != InputService.Scheme.TOUCH and not picker.disabled:
			picker.grab_focus()
	else:
		_status.text = Loadout.result_to_text(result).capitalize()


func _select_build(index: int) -> void:
	_build_index = index
	var actual := Loadout.weapons_from_build(data.loadout.to_save_data())
	for i in _build_choices.size():
		var snapshot := Loadout.weapons_from_build(data.loadout.saved_builds.get(str(i), {}))
		var caption := "VAZIA" if snapshot.is_empty() else ("ATIVA" if actual == snapshot else "SALVA")
		_build_choices[i].set_pressed_no_signal(i == index)
		_build_choices[i].text = "%02d / %s" % [i + 1, caption]
	var stored := Loadout.weapons_from_build(data.loadout.saved_builds.get(str(index), {}))
	_save_button.text = "Salvar build" if stored.is_empty() else "Substituir build"
	_apply_button.disabled = stored.is_empty()
	var armed := PackedStringArray()
	for key: StringName in LoadoutSlots.ALL:
		var equipped_id := StringName(stored.get(String(key), ""))
		var item := data.catalog.get_item(equipped_id)
		if item == null:
			continue
		armed.append(item.display_name)
	_stored.text = "Build %02d · %s" % [index + 1, "Sem configuração salva." if stored.is_empty() else "  ·  ".join(armed)]


func _save_build() -> void:
	data.loadout.save_build(_build_index, true)
	var persisted := GameManager.save_progress()
	_status.text = "Build %02d %s." % [_build_index + 1, "salva no perfil" if persisted else "registrada nesta sessão"]
	_select_build(_build_index)


func _apply_build() -> void:
	var result := data.loadout.apply_build(_build_index, true)
	if result != Loadout.Result.OK:
		_status.text = Loadout.result_to_text(result).capitalize()
		return
	var persisted := GameManager.save_progress()
	_status.text = "Build %02d equipada.%s" % [_build_index + 1, "" if persisted else " Perfil sem gravação ativa."]
	_candidate = data.loadout.get_equipped(_slot)
	_refresh()


func _schedule_refresh(_id: StringName = &"", _value: Variant = null) -> void:
	if not _refresh_waiting:
		_refresh_waiting = true
		_refresh.call_deferred()


static func _slot_name(slot: StringName) -> String:
	match slot:
		LoadoutSlots.KINETIC:
			return "Primária"
		LoadoutSlots.ENERGY:
			return "Secundária"
		_:
			return "Pesada"


static func _rarity_name(id: StringName, definition: RarityDefinition) -> String:
	var index := RARITY_FILTER_IDS.find(id)
	if index > 0:
		return RARITY_FILTER_NAMES[index]
	return definition.display_name if definition != null else String(id).capitalize()


static func _ammo_line(weapon: WeaponDefinition) -> String:
	if weapon.is_melee():
		return "SEM MUNIÇÃO"
	if weapon.has_unlimited_reserve():
		return "RESERVA ∞"
	return "MUNIÇÃO PESADA" if weapon.get_ammo_kind() == WeaponDefinition.AmmoKind.HEAVY else "MUNIÇÃO ESPECIAL"


static func _weapon(item: ItemDefinition) -> WeaponDefinition:
	return DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition if item != null and item.is_weapon() else null


static func _style_slot(button: Button, tint: Color) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.66, 0.62, 0.55, 0.028 if state == &"normal" else 0.14)
		style.border_width_bottom = 1
		style.border_color = Color(tint.lightened(0.30), 0.25 if state == &"normal" else 0.78)
		button.add_theme_stylebox_override(state, style)


static func _rarity_tile(tint: Color) -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.48, 0.50, 1.0])
	gradient.colors = PackedColorArray([tint.lightened(0.13), tint.darkened(0.47),
		tint.darkened(0.58), tint.darkened(0.36)])
	var art := GradientTexture2D.new()
	art.gradient = gradient
	art.width = 64
	art.height = 64
	art.fill_from = Vector2(0, 0)
	art.fill_to = Vector2(1, 0.82)
	return art


static func _wrap(value: String, font_size: int, tint: Color) -> Label:
	var label := LobbyStyle.label(value, font_size, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func comparison_text(item: ItemDefinition, weapon: WeaponDefinition, against: WeaponDefinition, rarity: String) -> String:
	var damage := weapon.damage * weapon.pellets
	var difference := damage - against.damage * against.pellets
	var owner_line := "%s  ·  Nível mín. %d" % [rarity, item.required_level]
	var damage_line := "Dano por golpe: %.0f" % damage if weapon.is_melee() else "Dano por disparo: %.0f" % damage
	if weapon.is_melee() == against.is_melee() and not is_zero_approx(difference):
		damage_line += " (%+.0f)" % difference
	if weapon.pellets > 1:
		damage_line += " · %d projéteis" % weapon.pellets
	if weapon.is_melee():
		return "%s\n%s\n%.1f m de alcance · %.0f golpes/min · sem munição" % [owner_line, damage_line, weapon.melee_reach_meters, weapon.fire_rate_rpm]
	return "%s\n%s\n%.0f disp./min · %d no carregador\n%.0f m de alcance · %.2f s de recarga" % [
		owner_line, damage_line, weapon.fire_rate_rpm, weapon.magazine_size, weapon.range_meters, weapon.reload_seconds]
