extends TestCase

const AMMO_SCENE := preload("res://combat/ammo_pickup.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")


class TestLootSave extends "res://save_system/save_manager.gd":
	func get_slot_path(slot: int) -> String:
		return "user://novatest_ground_loot_%d.sav" % slot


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
	drop.call(&"_physics_process", 50.0)
	check(not drop.is_queued_for_deletion(), "munição recusada não some por prazo arbitrário")
	weapon.reserve = maxi(0, weapon.definition.reserve_ammo - 5)
	await wait_physics_frames(5)
	check_eq(weapon.reserve, weapon.definition.reserve_ammo, "área física do drop repõe a reserva real")
	check(not is_instance_valid(drop), "munição recolhida não pode ser recolhida duas vezes")


func test_walk_over_ground_loot_from_enemy_and_restore_collected_inventory() -> void:
	var service := _new_service()
	var manager := TestLootSave.new()
	add_node(manager)
	service.attach_to_save_manager(manager)
	check(manager.create_new_slot(1), "slot de teste criado")
	var world := Node3D.new()
	add_node(world)
	world.add_child(make_floor())
	var pilot := _new_player_at(world, Vector3(0.68, 0.10, 3.5))
	await wait_physics_frames(5)
	var previous_scene := tree.current_scene
	tree.current_scene = world
	var before := service.inventory.get_amount(&"ion_shard")
	var xp := service.progression.get_total_xp()
	service._on_enemy_defeated(&"knighty", Vector3.ZERO, false)
	await wait_physics_frames(4)
	tree.current_scene = previous_scene
	var marker := world.find_child("Loot_ion_shard", true, false) as LootDropDisplay
	check(marker != null, "derrota gera material físico no chão")
	check(service.progression.get_total_xp() > xp, "XP da derrota não depende da coleta")
	check_eq(service.inventory.get_amount(&"ion_shard"), before, "saque não entra a distância")
	if marker == null:
		return
	var label := marker.get_node("LootName") as Label3D
	check(label.text.contains("MATERIAL") and label.text.contains("Fragmento Iônico") and not label.text.contains("NO INVENTÁRIO"),
		"rótulo informa o que resta no chão")
	var start := pilot.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	var collected_when_crossing := await _wait_for_pickup(marker, 80)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(collected_when_crossing, "cruzar o saque andando coleta sem apertar interagir")
	check(pilot.global_position.distance_to(start) > 1.25, "coleta decorreu de deslocamento real")
	var collected := service.inventory.get_amount(&"ion_shard") - before
	check(collected >= 1, "fragmentos recebidos pela coleta real")
	await wait_physics_frames(4)
	check_eq(service.inventory.get_amount(&"ion_shard"), before + collected, "a mesma área não paga duas vezes")
	service.detach_from_save_manager()
	var restored := _new_service()
	restored.attach_to_save_manager(manager)
	check(manager.load_slot(1), "slot é lido de novo do disco")
	check_eq(restored.inventory.get_amount(&"ion_shard"), before + collected, "o saque coletado continua ao reler o inventário salvo")
	restored.detach_from_save_manager()
	manager.delete_slot(1)


func test_ground_loot_retains_remainder_and_retries_when_room_opens() -> void:
	var service := _new_service()
	var world := Node3D.new()
	add_node(world)
	world.add_child(make_floor())
	_new_player_at(world, Vector3(0.68, 0.10, 0.0))
	await wait_physics_frames(5)
	var maximum := service.inventory.get_max_stack(&"ion_shard")
	service.inventory.add_item(&"ion_shard", maximum - 1)
	_show_ground_drop(world, service, &"ion_shard", 3)
	await wait_physics_frames(8)
	var marker := world.find_child("Loot_ion_shard", false, false) as LootDropDisplay
	check_eq(service.inventory.get_amount(&"ion_shard"), maximum, "a coleta entrega somente a parte que cabe")
	check(marker != null, "pilha cheia deixa o saldo no chão")
	if marker == null:
		return
	check((marker.get_node("LootName") as Label3D).text.contains("×2"), "o saldo correto aparece na placa")
	await wait_physics_frames(17)
	check(is_instance_valid(marker), "repetir a tentativa com inventário cheio não descarta o saldo")
	service.inventory.remove_item(&"ion_shard", 2)
	check(await _wait_for_pickup(marker, 24),
		"abrir espaço ainda sobre o item recolhe o restante")
	check_eq(service.inventory.get_amount(&"ion_shard"), maximum, "sem prêmio duplicado nem unidade perdida")


func test_ground_loot_duplicate_and_overflow_keep_original_until_complete_conversion() -> void:
	var service := _new_service()
	var world := Node3D.new()
	add_node(world)
	world.add_child(make_floor())
	_new_player_at(world, Vector3(0.68, 0.10, 0.0))
	await wait_physics_frames(5)
	var id := &"lumen"
	service.inventory.add_item(id)
	var max_shards := service.inventory.get_max_stack(&"ion_shard")
	service.inventory.add_item(&"ion_shard", max_shards)
	var ratio := service.catalog.get_rarity(service.catalog.get_item(id).rarity).duplicate_salvage
	_show_ground_drop(world, service, id, 1)
	await wait_physics_frames(14)
	var marker := world.find_child("Loot_lumen", false, false) as LootDropDisplay
	check(marker != null, "arma duplicada não some se nem a compensação couber")
	check_eq(service.inventory.get_amount(id), 1, "equipamento duplicado não ocupa outra cópia")
	service.inventory.remove_item(&"ion_shard", ratio)
	check(await _wait_for_pickup(marker, 24),
		"duplicata vira fragmentos somente quando a compensação inteira cabe")
	check_eq(service.inventory.get_amount(id), 1, "conversão não dá outra arma")
	check_eq(service.inventory.get_amount(&"ion_shard"), max_shards, "conversão preserva o valor pela raridade")
	service.inventory.capacity = service.inventory.get_entry_count()
	service.inventory.remove_item(&"ion_shard", ratio)
	_show_ground_drop(world, service, &"point", 1)
	var prior := service.inventory.get_amount(&"ion_shard")
	var overflow_ratio := service.catalog.get_rarity(service.catalog.get_item(&"point").rarity).duplicate_salvage
	await wait_physics_frames(18)
	check_eq(service.inventory.get_amount(&"point"), 0, "arma nova não cabe em entrada lotada")
	check_eq(service.inventory.get_amount(&"ion_shard"), prior + overflow_ratio, "overflow conserva a compensação existente")


func test_ground_loot_does_not_collect_from_across_solid_wall() -> void:
	var service := _new_service()
	var world := Node3D.new()
	add_node(world)
	world.add_child(make_floor())
	var wall := make_block(Vector3(0.68, 1.2, 0.49), Vector3(2.4, 2.4, 0.14))
	world.add_child(wall)
	_new_player_at(world, Vector3(0.68, 0.10, 0.96))
	await wait_physics_frames(5)
	var before := service.inventory.get_amount(&"ion_shard")
	_show_ground_drop(world, service, &"ion_shard", 1)
	await wait_physics_frames(18)
	var marker := world.find_child("Loot_ion_shard", false, false) as LootDropDisplay
	check(marker != null, "mesmo com sensor sobreposto, a parede impede coleta")
	check_eq(service.inventory.get_amount(&"ion_shard"), before, "sem prêmio através da parede")
	wall.queue_free()
	check(await _wait_for_pickup(marker, 26),
		"remover a barreira permite a coleta por proximidade")


func _wait_for_pickup(pickup: LootDropDisplay, frames: int) -> bool:
	if not is_instance_valid(pickup):
		return false
	var pickup_id := pickup.get_instance_id()
	return await wait_until(func() -> bool: return not is_instance_id_valid(pickup_id), frames)


func _new_player_at(world: Node3D, point: Vector3) -> Player:
	var actor := PLAYER_SCENE.instantiate() as Player
	world.add_child(actor)
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, point))
	return actor


func _show_ground_drop(world: Node3D, service: PlayerDataService, item_id: StringName, quantity: int) -> void:
	var grants: Array[Dictionary] = [{LootService.KEY_ITEM_ID: item_id, LootService.KEY_AMOUNT: quantity}]
	LootDropDisplay.present(world, Vector3.ZERO, grants, service)


func test_actual_weapon_item_uses_its_own_model_and_not_a_fake_ammo_box() -> void:
	var service := _new_service()
	var world := Node3D.new()
	add_node(world)
	check_eq(service.grant_item(&"lumen"), 1, "a arma entra no catálogo de posse por um prêmio válido")
	var grants: Array[Dictionary] = [{LootService.KEY_ITEM_ID: &"lumen", LootService.KEY_AMOUNT: 1}]
	LootDropDisplay.present(world, Vector3.ZERO, grants, service)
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
	check_eq(service.inventory.get_amount(&"lumen"), 1, "modelo no chão não entrega cópia antes de alcançar o item")


func _new_service() -> PlayerDataService:
	var service := PlayerDataService.new()
	service.listen_global_events = false
	service.register_save_sections = false
	service.emit_global_events = false
	add_node(service)
	return service
