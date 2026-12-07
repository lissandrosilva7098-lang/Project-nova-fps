extends TestCase

const MARS := preload("res://world/mars/mars.tscn")


func test_mars_industry_materials_are_present_on_in_world_treads_and_hatches() -> void:
	var world := MARS.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(5)
	var by_material: Dictionary = {}
	var groups := world.find_children("JulioVIIIndustry", "Node3D", true, false)
	check_eq(groups.size(), 4, "detalhes aparecem em quatro instalações, não só no catálogo")
	for group: Node in groups:
		check(group.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"acabamento não altera colisão navegável em %s" % group.get_parent().name)
		for child: Node in group.get_children():
			var face := child as MeshInstance3D
			var material := face.material_override as StandardMaterial3D
			var path := material.resource_path.get_file()
			by_material[path] = int(by_material.get(path, 0)) + 1
			check(material.albedo_texture != null and material.normal_enabled and material.normal_texture != null,
				"%s tem albedo e relevo real" % path)
			check(material.ao_enabled and material.ao_texture == material.metallic_texture and material.ao_texture == material.roughness_texture,
				"%s compartilha ORM para evitar três texturas adicionais" % path)
			check(material.ao_texture.get_size() == Vector2(512, 512), "mapa compacto para Android")
			check(material.ao_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_RED and material.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN and material.metallic_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_BLUE,
				"canais ORM preservados")
	check_eq(by_material.get("walkway.tres"), 4, "quatro segmentos de piso industrial")
	check_eq(by_material.get("hatch.tres"), 3, "três tampas de manutenção")
