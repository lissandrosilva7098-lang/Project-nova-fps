extends VBoxContainer

var data: PlayerDataService
var stats := Label.new()
var message := Label.new()
var pickers := {}


func setup(owner_data: PlayerDataService) -> void:
	data = owner_data
	_add_builds()
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 15)
	add_child(row)
	var guns := _column("Armas", row)
	_add_preview(row)
	var armor := _column("Armadura", row)
	for slot: StringName in LoadoutSlots.ALL:
		var column := guns if LoadoutSlots.is_weapon_slot(slot) else armor
		column.add_child(LobbyStyle.label(LoadoutSlots.get_display_name(slot), 14, LobbyStyle.MUTED))
		_add_picker(column, slot)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(stats)
	_add_weapon_comparison()
	add_child(message)
	_refresh_stats()


func _add_builds() -> void:
	var bar := HBoxContainer.new()
	add_child(bar)
	var build := OptionButton.new()
	for i in Loadout.BUILD_COUNT:
		build.add_item("Build %d" % (i + 1))
	bar.add_child(build)
	var save := LobbyStyle.button("Salvar combinação", LobbyStyle.ICE, 16)
	var apply := LobbyStyle.button("Equipar build", LobbyStyle.GOLD, 16)
	bar.add_child(save)
	bar.add_child(apply)
	var refresh := func() -> void:
		apply.disabled = not data.loadout.saved_builds.has(str(build.selected))
	build.item_selected.connect(func(_i: int) -> void: refresh.call())
	save.pressed.connect(func() -> void:
		data.loadout.save_build(build.selected)
		GameManager.save_progress()
		message.text = "Build %d salva." % (build.selected + 1)
		refresh.call()
	)
	apply.pressed.connect(func() -> void:
		var result := data.loadout.apply_build(build.selected)
		if result != Loadout.Result.OK:
			message.text = Loadout.result_to_text(result)
			return
		for slot: StringName in pickers:
			var picker := pickers[slot] as OptionButton
			picker.select(-1)
			for i in picker.item_count:
				if picker.get_item_metadata(i) == data.loadout.get_equipped(slot):
					picker.select(i)
					break
		_refresh_stats()
		GameManager.save_progress()
		message.text = "Build %d equipada." % (build.selected + 1)
	)
	refresh.call()


func _column(title: String, row: HBoxContainer) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.custom_minimum_size.x = 190
	row.add_child(column)
	column.add_child(LobbyStyle.label(title.to_upper(), 18, LobbyStyle.GOLD))
	return column


func _add_picker(column: VBoxContainer, slot: StringName) -> void:
	var picker := OptionButton.new()
	picker.custom_minimum_size.y = 41
	pickers[slot] = picker
	picker.fit_to_longest_item = false
	column.add_child(picker)
	var present := data.loadout.get_equipped(slot)
	var selected := -1
	for item: ItemDefinition in data.catalog.get_items_for_slot(slot):
		if not data.inventory.has_item(item.id) and not item.tags.has(&"aurora"):
			continue
		var index := picker.item_count
		var at_forge := data.get_synthesis_cost(item.id) > 0 and not data.inventory.has_item(item.id)
		picker.add_item(item.display_name + (" · Síntese no Farol" if at_forge else ""))
		picker.set_item_metadata(index,item.id)
		picker.set_item_disabled(index, at_forge or data.get_level() < item.required_level)
		if item.id == present:
			selected = index
	if picker.item_count == 0:
		picker.add_item("Espaço vazio")
		picker.disabled = true
	else:
		picker.select(selected)
	picker.item_selected.connect(func(index: int) -> void:
		var id := StringName(picker.get_item_metadata(index))
		if not data.inventory.has_item(id) and data.get_synthesis_cost(id) > 0:
			message.text = "Crie esta arma na Síntese, no Farol."
		elif not data.inventory.has_item(id) and data.inventory.add_item(id) == 0:
			message.text = "Inventário cheio. Libere um espaço para retirar esta arma."
		else:
			var result := data.equip_item(id)
			if result == Loadout.Result.OK:
				message.text = "%s equipado." % data.catalog.get_item(id).display_name
				GameManager.save_progress()
				_refresh_stats()
				return
			message.text = Loadout.result_to_text(result)
		for i in picker.item_count:
			if picker.get_item_metadata(i) == data.loadout.get_equipped(slot):
				picker.select(i)
				return
		picker.select(-1)
	)


func _refresh_stats() -> void:
	var values := PackedStringArray()
	for stat: StringName in EquipmentStats.ALL:
		values.append("%s  %d" % [EquipmentStats.get_display_name(stat), data.get_stat_points(stat)])
	stats.text = "NÍVEL %d  ·  %s" % [data.get_level(), "   ·   ".join(values)]


func _add_weapon_comparison() -> void:
	var choices: Array[ItemDefinition] = []
	for slot: StringName in LoadoutSlots.ALL:
		if not LoadoutSlots.is_weapon_slot(slot):
			continue
		for item: ItemDefinition in data.catalog.get_items_for_slot(slot):
			if DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) is WeaponDefinition:
				choices.append(item)
	if choices.size() < 2:
		return
	add_child(LobbyStyle.label("COMPARAR ARMAS", 18, LobbyStyle.GOLD))
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override(&"separation", 15)
	add_child(pair)
	var selectors: Array[OptionButton] = []
	var details: Array[Label] = []
	for i in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(col)
		var selector := OptionButton.new()
		selector.custom_minimum_size.y = 42
		selector.fit_to_longest_item = false
		col.add_child(selector)
		selectors.append(selector)
		for weapon_item: ItemDefinition in choices:
			selector.add_item(weapon_item.display_name)
		selector.select(i)
		var detail := LobbyStyle.label("", 15, LobbyStyle.ICE)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(detail)
		details.append(detail)
	var refresh := func() -> void:
		for i in 2:
			var item := choices[selectors[i].selected]
			var other := choices[selectors[1 - i].selected]
			var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition
			var against := DataRegistry.get_definition(WeaponDefinition.CATEGORY, other.weapon_id) as WeaponDefinition
			var rarity := data.catalog.get_rarity(item.rarity)
			details[i].text = comparison_text(item, weapon, against, rarity.display_name if rarity != null else str(item.rarity))
			details[i].add_theme_color_override(&"font_color", data.catalog.get_rarity_color(item.rarity))
	for selector: OptionButton in selectors:
		selector.item_selected.connect(func(_index: int) -> void: refresh.call())
	refresh.call()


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


func _add_preview(row: HBoxContainer) -> void:
	var frame := SubViewportContainer.new()
	frame.custom_minimum_size = Vector2(220, 310)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	frame.add_child(viewport)
	var hero := CharacterVisual.new()
	hero.model_scene = preload("res://assets/models/characters/nova_protagonist.glb")
	hero.cape_simulation = false
	hero.rotation.y = 0.22
	viewport.add_child(hero)
	hero.play.call_deferred(&"idle_lobby")
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.position = Vector3(0,1.1,-3.3)
	camera.look_at_from_position(camera.position,Vector3(0,0.95,0))
	camera.fov = 36
	camera.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35,155,0)
	key.light_color = Color(1,0.88,0.75)
	key.light_energy = 1.4
	viewport.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15,-45,0)
	fill.light_color = Color(0.72,0.83,1)
	fill.light_energy = 0.8
	viewport.add_child(fill)

