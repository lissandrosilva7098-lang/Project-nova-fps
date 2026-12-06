extends TestCase

const HERO := preload("res://assets/models/characters/nova_protagonist.glb")

func test_finish_uses_shared_atlas_without_adding_surfaces() -> void:
	var visual := CharacterVisual.new()
	visual.model_scene = HERO
	add_node(visual)
	check_eq(visual.get_triangle_count(), 23293, "preserva a silhueta do modelo 0.3.28")
	var found := 0
	for node: MeshInstance3D in visual.get_meshes():
		if not node.name in [&"Arms", &"Legs", &"Belt", &"Torso", &"Pauldron_L", &"Pauldron_R"]:
			continue
		found += 1
		check_eq(node.mesh.get_surface_count(), 1, "mesmo número de superfícies: %s" % node.name)
		var material := node.get_active_material(0) as StandardMaterial3D
		check(material != null and material.vertex_color_use_as_albedo, "mantém a paleta por peça")
		if material == null:
			continue
		check(material.albedo_texture != null and material.albedo_texture.resource_path.ends_with("atelier_finish_albedo.png"), "usa atlas de cor exclusivo")
		check(material.normal_enabled and material.normal_texture != null and material.normal_texture.resource_path.ends_with("atelier_finish_normal.png"), "usa mapa normal exclusivo")
		check(material.ao_enabled and material.ao_texture != null and material.ao_texture.resource_path.ends_with("atelier_finish_orm.png"), "usa atlas ORM")
		if material.albedo_texture != null:
			check_eq(material.albedo_texture.get_size(), Vector2(1024, 1024), "atlas móvel compartilhado")
		check_eq(material.uv1_scale, Vector3.ONE, "atlas sem repetição por peça")
	check_eq(found, 6, "as seis malhas existentes foram remapeadas")
