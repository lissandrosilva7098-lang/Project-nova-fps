extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const ID := &"fio_boreal"


func _profile() -> PlayerDataService:
	var data := PlayerDataService.new()
	data.listen_global_events = false
	data.register_save_sections = false
	add_node(data)
	return data


func test_boreal_real_synthesis_catalog_and_save() -> void:
	var data := _profile()
	var item := data.catalog.get_item(ID)
	check(item != null and item.slot == LoadoutSlots.GLAIVE and item.rarity == &"legendary", "item distinto, lendário e pesado")
	var blade := DataRegistry.get_definition(WeaponDefinition.CATEGORY, ID) as WeaponDefinition
	check(blade != null and blade.is_melee() and blade.validate().is_empty(), "definição de lâmina válida")
	check_eq(blade.get_ammo_kind(), WeaponDefinition.AmmoKind.NONE, "sem consumo de munição")
	check_eq(data.get_synthesis_cost(ID), 18, "custo real em fragmentos")
	check(data.get_synthesis_result(ID) != Inventory.ExchangeResult.OK, "não libera sem recursos")
	data.grant_item(PlayerDataService.SALVAGE_ITEM_ID, 18)
	check_eq(data.synthesize_weapon(ID), Inventory.ExchangeResult.OK, "Síntese concede novo item")
	check_eq(data.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID), 0, "custo debitado")
	check_eq(data.equip_item(ID), Loadout.Result.OK, "equipável no Arsenal")
	var saved: Dictionary = {}
	for section: SaveSection in data.get_save_sections():
		saved[section.get_section_id()] = section.capture_state()
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(saved))
	var restored := _profile()
	for section: SaveSection in restored.get_save_sections():
		section.restore_state(decoded[String(section.get_section_id())], section.get_section_version())
	restored.reconcile()
	check_eq(restored.get_equipped_weapon_id(LoadoutSlots.GLAIVE), ID, "equipamento restaurado")
	check(restored.inventory.has_item(ID), "compra persistida")


func test_boreal_real_draw_damage_and_switch_back() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	var blade_ctrl := player.get_node("Katana") as PlayerKatana
	var target := make_block(Vector3(0, 1.2, -2.50), Vector3(0.42, 1.25, 0.20))
	target.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	health.max_health = 200
	target.add_child(health)
	add_node(target)
	await wait_physics_frames(26)
	var kit := PlayerData.loadout
	var previous := kit.get_equipped(LoadoutSlots.GLAIVE)
	kit.set_slot_unchecked(LoadoutSlots.GLAIVE, ID)
	check(blade_ctrl.toggle_drawn(), "saca Boreal pelo controlador real")
	await wait_physics_frames(5)
	var sword := blade_ctrl.get_fps_blade()
	check(sword != null and sword.name == &"FioBorealView" and sword.visible, "modelo próprio visível em primeira pessoa")
	if sword != null:
		var visual := sword.find_child("Mesh", true, false) as MeshInstance3D
		check(visual != null and visual.mesh != null, "cena contém a malha licenciada")
		if visual != null and visual.mesh != null:
			var material := visual.mesh.surface_get_material(0) as BaseMaterial3D
			check(material != null and material.albedo_texture != null and material.normal_enabled and material.emission_enabled, "PBR e emissão importados")
		check_eq(sword.get_meta(&"ribbon_tint", Color.BLACK), Color(0.22, 0.78, 1.0), "efeito da lâmina ciano")
	var delay := blade_ctrl.try_swing()
	check_near(delay, 60.0 / 68.0, 0.001, "cadência mais lenta que Katana")
	await wait_physics_frames(10)
	check_eq(health.current_health, 200.0, "dano somente no quadro de contato")
	await wait_physics_frames(12)
	check_near(200.0 - health.current_health, 57.0 * PlayerData.get_stat_modifier(EquipmentStats.STRENGTH), 0.05, "golpe registrado no alcance estendido")
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(22)
	var held := player.find_child("FioBorealHand", true, false) as Node3D
	check(held != null and held.visible and sword != null and not sword.visible, "mão correta em terceira pessoa")
	kit.set_slot_unchecked(LoadoutSlots.GLAIVE, &"vestigio_ion")
	check(not blade_ctrl.is_blade_active(), "troca de equipamento guarda Boreal")
	check(blade_ctrl.toggle_drawn() and blade_ctrl.is_dagger_active(), "punhal original permanece selecionável")
	kit.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)
