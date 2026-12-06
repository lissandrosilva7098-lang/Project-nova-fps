class_name AuroraEnemyAppearance
extends RefCounted
## Appearance-only pass: reuse the imported meshes, UVs, and rigs. Non-emissive
## replacements are immutable/shared; actual lenses remain unique per enemy.

const CARAPACE_NORMAL := preload("res://assets/thirdparty/nova_people/leather001_normal_256.webp")
const PLATE_NORMAL := preload("res://assets/thirdparty/orion/polyhaven/metal_plate_02_nor_gl_1k.jpg")

static var _surfaces: Dictionary[String, StandardMaterial3D] = {}


static func install(visual: CharacterVisual, variant: StringName) -> StandardMaterial3D:
	if variant not in [&"cyclop", &"scolitex", &"knighty"] or visual.model_scene == null:
		return null
	if visual.model_scene.resource_path != ("res://assets/models/enemies/aurora/%s.glb" % variant):
		return null
	var lens: StandardMaterial3D = null
	for mesh: MeshInstance3D in visual.get_meshes():
		if mesh.mesh == null:
			continue
		for index in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(index) as StandardMaterial3D
			if source == null:
				continue
			var name := source.resource_name.to_lower()
			if name.contains("alien_eyes"):
				if lens == null:
					lens = source.duplicate() as StandardMaterial3D
					lens.resource_name = "Aurora.Lente"
					lens.vertex_color_use_as_albedo = false
					lens.roughness = 0.24
					lens.metallic = 0.18
					lens.emission_enabled = true
				mesh.set_surface_override_material(index, lens)
			else:
				var key := "%s/%s" % [variant, name]
				if not _surfaces.has(key):
					_surfaces[key] = _body_material(source, variant, name)
				mesh.set_surface_override_material(index, _surfaces[key])
	return lens


static func _body_material(source: StandardMaterial3D, variant: StringName, name: String) -> StandardMaterial3D:
	var material := source.duplicate() as StandardMaterial3D
	material.normal_enabled = true
	material.normal_texture = PLATE_NORMAL if variant == &"knighty" else CARAPACE_NORMAL
	if variant == &"knighty":
		# Imported UVs change projection per face. A stable local triplanar
		# sample avoids tangent seams without replacing the original skin.
		material.uv1_triplanar = true
		material.uv1_scale = Vector3(2.1, 2.1, 2.1)
		material.uv1_triplanar_sharpness = 3.0
		material.normal_enabled = material.metallic > 0.5
		material.normal_scale = 0.13
		material.metallic = minf(material.metallic, 0.60)
		material.roughness = maxf(material.roughness, 0.58)
		return material
	material.normal_scale = 0.39
	material.uv1_scale = Vector3(3.1, 3.1, 1.0)
	# Original imports had the same base PBR values for each slot; preserve
	# material boundaries, not the uniform prototype dye.
	material.vertex_color_use_as_albedo = false
	if variant == &"cyclop":
		material.albedo_color = Color("#63504d")
		material.roughness = 0.61
		material.metallic = 0.12
	elif name.contains("orange"):
		material.albedo_color = Color("#805440")
		material.roughness = 0.52
		material.metallic = 0.20
	else:
		material.albedo_color = Color("#345e61")
		material.roughness = 0.67
		material.metallic = 0.09
	return material
