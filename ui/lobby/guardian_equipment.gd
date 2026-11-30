extends VBoxContainer

var data: PlayerDataService
var stats := Label.new()
var message := Label.new()


func setup(owner_data: PlayerDataService) -> void:
	data = owner_data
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
	add_child(message)
	_refresh_stats()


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
	picker.fit_to_longest_item = false
	column.add_child(picker)
	var present := data.loadout.get_equipped(slot)
	var selected := -1
	for item: ItemDefinition in data.catalog.get_items_for_slot(slot):
		if not data.inventory.has_item(item.id) and not item.tags.has(&"aurora"):
			continue
		var index := picker.item_count
		picker.add_item(item.display_name)
		picker.set_item_metadata(index,item.id)
		picker.set_item_disabled(index, data.get_level() < item.required_level)
		if item.id == present:
			selected = index
	if picker.item_count == 0:
		picker.add_item("Espaço vazio")
		picker.disabled = true
	else:
		picker.select(selected)
	picker.item_selected.connect(func(index: int) -> void:
		var id := StringName(picker.get_item_metadata(index))
		if not data.inventory.has_item(id) and data.inventory.add_item(id) == 0:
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
	stats.text = "   ·   ".join(values)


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
