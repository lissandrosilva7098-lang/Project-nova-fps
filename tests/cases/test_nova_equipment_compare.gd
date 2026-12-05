extends TestCase

const UI = preload("res://ui/lobby/guardian_equipment.gd")


func test_equipment_comparison_uses_actual_values_and_rarity() -> void:
	var item := ItemDefinition.new()
	item.required_level = 3
	var selected := WeaponDefinition.new()
	selected.damage = 15.0
	selected.pellets = 3
	selected.fire_rate_rpm = 240.0
	selected.magazine_size = 8
	selected.range_meters = 22.0
	var compared := WeaponDefinition.new()
	compared.damage = 35.0
	var label := UI.comparison_text(item, selected, compared, "Rara")
	check(label.contains("Rara") and label.contains("3"), "raridade e nível visíveis")
	check(label.contains("45 (+10)"), "dano usa todos os projéteis e diferença real")
	check(label.contains("240") and label.contains("22 m"), "mostra cadência e alcance reais")
	check(label.contains("8 no carregador"), "mostra capacidade real")


func test_missing_synthesis_weapon_cannot_be_granted_by_picker() -> void:
	var data := PlayerDataService.new()
	data.listen_global_events = false
	data.register_save_sections = false
	add_node(data)
	var ctrl := UI.new()
	add_node(ctrl)
	ctrl.setup(data)
	var item := data.catalog.get_item(&"lumen")
	check(not data.inventory.has_item(item.id), "receita não vem no kit inicial")
	var picker := ctrl.pickers[item.slot] as OptionButton
	var found := false
	for i in picker.item_count:
		if picker.get_item_metadata(i) == item.id:
			found = true
			check(picker.is_item_disabled(i), "arma bloqueada até criação")
			picker.item_selected.emit(i)
			check(not data.inventory.has_item(item.id), "sinal do menu não ignora a Síntese")
			break
	check(found, "arma da estação aparece como informativa")
