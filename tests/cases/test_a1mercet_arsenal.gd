extends TestCase

const IDS: Array[StringName] = [&"challenger", &"point", &"hitpoints", &"codreanu"]
const PLAYER := preload("res://player/player.tscn")


func test_a1mercet_original_models_have_working_combat_anchors() -> void:
	for id: StringName in IDS:
		var def := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		check(def != null and def.validate().is_empty(), "definição válida: %s" % id)
		if def == null:
			continue
		var model := add_node((load(def.model_scene_path) as PackedScene).instantiate()) as Node3D
		var muzzle := model.get_node_or_null(^"Muzzle") as Marker3D
		var right := model.get_node_or_null(^"GripRight") as Marker3D
		var support := model.get_node_or_null(^"GripLeft") as Marker3D
		var sight := model.get_node_or_null(^"SightAnchor") as Marker3D
		check(muzzle != null and right != null and support != null and sight != null,
			"encaixes de mira e mãos existem: %s" % id)
		if muzzle != null and right != null:
			check(muzzle.position.z < right.position.z - 0.10, "o cano aponta à frente da empunhadura")
		var receiver := model.find_child("Receiver", true, false) as MeshInstance3D
		var magazine := model.find_child("Magazine", true, false) as MeshInstance3D
		check(receiver != null and magazine != null, "o GLB é a arma real e inclui carregador separado")
		if receiver != null:
			var paint := receiver.get_active_material(0) as BaseMaterial3D
			check(paint != null and paint.albedo_texture != null and paint.normal_enabled
				and paint.normal_texture != null, "material PBR tem cor e normal do autor")
			if paint != null:
				for map: Texture2D in [paint.albedo_texture, paint.normal_texture,
						paint.roughness_texture, paint.metallic_texture]:
					check(map != null and map.get_size() == Vector2(4096, 4096),
						"o modelo de jogo usa o mapa nativo de 4K: %s" % id)
					if map != null:
						check(map.resource_path.begins_with("res://assets/models/weapons/a1mercet/native_4k/"),
							"uso do arquivo original publicado, não upscale de mapa menor")
		check(ResourceLoader.exists(def.icon_path, "Texture2D"), "ícone do próprio modelo disponível")
		var item := PlayerData.catalog.get_item(id)
		var slot: StringName = LoadoutSlots.KINETIC
		if def.get_ammo_kind() == WeaponDefinition.AmmoKind.SPECIAL:
			slot = LoadoutSlots.ENERGY
		elif def.is_heavy():
			slot = LoadoutSlots.GLAIVE
		check(item != null and item.weapon_id == id and item.slot == slot,
			"arma aparece no inventário e usa o slot certo")
	check((DataRegistry.get_definition(WeaponDefinition.CATEGORY, &"challenger") as WeaponDefinition).has_unlimited_reserve(),
		"Challenger tem reserva infinita")


func test_a1mercet_starter_migrates_old_default_once_and_preserves_custom_primary() -> void:
	var data := PlayerDataService.new()
	data.listen_global_events = false
	data.register_save_sections = false
	data.emit_global_events = false
	add_node(data)
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), &"challenger", "novo perfil já equipado")
	check(data.inventory.has_item(&"challenger"), "novo perfil já possui arma")
	check(data.inventory.has_item(&"nemesis_vortex"), "Nêmesis continua desbloqueada no kit")
	data.inventory.remove_item(&"challenger", 1)
	data.loadout.set_slot_unchecked(LoadoutSlots.KINETIC, &"nemesis_vortex")
	data.reconcile()
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), &"challenger", "perfil antigo ganha a nova primária")
	check(data.inventory.has_item(&"nemesis_vortex"), "migração não toma a arma anterior")
	data.loadout.set_slot_unchecked(LoadoutSlots.KINETIC, &"nemesis_vortex")
	data.reconcile()
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), &"nemesis_vortex", "não reaplica após escolha explícita")
	data.inventory.remove_item(&"challenger", 1)
	data.inventory.add_item(&"relay", 1, true)
	data.loadout.set_slot_unchecked(LoadoutSlots.KINETIC, &"relay")
	data.reconcile()
	check_eq(data.loadout.get_equipped(LoadoutSlots.KINETIC), &"relay", "perfil com outra arma não é sobrescrito")
	check(data.inventory.has_item(&"challenger"), "perfil existente recebe Challenger sem compra")
	for id: StringName in [&"point", &"hitpoints", &"codreanu"]:
		check(id in data.get_weapon_vendor_stock() and data.get_weapon_vendor_cost(id) > 0,
			"arma restante comprável na loja: %s" % id)


func test_a1mercet_challenger_fires_aims_and_reseats_its_real_magazine() -> void:
	add_node(make_floor())
	var player := add_node(PLAYER.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)))
	var gun := player.get_weapon()
	gun.set_loadout([&"challenger", &"zephyr_pulse"])
	check(gun.equip_by_id(&"challenger"), "Challenger equipa no jogador real")
	await wait_physics_frames(8)
	var before: int = gun.magazine
	gun.set_trigger(true)
	await wait_physics_frames(2)
	gun.set_trigger(false)
	check_eq(gun.magazine, before - 1, "um disparo consome um cartucho")
	var animator := gun.get_view_model_animator()
	check(animator.has_magazine(), "animador encontrou o carregador dentro do GLB")
	check(gun.request_reload(), "recarga do controlador aceita")
	var ejected := await wait_until(func() -> bool: return not animator.is_magazine_visible(), 80)
	check(ejected, "o carregador real sai no início")
	var ready := await wait_until(func() -> bool: return not gun.is_reloading(), 180)
	check(ready and animator.is_magazine_visible() and gun.magazine == before,
		"carregador volta, cheio, com a arma pronta sem disparo extra")
	Input.action_press(InputActions.AIM)
	await wait_physics_frames(30)
	check(player.get_camera_rig().is_aiming(), "a mira volta logo após recarregar")
	Input.action_release(InputActions.AIM)


func test_a1mercet_ads_keeps_the_optics_on_center_without_camera_intersection() -> void:
	add_node(make_floor())
	var player := add_node(PLAYER.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)))
	var gun := player.get_weapon()
	var camera := player.get_camera_rig().get_camera()
	gun.set_loadout(IDS)
	for id: StringName in IDS:
		check(gun.equip_by_id(id), "equipada para teste de ADS: %s" % id)
		Input.action_press(InputActions.AIM)
		await wait_physics_frames(32)
		var model := gun.get_view_model()
		var view := camera.global_transform.affine_inverse()
		var sight := model.get_node(^"SightAnchor") as Marker3D
		var image := view * sight.global_position
		check(absf(image.x) < 0.035 and absf(image.y) < 0.035 and image.z < -0.19, "mira no eixo: %s %s" % [id, image])
		var nearest := -INF
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if part.mesh == null or not part.visible or str(part.name).begins_with("Muzzle"):
				continue
			var aabb := part.mesh.get_aabb()
			for corner in 8:
				nearest = maxf(nearest, (view * part.global_transform * aabb.get_endpoint(corner)).z)
		check(nearest < -camera.near - 0.024, "estoque não atravessa a câmera em ADS: %s %.3f" % [id, nearest])
		Input.action_release(InputActions.AIM)
		await wait_physics_frames(4)
