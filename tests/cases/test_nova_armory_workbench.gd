extends TestCase

const Armory = preload("res://ui/lobby/guardian_armory.gd")


func test_firearm_comparison_uses_actual_values_and_delta_direction() -> void:
	var item := WeaponDefinition.new()
	item.damage = 15.0
	item.pellets = 3
	item.spread_degrees = 0.5
	item.reload_seconds = 1.4
	item.magazine_size = 8
	var equipped := WeaponDefinition.new()
	equipped.damage = 35.0
	equipped.spread_degrees = 0.9
	equipped.reload_seconds = 1.2
	equipped.magazine_size = 10
	var rows := Armory.stat_rows(item, equipped)
	check_eq(rows.size(), 7, "sete linhas de comparativo")
	check_eq(rows[0]["value"], "45", "dano do disparo soma os projéteis")
	check_eq(rows[0]["delta"], "+10.00", "compara arma selecionada com equipada")
	check_eq(rows[2]["tint"], Armory.POSITIVE, "dispersão menor é vantagem")
	check_eq(rows[4]["delta"], "—", "não inventa estabilidade específica")
	check_eq(rows[5]["tint"], Armory.NEGATIVE, "carregador menor é desvantagem")
	check_eq(rows[6]["tint"], Armory.NEGATIVE, "recarga mais longa é desvantagem")


func test_melee_display_has_no_carregador_or_fake_comparison() -> void:
	var melee := WeaponDefinition.new()
	melee.weapon_category = WeaponDefinition.Category.MELEE
	melee.melee_reach_meters = 2.3
	var rows := Armory.stat_rows(melee, WeaponDefinition.new())
	check_eq(rows.size(), 3, "lâmina não recebe parâmetros de arma de fogo")
	check_eq(rows[2]["value"], "2.30 m", "usa alcance da lâmina, não do projétil")
	check_eq(rows[2]["delta"], "—", "não compara alcance de lâmina com arma de fogo")


func test_inventory_categories_and_live_filters() -> void:
	var data := _test_data()
	data.inventory.add_item(&"ion_shard", 9)
	data.inventory.add_item(&"nova_crystal", 2)
	var workbench := Armory.new()
	add_node(workbench)
	workbench.setup(data, true)
	var cycle := workbench.get_entry_focus() as Button
	check_eq(cycle.name, &"CycleInventoryCategory", "controle recebe filtro como entrada")
	check(workbench.find_child("Inspect_ion_shard", true, false) != null, "materiais em posse aparecem")
	for i in 3:
		cycle.pressed.emit()
	check(workbench.find_child("Inspect_ion_shard", true, false) != null, "fragmentos no filtro de materiais")
	check(workbench.find_child("Inspect_nova_crystal", true, false) == null, "cristais não são matéria-prima")
	cycle.pressed.emit()
	check(workbench.find_child("Inspect_nova_crystal", true, false) != null, "cristal é recurso")
	check(workbench.find_child("Inspect_ion_shard", true, false) == null, "filtro tira categorias não selecionadas")


func test_arsenal_selection_does_not_bypass_synthesis() -> void:
	var data := _test_data()
	var arsenal := Armory.new()
	add_node(arsenal)
	arsenal.setup(data, false)
	var lumen := arsenal.find_child("Inspect_lumen", true, false) as Button
	check(lumen != null, "receita aparece para inspeção no Arsenal")
	if lumen == null:
		return
	lumen.pressed.emit()
	var equip := arsenal.find_child("EquipInspectedItem", true, false) as Button
	check(equip != null and equip.disabled and equip.text.contains("Síntese"), "avisa como adquirir, não permite equipar")
	if equip != null:
		equip.pressed.emit()
		check(not data.inventory.has_item(&"lumen"), "sinal direto não concede arma bloqueada")
	await wait_frames(2)


func test_owned_weapon_equips_from_panel_and_build_roundtrips() -> void:
	var data := _test_data()
	data.inventory.add_item(&"lumen")
	var arsenal := Armory.new()
	add_node(arsenal)
	arsenal.setup(data, false)
	var item := arsenal.find_child("Inspect_lumen", true, false) as Button
	check(item != null, "item possuído disponível para inspeção")
	if item == null:
		return
	item.pressed.emit()
	var equip := arsenal.find_child("EquipInspectedItem", true, false) as Button
	var preview_root := arsenal.find_child("InspectionModelRoot", true, false) as Node3D
	check(preview_root != null and preview_root.get_child_count() == 1, "miniatura carrega a cena 3D real da arma")
	check(equip != null and not equip.disabled, "posse suficiente habilita Equipar")
	if equip == null:
		return
	equip.pressed.emit()
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), &"lumen", "equipar muda o loadout usado pelo jogo")
	var profile := preload("res://ui/lobby/guardian_equipment.gd").new()
	add_node(profile)
	profile.setup(data)
	var save := profile.find_child("SaveEquipmentBuild", true, false) as Button
	save.pressed.emit()
	var state := data.loadout_section.capture_state()
	var restored := Loadout.new(data.catalog, data.inventory, data.progression)
	var restored_section := LoadoutSaveSection.new(restored)
	restored_section.restore_state(state, restored_section.get_section_version())
	check_eq(restored.apply_build(0), Loadout.Result.OK, "build guardada e relida pelo save real")
	check_eq(restored.get_equipped(LoadoutSlots.KINETIC), &"lumen", "build repõe a arma escolhida")
	await wait_frames(2)


func test_lobby_entry_points_build_workbench_and_close() -> void:
	for id: StringName in [LobbyPanels.ARSENAL, LobbyPanels.INVENTORY]:
		var panel := LobbyPanels.build(id, tree)
		check(panel != null, "painel existe no caminho real do lobby")
		if panel == null:
			continue
		add_node(panel)
		var target_name := "ArsenalWorkbench" if id == LobbyPanels.ARSENAL else "InventoryWorkbench"
		if id == LobbyPanels.ARSENAL:
			(panel.find_child("OpenArsenalCatalog", true, false) as Button).pressed.emit()
		check(panel.find_child(target_name, true, false) != null, "lobby monta a bancada no painel")
		await wait_frames(2)
		panel.get_close_button().pressed.emit()
		await wait_frames(2)
		check(not is_instance_valid(panel), "Fechar remove o painel e o viewport de inspeção")


func _test_data() -> PlayerDataService:
	var data := PlayerDataService.new()
	data.listen_global_events = false
	data.register_save_sections = false
	add_node(data)
	return data
