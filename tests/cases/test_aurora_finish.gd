extends TestCase

const MODELS := [
	preload("res://weapons/models/vesper_model.tscn"),
	preload("res://weapons/models/lumen_model.tscn"),
	preload("res://weapons/models/meridian_model.tscn"),
	preload("res://weapons/models/caldera_model.tscn"),
	preload("res://weapons/models/relay_model.tscn"),
]


func test_aurora_models_use_normal_and_roughness_without_undoing_emission() -> void:
	for scene: PackedScene in MODELS:
		var model := scene.instantiate()
		add_node(model)
		var enhanced := 0
		var emissive := 0
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh == null:
				continue
			for material_index in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(material_index) as StandardMaterial3D
				if material == null:
					continue
				if material.normal_enabled and material.normal_texture != null and material.roughness_texture != null:
					enhanced += 1
				if material.emission_enabled:
					emissive += 1
		check(enhanced >= 3, "três superfícies PBR na arma %s" % scene.resource_path)
		check(emissive > 0, "identidade emissiva preservada em %s" % scene.resource_path)


func test_aurora_detailed_finish_loads_2k_maps_and_switches_back() -> void:
	var prior := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	var prior_preset := GameSettings.get_string(SettingKeys.GRAPHICS_PRESET)
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, true)
	var model := (MODELS[0] as PackedScene).instantiate()
	add_node(model)
	var detailed := 0
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for slot: int in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(slot) as StandardMaterial3D
			if mat != null and mat.albedo_texture != null and "_2k_" in mat.albedo_texture.resource_path:
				detailed += 1
				check_eq(mat.albedo_texture.get_width(), 2048, "o mapa de cor é 2K de origem")
				check_eq(mat.normal_texture.get_width(), 2048, "o normal de superfície é 2K")
				check_eq(mat.roughness_texture.get_width(), 2048, "a rugosidade é 2K")
	check(detailed >= 3, "Vésper recebe os acabamentos 2K via sua cena real")
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for slot: int in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(slot) as StandardMaterial3D
			check(mat == null or mat.normal_texture == null or not "_2k_" in mat.normal_texture.resource_path,
				"a arma na mão volta ao material leve sem reinstanciar")
	if prior_preset != SettingsSchema.CUSTOM_PRESET:
		GameSettings.apply_graphics_preset(StringName(prior_preset))
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, prior)
