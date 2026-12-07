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


func test_orion_terminals_use_transparent_weapon_images_and_real_recipe_progress() -> void:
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
	var picture := factory.find_child("ProductImage", true, false) as TextureRect
	check(meter != null and requirements != null and availability != null, "contabilidade e estado visíveis no terminal")
	check(picture != null and picture.texture != null, "prévia usa render de catálogo")
	check(factory.find_children("*", "SubViewport", true, false).is_empty(), "não renderiza câmera 3D no terminal")
	if meter == null or requirements == null or availability == null:
		return
	if picture != null and picture.texture != null:
		check_eq(picture.texture.resource_path.get_file(), "meridian.webp", "seleção exibe a imagem da arma certa")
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


func test_counter_images_match_each_offer_and_recipe() -> void:
	var profile := PlayerDataService.new()
	profile.register_save_sections = false
	profile.listen_global_events = false
	profile.emit_global_events = false
	add_node(profile)
	for vendor: bool in [true, false]:
		var counter := COUNTER.new()
		counter.setup(profile, vendor)
		add_node(counter)
		var ids := profile.get_weapon_vendor_stock() if vendor else profile.get_synthesis_recipe_ids()
		var picture := counter.find_child("ProductImage", true, false) as TextureRect
		for id: StringName in ids:
			var control_name := ("SelectOffer_" if vendor else "SelectRecipe_") + String(id)
			var card := counter.find_child(control_name, true, false) as Button
			check(card != null, "item disponível no painel: %s" % id)
			if card == null:
				continue
			card.pressed.emit()
			var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, profile.catalog.get_item(id).weapon_id) as WeaponDefinition
			check(picture != null and picture.texture != null and weapon != null, "render da arma real: %s" % id)
			if picture == null or picture.texture == null or weapon == null:
				continue
			check_eq(picture.texture.resource_path.get_file(), String(weapon.id) + ".webp", "não troca nem reaproveita outra arma")
			var image := picture.texture.get_image()
			check(image != null and image.get_size() == Vector2i(1024, 576), "render 1024×576")
			if image == null:
				continue
			var bounds := image.get_used_rect()
			check(is_zero_approx(image.get_pixel(0, 0).a) and bounds.has_area(), "fundo transparente, arma visível")
			check(bounds.position.x >= 12 and bounds.position.y >= 12 and bounds.end.x <= 1012 and bounds.end.y <= 564, "silhueta cabe inteira")



func test_long_recipe_list_scrolls_without_hiding_product_title() -> void:
	var panel := LobbyPanels.build(LobbyPanels.SYNTHESIS, tree)
	add_node(panel)
	await wait_frames(3)
	var list := panel.find_child("ArmamentSelectionScroll", true, false) as ScrollContainer
	var title := panel.find_child("ArmamentTitle", true, false) as Label
	var last := panel.find_child("SelectRecipe_vestigio_ion", true, false) as Button
	check(list != null and title != null and last != null, "lista de receitas e título da peça são independentes")
	if list == null or last == null or title == null:
		return
	var initial_y := title.get_global_rect().position.y
	last.pressed.emit()
	list.ensure_control_visible(last)
	await wait_frames(2)
	check(list.scroll_vertical > 0, "última receita rola a lista")
	check_eq(title.get_global_rect().position.y, initial_y, "não desloca o título da peça")
