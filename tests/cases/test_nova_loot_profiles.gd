extends TestCase


func test_frontier_guard_and_scout_rewards_are_distinct_and_level_gated() -> void:
	var catalog := ItemCatalog.from_registry()
	var loot := LootService.new(catalog, 715)
	var guard := loot.get_table_for_enemy(&"knighty", false)
	var recon := loot.get_table_for_enemy(&"scolitex", false)
	check(guard != null and recon != null, "tabelas registradas")
	if guard == null or recon == null:
		return
	check_eq(guard.id, &"aurora_guard", "guarda usa a sua tabela")
	check_eq(recon.id, &"aurora_recon", "batedor usa a sua tabela")
	for _index in 17:
		var grant := loot.roll_table(guard, 1)
		check_eq(grant.size(), 1, "guarda de nível baixo não concede equipamento avançado")
		check_eq(grant[0][LootService.KEY_ITEM_ID], &"ion_shard", "compensação efetiva")
	var armor := 0
	var legendary := 0
	for _index in 600:
		for entry: Dictionary in loot.roll_table(guard, 18):
			var id: StringName = entry[LootService.KEY_ITEM_ID]
			if id != &"ion_shard":
				armor += 1
				if catalog.get_item_rarity(id) == &"legendary":
					legendary += 1
	check(armor > 65 and armor < 190, "armadura não é prêmio de toda derrota")
	check(legendary > 0 and legendary < armor / 5, "lendária permanece excepcional")


func test_enemy_notifies_only_items_written_to_inventory() -> void:
	var service := PlayerDataService.new()
	service.listen_global_events = false
	service.register_save_sections = false
	add_node(service)
	var before := service.inventory.get_amount(&"ion_shard")
	var granted := service.handle_enemy_defeated(&"knighty", Vector3.ZERO, false)
	var visible := 0
	for entry: Dictionary in granted:
		if entry[LootService.KEY_ITEM_ID] == &"ion_shard":
			visible += int(entry[LootService.KEY_AMOUNT])
	check_eq(visible, service.inventory.get_amount(&"ion_shard") - before, "HUD e inventário usam a mesma quantia")
	check(visible > 0, "guarda entrega o material real")
