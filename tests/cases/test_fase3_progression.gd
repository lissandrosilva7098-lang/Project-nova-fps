extends TestCase
## Fase 3 (A4): itens, raridades, inventário, loadout, atributos, progressão,
## loot, recompensas de missão e save (migração de save antigo e corrupção
## isolada por seção).

const SAVE_MANAGER_SCRIPT := preload("res://save_system/save_manager.gd")
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
## Slot usado pelos testes de save (os arquivos existentes são guardados e
## devolvidos intactos ao fim).
const TEST_SLOT := 3
const RARITY_IDS: Array[StringName] = [&"common", &"uncommon", &"epic", &"rare", &"legendary", &"exotic"]
const VIGIL_SET: Array[StringName] = [&"vigil_helmet", &"vigil_gauntlets", &"vigil_chest", &"vigil_legs", &"vigil_cloak"]
const STARWOLF_SET: Array[StringName] = [
	&"starwolf_helmet", &"starwolf_gauntlets", &"starwolf_chest", &"starwolf_legs", &"starwolf_cloak"]


## Instância própria do serviço, sem SaveManager e (por padrão) sem EventBus.
## Com o autoload `PlayerData` registrado, o serviço global também escuta o EventBus.
## Os testes que emitem sinais globais o desligam enquanto medem a instância do teste:
## assim os números são só dela e o progresso/save reais não são alterados.
func _set_global_listening(enabled: bool) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var global := tree.root.get_node_or_null(^"PlayerData") if tree != null else null
	if global == null:
		return
	var pairs := [[EventBus.enemy_defeated, &"_on_enemy_defeated"], [EventBus.mission_completed, &"_on_mission_completed"]]
	for pair: Array in pairs:
		var sig: Signal = pair[0]
		var callback := Callable(global, pair[1])
		if enabled and not sig.is_connected(callback):
			sig.connect(callback)
		elif not enabled and sig.is_connected(callback):
			sig.disconnect(callback)


func _make_data(use_event_bus: bool = false) -> PlayerDataService:
	var data := PlayerDataService.new()
	data.register_save_sections = false
	data.listen_global_events = use_event_bus
	data.emit_global_events = use_event_bus
	add_node(data)
	return data


func _armor(item_id: StringName, slot: StringName, stats: Dictionary, rarity: StringName = &"common",
		level: int = 1) -> ItemDefinition:
	var item := ItemDefinition.new()
	item.id = item_id
	item.slot = slot
	item.rarity = rarity
	item.required_level = level
	for stat: StringName in stats:
		item.stats[stat] = int(stats[stat])
	return item


func _grant_ids(grants: Array[Dictionary]) -> String:
	var parts := PackedStringArray()
	for grant: Dictionary in grants:
		parts.append("%s:%d" % [grant[LootService.KEY_ITEM_ID], grant[LootService.KEY_AMOUNT]])
	return ",".join(parts)


# --- Definições ----------------------------------------------------------------

func test_definitions_are_registered_and_valid() -> void:
	var catalog := ItemCatalog.from_registry()
	check_eq(catalog.get_rarity_ids(), RARITY_IDS, "as raridades de equipamento e armas, em ordem de tier")
	check(catalog.get_item_count() >= 19, "itens iniciais registrados (%d)" % catalog.get_item_count())
	var problems := catalog.validate_all()
	check(problems.is_empty(), "catálogo sem problemas: %s" % "; ".join(problems))
	for rarity_id: StringName in RARITY_IDS:
		var rarity := catalog.get_rarity(rarity_id)
		check(rarity != null and rarity.validate().is_empty(), "raridade %s válida" % rarity_id)
	check(catalog.get_rarity(&"common").drop_weight > catalog.get_rarity(&"legendary").drop_weight,
		"comum cai mais que lendária")
	# Armas existentes viram itens que apontam para a WeaponDefinition.
	var vortex := catalog.get_item(&"nemesis_vortex")
	check(vortex != null and vortex.rarity == &"epic" and vortex.slot == LoadoutSlots.KINETIC,
		"Vórtice Nêmesis: épico, primária")
	check(DataRegistry.has_definition(WeaponDefinition.CATEGORY, vortex.weapon_id), "weapon_id do Vórtice existe")
	var zephyr := catalog.get_item(&"zephyr_pulse")
	check(zephyr != null and zephyr.rarity == &"legendary" and zephyr.slot == LoadoutSlots.ENERGY,
		"Pulso Zéfiro: lendário, secundária")
	var glaive := catalog.get_item(&"eclipse_glaive")
	check(glaive != null and glaive.rarity == &"legendary" and glaive.slot == LoadoutSlots.GLAIVE,
		"Glaive Eclipse: lendária, espaço glaive")
	check(glaive.has_tag(ItemDefinition.TAG_PENDING_WEAPON)
		or DataRegistry.has_definition(WeaponDefinition.CATEGORY, glaive.weapon_id),
		"glaive: arma existe ou está marcada como pendente")
	# Armadura: os 5 espaços em pelo menos 2 raridades, com atributos na faixa.
	for slot: StringName in LoadoutSlots.ARMOR_SLOTS:
		var rarities := {}
		for item: ItemDefinition in catalog.get_items_for_slot(slot):
			rarities[item.rarity] = true
			check(item.visual_part != &"" and item.material_variant != &"",
				"%s tem peça visual e variação de material" % item.id)
		check(rarities.size() >= 2, "espaço %s com ≥ 2 raridades (%d)" % [slot, rarities.size()])
	# Inimigo atual aponta para uma tabela existente e dá xp.
	var crawler := DataRegistry.get_definition(EnemyDefinition.CATEGORY, &"crawler") as EnemyDefinition
	check(catalog.get_loot_table(crawler.loot_table_id) != null, "tabela de drop do Rastreador existe")
	check(crawler.xp_reward > 0, "Rastreador dá xp")
	check(catalog.get_loot_table(LootService.DEFAULT_BOSS_TABLE) != null, "tabela padrão de chefe existe")


func test_invalid_definitions_report_problems() -> void:
	var bad := ItemDefinition.new()
	bad.id = &"bad_item"
	bad.slot = &"shoulder"
	check(not bad.validate().is_empty(), "espaço inexistente é problema")
	var weapon := ItemDefinition.new()
	weapon.id = &"bad_weapon"
	weapon.slot = LoadoutSlots.KINETIC
	check(not weapon.validate().is_empty(), "arma sem weapon_id é problema")
	var stacked := _armor(&"stacked", LoadoutSlots.HELMET, {})
	stacked.max_stack = 5
	check(not stacked.validate().is_empty(), "equipamento empilhável é problema")
	var unknown_stat := _armor(&"odd", LoadoutSlots.HELMET, {&"luck": 3})
	check(not unknown_stat.validate().is_empty(), "atributo inexistente é problema")
	var too_strong := _armor(&"strong", LoadoutSlots.HELMET, {&"focus": EquipmentStats.MAX_POINTS_PER_ITEM + 1})
	check(not too_strong.validate().is_empty(), "atributo acima do teto por peça é problema")
	var material := ItemDefinition.new()
	material.id = &"odd_material"
	material.max_stack = 10
	material.stats[&"focus"] = 2
	check(not material.validate().is_empty(), "material com atributos é problema")
	# Regra cruzada: soma de atributos fora da faixa da raridade.
	var catalog := ItemCatalog.from_registry()
	catalog.add_definition(_armor(&"weak_legendary", LoadoutSlots.HELMET, {&"focus": 2}, &"legendary"))
	var problems := "; ".join(catalog.validate_all())
	check(problems.contains("weak_legendary"), "armadura lendária fraca demais é apontada")
	var table := LootTable.new()
	table.id = &"bad_table"
	table.fallback_min_amount = 5
	table.fallback_max_amount = 1
	check(not table.validate().is_empty(), "faixa de material invertida é problema")


# --- Inventário ----------------------------------------------------------------

func test_inventory_adds_stacks_removes_and_respects_capacity() -> void:
	var catalog := ItemCatalog.from_registry()
	var inventory := Inventory.new(catalog, 3)
	var added_log: Array[String] = []
	inventory.item_added.connect(func(item_id: StringName, amount: int) -> void:
		added_log.append("%s:%d" % [item_id, amount]))
	check_eq(inventory.add_item(&"ion_shard", 5), 5, "material entra")
	check_eq(inventory.add_item(&"ion_shard", 3), 3, "material empilha")
	check_eq(inventory.get_amount(&"ion_shard"), 8, "pilha somada")
	var stack_limit := catalog.get_item(&"ion_shard").max_stack
	check_eq(inventory.add_item(&"ion_shard", stack_limit), stack_limit - 8, "pilha para no máximo")
	check_eq(inventory.get_amount(&"ion_shard"), stack_limit, "pilha cheia")
	check_eq(inventory.add_item(&"ion_shard", 1), 0, "pilha cheia não aceita mais")
	check_eq(inventory.add_item(&"vigil_helmet"), 1, "equipamento entra")
	check_eq(inventory.add_item(&"vigil_helmet"), 0, "equipamento não duplica")
	check_eq(inventory.add_item(&"no_such_item"), 0, "item inexistente não entra")
	check_eq(inventory.add_item(&"vigil_chest"), 1, "terceira entrada")
	check(inventory.is_full(), "capacidade 3 atingida")
	check_eq(inventory.add_item(&"vigil_legs"), 0, "entrada nova não cabe")
	check_eq(inventory.add_item(&"vigil_legs", 1, true), 1, "ignore_capacity devolve equipamento em uso")
	check_eq(inventory.remove_item(&"ion_shard", 4), 4, "remove parte da pilha")
	check_eq(inventory.get_amount(&"ion_shard"), stack_limit - 4, "pilha diminuiu")
	check_eq(inventory.remove_item(&"vigil_chest", 10), 1, "remove só o que existe")
	check(not inventory.has_item(&"vigil_chest"), "entrada some ao zerar")
	check_eq(inventory.get_item_ids(), [&"ion_shard", &"vigil_helmet", &"vigil_legs"] as Array[StringName],
		"ordem de chegada preservada")
	check_eq(added_log.size(), 6, "um item_added por entrada efetiva")


func test_inventory_save_data_survives_garbage_and_keeps_unknown_ids() -> void:
	var catalog := ItemCatalog.from_registry()
	var inventory := Inventory.new(catalog)
	var discarded := inventory.load_save_data([
		{"id": "vigil_helmet", "amount": 1},
		{"id": "ion_shard", "amount": 12.0},
		{"id": 5, "amount": 1},
		"lixo",
		{"id": "vigil_chest", "amount": "muitos"},
		{"id": "Maiusculo", "amount": 1},
		{"id": "future_item", "amount": 2},
	])
	check_eq(discarded, 4, "4 entradas malformadas descartadas")
	check(inventory.has_item(&"vigil_helmet"), "entrada boa fica")
	check_eq(inventory.get_amount(&"ion_shard"), 12, "número do JSON (float) vira int")
	check(not inventory.has_item(&"future_item"), "id desconhecido não aparece no jogo")
	var saved := JSON.stringify(inventory.to_save_data())
	check(saved.contains("future_item"), "id desconhecido é regravado (não se perde)")
	check_eq(inventory.load_save_data("texto"), 1, "lista inválida conta como descarte")
	check_eq(inventory.get_entry_count(), 0, "lista inválida deixa vazio")


# --- Loadout e atributos ---------------------------------------------------------

func test_loadout_validates_slot_ownership_and_level() -> void:
	var catalog := ItemCatalog.from_registry()
	var progression := PlayerProgression.new()
	var inventory := Inventory.new(catalog)
	var loadout := Loadout.new(catalog, inventory, progression)
	var changes: Array[String] = []
	loadout.equipped_changed.connect(func(slot: StringName, item_id: StringName) -> void:
		changes.append("%s=%s" % [slot, item_id]))
	for item_id: StringName in [&"vigil_helmet", &"starwolf_helmet", &"nemesis_vortex", &"zephyr_pulse"]:
		inventory.add_item(item_id)
	check_eq(loadout.equip(&"eclipse_helmet"), Loadout.Result.NOT_OWNED, "sem o item no inventário")
	check_eq(loadout.equip(&"no_such_item"), Loadout.Result.UNKNOWN_ITEM, "item inexistente")
	check_eq(loadout.equip_in_slot(&"shoulder", &"vigil_helmet"), Loadout.Result.UNKNOWN_SLOT, "espaço inexistente")
	check_eq(loadout.equip_in_slot(LoadoutSlots.ARMS, &"vigil_helmet"), Loadout.Result.WRONG_SLOT, "capacete nos braços")
	check_eq(loadout.equip(&"starwolf_helmet"), Loadout.Result.LEVEL_TOO_LOW, "nível 1 não usa peça de nível 3")
	check_eq(loadout.equip(&"vigil_helmet"), Loadout.Result.OK, "capacete comum equipa")
	check_eq(loadout.get_equipped(LoadoutSlots.HELMET), &"vigil_helmet", "capacete no espaço")
	check_eq(loadout.equip(&"vigil_helmet"), Loadout.Result.OK, "reequipar o mesmo item é ok")
	progression.add_xp(PlayerProgression.total_xp_for_level(3))
	check_eq(progression.get_level(), 3, "nível 3")
	check_eq(loadout.equip(&"starwolf_helmet"), Loadout.Result.OK, "com nível 3 equipa")
	check_eq(loadout.equip(&"nemesis_vortex"), Loadout.Result.OK, "arma cinética")
	check_eq(loadout.equip(&"zephyr_pulse"), Loadout.Result.OK, "arma de energia")
	check_eq(loadout.get_weapon_ids(), [&"nemesis_vortex", &"zephyr_pulse", &""] as Array[StringName],
		"armas na ordem da troca, glaive vazio")
	check_eq(loadout.get_equipped_weapon_id(LoadoutSlots.HELMET), &"", "capacete não é arma")
	check(loadout.unequip(LoadoutSlots.HELMET), "desequipa")
	check(not loadout.unequip(LoadoutSlots.HELMET), "desequipar vazio não muda nada")
	check_eq(changes, ["helmet=vigil_helmet", "helmet=starwolf_helmet", "kinetic=nemesis_vortex",
		"energy=zephyr_pulse", "helmet="] as Array[String], "um sinal por troca real")
	check_eq(Loadout.result_to_text(Loadout.Result.LEVEL_TOO_LOW), "nível insuficiente", "texto do resultado")


func test_stat_totals_and_modifiers() -> void:
	var data := _make_data()
	# Kit inicial: série Vigia completa.
	var totals := data.loadout.get_stat_totals()
	check_eq(totals[EquipmentStats.RESILIENCE], 9, "Resistência da série Vigia")
	check_eq(totals[EquipmentStats.MOBILITY], 7, "Mobilidade da série Vigia")
	check_eq(totals[EquipmentStats.RECOVERY], 7, "Recuperação da série Vigia")
	check_eq(totals[EquipmentStats.FOCUS], 3, "Foco da série Vigia")
	check_eq(totals[EquipmentStats.STRENGTH], 4, "Força da série Vigia")
	check_near(data.get_stat_modifier(EquipmentStats.MOBILITY), 1.014, 0.0001, "Mobilidade 7 → +1,4% velocidade")
	check_near(data.get_stat_modifier(EquipmentStats.RESILIENCE), 0.973, 0.0001, "Resistência 9 → −2,7% dano")
	check(data.get_stat_modifier(EquipmentStats.FOCUS) < 1.0, "Foco reduz a recarga")
	check(data.get_stat_modifier(EquipmentStats.STRENGTH) > 1.0, "Força aumenta o corpo a corpo")
	check(data.get_stat_modifier(EquipmentStats.RECOVERY) > 1.0, "Recuperação acelera a regeneração")
	check_eq(data.get_stat_modifier(&"luck"), 1.0, "atributo desconhecido é neutro")
	data.unequip_slot(LoadoutSlots.LEGS)
	check_eq(data.get_stat_points(EquipmentStats.MOBILITY), 3, "tirar as pernas tira a mobilidade delas")
	# Teto: 5 peças com 20 de Mobilidade = 100 pontos, efeito limitado a 50.
	var catalog := ItemCatalog.new()
	var inventory := Inventory.new(catalog)
	var loadout := Loadout.new(catalog, inventory)
	for slot: StringName in LoadoutSlots.ARMOR_SLOTS:
		var item := _armor(StringName("fast_%s" % slot), slot, {EquipmentStats.MOBILITY: 20})
		catalog.add_definition(item)
		inventory.add_item(item.id)
		check_eq(loadout.equip(item.id), Loadout.Result.OK, "equipa %s" % item.id)
	check_eq(loadout.get_stat_points(EquipmentStats.MOBILITY), 100, "pontos brutos somam 100")
	check_near(loadout.get_stat_modifier(EquipmentStats.MOBILITY), 1.10, 0.0001, "teto de 50 pontos → +10%")
	check_eq(EquipmentStats.describe_effect(EquipmentStats.RESILIENCE, 10), "−3,0% dano recebido", "texto do efeito")


# --- Progressão --------------------------------------------------------------------

func test_xp_curve_matches_documented_values() -> void:
	check_eq(PlayerProgression.xp_to_next_level(1), 150, "1→2")
	check_eq(PlayerProgression.xp_to_next_level(5), 486, "5→6")
	check_eq(PlayerProgression.xp_to_next_level(10), 1176, "10→11")
	check_eq(PlayerProgression.xp_to_next_level(19), 3174, "19→20")
	check_eq(PlayerProgression.xp_to_next_level(20), 0, "nível 20 é o máximo")
	check_eq(PlayerProgression.total_xp_for_level(1), 0, "nível 1 começa em 0")
	check_eq(PlayerProgression.total_xp_for_level(20), 25764, "total para o nível 20")
	check_eq(PlayerProgression.level_for_total_xp(149), 1, "149 xp = nível 1")
	check_eq(PlayerProgression.level_for_total_xp(150), 2, "150 xp = nível 2")
	check_eq(PlayerProgression.level_for_total_xp(25763), 19, "1 xp antes do máximo = 19")
	check_eq(PlayerProgression.level_for_total_xp(9999999), 20, "nunca passa de 20")
	var increasing := true
	for level in range(1, PlayerProgression.MAX_LEVEL - 1):
		if PlayerProgression.xp_to_next_level(level + 1) <= PlayerProgression.xp_to_next_level(level):
			increasing = false
		if PlayerProgression.level_for_total_xp(PlayerProgression.total_xp_for_level(level)) != level:
			increasing = false
	check(increasing, "curva crescente e inversa coerente")


func test_level_up_signals_in_order_and_caps() -> void:
	var progression := PlayerProgression.new()
	var levels: Array[int] = []
	var gains: Array[String] = []
	progression.level_up.connect(func(new_level: int) -> void: levels.append(new_level))
	progression.xp_gained.connect(func(amount: int, total: int) -> void: gains.append("%d/%d" % [amount, total]))
	check_eq(progression.add_xp(100), 0, "100 xp não sobe")
	check_near(progression.get_level_progress(), 100.0 / 150.0, 0.001, "progresso no nível")
	check_eq(progression.add_xp(300), 2, "400 xp total: sobe 2 níveis de uma vez")
	check_eq(levels, [2, 3] as Array[int], "um level_up por nível, em ordem")
	check_eq(progression.get_level(), 3, "nível 3")
	check_eq(progression.get_xp_into_level(), 400 - PlayerProgression.total_xp_for_level(3), "sobra dentro do nível")
	check_eq(progression.add_xp(-50), 0, "xp negativa é ignorada")
	check_eq(gains, ["100/100", "300/400"] as Array[String], "xp_gained com valor e total")
	progression.add_xp(PlayerProgression.total_xp_for_level(20))
	check_eq(progression.get_level(), 20, "chega ao nível máximo")
	check(progression.is_max_level(), "nível máximo")
	check_eq(progression.get_level_progress(), 1.0, "barra cheia no máximo")
	var count_before := levels.size()
	progression.add_xp(5000)
	check_eq(levels.size(), count_before, "sem level_up acima do máximo")


# --- Loot ------------------------------------------------------------------------

func test_loot_is_deterministic_by_seed() -> void:
	var catalog := ItemCatalog.from_registry()
	var sequences: Array[String] = []
	for seed_value: int in [1234, 1234, 98765]:
		var loot := LootService.new(catalog)
		loot.set_seed(seed_value)
		var inventory := Inventory.new(catalog)
		var history := PackedStringArray()
		for kill in 300:
			var grants := loot.roll_for_enemy(&"crawler", false, 5, inventory)
			for grant: Dictionary in grants:
				inventory.add_item(grant[LootService.KEY_ITEM_ID], int(grant[LootService.KEY_AMOUNT]))
			history.append("%d[%s]" % [kill, _grant_ids(grants)])
		sequences.append("|".join(history))
	check_eq(sequences[0], sequences[1], "mesma semente → mesmos drops")
	check(sequences[0] != sequences[2], "semente diferente → outra sequência")
	check(sequences[0].contains("starwolf_"), "nível 5 recebe peças Lobo Estelar")


func test_loot_rates_gating_and_no_duplicates() -> void:
	var catalog := ItemCatalog.from_registry()
	var loot := LootService.new(catalog)
	loot.set_seed(42)
	var table := catalog.get_loot_table(&"enemy_common")
	# Taxa de drop (sem inventário: nada é excluído por posse).
	var drops := 0
	var forbidden := PackedStringArray()
	const KILLS := 4000
	for _kill in KILLS:
		var grants := loot.roll_table(table, 1, null)
		if not grants.is_empty():
			drops += 1
		for grant: Dictionary in grants:
			var item := catalog.get_item(grant[LootService.KEY_ITEM_ID])
			if item.required_level > 1 + table.level_margin:
				forbidden.append(String(item.id))
			if item.id != table.fallback_item_id and not item.droppable:
				forbidden.append(String(item.id))
	check_near(float(drops) / KILLS, table.drop_chance, 0.025, "taxa de drop perto de %.2f" % table.drop_chance)
	check(forbidden.is_empty(), "nada acima do nível + folga nem fora de drop: %s" % ",".join(forbidden))
	# Pesos: entre raras e lendárias elegíveis, raras caem mais.
	var weights := loot.get_effective_weights(table)
	var rare_count := 0
	var legendary_count := 0
	for _pick in 3000:
		var rarity := loot.pick_rarity({&"rare": weights[&"rare"], &"legendary": weights[&"legendary"]})
		if rarity == &"rare":
			rare_count += 1
		elif rarity == &"legendary":
			legendary_count += 1
	check_eq(rare_count + legendary_count, 3000, "sempre escolhe uma raridade com peso")
	check(rare_count > legendary_count * 2, "rara (11) cai bem mais que lendária (3,5): %d × %d" % [
		rare_count, legendary_count])
	check_eq(loot.pick_rarity({}), &"", "sem pesos, sem raridade")
	# Quem já tem tudo só recebe material.
	var inventory := Inventory.new(catalog)
	for item_id: StringName in catalog.get_item_ids():
		inventory.add_item(item_id)
	var boss_table := catalog.get_loot_table(&"boss_common")
	var grants := loot.roll_table(boss_table, 20, inventory)
	check_eq(grants.size(), 1, "dois sorteios de material viram uma pilha")
	check_eq(grants[0][LootService.KEY_ITEM_ID], &"ion_shard", "material de compensação")
	var amount := int(grants[0][LootService.KEY_AMOUNT])
	check(amount >= boss_table.fallback_min_amount * 2 and amount <= boss_table.fallback_max_amount * 2,
		"quantidade dentro da faixa (%d)" % amount)
	# Chefe com inventário vazio: 2 peças diferentes, nenhuma repetida.
	var empty := Inventory.new(catalog)
	for _attempt in 50:
		var boss_grants := loot.roll_table(boss_table, 20, empty)
		check_eq(boss_grants.size(), 2, "chefe sempre dá 2 itens")
		if boss_grants.size() == 2:
			check(boss_grants[0][LootService.KEY_ITEM_ID] != boss_grants[1][LootService.KEY_ITEM_ID],
				"sem repetição na mesma derrota")
	check_eq(loot.get_xp_reward(&"crawler", false), 10, "xp do Rastreador vem da definição")
	check_eq(loot.get_xp_reward(&"unknown_boss", true), LootService.DEFAULT_BOSS_XP, "chefe sem definição: xp padrão")
	check(loot.get_table_for_enemy(&"unknown_boss", true) == boss_table, "chefe sem definição: tabela padrão")


func test_enemy_defeat_grants_xp_and_loot_through_event_bus() -> void:
	var acquired: Array[String] = []
	var xp_events: Array[int] = []
	var on_item := func(item_id: StringName, rarity: StringName, amount: int) -> void:
		acquired.append("%s/%s/%d" % [item_id, rarity, amount])
	var on_xp := func(_amount: int, total: int) -> void: xp_events.append(total)
	EventBus.item_acquired.connect(on_item)
	EventBus.xp_gained.connect(on_xp)
	var data := _make_data(true)
	data.loot.set_seed(7)
	var granted: Array[int] = [0]
	data.loot_granted.connect(func(grants: Array[Dictionary], _position: Vector3) -> void:
		granted[0] += grants.size())
	check(acquired.is_empty(), "kit inicial não gera aviso de item recebido")
	_set_global_listening(false)
	for _kill in 40:
		EventBus.enemy_defeated.emit(&"crawler", Vector3(1.0, 0.0, 2.0), false)
	_set_global_listening(true)
	EventBus.item_acquired.disconnect(on_item)
	EventBus.xp_gained.disconnect(on_xp)
	check_eq(data.progression.get_total_xp(), 400, "40 Rastreadores = 400 xp")
	check_eq(data.get_level(), 3, "400 xp = nível 3")
	check(xp_events.size() >= 40 and xp_events[-1] >= 400, "xp_gained repassado ao EventBus")
	check(granted[0] > 0, "alguma derrota rendeu loot (semente 7)")
	check(not acquired.is_empty(), "item_acquired repassado com a raridade")
	for entry: String in acquired:
		var parts := entry.split("/")
		check_eq(StringName(parts[1]), data.catalog.get_item_rarity(StringName(parts[0])), "raridade de %s" % parts[0])


func test_real_enemy_death_emits_enemy_defeated() -> void:
	add_node(make_floor())
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.position = Vector3(3.0, 0.05, -2.0)
	add_node(enemy)
	await wait_physics_frames(3)
	var events: Array[Dictionary] = []
	var on_defeated := func(enemy_id: StringName, position: Vector3, is_boss: bool) -> void:
		events.append({"id": enemy_id, "position": position, "boss": is_boss})
	EventBus.enemy_defeated.connect(on_defeated)
	var death_position := enemy.global_position
	enemy.get_health().apply_damage(DamageInfo.create(1000.0, null))
	EventBus.enemy_defeated.disconnect(on_defeated)
	check_eq(events.size(), 1, "enemy_defeated emitido uma vez")
	if events.size() == 1:
		check_eq(events[0]["id"], &"crawler", "id da definição")
		check((events[0]["position"] as Vector3).distance_to(death_position) < 0.001, "posição da morte")
		check_eq(events[0]["boss"], false, "inimigo comum não é chefe")


# --- Recompensas de missão ---------------------------------------------------------

func test_mission_rewards_apply_xp_and_items() -> void:
	var data := _make_data(true)
	var applied: Array[String] = []
	data.rewards_applied.connect(func(mission_id: StringName, xp: int, item_ids: Array[StringName]) -> void:
		applied.append("%s:%d:%s" % [mission_id, xp, ",".join(item_ids)]))
	var levels: Array[int] = []
	var on_level := func(new_level: int) -> void: levels.append(new_level)
	EventBus.level_up.connect(on_level)
	_set_global_listening(false)
	EventBus.mission_completed.emit(&"assault_zenith_core", {"xp": 700.0, "items": [&"eclipse_glaive", "no_such_item", 42]})
	_set_global_listening(true)
	EventBus.level_up.disconnect(on_level)
	check_eq(data.progression.get_total_xp(), 700, "xp da missão aplicada")
	check_eq(data.get_level(), 4, "700 xp = nível 4")
	check_eq(levels, [2, 3, 4] as Array[int], "level_up repassado ao EventBus")
	check(data.inventory.has_item(&"eclipse_glaive"), "glaive recebido")
	check_eq(applied, ["assault_zenith_core:700:eclipse_glaive"] as Array[String], "só o que foi entregue")
	check_eq(data.equip_item(&"eclipse_glaive"), Loadout.Result.OK, "glaive equipa no espaço glaive")
	check_eq(data.get_equipped_weapon_id(LoadoutSlots.GLAIVE), &"eclipse_glaive", "id de arma do glaive")
	# Recompensa repetida vira Fragmentos Iônicos (lendária = 8).
	var shards_before := data.inventory.get_amount(&"ion_shard")
	data.apply_mission_rewards(&"assault_zenith_core", {"xp": 0, "items": ["eclipse_glaive"]})
	check_eq(data.inventory.get_amount(&"ion_shard") - shards_before,
		data.catalog.get_rarity(&"legendary").duplicate_salvage, "repetido vira material pela raridade")
	data.apply_mission_rewards(&"broken", {"xp": "abc", "items": "x"})
	check_eq(data.progression.get_total_xp(), 700, "recompensa malformada não quebra nada")


# --- Save ------------------------------------------------------------------------

func test_save_roundtrip_through_json() -> void:
	var source := _make_data()
	source.grant_xp(PlayerProgression.total_xp_for_level(6) + 37)
	for item_id: StringName in STARWOLF_SET:
		source.grant_item(item_id)
	source.grant_item(&"ion_shard", 25)
	for item_id: StringName in STARWOLF_SET:
		check_eq(source.equip_item(item_id), Loadout.Result.OK, "equipa %s" % item_id)
	var saved := {}
	for section: SaveSection in source.get_save_sections():
		saved[String(section.get_section_id())] = JSON.parse_string(JSON.stringify(section.capture_state()))
	var target := _make_data()
	for section: SaveSection in target.get_save_sections():
		section.restore_state(saved[String(section.get_section_id())], section.get_section_version())
	check_eq(target.reconcile(), 0, "save íntegro não precisa de correção")
	check_eq(target.get_level(), source.get_level(), "nível restaurado")
	check_eq(target.progression.get_total_xp(), source.progression.get_total_xp(), "xp restaurada")
	check_eq(target.inventory.get_item_ids(), source.inventory.get_item_ids(), "inventário restaurado")
	check_eq(target.inventory.get_amount(&"ion_shard"), 25, "pilha restaurada")
	check_eq(target.loadout.get_equipped_items(), source.loadout.get_equipped_items(), "loadout restaurado")
	check_eq(target.get_stat_modifier(EquipmentStats.MOBILITY), source.get_stat_modifier(EquipmentStats.MOBILITY),
		"atributos iguais depois de carregar")


func test_save_manager_old_save_and_isolated_corruption() -> void:
	var backups := _backup_slot_files()
	var manager: Node = SAVE_MANAGER_SCRIPT.new()
	add_node(manager)
	var profile := ProfileSaveSection.new()
	manager.register_section(profile)
	var data := _make_data()
	data.attach_to_save_manager(manager)
	var path: String = manager.get_slot_path(TEST_SLOT)

	# 1) Save antigo (Fase 02): só a seção de perfil.
	data.grant_xp(5000)
	data.grant_item(&"starwolf_legs")
	check(_write_raw_save(path, {"profile": {"version": 1, "data": {"profile_name": "Antigo", "playtime_seconds": 90.0}}}),
		"save antigo gravado")
	check(manager.load_slot(TEST_SLOT), "save antigo carrega")
	check_eq(profile.profile_name, "Antigo", "perfil preservado")
	check_eq(data.get_level(), 1, "sem progressão salva: nível 1")
	check(not data.inventory.has_item(&"starwolf_legs"), "sem inventário salvo: estado anterior descartado")
	for item_id: StringName in VIGIL_SET:
		check(data.inventory.has_item(item_id) and data.loadout.is_equipped(item_id), "kit inicial: %s" % item_id)
	check_eq(data.get_equipped_weapon_id(LoadoutSlots.KINETIC), &"nemesis_vortex", "arma inicial equipada")

	# 2) Inventário ilegível; progressão e loadout íntegros.
	check(_write_raw_save(path, {
		"profile": {"version": 1, "data": {"profile_name": "Corrompido"}},
		"inventory": {"version": 1, "data": "lixo"},
		"progression": {"version": 1, "data": {"total_xp": 5000.0}},
		"loadout": {"version": 1, "data": {"slots": {"kinetic": "nemesis_vortex", "helmet": "starwolf_helmet"}}},
	}), "save com inventário corrompido gravado")
	check(manager.load_slot(TEST_SLOT), "carrega mesmo com uma seção corrompida")
	check_eq(profile.profile_name, "Corrompido", "perfil intacto")
	check_eq(data.get_level(), 10, "5000 xp = nível 10 (progressão intacta)")
	check_eq(data.loadout.get_equipped(LoadoutSlots.HELMET), &"starwolf_helmet", "loadout intacto")
	check(data.inventory.has_item(&"starwolf_helmet"), "equipado volta ao inventário (nada se perde)")
	check(data.inventory.has_item(&"vigil_helmet"), "inventário corrompido → kit inicial")

	# 3) Valores errados dentro das seções.
	check(_write_raw_save(path, {
		"profile": {"version": 1, "data": {"profile_name": "Misto"}},
		"inventory": {"version": 1, "data": {"items": [
			{"id": "starwolf_helmet", "amount": 1}, {"id": 5}, "x", {"id": "ion_shard", "amount": 12.0}]}},
		"progression": {"version": 1, "data": {"total_xp": "abc"}},
		"loadout": {"version": 1, "data": {"slots": {
			"kinetic": 7, "helmet": "starwolf_helmet", "chest": "vigil_helmet", "bogus": "x"}}},
	}), "save com valores errados gravado")
	check(manager.load_slot(TEST_SLOT), "carrega com valores errados")
	check_eq(profile.profile_name, "Misto", "perfil intacto")
	check(data.progression_section.last_was_corrupt, "xp inválida detectada")
	check_eq(data.get_level(), 1, "xp inválida → nível 1")
	check_eq(data.inventory_section.last_discarded, 2, "2 entradas ruins descartadas, as boas ficam")
	check_eq(data.inventory.get_amount(&"ion_shard"), 12, "material preservado")
	check_eq(data.loadout.get_equipped(LoadoutSlots.HELMET), &"", "nível 1 não mantém peça de nível 3")
	check(data.inventory.has_item(&"starwolf_helmet"), "a peça continua no inventário")
	check_eq(data.loadout.get_equipped(LoadoutSlots.CHEST), &"", "item no espaço errado sai")
	check_eq(data.get_equipped_weapon_id(LoadoutSlots.KINETIC), &"nemesis_vortex", "sem arma válida → arma inicial")

	# 4) Ida e volta pelo SaveManager e jogo novo.
	data.grant_xp(1000)
	check(manager.save_slot(TEST_SLOT), "grava o slot")
	var header: Dictionary = manager.get_slot_header(TEST_SLOT)
	check_eq(int((header.get("summary", {}) as Dictionary).get("level", 0)), data.get_level(), "nível no resumo do slot")
	data.reset_to_new_game()
	check(manager.load_slot(TEST_SLOT), "recarrega")
	check_eq(data.progression.get_total_xp(), 1000, "xp gravada e lida")
	check(manager.create_new_slot(TEST_SLOT), "jogo novo no slot")
	check_eq(data.get_level(), 1, "jogo novo: nível 1")
	check_eq(data.inventory.get_amount(&"ion_shard"), 0, "jogo novo: sem material")

	data.detach_from_save_manager()
	manager.call(&"delete_slot", TEST_SLOT)
	_restore_slot_files(backups)


func test_reconcile_fixes_incoherent_loadout() -> void:
	var data := _make_data()
	data.grant_xp(PlayerProgression.total_xp_for_level(10))
	data.grant_item(&"eclipse_chest")
	check_eq(data.equip_item(&"eclipse_chest"), Loadout.Result.OK, "nível 10 equipa lendária")
	check(not data.unequip_slot(LoadoutSlots.KINETIC), "arma cinética não fica vazia pelo jogador")
	check_eq(data.discard_item(&"eclipse_chest"), 0, "item equipado não é descartado")
	data.progression.set_total_xp(0)
	data.loadout.set_slot_unchecked(LoadoutSlots.KINETIC, &"")
	data.loadout.set_slot_unchecked(LoadoutSlots.HELMET, &"no_such_item")
	var restored: Array[int] = [0]
	data.data_restored.connect(func() -> void: restored[0] += 1)
	check(data.reconcile() >= 3, "três correções")
	check_eq(data.loadout.get_equipped(LoadoutSlots.CHEST), &"", "nível baixo desequipa")
	check_eq(data.loadout.get_equipped(LoadoutSlots.HELMET), &"", "item inexistente sai")
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), &"nemesis_vortex", "arma inicial volta")
	check_eq(restored[0], 1, "data_restored avisa a gameplay")
	check_eq(data.discard_item(&"eclipse_chest"), 1, "desequipado pode ser descartado")


# --- Auxiliares de arquivo -----------------------------------------------------------

func _slot_file_paths() -> PackedStringArray:
	var base := "%s/slot_%d.sav" % [SAVE_MANAGER_SCRIPT.SAVE_DIRECTORY, TEST_SLOT]
	return PackedStringArray([base, base + SaveFileIO.BACKUP_SUFFIX, base + SaveFileIO.TEMP_SUFFIX])


## Guarda os arquivos do slot de teste que já existiam (save real do usuário).
func _backup_slot_files() -> Dictionary:
	var backups := {}
	for file_path: String in _slot_file_paths():
		if FileAccess.file_exists(file_path):
			backups[file_path] = FileAccess.get_file_as_bytes(file_path)
	return backups


func _restore_slot_files(backups: Dictionary) -> void:
	for file_path: String in _slot_file_paths():
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)
	for file_path: String in backups:
		var file := FileAccess.open(file_path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(backups[file_path])
			file.close()


func _write_raw_save(path: String, sections: Dictionary) -> bool:
	var header := {
		"format_version": SaveMigrations.CURRENT_FORMAT_VERSION,
		"game_version": "0.2.0",
		"saved_at_unix": 0,
		"summary": {},
	}
	return SaveFileIO.write_atomic(path, header, {"sections": sections}) == OK


func test_aurora_builds_round_trip_and_reject_missing_equipment() -> void:
	var data := _make_data()
	var original := data.get_weapon_loadout()
	data.loadout.save_build(0)
	data.grant_item(&"meridian", 1)
	check_eq(data.equip_item(&"meridian"), Loadout.Result.OK, "Meridiano entra no espaço cinético")
	data.loadout.save_build(1)
	var saved := LoadoutSaveSection.new(data.loadout).capture_state()
	var restored := _make_data()
	restored.grant_item(&"meridian", 1)
	LoadoutSaveSection.new(restored.loadout).restore_state(saved, 1)
	check_eq(restored.loadout.apply_build(0), Loadout.Result.OK, "primeira build carregada")
	check_eq(restored.get_weapon_loadout(), original, "combinação original restaurada")
	restored.inventory.remove_item(&"meridian", 1)
	check_eq(restored.loadout.apply_build(1), Loadout.Result.NOT_OWNED, "item ausente impede a aplicação")
	check_eq(restored.get_weapon_loadout(), original, "uma falha preserva cada espaço")
