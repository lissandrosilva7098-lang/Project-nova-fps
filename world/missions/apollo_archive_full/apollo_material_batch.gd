extends RefCounted
## Consolida o original APOLLO por material e módulo: posições, UV, normais,
## tangentes e materiais não são substituídos; nenhuma geometria é decimada.
## Os grupos são usados somente na montagem dedicada desta estação.


static func mesh_module(root: Node3D, geometry: Node3D, excluded: Array[Node3D]) -> int:
	var groups: Dictionary = {}
	var source_count := 0
	var local := root.global_transform.affine_inverse()
	for child: Node in geometry.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if part.mesh == null or part.skin != null or not part.visible or _under_excluded(part, excluded):
			continue
		var part_mesh := part.mesh
		var at := local * part.global_transform
		var usable := true
		for i: int in part_mesh.get_surface_count():
			if not part_mesh is ArrayMesh or (part_mesh as ArrayMesh).surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
				usable = false
				break
		if not usable:
			continue
		for i: int in part_mesh.get_surface_count():
			var finish := part.get_active_material(i)
			var key := finish.get_instance_id() if finish != null else 0
			if not groups.has(key):
				var merger := SurfaceTool.new()
				merger.begin(Mesh.PRIMITIVE_TRIANGLES)
				merger.set_material(finish)
				groups[key] = merger
			(groups[key] as SurfaceTool).append_from(part_mesh, i, at)
		if part.get_child_count() == 0:
			part.queue_free()
		else:
			part.mesh = null
		source_count += 1
	for value: SurfaceTool in groups.values():
		var merged := value.commit()
		if merged != null:
			var surface := MeshInstance3D.new()
			surface.mesh = merged
			surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(surface)
	root.set_meta(&"original_meshes_combined", source_count)
	root.set_meta(&"material_batches", groups.size())
	return source_count


static func _under_excluded(node: Node3D, excluded: Array[Node3D]) -> bool:
	for active: Node3D in excluded:
		if node == active or active.is_ancestor_of(node):
			return true
	return false
