extends TestCase

const EQUIPMENT := preload("res://ui/lobby/guardian_equipment.gd")


func test_profile_and_arsenal_open_on_equipment_with_three_real_models() -> void:
	var player_data := LobbyPanels.player_data(tree)
	var ids: Array[StringName] = [&"nemesis_vortex", &"zephyr_pulse", &"crimson_katana"]
	for entry: StringName in [LobbyPanels.CHARACTER, LobbyPanels.ARSENAL]:
		var panel := LobbyPanels.build(entry, tree)
		add_node(panel)
		await wait_frames(3)
		var builds := panel.find_child("BuildLoadout", true, false) as Control
		check(builds != null and builds.visible, "entrada real abre Equipamento")
		if builds == null:
			continue
		var weapons := builds.find_child("WeaponLoadoutColumn", true, false) as Control
		var showroom := builds.find_child("EquippedWeaponDisplay", true, false) as Control
		var inspection := builds.find_child("WeaponBuildInspection", true, false) as Control
		check(weapons != null and showroom != null and inspection != null, "três áreas reais: slots, vitrine, seleção")
		check(builds.find_child("OperatorPreview", true, false) == null and builds.find_child("ArmorLoadoutColumn", true, false) == null,
			"não instancia boneco nem seção de armadura")
		if weapons == null or showroom == null or inspection == null:
			continue
		check(weapons.get_global_rect().end.x < showroom.get_global_rect().position.x and
			showroom.get_global_rect().end.x < inspection.get_global_rect().position.x, "vitrine no centro")
		check_eq(builds.find_children("*", "SubViewport", true, false).size(), 1, "um viewport compartilha todas as armas")
		var display := preload("res://ui/lobby/arsenal_display.gd").new()
		add_node(display)
		display.size = Vector2(320, 315)
		for i in LoadoutSlots.WEAPON_SLOTS.size():
			var slot := LoadoutSlots.WEAPON_SLOTS[i]
			check(weapons.find_child("InspectSlot_%s" % slot, true, false) is Button, "espaço real: %s" % slot)
			var item := player_data.catalog.get_item(ids[i])
			var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, ids[i]) as WeaponDefinition
			display.set_equipped(i, definition, item, Color.WHITE)
			var orbit := display.find_child("WeaponOrbit%d" % (i + 1), true, false) as Node3D
			check(orbit != null and orbit.find_children("*", "MeshInstance3D", true, false).size() > 0,
				"modelo equipado no suporte %d" % i)
		var orbit1 := display.find_child("WeaponOrbit1", true, false) as Node3D
		var rot := orbit1.rotation.y
		var height := orbit1.position.y
		display._process(0.5)
		check(not is_equal_approx(orbit1.rotation.y, rot) and not is_equal_approx(orbit1.position.y, height),
			"modelos giram e flutuam")
		var orbit2 := display.find_child("WeaponOrbit2", true, false) as Node3D
		var orbit3 := display.find_child("WeaponOrbit3", true, false) as Node3D
		check(orbit1.scale.length() > orbit2.scale.length() and orbit1.position.z > orbit2.position.z,
			"a selecionada ganha profundidade e escala de protagonista")
		check(is_equal_approx(orbit1.position.x, orbit2.position.x) and is_equal_approx(orbit2.position.x, orbit3.position.x),
			"os três modelos formam uma só coluna")
		check(orbit1.position.y > orbit2.position.y + 1.0 and orbit2.position.y > orbit3.position.y + 1.0,
			"espaço suficiente na ordem primária, secundária e pesada")
		var primary_y := orbit1.position.y
		var heavy_y := orbit3.position.y
		display.highlight(2)
		check(orbit3.scale.length() > orbit1.scale.length() and orbit3.position.z > orbit1.position.z,
			"selecionar a Pesada muda o destaque sem trocar o loadout")
		check_near(orbit1.position.y, primary_y, 0.001, "a primária mantém a posição")
		check_near(orbit3.position.y, heavy_y, 0.001, "a pesada mantém a posição")
		display.queue_free()
		if entry == LobbyPanels.ARSENAL:
			var builds_tab := panel.find_child("OpenArsenalBuilds", true, false) as Button
			var catalog_tab := panel.find_child("OpenArsenalCatalog", true, false) as Button
			check(builds_tab != null and catalog_tab != null, "catálogo continua acessível em uma aba")
			catalog_tab.pressed.emit()
			await wait_frames(2)
			var catalog := panel.find_child("ArsenalWorkbench", true, false) as Control
			check(catalog.visible and not builds.visible, "abre catálogo sem trocar de cena")
			check(not showroom.is_processing(), "vitrine não anima quando fora de vista")
			builds_tab.pressed.emit()
			check(builds.visible and showroom.is_processing(), "reaproveita a vitrine na volta ao equipamento")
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
	var energy := room.find_child("InspectSlot_kinetic", true, false) as Button
	var picker := room.pickers[LoadoutSlots.KINETIC] as OptionButton
	var equip := room.find_child("EquipBuildCandidate", true, false) as Button
	if energy == null or picker == null or equip == null:
		check(false, "há inspeção e troca de arma primária")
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
	var rarity := room.find_child("FilterBuildRarity", true, false) as Button
	rarity.pressed.emit()
	check(rarity.text.ends_with("Comum"), "filtro usa raridade de arma")
	for i in picker.item_count:
		if picker.get_item_metadata(i) == &"lumen":
			owned_index = i
		var picked := data.catalog.get_item(StringName(picker.get_item_metadata(i)))
		check(picked != null and picked.rarity == &"common", "só comuns no menu filtrado")
	var previous := data.loadout.get_equipped(LoadoutSlots.KINETIC)
	picker.item_selected.emit(owned_index)
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), previous, "inspecionar não troca a arma sozinho")
	equip.pressed.emit()
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), &"lumen", "equipar usa o loadout real")
	(room.find_child("SaveEquipmentBuild", true, false) as Button).pressed.emit()
	var snapshot: Dictionary = data.loadout.saved_builds["0"]
	check_eq(snapshot["kinetic"], "lumen", "build registra a arma escolhida")
	check_eq(snapshot["chest"], "starwolf_chest", "preserva o dado histórico no perfil")
	data.equip_item(&"vigil_chest")
	data.loadout.set_slot_unchecked(LoadoutSlots.KINETIC, previous)
	(room.find_child("ApplyEquipmentBuild", true, false) as Button).pressed.emit()
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), &"lumen", "a tela restaura a arma")
	check_eq(data.loadout.get_equipped(LoadoutSlots.CHEST), &"vigil_chest", "a tela preserva a armadura vestida")
	var active := room.find_child("SelectBuild1", true, false) as Button
	check(active.text.contains("ATIVA"), "comparação de build só considera armas")
	var restored := Loadout.new(data.catalog, data.inventory, data.progression)
	var record := LoadoutSaveSection.new(restored)
	record.restore_state(data.loadout_section.capture_state(), record.get_section_version())
	check_eq(restored.apply_build(0), Loadout.Result.OK, "snapshot relido mantém o modo de armas")
	check_eq(restored.get_equipped(LoadoutSlots.CHEST), &"vigil_chest", "aplicar após reler o save não troca armadura")
	await wait_frames(2)


func test_every_playable_inventory_weapon_can_show_its_real_model() -> void:
	var data := LobbyPanels.player_data(tree)
	var display := preload("res://ui/lobby/arsenal_display.gd").new()
	add_node(display)
	var orbit := display.find_child("WeaponOrbit1", true, false) as Node3D
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		for item: ItemDefinition in data.catalog.get_items_for_slot(slot):
			var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition
			if weapon == null:
				continue
			display.set_equipped(0, weapon, item, Color.WHITE)
			check(orbit.find_children("*", "MeshInstance3D", true, false).size() > 0,
				"modelo real montado para %s" % item.id)
	await wait_frames(2)


func test_only_two_live_builds_and_legacy_third_survives_save() -> void:
	var profile := LobbyPanels.player_data(tree)
	var target := Loadout.new(profile.catalog, profile.inventory, profile.progression)
	var old := {"slots": {"kinetic": "nemesis_vortex"}, "builds": {
		"2": {"kinetic": "nemesis_vortex", "_weapons_only": true}}}
	var section := LoadoutSaveSection.new(target)
	section.restore_state(old, section.get_section_version())
	check_eq(Loadout.BUILD_COUNT, 2, "há só duas builds ativas")
	check_eq(target.apply_build(2, true), Loadout.Result.UNKNOWN_ITEM, "o terceiro espaço não pode ser aplicado")
	target.save_build(2, true)
	check_eq(section.capture_state()["builds"]["2"], old["builds"]["2"], "versão anterior ainda pode recuperar a terceira build")
	var panel := LobbyPanels.build(LobbyPanels.ARSENAL, tree)
	add_node(panel)
	await wait_frames(2)
	check(panel.find_child("SelectBuild1", true, false) != null and panel.find_child("SelectBuild2", true, false) != null, "os dois espaços fazem parte da UI")
	check(panel.find_child("SelectBuild3", true, false) == null, "não renderiza terceiro botão")


func test_display_reloads_same_weapon_when_art_variant_points_to_new_model() -> void:
	var data := LobbyPanels.player_data(tree)
	var display := preload("res://ui/lobby/arsenal_display.gd").new()
	add_node(display)
	var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, &"nemesis_vortex") as WeaponDefinition
	var item := data.catalog.get_item(&"nemesis_vortex")
	var tuned := weapon.duplicate() as WeaponDefinition
	tuned.model_scene_path = "res://weapons/models/relay_model.tscn"
	display.set_equipped(0, weapon, item, Color.WHITE)
	var orbit := display.find_child("WeaponOrbit1", true, false)
	check_eq(orbit.get_child(0).get_child(0).scene_file_path, weapon.model_scene_path, "a vitrine instancia o mesmo recurso de cena do jogo")
	display.set_equipped(0, tuned, item, Color.WHITE)
	check_eq(orbit.get_child(0).get_child(0).scene_file_path, tuned.model_scene_path, "o visual muda até quando o id continua igual")
	await wait_frames(2)
