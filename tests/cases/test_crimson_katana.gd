extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")


func test_katana_crafted_in_existing_slot_and_not_a_firearm() -> void:
	var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, PlayerKatana.ID) as WeaponDefinition
	check(definition != null and definition.is_melee(), "a Katana está registrada como arma corpo a corpo")
	check_eq(definition.magazine_size, 0, "não possui carregador")
	var player_data := PlayerDataService.new()
	player_data.listen_global_events = false
	player_data.register_save_sections = false
	add_node(player_data)
	if not PlayerKatana.model_is_available():
		check_eq(player_data.get_synthesis_result(PlayerKatana.ID), Inventory.ExchangeResult.INVALID, "não oferece receita sem o modelo")
		return
	player_data.grant_item(PlayerDataService.SALVAGE_ITEM_ID, 8)
	check(player_data.get_synthesis_recipe_ids().has(PlayerKatana.ID), "receita na Síntese")
	check_eq(player_data.synthesize_weapon(PlayerKatana.ID), Inventory.ExchangeResult.OK, "criação usa inventário")
	check_eq(player_data.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID), 0, "consome oito fragmentos")
	check_eq(player_data.equip_item(PlayerKatana.ID), Loadout.Result.OK, "equipa no inventário existente")
	check_eq(player_data.get_equipped_weapon_id(LoadoutSlots.GLAIVE), PlayerKatana.ID, "ocupa espaço corpo a corpo")
	var controller := WeaponController.new()
	add_node(controller)
	controller.set_loadout([&"zephyr_pulse", PlayerKatana.ID])
	check_eq(controller.get_loadout(), [&"zephyr_pulse"], "não entra no ciclo de armas de fogo")
	check(not controller.equip_by_id(PlayerKatana.ID), "controlador de tiro não equipa a lâmina")


func test_katana_sweep_uses_reach_collision_pose_and_no_ammo() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	var katana := player.get_node("Katana") as PlayerKatana
	if not PlayerKatana.model_is_available():
		var scene := PackedScene.new()
		var plain := Node3D.new()
		scene.pack(plain)
		plain.free()
		katana.model_override = scene
	var target := make_block(Vector3(0, 1.21, -1.75), Vector3(0.45, 1.30, 0.50))
	target.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	health.max_health = 250.0
	target.add_child(health)
	add_node(target)
	await wait_physics_frames(30)
	var previous := PlayerData.loadout.get_equipped(LoadoutSlots.GLAIVE)
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, PlayerKatana.ID)
	var gun := player.get_weapon()
	var id := gun.definition.id
	var ammo := gun.get_ammo_for(id)
	check(katana.toggle_drawn(), "saca a lâmina antes de usar o gatilho")
	var action := InputEventAction.new()
	action.action = InputActions.FIRE
	action.pressed = true
	player._input(action)
	await wait_physics_frames(7)
	check(katana.is_swinging(), "ação real iniciou o golpe")
	check_eq(health.current_health, 250.0, "não aplica dano antes do quadro de contato")
	var view := player.find_child("CrimsonKatanaView", true, false) as Node3D
	var body := player.find_child("CrimsonKatanaHand", true, false) as Node3D
	check(view != null and view.visible, "golpe em primeira pessoa mostra a lâmina")
	check(body != null and not body.visible, "versão da mão fica escondida em primeira pessoa")
	await wait_physics_frames(34)
	check(not katana.is_swinging() and view != null and view.visible, "lâmina sacada retorna ao repouso")
	check_near(250.0 - health.current_health, 46.0 * PlayerData.get_stat_modifier(EquipmentStats.STRENGTH),
		0.05, "um único corte acerta o alvo próximo")
	check_eq(gun.get_ammo_for(id), ammo, "golpe não mexe na munição")
	check_eq(gun.definition.id, id, "arma de fogo selecionada permanece")
	var before := health.current_health
	add_node(make_block(Vector3(0, 1.0, -1.10), Vector3(1.6, 2.0, 0.20)))
	var rig := player.get_camera_rig()
	rig.set_preview_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(32)
	player._input(action)
	await wait_physics_frames(9)
	check(body != null and body.visible and view != null and not view.visible, "terceira pessoa troca para a lâmina na mão")
	await wait_physics_frames(36)
	check_eq(health.current_health, before, "o corte não atravessa a parede")
	check_eq(gun.get_ammo_for(id), ammo, "munição também intacta em terceira pessoa")
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)


func test_katana_draw_persists_uses_own_grip_and_clears_on_firearm_swap() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
	var rig := player.get_camera_rig()
	rig.set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	var katana := player.get_node("Katana") as PlayerKatana
	if not PlayerKatana.model_is_available():
		var scene := PackedScene.new()
		var plain := Node3D.new()
		scene.pack(plain)
		plain.free()
		katana.model_override = scene
	await wait_physics_frames(15)
	var gun := player.get_weapon()
	var other: StringName = &"nemesis_vortex" if gun.definition.id != &"nemesis_vortex" else &"zephyr_pulse"
	gun.set_loadout([gun.definition.id, other])
	var previous := PlayerData.loadout.get_equipped(LoadoutSlots.GLAIVE)
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, PlayerKatana.ID)
	check(katana.toggle_drawn(), "sacar mantém a katana, sem iniciar um ataque")
	await wait_physics_frames(10)
	var blade := katana.get_fps_blade()
	var arms := player.find_child("FpsArmRig", true, false) as FpsArmRig
	check(katana.is_drawn() and not katana.is_swinging() and blade != null and blade.visible, "katana sacada em repouso")
	if arms != null and blade != null:
		var skeletons := arms.find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			var skeleton := skeletons[0] as Skeleton3D
			var hand := skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.R"))
			var palm := skeleton.to_global(hand * Vector3(0.0, 0.05, -0.03))
			check(blade.global_position.distance_to(palm) < 0.02, "lâmina fica na palma resolvida")
		check(arms.transform.is_equal_approx(Transform3D.IDENTITY), "lâmina não gira todos os braços")
	check(katana.try_swing() > 0.0, "katana sacada pode cortar")
	await wait_physics_frames(48)
	check(katana.is_drawn() and not katana.is_swinging(), "golpe devolve postura sacada, não à arma de fogo")
	check(gun.switch_to_slot(1), "inicia a troca no seletor normal")
	check(not katana.is_drawn() and not katana.is_blade_active(), "troca de arma guarda a katana")
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)


func test_atelier_glb_preserves_grip_axis_profile_and_mobile_budget() -> void:
	if not PlayerKatana.model_is_available():
		return # The licensed model can be excluded from source-sharing builds.
	var packed := load(PlayerKatana.MODEL_PATH) as PackedScene
	var prop := packed.instantiate() as Node3D
	add_node(prop)
	var parts := prop.find_children("*", "MeshInstance3D", true, false)
	check_eq(parts.size(), 1, "one consolidated prop")
	if parts.size() != 1:
		return
	var part := parts[0] as MeshInstance3D
	check(part.name.begins_with("CrimsonKatana_Carmesim_Atelie"), "runtime loads the remodeled visual")
	var bounds := AABB()
	var first := true
	var hand_vertices := 0
	var triangles := 0
	var out_of_grip_profile := 0
	for i: int in part.mesh.get_surface_count():
		var arrays := part.mesh.surface_get_arrays(i)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		triangles += floori(float(indices.size() if not indices.is_empty() else verts.size()) / 3.0)
		for v: Vector3 in verts:
			var point := prop.to_local(part.to_global(v))
			if first:
				bounds = AABB(point, Vector3.ZERO)
				first = false
			else:
				bounds = bounds.expand(point)
			if absf(point.z) <= 0.052:
				hand_vertices += 1
				if absf(point.x) > 0.0155 or absf(point.y) > 0.0255:
					out_of_grip_profile += 1
	check_near(bounds.size.z, 1.03, 0.002, "retains original blade length")
	check_near(bounds.end.z, 0.1184, 0.002, "retains pommel position relative to the palm")
	check_near(bounds.position.z, -0.9116, 0.002, "blade still extends toward Godot -Z")
	check(hand_vertices > 0 and out_of_grip_profile == 0, "braided grip stays inside the inherited palm envelope")
	check(triangles > 2800 and triangles <= 4300, "visual topology is within Android triangle budget")
	check(part.mesh.get_surface_count() <= 9, "bounded material batches")
