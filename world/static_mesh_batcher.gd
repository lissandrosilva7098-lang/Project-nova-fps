class_name StaticMeshBatcher
extends Node
## Junta, ao carregar o mundo, as malhas estáticas que dividem o mesmo material.
##
## Por quê: no celular, cada `MeshInstance3D` é um objeto a mais para o motor
## preparar, culling e desenhar (e ele é desenhado de novo em cada passada de
## sombra). A Arena Zênite tem dezenas de caixas com poucos materiais; juntas,
## viram poucos objetos, com a MESMA aparência. As colisões não são tocadas.
##
## Não destrutivo: a cena continua com as malhas separadas no editor; a união
## acontece só em tempo de execução. Para excluir uma malha, ponha-a no grupo
## `no_batch` ou deixe-a invisível.

## Raízes cujas malhas descendentes serão unidas (relativas a este nó).
@export var source_roots: Array[NodePath] = []
## Desligue para comparar com a cena sem união.
@export var enabled: bool = true

const GROUP_NO_BATCH := &"no_batch"
const _TAG := "StaticMeshBatcher"

var _batches_created: int = 0
var _meshes_merged: int = 0


func _ready() -> void:
	if enabled:
		batch_now()


## Une as malhas agora. Devolve quantos lotes foram criados.
func batch_now() -> int:
	var groups := _collect_groups()
	_batches_created = 0
	_meshes_merged = 0
	for key: String in groups:
		var group: Dictionary = groups[key]
		var sources: Array = group["sources"]
		if sources.size() < 2:
			continue
		var batch := _build_batch(group)
		if batch == null:
			continue
		_get_host().add_child(batch)
		for source: MeshInstance3D in sources:
			source.queue_free()
		_batches_created += 1
		_meshes_merged += sources.size()
	Log.debug(_TAG, "%d malhas unidas em %d lotes." % [_meshes_merged, _batches_created])
	return _batches_created


func get_batches_created() -> int:
	return _batches_created


func get_meshes_merged() -> int:
	return _meshes_merged


## Agrupa as malhas elegíveis por material e ajustes de renderização.
func _collect_groups() -> Dictionary:
	var groups := {}
	for root_path: NodePath in source_roots:
		var root := get_node_or_null(root_path)
		if root == null:
			continue
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			var instance := node as MeshInstance3D
			if not _is_batchable(instance):
				continue
			var material := instance.get_active_material(0)
			if material == null:
				continue
			var key := "%d|%d|%d" % [material.get_instance_id(), instance.cast_shadow, instance.layers]
			if not groups.has(key):
				groups[key] = {"material": material, "cast_shadow": instance.cast_shadow, "layers": instance.layers, "sources": []}
			(groups[key]["sources"] as Array).append(instance)
	return groups


func _is_batchable(instance: MeshInstance3D) -> bool:
	if instance.mesh == null or instance.mesh.get_surface_count() != 1:
		return false
	if not instance.visible or instance.is_in_group(GROUP_NO_BATCH):
		return false
	if instance.material_override != null:
		return false
	if instance.get_surface_override_material(0) != null:
		return false
	return true


func _build_batch(group: Dictionary) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(group["material"] as Material)
	var host := _get_host() as Node3D
	var to_local := host.global_transform.affine_inverse() if host != null else Transform3D.IDENTITY
	for source: MeshInstance3D in group["sources"]:
		var relative: Transform3D = to_local * source.global_transform
		surface.append_from(source.mesh, 0, relative)
	var merged := surface.commit()
	if merged == null or merged.get_surface_count() == 0:
		return null
	var batch := MeshInstance3D.new()
	batch.name = "Batch%d" % _batches_created
	batch.mesh = merged
	batch.cast_shadow = group["cast_shadow"]
	batch.layers = group["layers"]
	return batch


## Onde os lotes entram: o pai, se for um `Node3D` (posição identidade); senão, este nó.
func _get_host() -> Node:
	var parent := get_parent()
	return parent if parent is Node3D else self
