extends TestCase

const COUNTER := preload("res://ui/lobby/armament_counter.gd")


func test_armament_counter_differentiates_store_and_recipe_without_fabricating_stock() -> void:
	var profile := PlayerDataService.new()
	profile.register_save_sections = false
	profile.listen_global_events = false
	profile.emit_global_events = false
	add_node(profile)
	var shop := COUNTER.new()
	shop.setup(profile, true)
	add_node(shop)
	var factory := COUNTER.new()
	factory.setup(profile, false)
	add_node(factory)
	check_eq(shop.name, &"BrannCounter", "balcão de Brann-7")
	check_eq(factory.name, &"FarolFabricator", "terminal do Farol")
	check(shop.find_child("SelectRecipe_meridian", true, false) == null, "balcão não fabrica")
	check(shop.find_child("SelectOffer_meridian", true, false) == null, "vitrine lista apenas estoque")
	check(factory.find_child("SelectRecipe_meridian", true, false) != null, "o Farol fabrica Meridian")
	check(shop.get_entry_focus() != null and factory.get_entry_focus() != null, "há foco inicial em ambos os painéis")
	check_eq(profile.buy_weapon_from_vendor(&"meridian"), Inventory.ExchangeResult.INVALID, "fora do estoque")
	var offer := shop.find_child("SelectOffer_relay", true, false) as Button
	check(offer != null, "oferta Relay exibida")
	if offer == null:
		return
	offer.pressed.emit()
	check_eq(shop.get_selected_item(), &"relay", "seleciona item sem comprar")
	var buy := shop.find_child("Buy_relay", true, false) as Button
	check(buy != null and buy.disabled, "não compra com saldo insuficiente")
	if buy == null:
		return
	var shards := PlayerDataService.SALVAGE_ITEM_ID
	var cost := profile.get_weapon_vendor_cost(&"relay")
	profile.grant_item(shards, cost + 1)
	check(not buy.disabled, "saldo do inventário atualiza botão")
	buy.pressed.emit()
	check(profile.inventory.has_item(&"relay") and buy.disabled, "entrega real única")
	check_eq(profile.inventory.get_amount(shards), 1, "troca atômica desconta exatamente o preço")
	check_eq(profile.buy_weapon_from_vendor(&"relay"), Inventory.ExchangeResult.EXISTING_ITEM, "duplicata bloqueada no serviço")
	check_eq(profile.inventory.get_amount(shards), 1, "duplicata não debita")


func test_orion_terminals_show_real_3d_and_recipe_progress() -> void:
	var profile := PlayerDataService.new()
	profile.register_save_sections = false
	profile.listen_global_events = false
	profile.emit_global_events = false
	add_node(profile)
	var factory := COUNTER.new()
	factory.setup(profile, false)
	add_node(factory)
	await wait_frames(2)
	var choice := factory.find_child("SelectRecipe_meridian", true, false) as Button
	check(choice != null, "a receita real segue selecionável")
	if choice == null:
		return
	choice.pressed.emit()
	var meter := factory.find_child("ArmamentMaterialsMeter", true, false) as ProgressBar
	var requirements := factory.find_child("ArmamentRequirements", true, false) as Label
	var availability := factory.find_child("ArmamentAvailability", true, false) as Label
	var inspect := factory.find_child("InspectionModelRoot", true, false)
	check(meter != null and requirements != null and availability != null, "contabilidade e estado visíveis no terminal")
	check(inspect != null and inspect.get_child_count() == 1, "prévia instancia modelo 3D real")
	if meter == null or requirements == null or availability == null:
		return
	var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, &"meridian") as WeaponDefinition
	if inspect != null and definition != null and inspect.get_child_count() == 1:
		check_eq(inspect.get_child(0).scene_file_path, definition.model_scene_path, "a mesma cena 3D usada pelo equipamento")
	var cost := profile.get_synthesis_cost(&"meridian")
	profile.grant_item(PlayerDataService.SALVAGE_ITEM_ID, cost - 1)
	check_eq(int(meter.value), cost - 1, "medidor reflete recursos reais")
	check_eq(int(meter.max_value), cost, "máximo é o preço real")
	check(availability.text.contains("Falta 1 fragmento"), "a falta é explicada em vez de apenas desabilitar")
	profile.grant_item(PlayerDataService.SALVAGE_ITEM_ID, 1)
	var synth := factory.find_child("Synthesize_meridian", true, false) as Button
	check(synth != null and not synth.disabled, "um fragmento a mais libera a síntese")
	if synth != null:
		synth.pressed.emit()
		var notice := factory.find_child("ArmamentNotice", true, false) as Label
		check(notice.visible and notice.text.contains("Síntese concluída"), "feedback distinto de conclusão")
		check(profile.inventory.has_item(&"meridian"), "a interface não simula a entrega")
