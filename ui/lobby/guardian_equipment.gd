extends VBoxContainer
## Configurações reais do NOVA. O inventário e o Loadout são a única fonte de verdade.

const Armory = preload("res://ui/lobby/guardian_armory.gd")
const GunPreview = preload("res://ui/lobby/weapon_workbench_preview.gd")
const METAL := Color("#141e29")
const MUTED_METAL := Color("#9babbc")
const SEC := Color("#7ddbd3")
const BRASS := Color("#e0b685")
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
var _inspection_title: Label
var _inspection_subtitle: Label
var _description: Label
var _detail: Label
var _aggregate: Label
var _level: Label
var _gun_preview: GunPreview
var _portrait_camera: Camera3D
var _portrait_viewport: SubViewport
var _refresh_waiting := false


func setup(owner_data: PlayerDataService) -> void:
	data = owner_data
	name = "BuildLoadout"
	add_theme_constant_override(&"separation", 10)
	var heading := HBoxContainer.new()
	add_child(heading)
	var title := LobbyStyle.label("CONFIGURAÇÕES DE CAMPO", 21, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_level = LobbyStyle.label("", 17, BRASS, LobbyStyle.FONT_MEDIUM)
	heading.add_child(_level)
	_build_controls()
	var roster := HBoxContainer.new()
	roster.add_theme_constant_override(&"separation", 13)
	add_child(roster)
	var weapons := _column(roster, "ARMAS", "A", "WeaponLoadoutColumn")
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		_add_slot(weapons, slot)
	_aggregate = _wrap("", 14, MUTED_METAL)
	_aggregate.name = "EquippedAttributeTotals"
	weapons.add_child(_aggregate)
	_add_character_preview(roster)
	var armor := _column(roster, "ARMADURA", "B", "ArmorLoadoutColumn")
	for slot: StringName in LoadoutSlots.ARMOR_SLOTS:
		_add_slot(armor, slot)
	_build_inspector()
	_status = _wrap("", 15, SEC)
	add_child(_status)
	data.loadout.equipped_changed.connect(_schedule_refresh)
	data.inventory.item_added.connect(_schedule_refresh)
	data.inventory.item_removed.connect(_schedule_refresh)
	data.inventory.cleared.connect(_schedule_refresh)
	_refresh()
	_select_slot(LoadoutSlots.KINETIC, false)


func get_entry_focus() -> Control:
	return _build_choices[0]


func _column(parent: HBoxContainer, title: String, index: String, node_name: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = node_name
	col.custom_minimum_size.x = 203
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 5)
	parent.add_child(col)
	col.add_child(LobbyStyle.label("%s  /  %s" % [index, title], 15, SEC, LobbyStyle.FONT_MEDIUM))
	return col


func _build_controls() -> void:
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override(&"separation", 6)
	add_child(controls)
	for i in Loadout.BUILD_COUNT:
		var choice := LobbyStyle.button("", SEC, 14)
		choice.name = "SelectBuild%d" % (i + 1)
		choice.custom_minimum_size = Vector2(105, 44)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.toggle_mode = true
		choice.pressed.connect(_select_build.bind(i))
		controls.add_child(choice)
		_build_choices.append(choice)
	_save_button = LobbyStyle.button("Salvar build", LobbyStyle.ICE, 15)
	_save_button.name = "SaveEquipmentBuild"
	_save_button.custom_minimum_size.y = 44
	_save_button.pressed.connect(_save_build)
	controls.add_child(_save_button)
	_apply_button = LobbyStyle.button("Aplicar build", BRASS, 15)
	_apply_button.name = "ApplyEquipmentBuild"
	_apply_button.custom_minimum_size.y = 44
	_apply_button.pressed.connect(_apply_build)
	controls.add_child(_apply_button)
	_stored = _wrap("", 14, MUTED_METAL)
	_stored.name = "BuildEquipmentPreview"
	add_child(_stored)


func _add_slot(col: VBoxContainer, slot: StringName) -> void:
	var card := LobbyStyle.button("", SEC, 15)
	card.name = "InspectSlot_%s" % slot
	card.clip_contents = true
	card.custom_minimum_size = Vector2(0, 46)
	card.toggle_mode = true
	card.pressed.connect(_select_slot.bind(slot, true))
	col.add_child(card)
	_cards[slot] = card
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 10.0
	stack.offset_top = 2.0
	stack.offset_right = -10.0
	stack.offset_bottom = -2.0
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override(&"separation", -1)
	card.add_child(stack)
	var rarity := LobbyStyle.label("", 12, SEC, LobbyStyle.FONT_MEDIUM)
	rarity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rarity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stack.add_child(rarity)
	_rarity_lines[slot] = rarity
	var item_name := LobbyStyle.label("", 16)
	item_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stack.add_child(item_name)
	_names[slot] = item_name
	_style_slot(card, SEC)


func _build_inspector() -> void:
	var separator := ColorRect.new()
	separator.color = Color(SEC, 0.33)
	separator.custom_minimum_size.y = 1
	add_child(separator)
	_inspection_title = _wrap("", 20, LobbyStyle.TEXT)
	_inspection_title.name = "BuildInspectionTitle"
	add_child(_inspection_title)
	_inspection_subtitle = _wrap("", 14, SEC)
	_inspection_subtitle.name = "BuildInspectionSubtitle"
	add_child(_inspection_subtitle)
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override(&"separation", 10)
	add_child(toolbar)
	for slot: StringName in LoadoutSlots.ALL:
		var picker := OptionButton.new()
		LobbyStyle.style_button(picker, SEC, 16)
		picker.name = "OwnedChoices_%s" % slot
		picker.custom_minimum_size.y = 46
		picker.fit_to_longest_item = false
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.item_selected.connect(_choose_item.bind(slot))
		picker.hide()
		pickers[slot] = picker
		toolbar.add_child(picker)
	_equip_button = LobbyStyle.button("Equipar peça", BRASS, 16)
	_equip_button.name = "EquipBuildCandidate"
	_equip_button.custom_minimum_size = Vector2(162, 46)
	_equip_button.pressed.connect(_equip_candidate)
	toolbar.add_child(_equip_button)
	_description = _wrap("", 15, MUTED_METAL)
	add_child(_description)
	var detail_row := HBoxContainer.new()
	detail_row.add_theme_constant_override(&"separation", 12)
	add_child(detail_row)
	_detail = _wrap("", 15, LobbyStyle.TEXT)
	_detail.name = "BuildInspectionStats"
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_row.add_child(_detail)
	_gun_preview = GunPreview.new()
	_gun_preview.custom_minimum_size.x = 236
	detail_row.add_child(_gun_preview)


func _add_character_preview(row: HBoxContainer) -> void:
	var portrait := VBoxContainer.new()
	portrait.name = "BuildOperator"
	portrait.custom_minimum_size.x = 264
	portrait.add_theme_constant_override(&"separation", 5)
	row.add_child(portrait)
	var tag := LobbyStyle.label("OPERADOR NOVA / TRAJE PADRÃO", 13, MUTED_METAL, LobbyStyle.FONT_MEDIUM)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait.add_child(tag)
	var frame := GMTurntable.new()
	frame.custom_minimum_size = Vector2(264, 236)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.add_child(frame)
	var view := SubViewportContainer.new()
	view.stretch = true
	view.stretch_shrink = 2
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(view)
	_portrait_viewport = SubViewport.new()
	_portrait_viewport.own_world_3d = true
	_portrait_viewport.transparent_bg = true
	_portrait_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	view.add_child(_portrait_viewport)
	var hero := CharacterVisual.new()
	hero.name = "OperatorPreview"
	hero.model_scene = preload("res://assets/models/characters/nova_protagonist.glb")
	hero.cape_simulation = false
	hero.combat_helmet_enabled = true
	hero.rotation.y = 0.20
	_portrait_viewport.add_child(hero)
	hero.play.call_deferred(&"idle_lobby")
	_portrait_camera = Camera3D.new()
	_portrait_camera.fov = 35.0
	_portrait_viewport.add_child(_portrait_camera)
	_portrait_camera.position = Vector3(0.0, 1.09, -3.50)
	_portrait_camera.look_at_from_position(_portrait_camera.position, Vector3(0.0, 1.01, 0.0))
	_portrait_camera.make_current()
	_add_light(Vector3(-38, 155, 3), Color("#fff0dd"), 2.5)
	_add_light(Vector3(-19, -72, 0), Color("#84d8ed"), 1.2)
	_add_light(Vector3(-49, 40, 0), Color("#d0a481"), 0.7)
	var face := LobbyStyle.button("Mostrar rosto", SEC, 14)
	face.name = "ToggleHelmetPreview"
	face.custom_minimum_size.y = 38
	face.toggle_mode = true
	face.toggled.connect(func(show_face: bool) -> void:
		hero.set_combat_helmet_visible(not show_face)
		face.text = "Mostrar capacete" if show_face else "Mostrar rosto")
	portrait.add_child(face)


func _add_light(angles: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = tint
	light.light_energy = energy
	_portrait_viewport.add_child(light)


func _refresh() -> void:
	_refresh_waiting = false
	_level.text = "NÍVEL  %02d" % data.get_level()
	var values := PackedStringArray()
	for stat: StringName in EquipmentStats.ALL:
		values.append("%s  %d" % [EquipmentStats.get_display_name(stat), data.get_stat_points(stat)])
	_aggregate.text = "ATRIBUTOS EQUIPADOS\n" + " · ".join(values)
	for slot: StringName in LoadoutSlots.ALL:
		var item := data.loadout.get_equipped_item(slot)
		var tint := data.catalog.get_rarity_color(item.rarity) if item != null else FAINT
		var rarity := data.catalog.get_rarity(item.rarity) if item != null else null
		var status := "EM USO" if item != null else "VAZIO"
		if rarity != null:
			status = rarity.display_name.to_upper()
		var header := _rarity_lines[slot] as Label
		header.text = "%s / %s" % [_slot_name(slot).to_upper(), status]
		header.add_theme_color_override(&"font_color", tint.lightened(0.32))
		var line := _names[slot] as Label
		line.text = item.display_name if item != null else "Sem equipamento"
		_style_slot(_cards[slot] as Button, tint)
		_refresh_picker(slot)
	_select_build(_build_index)
	_refresh_inspection()


func _refresh_picker(slot: StringName) -> void:
	var picker := pickers[slot] as OptionButton
	var active := data.loadout.get_equipped(slot)
	var desired := _candidate if slot == _slot and _candidate != &"" else active
	picker.clear()
	var selected := -1
	for item: ItemDefinition in data.catalog.get_items_for_slot(slot):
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
		picker.add_item(item.display_name + suffix)
		picker.set_item_metadata(index, item.id)
		picker.set_item_disabled(index, result != Loadout.Result.OK)
		if item.id == desired:
			selected = index
	if picker.item_count == 0:
		picker.add_item("Nenhum item para este espaço")
		picker.disabled = true
		return
	picker.disabled = true
	for i in picker.item_count:
		if not picker.is_item_disabled(i):
			picker.disabled = false
			if selected < 0:
				selected = i
			break
	picker.select(selected)
	if slot == _slot and selected >= 0:
		_candidate = StringName(picker.get_item_metadata(selected))


func _select_slot(slot: StringName, focus_picker: bool) -> void:
	_slot = slot
	_candidate = data.loadout.get_equipped(slot)
	for key: StringName in LoadoutSlots.ALL:
		(_cards[key] as Button).set_pressed_no_signal(key == slot)
		(pickers[key] as OptionButton).visible = key == slot
	_refresh_picker(slot)
	_refresh_inspection()
	if focus_picker and InputService.current_scheme != InputService.Scheme.TOUCH:
		var picker := pickers[slot] as OptionButton
		if not picker.disabled:
			picker.grab_focus.call_deferred()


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
	_inspection_title.text = item.display_name if item != null else "Espaço sem equipamento"
	_inspection_subtitle.text = "INSPEÇÃO / %s" % _slot_name(_slot).to_upper()
	_description.text = item.description if item != null else "Selecione uma peça possuída para inspecionar ou equipar."
	_detail.text = ""
	_equip_button.disabled = true
	_equip_button.text = "Indisponível"
	if item != null:
		var rarity := data.catalog.get_rarity(item.rarity)
		if rarity != null:
			_inspection_subtitle.text += "  ·  %s  ·  NÍVEL MÍN. %d" % [rarity.display_name.to_upper(), item.required_level]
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
	_gun_preview.visible = weapon != null
	_gun_preview.show_weapon(weapon)
	if weapon != null:
		var reference := _weapon(equipped) if item != equipped else null
		var values := PackedStringArray()
		for entry: Dictionary in Armory.stat_rows(weapon, reference):
			# Estabilidade comum não ocupa um atributo repetido neste painel.
			if str(entry["label"]) == "Estabilidade":
				continue
			var diff := str(entry["delta"])
			values.append("%s   %s%s" % [entry["label"], entry["value"], "   (%s)" % diff if diff not in ["—", "="] else ""])
		_detail.text = "\n".join(values)
	elif item != null and item.is_armor():
		var values := PackedStringArray()
		for stat: StringName in EquipmentStats.ALL:
			var points := item.get_stat_points(stat)
			var equipped_points := equipped.get_stat_points(stat) if equipped != null else 0
			if points > 0 or equipped_points > 0:
				var diff := points - equipped_points
				var delta := "  (%+d)" % diff if diff != 0 else ""
				values.append("%s  %d%s" % [EquipmentStats.get_display_name(stat), points, delta])
		_detail.text = "ATRIBUTOS DA PEÇA\n" + "\n".join(values)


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
	var actual := data.loadout.to_save_data()
	for i in _build_choices.size():
		var snapshot: Dictionary = data.loadout.saved_builds.get(str(i), {})
		var caption := "VAZIA" if snapshot.is_empty() else ("ATIVA" if actual == snapshot else "SALVA")
		_build_choices[i].set_pressed_no_signal(i == index)
		_build_choices[i].text = "%02d / %s" % [i + 1, caption]
	var stored: Dictionary = data.loadout.saved_builds.get(str(index), {})
	_save_button.text = "Salvar build" if stored.is_empty() else "Substituir build"
	_apply_button.disabled = stored.is_empty()
	var armed := PackedStringArray()
	var plated := 0
	for key: StringName in LoadoutSlots.ALL:
		var equipped_id := StringName(stored.get(String(key), ""))
		var item := data.catalog.get_item(equipped_id)
		if item == null:
			continue
		if item.is_weapon():
			armed.append(item.display_name)
		elif item.is_armor():
			plated += 1
	_stored.text = "Build %02d · %s" % [index + 1, "Sem configuração salva." if stored.is_empty() else
		"%s  /  %d peças de armadura" % ["  ·  ".join(armed), plated]]


func _save_build() -> void:
	data.loadout.save_build(_build_index)
	var persisted := GameManager.save_progress()
	_status.text = "Build %02d %s." % [_build_index + 1, "salva no perfil" if persisted else "registrada nesta sessão"]
	_select_build(_build_index)


func _apply_build() -> void:
	var result := data.loadout.apply_build(_build_index)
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
	return "Corpo a corpo" if slot == LoadoutSlots.GLAIVE else LoadoutSlots.get_display_name(slot)


static func _weapon(item: ItemDefinition) -> WeaponDefinition:
	return DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition if item != null and item.is_weapon() else null


static func _style_slot(button: Button, tint: Color) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = METAL if state == &"normal" else METAL.lightened(0.10)
		style.border_width_left = 2
		style.border_color = Color(tint, 0.8)
		button.add_theme_stylebox_override(state, style)


static func _wrap(value: String, font_size: int, tint: Color) -> Label:
	var label := LobbyStyle.label(value, font_size, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


class GMTurntable extends Control:
	func _draw() -> void:
		var center := Vector2(size.x * 0.5, size.y * 0.48)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#101923"))
		draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), Color(0.38, 0.62, 0.67, 0.17), false, 1.0)
		for j in 5:
			var scale_value := float(j + 1) * 0.14
			draw_arc(center, size.y * scale_value * 0.59, TAU * 0.04, TAU * 0.96, 48, Color(0.29, 0.63, 0.63, 0.16), 1.0, true)
		draw_line(Vector2(center.x, 14), Vector2(center.x, size.y - 14), Color(0.29, 0.63, 0.63, 0.14))
		draw_line(Vector2(17, size.y - 15), Vector2(size.x - 17, size.y - 15), Color(0.51, 0.69, 0.73, 0.35))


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
