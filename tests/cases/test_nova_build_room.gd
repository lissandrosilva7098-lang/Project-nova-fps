extends TestCase

const EQUIPMENT := preload("res://ui/lobby/guardian_equipment.gd")


func test_profile_and_arsenal_builds_show_only_weapons_with_real_preview() -> void:
	for entry: StringName in [LobbyPanels.CHARACTER, LobbyPanels.ARSENAL]:
		var panel := LobbyPanels.build(entry, tree)
		add_node(panel)
		await wait_frames(3)
		var builds_tab := panel.find_child("OpenArsenalBuilds", true, false) as Button
		var catalog_tab := panel.find_child("OpenArsenalCatalog", true, false) as Button
		var catalog := panel.find_child("ArsenalWorkbench", true, false) as Control
		if entry == LobbyPanels.ARSENAL:
			check(builds_tab != null and catalog_tab != null and catalog != null, "Arsenal mantém catálogo e builds em abas")
			if builds_tab == null or catalog_tab == null or catalog == null:
				continue
			check(catalog.visible, "catálogo é o ponto de entrada")
			builds_tab.pressed.emit()
			await wait_frames(2)
		var builds := panel.find_child("BuildLoadout", true, false) as Control
		check(builds != null and builds.visible, "entrada real abre uma build")
		if builds == null:
			continue
		var weapons := builds.find_child("WeaponLoadoutColumn", true, false) as Control
		var inspection := builds.find_child("WeaponBuildInspection", true, false) as Control
		var preview := builds.find_child("InspectionModelRoot", true, false) as Node3D
		check(weapons != null and inspection != null and preview != null, "coluna de armas e inspeção 3D de armas reais")
		check(builds.find_child("OperatorPreview", true, false) == null and builds.find_child("BuildOperator", true, false) == null,
			"não instancia o boneco em nenhum acesso")
		check(builds.find_child("ArmorLoadoutColumn", true, false) == null and builds.find_child("InspectSlot_chest", true, false) == null,
			"armaduras não fazem parte da build de armas")
		if weapons == null or inspection == null or preview == null:
			continue
		check(weapons.position.x < inspection.position.x, "seleção fica à esquerda da arma no layout móvel")
		check(preview.get_child_count() == 1, "a prévia instancia exclusivamente a arma em uso")
		check_eq(builds.find_children("*", "SubViewport", true, false).size(), 1, "só o viewport da arma é criado")
		for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
			check(weapons.find_child("InspectSlot_%s" % slot, true, false) is Button, "espaço de arma real: %s" % slot)
		var base_card := weapons.find_child("InspectSlot_kinetic", true, false) as Button
		check(base_card != null and (base_card.get_node(^"Icon") as TextureRect).texture != null, "silhueta da arma aparece no cartão")
		if entry == LobbyPanels.ARSENAL:
			check(not catalog.visible, "catálogo não cobre a sala de builds")
			catalog_tab.pressed.emit()
			await wait_frames(2)
			check(catalog.visible and not builds.visible, "retorna ao catálogo sem trocar de cena")
			builds_tab.pressed.emit()
			check(builds.visible and builds.find_children("InspectionModelRoot", "", true, false).size() == 1,
				"a mesma prévia é reaproveitada")
		panel.queue_free()
		await wait_frames(2)


func test_weapon_build_restores_owned_firearms_but_never_overwrites_armor() -> void:
	var data := PlayerDataService.new()
	data.listen_global_events = false
	data.register_save_sections = false
	data.emit_global_events = false
	add_node(data)
	data.grant_xp(2000)
	data.inventory.add_item(&"lumen")
	data.inventory.add_item(&"starwolf_chest")
	var room := EQUIPMENT.new()
	add_node(room)
	room.setup(data)
	var energy := room.find_child("InspectSlot_energy", true, false) as Button
	var picker := room.pickers[LoadoutSlots.ENERGY] as OptionButton
	var equip := room.find_child("EquipBuildCandidate", true, false) as Button
	if energy == null or picker == null or equip == null:
		check(false, "há inspeção e troca de arma de energia")
		return
	data.equip_item(&"starwolf_chest")
	data.loadout.save_build(0) # Registro legado: armadura armazenada sem metadado.
	energy.pressed.emit()
	var owned_index := -1
	for i in picker.item_count:
		if picker.get_item_metadata(i) == &"lumen":
			owned_index = i
			break
	if owned_index < 0:
		check(false, "arma possuída existe na seleção")
		return
	check(not picker.is_item_disabled(owned_index), "arma possuída e no nível é elegível")
	var previous := data.loadout.get_equipped(LoadoutSlots.ENERGY)
	picker.item_selected.emit(owned_index)
	check_eq(data.loadout.get_equipped(LoadoutSlots.ENERGY), previous, "inspecionar não troca a arma sozinho")
	equip.pressed.emit()
	check_eq(data.loadout.get_equipped(LoadoutSlots.ENERGY), &"lumen", "equipar usa o loadout real")
	(room.find_child("SaveEquipmentBuild", true, false) as Button).pressed.emit()
	var snapshot: Dictionary = data.loadout.saved_builds["0"]
	check_eq(snapshot["energy"], "lumen", "build registra a arma escolhida")
	check_eq(snapshot["chest"], "starwolf_chest", "preserva o dado histórico no perfil")
	data.equip_item(&"vigil_chest")
	data.loadout.set_slot_unchecked(LoadoutSlots.ENERGY, previous)
	(room.find_child("ApplyEquipmentBuild", true, false) as Button).pressed.emit()
	check_eq(data.loadout.get_equipped(LoadoutSlots.ENERGY), &"lumen", "a tela restaura a arma")
	check_eq(data.loadout.get_equipped(LoadoutSlots.CHEST), &"vigil_chest", "a tela preserva a armadura vestida")
	var active := room.find_child("SelectBuild1", true, false) as Button
	check(active.text.contains("ATIVA"), "comparação de build só considera armas")
	var restored := Loadout.new(data.catalog, data.inventory, data.progression)
	var record := LoadoutSaveSection.new(restored)
	record.restore_state(data.loadout_section.capture_state(), record.get_section_version())
	check_eq(restored.apply_build(0), Loadout.Result.OK, "snapshot relido mantém o modo de armas")
	check_eq(restored.get_equipped(LoadoutSlots.CHEST), &"vigil_chest", "aplicar após reler o save não troca armadura")
	await wait_frames(2)
