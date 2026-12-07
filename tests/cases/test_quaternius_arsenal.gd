extends TestCase

const IDS: Array[StringName] = [
	&"quaternius_arco", &"quaternius_siroco", &"quaternius_rubra", &"quaternius_pulsar",
	&"quaternius_vigilia", &"quaternius_vertice", &"quaternius_indice",
]
const PLAYER := preload("res://player/player.tscn")
const PREFIX := "res://assets/thirdparty/quaternius_scifi_guns/"


func test_quaternius_all_models_can_be_bought_and_equipped_in_their_real_slots() -> void:
	var profile := PlayerDataService.new()
	profile.listen_global_events = false
	profile.emit_global_events = false
	profile.register_save_sections = false
	add_node(profile)
	profile.inventory.add_item(PlayerDataService.SALVAGE_ITEM_ID, 200)
	var sources := {}
	var roles := {}
	for id: StringName in IDS:
		var stock := profile.get_weapon_vendor_stock()
		var resource := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		check(stock.has(id) and resource != null and resource.validate().is_empty(), "oferta real no jogo: %s" % id)
		if resource == null:
			continue
		check(not profile.inventory.has_item(id), "o catálogo não dá posse sem compra")
		var prior := profile.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID)
		check_eq(profile.buy_weapon_from_vendor(id), Inventory.ExchangeResult.OK, "compra por fragmentos no serviço existente")
		check_eq(profile.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID), prior - profile.get_weapon_vendor_cost(id),
			"pagamento real sem duplicação")
		var item := profile.catalog.get_item(id)
		check_eq(profile.equip_item(id), Loadout.Result.OK, "arma equipada pelo inventário")
		var slot: StringName = {0: LoadoutSlots.KINETIC, 1: LoadoutSlots.ENERGY, 3: LoadoutSlots.GLAIVE}[resource.get_ammo_kind()]
		check_eq(profile.get_equipped_weapon_id(slot), id, "slot reflete munição comum, especial ou pesada")
		var frame := (load(resource.model_scene_path) as PackedScene).instantiate() as Node3D
		add_node(frame)
		var art := frame.get_node(^"AuthoredModel")
		var path := art.scene_file_path
		check(path == PREFIX + "%s.glb" % id and not sources.has(path), "modelo 3D próprio da arma, não um alias")
		sources[path] = true
		check(art.find_children("*", "MeshInstance3D", true, false).size() == 1, "malha autoral do pack")
		roles[[resource.get_ammo_kind(), resource.weapon_category, resource.fire_mode]] = true
	check_eq(sources.size(), 7, "os sete arquivos licenciados viraram armas reais")
	check_eq(roles.size(), 7, "cada arma tem função distinta, não só pintura")


func test_quaternius_real_fps_aim_fire_and_reload() -> void:
	add_node(make_floor())
	var player := add_node(PLAYER.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)))
	var rig := player.get_camera_rig()
	rig.set_perspective(CameraRig.Perspective.FIRST_PERSON)
	var controller := player.get_weapon()
	controller.set_loadout(IDS)
	await wait_physics_frames(6)
	for id: StringName in IDS:
		check(controller.equip_by_id(id), "arma entra na mão via controlador: %s" % id)
		await wait_physics_frames(7)
		var model := controller.get_view_model()
		check(model != null and model.visible, "modelo FPS visível")
		if model == null:
			continue
		var right := model.get_node(^"GripRight") as Marker3D
		var support := model.get_node(^"GripLeft") as Marker3D
		var muzzle := model.get_node(^"Muzzle") as Marker3D
		var sight := model.get_node(^"SightAnchor") as Marker3D
		check(right != null and support != null and muzzle != null and sight != null, "pontos de mão, mira e disparo")
		check(muzzle.position.z < right.position.z - 0.16, "modelo montado com cano para frente")
		Input.action_press(InputActions.AIM)
		await wait_physics_frames(24)
		var camera := rig.get_camera()
		var view := camera.global_transform.affine_inverse()
		var optical_axis := view * sight.global_position
		check(absf(optical_axis.x) < 0.045 and absf(optical_axis.y) < 0.045 and optical_axis.z < -0.20,
			"mira alinha no eixo da câmera: %s %s" % [id, optical_axis])
		var nearest := -INF
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh == null or not mesh.visible:
				continue
			var box := mesh.get_aabb()
			for i: int in 8:
				nearest = maxf(nearest, (view * mesh.global_transform * box.get_endpoint(i)).z)
		check(nearest < -camera.near, "arma não afunda na câmera: %s %.3f" % [id, nearest])
		Input.action_release(InputActions.AIM)
		var loaded := controller.magazine
		controller.set_trigger(true)
		await wait_physics_frames(2)
		controller.set_trigger(false)
		check_eq(controller.magazine, loaded - 1, "disparo usa a munição do sistema existente: %s" % id)
		check(controller.request_reload(), "recarga usa reserva real: %s" % id)
		check(await wait_until(func() -> bool: return not controller.is_reloading(), 168),
			"ciclo de recarga termina: %s" % id)
		check_eq(controller.magazine, loaded, "pente realmente voltou cheio")
