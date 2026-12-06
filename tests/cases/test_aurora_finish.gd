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
