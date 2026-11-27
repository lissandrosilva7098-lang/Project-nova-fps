class_name HubGlintBatcher
extends Node
## Junta, ao carregar o hub, os rastros falsos de luz no piso (`floor_glint.gdshader`)
## que dividem o mesmo material em UMA malha: cada rastro é um quad que o shader estica
## na direção da câmera a partir da própria origem, então a origem de cada quad vai no
## atributo CUSTOM0 (w = 1) em vez da posição do nó. Resultado: ~14 objetos viram 3
## (menos draw calls no celular), com a mesma aparência. Não destrutivo: a cena gerada
## continua com um nó por rastro (fácil de posicionar em tools/generate_hub.py).

## Nó cujos filhos (MeshInstance3D com QuadMesh) serão unidos.
@export var source_root: NodePath = ^"../Glints"
@export var enabled: bool = true
## Folga do AABB de cada lote (o shader estica o quad até `length_meters`).
@export var cull_margin: float = 14.0

const _CORNERS: Array[Vector2] = [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]

var _batches: int = 0


func _ready() -> void:
	if enabled:
		batch_now()


func get_batch_count() -> int:
	return _batches


func batch_now() -> int:
	var root := get_node_or_null(source_root)
	if root == null:
		return 0
	var groups := {}
	for node: Node in root.get_children():
		var instance := node as MeshInstance3D
		if instance == null or not instance.visible or instance.material_override == null:
			continue
		var key := instance.material_override.get_instance_id()
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(instance)
	_batches = 0
	for key: int in groups:
		var sources: Array = groups[key]
		# Até um rastro sozinho vira lote: o shader só confia no CUSTOM0 dos lotes.
		root.add_child(_build(sources))
		for source: MeshInstance3D in sources:
			source.queue_free()
		_batches += 1
	return _batches


func _build(sources: Array) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var custom := PackedFloat32Array()
	var indices := PackedInt32Array()
	var box := AABB()
	for i in sources.size():
		var source := sources[i] as MeshInstance3D
		var origin := source.global_position
		var base := vertices.size()
		for corner: Vector2 in _CORNERS:
			vertices.append(Vector3(corner.x, corner.y, 0.0))
			# Mesmo UV do QuadMesh (v = 1 embaixo).
			uvs.append(Vector2(corner.x + 0.5, 0.5 - corner.y))
			custom.append_array(PackedFloat32Array([origin.x, origin.y, origin.z, 1.0]))
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
		var around := AABB(origin - Vector3.ONE * cull_margin, Vector3.ONE * cull_margin * 2.0)
		box = around if i == 0 else box.merge(around)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_CUSTOM0] = custom
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.custom_aabb = box
	var first := sources[0] as MeshInstance3D
	var batch := MeshInstance3D.new()
	batch.name = "GlintBatch_%s" % first.material_override.resource_name
	batch.mesh = mesh
	batch.material_override = first.material_override
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.layers = first.layers
	batch.add_to_group(&"no_batch")
	return batch
