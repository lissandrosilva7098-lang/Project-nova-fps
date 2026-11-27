class_name HubMeshMerge
extends RefCounted
## Une as malhas FILHAS diretas de um nó animado (nave em voo, anel que gira) numa só
## `MeshInstance3D` com uma superfície por material (mesma aparência, um objeto em vez
## de três para o motor preparar e fazer culling no celular). Os vértices recebem o
## transform de cada filha; materiais vêm do `material_override` de cada uma.


## Devolve a malha unida (já filha de `parent`) ou `null` se havia menos de duas.
static func merge_children(parent: Node3D, merged_name: String = "Merged") -> MeshInstance3D:
	var sources: Array[MeshInstance3D] = []
	for child: Node in parent.get_children():
		var instance := child as MeshInstance3D
		if instance != null and instance.mesh != null and instance.visible:
			sources.append(instance)
	if sources.size() < 2:
		return null
	var mesh := ArrayMesh.new()
	var box := AABB()
	for i in sources.size():
		var source := sources[i]
		var local := source.transform
		var normal_basis := local.basis.inverse().transposed()
		for surface in source.mesh.get_surface_count():
			var arrays := source.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in vertices.size():
				vertices[v] = local * vertices[v]
			arrays[Mesh.ARRAY_VERTEX] = vertices
			if arrays[Mesh.ARRAY_NORMAL] != null:
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for v in normals.size():
					normals[v] = (normal_basis * normals[v]).normalized()
				arrays[Mesh.ARRAY_NORMAL] = normals
			# Tangentes não são usadas por estes materiais (sem mapa normal): saem.
			arrays[Mesh.ARRAY_TANGENT] = null
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var material := source.material_override if source.material_override != null else source.mesh.surface_get_material(surface)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
		var part := local * source.mesh.get_aabb()
		box = part if i == 0 else box.merge(part)
	var merged := MeshInstance3D.new()
	merged.name = merged_name
	merged.mesh = mesh
	merged.cast_shadow = sources[0].cast_shadow
	merged.layers = sources[0].layers
	merged.add_to_group(&"no_batch")
	for source: MeshInstance3D in sources:
		parent.remove_child(source)
		source.queue_free()
	parent.add_child(merged)
	return merged
