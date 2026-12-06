extends TestCase

const CATALOG := {
	"relay": [Vector3(0, 0.012, -0.616), Vector3(0, 0.112, -0.0675),
		Vector3(0, -0.075, 0.015), Vector3(-0.025, -0.054, -0.29)],
	"zephyr_pulse": [Vector3(0, 0.015, -0.505), Vector3(0, 0.105, -0.07),
		Vector3(0, -0.095, 0.065), Vector3(-0.025, -0.038, -0.29)],
	"vesper": [Vector3(0, 0.012, -0.4908), Vector3(0, 0.112, -0.0615),
		Vector3(0, -0.075, 0.015), Vector3(-0.025, -0.045, -0.23)],
	"caldera": [Vector3(0, 0.012, -0.73), Vector3(0, 0.112, -0.075),
		Vector3(0, -0.075, 0.015), Vector3(-0.026, -0.039, -0.4)],
	"meridian": [Vector3(0, 0.012, -0.96), Vector3(0, 0.112, -0.075),
		Vector3(0, -0.075, 0.015), Vector3(-0.025, -0.05, -0.36)],
}


func test_trim_keeps_grips_muzzle_and_existing_sight_anchors() -> void:
	for id: String in CATALOG:
		var scene := load("res://weapons/models/%s_model.tscn" % id) as PackedScene
		var model := scene.instantiate() as Node3D
		add_node(model)
		for i in 4:
			var marker_name: String = ["Muzzle", "SightAnchor", "GripRight", "GripLeft"][i]
			var marker := model.get_node(marker_name) as Marker3D
			check_eq(marker.position, CATALOG[id][i], "%s: conserva %s" % [id, marker_name])
		var part_path := "Core/Slide/RevestimentoOficina" if id == "vesper" else "Core/RevestimentoOficina"
		var trim := model.get_node(part_path) as Node3D
		var trim_meshes := trim.find_children("*", "MeshInstance3D", true, false)
		check_eq(trim_meshes.size(), 1, "%s: uma malha leve para os painéis" % id)
		check(trim.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"%s: os revestimentos não alteram a colisão nem o encaixe das mãos" % id)
		var geom := trim_meshes.front() as MeshInstance3D
		check_eq(geom.mesh.get_surface_count(), 3, "%s: acabamentos em três superfícies" % id)
		var tri := 0
		for slot in geom.mesh.get_surface_count():
			tri += geom.mesh.surface_get_arrays(slot)[Mesh.ARRAY_INDEX].size() / 3
		check(tri >= 250 and tri <= 1100, "%s: orçamento de triângulos" % id)
		var icon := load("res://assets/ui/icons/weapon_%s.png" % id) as Texture2D
		check(icon != null and icon.get_width() >= 400, "%s: ícone de catálogo carregável" % id)


func test_vesper_trim_follows_existing_cosmetic_slide() -> void:
	var scene := load("res://weapons/models/vesper_model.tscn") as PackedScene
	var model := scene.instantiate() as Node3D
	add_node(model)
	var slide := model.get_node("Core/Slide") as Node3D
	var trim := slide.get_node("RevestimentoOficina") as Node3D
	var rest := trim.global_position
	slide.position += Vector3.BACK * 0.01
	check_near(trim.global_position.distance_to(rest), 0.01, 0.0001,
		"placas da Vésper acompanham o recuo cosmético da peça original")


func test_contact_finishes_are_readable_without_new_hd_textures() -> void:
	var prior := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	var preset := GameSettings.get_string(SettingKeys.GRAPHICS_PRESET)
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	for id: String in CATALOG:
		var scene := load("res://weapons/models/%s_model.tscn" % id) as PackedScene
		var model := scene.instantiate() as Node3D
		add_node(model)
		var lip := _material_for(model, "friso acetinado")
		var housing := _material_for(model, "encaixe fosfatizado")
		if lip == null or housing == null:
			check(false, "%s: aro acetinado e encaixe fosco existem" % id)
			continue
		check(lip.normal_enabled and housing.normal_enabled, "%s: relevo de contato" % id)
		check(lip.roughness < housing.roughness and lip.metallic > housing.metallic,
			"%s: friso e carcaça se distinguem sem emissivo" % id)
		check(lip.albedo_color.get_luminance() - housing.albedo_color.get_luminance() > 0.2,
			"%s: contraste localizado nos encaixes" % id)
		check(lip.albedo_texture == null and housing.albedo_texture == null,
			"%s: contatos não carregam novo atlas base de cor" % id)
		GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, true)
		check_eq(_material_for(model, "friso acetinado"), lip,
			"%s: mesmo recurso de acabamento no preset 2K" % id)
		GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	if preset != SettingsSchema.CUSTOM_PRESET:
		GameSettings.apply_graphics_preset(StringName(preset))
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, prior)


func _material_for(model: Node3D, id: String) -> StandardMaterial3D:
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for slot in node.mesh.get_surface_count() if node.mesh != null else 0:
			var source := node.mesh.surface_get_material(slot) as StandardMaterial3D
			if source != null and source.resource_name.get_slice(".", 0).to_lower() == id:
				return node.get_active_material(slot) as StandardMaterial3D
	return null
