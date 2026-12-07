extends TestCase

const Armory := preload("res://ui/lobby/guardian_armory.gd")
const GLAIVE := &"eclipse_glaive"
const PLAYER := preload("res://player/player.tscn")
const INSPECTION_SCENE := preload("res://weapons/models/eclipse_glaive_inspection.tscn")
const ASSAULT := preload("res://resources/definitions/missions/assault_zenith_core.tres")


func test_glaive_is_the_real_inspected_reward_not_unlocked_by_preview() -> void:
	var data := PlayerDataService.new()
	data.listen_global_events = false
	data.register_save_sections = false
	add_node(data)
	var catalog := Armory.new()
	add_node(catalog)
	catalog.setup(data, false)
	var selector := catalog.find_child("Inspect_eclipse_glaive", true, false) as Button
	check(selector != null, "Glaive aparece no catálogo")
	if selector == null:
		return
	selector.pressed.emit()
	var pivot := catalog.find_child("InspectionModelRoot", true, false) as Node3D
	check(pivot != null and pivot.get_node_or_null("GlaiveEclipseInspection") != null, "prévia utiliza a cena GLB real")
	check(not pivot.rotation.is_zero_approx(), "a haste longa é inspecionada inclinada, sem ser encurtada")
	var equip := catalog.find_child("EquipInspectedItem", true, false) as Button
	check(equip != null and equip.disabled, "prévia não desbloqueia o item")
	check(not data.inventory.has_item(GLAIVE), "inspeção não altera posse")
	check_eq(data.loadout.check_equip(LoadoutSlots.GLAIVE, GLAIVE), Loadout.Result.NOT_OWNED, "sem bypass do loadout")
	check(ASSAULT.reward_items.has(GLAIVE), "a fonte permanece a missão real do assalto")
	var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, GLAIVE) as WeaponDefinition
	check(not data.catalog.get_item(GLAIVE).has_tag(ItemDefinition.TAG_PENDING_WEAPON), "catálogo distingue a versão jogável")
	check(definition != null and definition.is_melee() and definition.validate().is_empty(), "glaive usa uma definição jogável")
	data.apply_mission_rewards(ASSAULT.id, {"xp": 0, "items": ASSAULT.reward_items})
	check(data.inventory.has_item(GLAIVE), "recompensa existente concede o mesmo registro")
	var inventory := Armory.new()
	add_node(inventory)
	inventory.setup(data, true)
	var owned := inventory.find_child("Inspect_eclipse_glaive", true, false) as Button
	check(owned != null, "recompensa está disponível no Inventário")
	if owned == null:
		return
	owned.pressed.emit()
	var inventory_pivot := inventory.find_child("InspectionModelRoot", true, false) as Node3D
	check(inventory_pivot.get_node_or_null("GlaiveEclipseInspection") != null, "ver o modelo também pelo Inventário")
	check_eq(data.equip_item(GLAIVE), Loadout.Result.OK, "equipamento no espaço próprio mantido")
	check_eq(data.get_equipped_weapon_id(LoadoutSlots.GLAIVE), GLAIVE, "slot guarda id original")


func test_glaive_model_has_two_real_parts_pbr_and_meter_scale() -> void:
	var model := INSPECTION_SCENE.instantiate() as Node3D
	add_node(model)
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	check_eq(parts.size(), 2, "haste e cabeça são malhas 3D independentes")
	var bound := AABB()
	var first := true
	var has_pbr := false
	var has_violet_emission := false
	for mesh: MeshInstance3D in parts:
		var box := mesh.global_transform * mesh.get_aabb()
		bound = box if first else bound.merge(box)
		first = false
		for slot: int in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(slot) as StandardMaterial3D
			if mat != null:
				has_pbr = has_pbr or (mat.albedo_texture != null and mat.normal_texture != null and mat.roughness_texture != null)
				has_violet_emission = has_violet_emission or (mat.emission_enabled and mat.emission.b > mat.emission.g + 0.2)
	check_near(bound.size.y, 2.014, 0.06, "escala de uma haste longa em metros")
	check(bound.size.x >= 0.45 and bound.size.z > 0.08, "crescentes e braçadeiras são volumétricos")
	check(has_pbr, "acabamento de albedo, normal e rugosidade realmente importado")
	check(has_violet_emission, "violeta é emissivo, não uma cor acidental de iluminação")


func test_glaive_authored_reward_draws_in_both_views_and_delivers_melee_damage() -> void:
	add_node(make_floor())
	var player := add_node(PLAYER.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)))
	var profile := PlayerData
	var previous_equipment := profile.loadout.get_equipped(LoadoutSlots.GLAIVE)
	var had_reward := profile.inventory.has_item(GLAIVE)
	var rig := player.get_camera_rig()
	rig.set_perspective(CameraRig.Perspective.FIRST_PERSON)
	await wait_physics_frames(9)
	if not had_reward:
		profile.apply_mission_rewards(ASSAULT.id, {"xp": 0, "items": ASSAULT.reward_items})
	check_eq(profile.equip_item(GLAIVE), Loadout.Result.OK, "a recompensa existente equipa no loadout real")
	var melee := player.get_node(^"Katana") as PlayerKatana
	var firearm := player.get_weapon()
	var rounds := firearm.magazine
	check(melee.toggle_drawn(), "saca o Eclipse sem carregar munição")
	await wait_physics_frames(7)
	var attacking := melee.get_fps_blade()
	check(attacking != null and attacking.is_visible_in_tree(), "a arma própria aparece em primeira pessoa")
	if attacking != null:
		var grip := attacking.find_child("GripRight", true, false) as Marker3D
		var blade_tip := attacking.find_child("BladeTip", true, false) as Marker3D
		check(grip != null and grip.global_position.is_equal_approx(attacking.global_position),
			"punho aponta para o centro da empunhadura original")
		check(blade_tip != null and grip != null and blade_tip.global_position.distance_to(grip.global_position) > 0.88,
			"lâmina longa preservada após o ajuste da câmera")
		check_eq(attacking.find_children("*", "MeshInstance3D", true, false).size(), 2,
			"arma usa a haste e a cabeça da prévia, sem malha substituta")
	var dummy := make_block(Vector3(0, 1.15, -2.78), Vector3(0.48, 1.25, 0.22))
	dummy.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	health.max_health = 200.0
	dummy.add_child(health)
	add_node(dummy)
	await wait_physics_frames(4)
	check(melee.try_swing() > 0.59, "ataque da glaive usa o controlador de golpes")
	await wait_physics_frames(11)
	check_eq(health.current_health, 200.0, "dano não adianta o quadro de contato")
	await wait_physics_frames(11)
	check_near(200.0 - health.current_health, 65.0 * profile.get_stat_modifier(EquipmentStats.STRENGTH), 0.05,
		"o golpe alcança o alvo real e aplica dano uma vez")
	check_eq(firearm.magazine, rounds, "golpe não gasta cartuchos")
	rig.set_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(42)
	var third_person := player.find_child("EclipseGlaiveHand", true, false) as Node3D
	check(third_person != null and third_person.is_visible_in_tree() and attacking != null and not attacking.visible,
		"em terceira pessoa é a mesma arma na mão, sem duplicar o modelo de câmera")
	profile.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous_equipment)
	if not had_reward:
		profile.inventory.remove_item(GLAIVE)
