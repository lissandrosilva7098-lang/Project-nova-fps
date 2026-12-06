extends SceneTree
func _initialize() -> void:
	var ok := true
	for path: String in ["res://assets/thirdparty/terra_library/moss_rock_a.glb",
			"res://assets/thirdparty/terra_library/moss_rock_b.glb"]:
		var tag := path.get_file().get_basename()
		var src := load(path) as PackedScene
		if not src:
			quit(1)
			return
		var scene := src.instantiate()
		var meshes := scene.find_children("*", "MeshInstance3D", true, false)
		if scene is MeshInstance3D: meshes.push_front(scene)
		ok = ok and meshes.size() == 1
		for node in meshes:
			var mesh: MeshInstance3D = node
			var material := mesh.get_active_material(0) as StandardMaterial3D
			var tris: int = mesh.mesh.surface_get_array_index_len(0) / 3
			ok = ok and tris > 1000 and tris <= 2100 and absf(mesh.get_aabb().position.y) < .01
			ok = ok and material != null and material.albedo_texture != null and material.normal_texture != null and material.roughness_texture != null and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
			print(tag,": ",tris," triangles at ",mesh.get_aabb())
		scene.free()
	var concrete := load("res://assets/thirdparty/terra_library/concrete_outpost.tres") as StandardMaterial3D
	ok = ok and concrete != null and concrete.uv1_world_triplanar and concrete.normal_texture.get_size() == Vector2(512,512) and concrete.ao_texture == concrete.roughness_texture
	print("Terra assets ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
