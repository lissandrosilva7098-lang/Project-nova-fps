extends TestCase

const EQUIPEMENT := preload("res://ui/lobby/guardian_equipment.gd")


func test_builds_tab_embeds_two_equipment_columns_and_actual_operator() -> void:
	var panel := LobbyPanels.build(LobbyPanels.ARSENAL, tree)
	add_node(panel)
	await wait_frames(3)
	var builds_tab := panel.find_child("OpenArsenalBuilds", true, false) as Button
	var catalog_tab := panel.find_child("OpenArsenalCatalog", true, false) as Button
	var builds := panel.find_child("BuildLoadout", true, false) as Control
	var catalog := panel.find_child("ArsenalWorkbench", true, false) as Control
	check(builds_tab != null and catalog_tab != null and catalog != null, "Arsenal tem abas de catálogo e builds reais")
	if builds_tab == null or catalog_tab == null or catalog == null:
		return
	check(catalog.visible, "catálogo permanece como ponto de entrada e atalhos existentes continuam")
	builds_tab.pressed.emit()
	await wait_frames(2)
	builds = panel.find_child("BuildLoadout", true, false) as Control
	check(builds != null and builds.visible and not catalog.visible, "aba abre a sala de builds")
	if builds == null:
		return
	var weapons := builds.find_child("WeaponLoadoutColumn", true, false) as Control
	var armor := builds.find_child("ArmorLoadoutColumn", true, false) as Control
	var operator := builds.find_child("BuildOperator", true, false) as Control
	var visual := builds.find_child("OperatorPreview", true, false) as CharacterVisual
	check(weapons != null and armor != null and operator != null and visual != null, "estrutura usa o protagonista e os dois grupos")
	if weapons == null or armor == null or operator == null or visual == null:
		return
	check(weapons.position.x < operator.position.x and operator.position.x < armor.position.x,
		"modelo fica entre as colunas no viewport lógico mobile")
	var scroll := panel.find_child("Scroll", true, false) as ScrollContainer
	var last_armor := armor.find_child("InspectSlot_class_item", true, false) as Control
	check(last_armor != null and last_armor.get_global_rect().end.y <= scroll.get_global_rect().end.y + 0.5,
		"todas as peças aparecem sem rolar na abertura da aba em Android")
	check(visual.model_scene != null and visual.get_meshes().size() > 0, "maquete exibe o operador 3D de verdade")
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		check(weapons.find_child("InspectSlot_%s" % slot, true, false) is Button, "slot de arma real %s" % slot)
	for slot: StringName in LoadoutSlots.ARMOR_SLOTS:
		check(armor.find_child("InspectSlot_%s" % slot, true, false) is Button, "slot de armadura real %s" % slot)
	catalog_tab.pressed.emit()
	await wait_frames(2)
	check(catalog.visible and not builds.visible, "retorna ao catálogo sem trocar de cena")
	builds_tab.pressed.emit()
	await wait_frames(2)
	check(builds.visible and builds.find_children("OperatorPreview", "", true, false).size() == 1,
		"voltar à aba reutiliza a maquete e o painel")


func test_armor_inspect_equip_save_and_apply_use_owned_items() -> void:
	var data := PlayerDataService.new()
	data.listen_global_events = false
	data.register_save_sections = false
	data.emit_global_events = false
	add_node(data)
	data.grant_xp(2000)
	data.inventory.add_item(&"starwolf_chest")
	var room := EQUIPEMENT.new()
	add_node(room)
	room.setup(data)
	var chest := room.find_child("InspectSlot_chest", true, false) as Button
	var picker := room.pickers[LoadoutSlots.CHEST] as OptionButton
	var equip := room.find_child("EquipBuildCandidate", true, false) as Button
	check(chest != null and picker != null and equip != null, "slot de peito tem fluxo vistoriável")
	if chest == null or picker == null or equip == null:
		return
	chest.pressed.emit()
	var owned_index := -1
	for i in picker.item_count:
		if picker.get_item_metadata(i) == &"starwolf_chest":
			owned_index = i
			break
	check(owned_index >= 0 and not picker.is_item_disabled(owned_index), "peça possuída e no nível aparece como elegível")
	if owned_index < 0:
		return
	picker.item_selected.emit(owned_index)
	check_eq(data.loadout.get_equipped(LoadoutSlots.CHEST), &"vigil_chest", "inspecionar não troca a armadura sozinho")
	var subtitle := room.find_child("BuildInspectionSubtitle", true, false) as Label
	var stats := room.find_child("BuildInspectionStats", true, false) as Label
	check(subtitle.text.contains("RARA") and stats.text.contains("Resistência  8"),
		"raridade e atributos vêm da definição real da couraça")
	equip.pressed.emit()
	check_eq(data.loadout.get_equipped(LoadoutSlots.CHEST), &"starwolf_chest", "equipar troca o loadout real")
	(room.find_child("SaveEquipmentBuild", true, false) as Button).pressed.emit()
	check_eq(data.loadout.saved_builds["0"]["chest"], "starwolf_chest", "combinação registra também a armadura")
	data.equip_item(&"vigil_chest")
	(room.find_child("ApplyEquipmentBuild", true, false) as Button).pressed.emit()
	check_eq(data.loadout.get_equipped(LoadoutSlots.CHEST), &"starwolf_chest", "aplicar combinação restaura a couraça")
	var active := room.find_child("SelectBuild1", true, false) as Button
	check(active.text.contains("ATIVA"), "identifica configuração aplicada comparando todos os espaços")
	await wait_frames(2)
