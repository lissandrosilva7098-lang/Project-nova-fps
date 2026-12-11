extends RefCounted
## Separate physical armor surfaces on the original R217 skeleton,
## built once. No animation, contact or weapon state is changed.
const DATA := preload("res://characters/fps/r218_armor_data.gd")
const FINISH := preload("res://characters/r217_finish.gdshader")
static var cached_mesh: ArrayMesh
static var cached_bind_map := PackedInt32Array()

static func attach(root: Node3D, skeleton: Skeleton3D) -> void:
	for original in root.find_children("*", "MeshInstance3D", true, false):
		var source := original as MeshInstance3D
		if source.skin == null or source.mesh == null:
			continue
		var bind_map := PackedInt32Array()
		for joint: String in DATA.JOINTS:
			var bone := skeleton.find_bone(joint)
			if bone < 0:
				return
			var bind := -1
			for n in source.skin.get_bind_count():
				if source.skin.get_bind_name(n) == joint or source.skin.get_bind_bone(n) == bone:
					bind = n
					break
			if bind < 0:
				return
			bind_map.push_back(bind)
		if cached_mesh == null or cached_bind_map != bind_map:
			cached_mesh = ArrayMesh.new()
			cached_mesh.resource_name = "NOVA • R218 • Proteções FPS"
			_append(cached_mesh, DATA.SHELL, DATA.SHELL_BYTES, bind_map, Color("#343c44"), 0.50, 0.34, 2)
			_append(cached_mesh, DATA.BEVEL, DATA.BEVEL_BYTES, bind_map, Color("#4c5862"), 0.46, 0.53, 6)
			cached_bind_map = bind_map.duplicate()
		if cached_mesh.get_surface_count() != 2:
			return
		var overlay := MeshInstance3D.new()
		overlay.name = &"R218Armor"
		overlay.mesh = cached_mesh
		overlay.skin = source.skin
		source.get_parent().add_child(overlay)
		overlay.transform = source.transform
		overlay.skeleton = overlay.get_path_to(skeleton)
		return

static func _append(mesh: ArrayMesh, encoded: String, size: int, bind_map: PackedInt32Array, dye: Color, roughness: float, metal: float, finish_kind: int) -> void:
	var floats := Marshalls.base64_to_raw(encoded).decompress(size, FileAccess.COMPRESSION_GZIP).to_float32_array()
	if floats.size() * 4 != size or floats.size() % 21 != 0:
		push_error("R218: dados incompletos da malha")
		return
	var count := int(floats.size() / 7.0)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	vertices.resize(count)
	normals.resize(count)
	bones.resize(count * 4)
	weights.resize(count * 4)
	for k in count:
		# Godot front-face ordering is clockwise, generated data is CCW.
		var j := 7 * (k if k % 3 == 0 else k + (1 if k % 3 == 1 else -1))
		vertices[k] = Vector3(floats[j], floats[j + 1], floats[j + 2])
		normals[k] = Vector3(floats[j + 3], floats[j + 4], floats[j + 5])
		bones[4 * k] = bind_map[int(floats[j + 6])]
		weights[4 * k] = 1.0
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = FINISH
	material.set_shader_parameter("dye", dye)
	material.set_shader_parameter("finish", roughness)
	material.set_shader_parameter("alloy", metal)
	material.set_shader_parameter("kind", finish_kind)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
