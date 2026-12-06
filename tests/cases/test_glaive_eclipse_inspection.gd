extends TestCase

const Armory := preload("res://ui/lobby/guardian_armory.gd")
const GLAIVE := &"eclipse_glaive"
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
	check(data.catalog.get_item(GLAIVE).has_tag(ItemDefinition.TAG_PENDING_WEAPON), "marcação de combate pendente preservada")
	check(DataRegistry.get_definition(WeaponDefinition.CATEGORY, GLAIVE) == null, "nenhum atributo de combate fictício")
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
