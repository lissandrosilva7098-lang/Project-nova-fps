extends TestCase

const AMMO_SCENE := preload("res://combat/ammo_pickup.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")


func test_ammo_has_bright_cartridges_and_only_collects_when_needed() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)))
	player.get_weapon().equip_by_id(&"caldera")
	var drop := AMMO_SCENE.instantiate() as Area3D
	drop.position.y = 0.35
	add_node(drop)
	await wait_physics_frames(4)
	var label := drop.get_node("PickupName") as Label3D
	var shell := drop.get_node("CartridgeCenter") as MeshInstance3D
	var material := shell.get_active_material(0) as StandardMaterial3D
	check_eq(label.text, "MUNIÇÃO PESADA", "munição tem identificação própria")
	check(material != null and material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and material.albedo_color.r > 0.8,
		"cartucho com cor legível sem luz direta")
	var weapon := player.get_weapon()
	check(is_instance_valid(drop), "com a reserva cheia o pickup continua no mundo")
	weapon.reserve = maxi(0, weapon.definition.reserve_ammo - 5)
	await wait_physics_frames(5)
	check_eq(weapon.reserve, weapon.definition.reserve_ammo, "área física do drop repõe a reserva real")
	check(not is_instance_valid(drop), "munição recolhida não pode ser recolhida duas vezes")


func test_confirmed_enemy_reward_has_name_amount_and_survives_inventory_save() -> void:
	var service := _new_service()
	var world := Node3D.new()
	add_node(world)
	var previous_scene := tree.current_scene
	tree.current_scene = world
	var before := service.inventory.get_amount(&"ion_shard")
	service._on_enemy_defeated(&"knighty", Vector3.ZERO, false)
	await wait_frames(2)
	tree.current_scene = previous_scene
	var marker := world.find_child("Loot_ion_shard", true, false) as LootDropDisplay
	check(marker != null, "loot real da derrota promove marcador")
	var collected := service.inventory.get_amount(&"ion_shard") - before
	check(collected >= 1, "guardião entrega o fragmento pelo serviço existente")
	if marker != null:
		var label := marker.get_node("LootName") as Label3D
		check(label.text.contains("MATERIAL") and label.text.contains("Fragmento Iônico") and label.text.contains("NO INVENTÁRIO"),
			"marcador não confunde material depositado com cartucho")
		if collected > 1:
			check(label.text.contains("×%d" % collected), "rótulo corresponde à quantidade entregue")
		marker.queue_free()
		await wait_frames(3)
	var restored := _new_service()
	restored.inventory_section.restore_state(service.inventory_section.capture_state(), service.inventory_section.get_section_version())
	check_eq(restored.inventory.get_amount(&"ion_shard"), before + collected, "o loot continua quando a cena visual sai e o save é relido")


func test_actual_weapon_item_uses_its_own_model_and_not_a_fake_ammo_box() -> void:
	var service := _new_service()
	var world := Node3D.new()
	add_node(world)
	check_eq(service.grant_item(&"lumen"), 1, "a arma entra no catálogo de posse por um prêmio válido")
	var grants: Array[Dictionary] = [{LootService.KEY_ITEM_ID: &"lumen", LootService.KEY_AMOUNT: 1}]
	LootDropDisplay.present(world, Vector3.ZERO, grants, service.catalog)
	await wait_frames(2)
	var marker := world.find_child("Loot_lumen", true, false) as LootDropDisplay
	check(marker != null, "armamento concedido tem marcador próprio")
	if marker == null:
		return
	var label := marker.get_node("LootName") as Label3D
	var visual := marker.get_node_or_null("WeaponModel") as Node3D
	check(label.text.contains("ARMA") and label.text.contains("Lúmen P4"), "rótulo deriva do item real")
	check(visual != null and visual.get_child_count() == 1, "modelo real da Lúmen, sem substituir por caixa")
	check(marker.get_node_or_null("WeaponCase") == null, "modelo válido não cai no visual de reserva")
	if visual != null:
		var mark := visual.find_child("MarcaAtelie", true, false) as MeshInstance3D
		check(mark != null, "marcação da arma permanece no loot")
		if mark != null:
			var readable := mark.material_override as StandardMaterial3D
			var source := preload("res://assets/models/weapons/atelier_marks/maker_ink.tres") as StandardMaterial3D
			check(readable != null and readable != source and readable.albedo_texture == source.albedo_texture,
				"marca do loot usa cópia com atlas, sem mutar o material compartilhado")
			check(readable != null and readable.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and
				source.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED,
				"apenas a cópia do loot usa material autoiluminado")
	check_eq(service.inventory.get_amount(&"lumen"), 1, "marcador visual não entrega cópia")


func _new_service() -> PlayerDataService:
	var service := PlayerDataService.new()
	service.listen_global_events = false
	service.register_save_sections = false
	service.emit_global_events = false
	add_node(service)
	return service
