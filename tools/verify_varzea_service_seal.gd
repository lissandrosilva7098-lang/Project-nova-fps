extends SceneTree
const MODEL := "res://world/earth/varzea/props/varzea_service_seal.glb"
const MAT := "res://assets/earth/varzea/industrial/oxidized_steel.tres"
func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var stored := load(MAT) as ORMMaterial3D
	if meshes.size() != 1 or stored == null:
		push_error("Prefabricado ou material PBR ausente."); quit(1); return
	var mesh := meshes[0] as MeshInstance3D
	var found := false
	var tris := 0
	for i in mesh.mesh.get_surface_count():
		found = found or mesh.get_active_material(i) == stored
		var data := mesh.mesh.surface_get_arrays(i)
		var indices := data[Mesh.ARRAY_INDEX] as PackedInt32Array
		var vertices := data[Mesh.ARRAY_VERTEX] as PackedVector3Array
		tris += (indices.size() if not indices.is_empty() else vertices.size()) / 3
	var size := mesh.get_aabb().size
	if not found or tris < 400 or tris > 5000 or not stored.normal_enabled or not stored.ao_enabled or not (2.25 <= size.x and size.x <= 2.35 and 2.71 <= size.y and size.y <= 2.81):
		push_error("O prefab não usou o aço, tem escala errada ou excedeu o limite."); quit(1); return
	for tex in [stored.albedo_texture,stored.normal_texture,stored.orm_texture]:
		if tex == null or tex.get_size() != Vector2(2048,2048):
			push_error("Mapa de textura ausente ou resolução incorreta."); quit(1); return
	print("NOVA_VARZEA_STEEL_OK meshes=",meshes.size()," surfaces=",mesh.mesh.get_surface_count()," triangles=",tris," size=",size," maps=3x2048")
	quit(0)
