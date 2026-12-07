extends TestCase


func test_catalog_uses_three_roles_and_only_three_gun_rarities() -> void:
	var catalog := ItemCatalog.from_registry()
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		for item in catalog.get_items_for_slot(slot):
			if item.has_tag(ItemDefinition.TAG_PENDING_WEAPON):
				continue
			var gun := DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition
			check(gun != null, "tem definição: " + String(item.weapon_id))
			if gun == null:
				continue
			check(item.rarity in [&"common", &"epic", &"legendary"], "raridade válida para " + String(gun.id))
			match slot:
				LoadoutSlots.KINETIC:
					check(gun.has_unlimited_reserve(), "primária usa reserva infinita")
				LoadoutSlots.ENERGY:
					check_eq(item.rarity, &"legendary", "secundária é lendária")
					check_eq(gun.get_ammo_kind(), WeaponDefinition.AmmoKind.SPECIAL, "secundária usa especial")
					check(not gun.is_heavy(), "secundária fica na troca com toque")
				LoadoutSlots.GLAIVE:
					check(gun.is_heavy(), "pesada entra na troca longa")
					check(gun.is_melee() or gun.get_ammo_kind() == WeaponDefinition.AmmoKind.HEAVY,
						"pesada usa cartucho dedicado, lâmina não usa cartucho")


func test_primary_switch_reload_and_hud_with_no_reserve() -> void:
	var gun := WeaponController.new()
	add_node(gun)
	gun.auto_advance = false
	gun.equip_by_id(&"nemesis_vortex")
	gun.reserve = 0
	gun.magazine = 0
	check(gun.request_reload(), "primária continua recarregando mesmo com a reserva numérica vazia")
	gun.advance(gun.definition.reload_seconds + 0.05)
	check_eq(gun.magazine, gun.definition.magazine_size, "carregador completo após a duração normal")
	check_eq(gun.reserve, 0, "primária não usa reserva numérica")
	check_eq(gun.definition.format_reserve(0), "∞", "mostrador explicita reserva infinita")


func test_special_and_heavy_remain_finite_across_switch_respawn_and_travel() -> void:
	var gun := WeaponController.new()
	add_node(gun)
	gun.auto_advance = false
	var loadout := Loadout.new(ItemCatalog.from_registry())
	gun.bind_limited_ammo(loadout.limited_ammo)
	gun.set_loadout([&"nemesis_vortex", &"zephyr_pulse", &"caldera"])
	gun.equip_from_loadout(&"zephyr_pulse")
	check_eq(gun.reserve, 0, "só o primeiro pente vem pronto de início")
	check_eq(gun.get_heavy_firearm_slots(), [2] as Array[int], "só Caldeira entra na troca longa de armas de fogo")
	check_eq(gun.get_weapon_in_slot(1).format_reserve(0), "0", "especial não recebe ∞")
	gun.magazine = 0
	gun.ammo_changed.emit(0, 0)
	check(not gun.request_reload(), "sem pacote, secundária vazia não recarrega")
	check(gun.collect_magazine(WeaponDefinition.AmmoKind.HEAVY), "reserva pesada guardada recebe cartucho pesado")
	check_eq(gun.reserve, 0, "pesada não abastece especial")
	check(not gun.collect_magazine(WeaponDefinition.AmmoKind.COMMON), "primária não rouba o pacote")
	gun.refill_ammo()
	check_eq(gun.magazine, 0, "renascer não criou munição especial")
	check(gun.switch_to_slot(0), "troca para primária")
	gun.advance(1.0)
	gun.set_loadout([&"nemesis_vortex", &"meridian", &"caldera"])
	gun.set_loadout([&"nemesis_vortex", &"zephyr_pulse", &"caldera"])
	check(gun.switch_to_slot(1), "reequipar secundária")
	gun.advance(1.0)
	check_eq(gun.magazine, 0, "sair e voltar no Arsenal não cria munição")
	var section := LoadoutSaveSection.new(loadout)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(section.capture_state()))
	var restored := Loadout.new(loadout.catalog)
	LoadoutSaveSection.new(restored).restore_state(saved, section.get_section_version())
	var next_area := WeaponController.new()
	add_node(next_area)
	next_area.bind_limited_ammo(restored.limited_ammo)
	next_area.set_loadout([&"nemesis_vortex", &"zephyr_pulse", &"caldera"])
	next_area.equip_from_loadout(&"zephyr_pulse")
	check_eq(next_area.magazine, 0, "pente usado sobrevive ao save e à próxima cena")
	check(next_area.get_ammo_for(&"caldera").y > 0, "reserva guardada sobrevive ao save")
	check(next_area.collect_magazine(WeaponDefinition.AmmoKind.SPECIAL), "especial repõe secundária")
	check(next_area.request_reload(), "pacote especial permite a próxima recarga")


func test_explicit_special_odds_are_lower_than_heavy_at_every_tier() -> void:
	for tier in range(3):
		var specials := 0
		var heavies := 0
		for i in 1000:
			var kind := LootService.ammo_kind_for_roll((float(i) + 0.5) / 1000.0, tier == 1, tier == 2)
			if kind == WeaponDefinition.AmmoKind.SPECIAL:
				specials += 1
			elif kind == WeaponDefinition.AmmoKind.HEAVY:
				heavies += 1
		check_eq(specials, [50, 120, 210][tier], "taxa de munição especial")
		check_eq(heavies, [240, 420, 650][tier], "taxa de munição pesada")
		check(specials < heavies, "especial é mais rara que pesada")


func test_old_equipment_is_remapped_without_consuming_owned_items() -> void:
	var kit := PlayerDataService.new()
	kit.register_save_sections = false
	kit.listen_global_events = false
	kit.emit_global_events = false
	add_node(kit)
	kit.inventory.add_item(&"meridian", 1)
	kit.inventory.add_item(&"caldera", 1)
	var old := {"kinetic":"meridian", "energy":"caldera", "helmet":"vigil_helmet"}
	kit.loadout_section.restore_state({"slots":old, "builds":{"0":old}}, 1)
	kit.reconcile()
	check_eq(kit.loadout.get_equipped(LoadoutSlots.KINETIC), &"nemesis_vortex", "primária inicial repõe espaço vazio após migração")
	check_eq(kit.loadout.get_equipped(LoadoutSlots.ENERGY), &"meridian", "Meridiano passa para o novo slot")
	check_eq(kit.loadout.get_equipped(LoadoutSlots.GLAIVE), &"caldera", "Caldeira passa para pesada")
	check(kit.inventory.has_item(&"meridian") and kit.inventory.has_item(&"caldera"), "inventário conserva as armas anteriores")
	check_eq(kit.loadout.saved_builds["0"]["energy"], "meridian", "build antigo continua utilizável")



func test_legacy_collision_keeps_equipped_slot_and_reconciles_original_ownership() -> void:
	var kit := PlayerDataService.new()
	kit.register_save_sections = false
	kit.listen_global_events = false
	kit.emit_global_events = false
	add_node(kit)
	kit.loadout_section.restore_state({"slots":{"kinetic":"meridian", "energy":"zephyr_pulse"}}, 1)
	kit.reconcile()
	check_eq(kit.loadout.get_equipped(LoadoutSlots.ENERGY), &"zephyr_pulse", "secundária já equipada não muda")
	check(kit.inventory.has_item(&"meridian"), "propriedade antiga foi preservada apesar do slot ocupado")
