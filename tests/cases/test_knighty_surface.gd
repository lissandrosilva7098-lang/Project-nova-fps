extends TestCase

const ENEMY := preload("res://enemies/enemy.tscn")


func test_knighty_import_preserves_the_original_silhouette_and_skin() -> void:
	var knight := ENEMY.instantiate() as Enemy
	knight.enemy_id = &"knighty"
	add_node(knight)
	var visual := knight.get_node("%Model") as CharacterVisual
	check(visual.model_scene.resource_path.ends_with("/knighty.glb"), "usa o Guarda real, não o robô provisório")
	check(visual.get_skeleton() != null, "mantém o esqueleto original")
	for clip: StringName in [&"idle", &"walk", &"run", &"attack", &"hurt", &"hurt_heavy"]:
		check(visual.has_animation(clip), "mantém clipe original '%s'" % clip)
	for instance: MeshInstance3D in visual.get_meshes():
		var mesh := instance.mesh as ArrayMesh
		check(mesh != null, "malha importada válida")
		if mesh == null:
			continue
		check(mesh.shadow_mesh == null, "sombras usam a geometria correta, não outro casco")
		for surface: int in mesh.get_surface_count():
			var data := RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
			var lod_sizes: Array = data.get("lods", [])
			check(lod_sizes.is_empty(), "nenhuma simplificação fragmentada na superfície %d" % surface)
			var finish := instance.get_active_material(surface) as StandardMaterial3D
			check(finish != null and finish.uv1_triplanar, "material não usa projeções UV divergentes por face")
