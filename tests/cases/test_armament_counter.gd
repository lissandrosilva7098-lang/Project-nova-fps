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
