extends TestCase

const TREAD := preload("res://assets/materials/arena_ramp_tread.tres")
const VENT := preload("res://assets/materials/arena_grate.tres")
const TARGETS := ["CentralRamp", "WestRamp", "SouthGalleryRamp"]
const LEVELS := ["res://world/arena/nova_arena.tscn", "res://world/missions/assault_zenith_core.tscn"]


func test_zenith_ramps_use_the_same_real_pbr_material_without_replacing_the_vents() -> void:
	for path: String in LEVELS:
		var world := (load(path) as PackedScene).instantiate()
		for key: String in TARGETS:
			var body := world.get_node("Props/" + key) as StaticBody3D
			var surface := body.get_node(^"Mesh") as MeshInstance3D
			var contact := body.get_node(^"Shape") as CollisionShape3D
			check_eq(surface.mesh.surface_get_material(0), TREAD, "%s usa o aço antiderrapante de Zênite" % key)
			check(contact.shape is BoxShape3D and body.collision_layer == PhysicsLayers.WORLD,
				"%s conserva colisor físico simples e o mesmo movimento" % key)
		var grille := world.get_node(^"Decor/Grate0") as MeshInstance3D
		check_eq(grille.mesh.surface_get_material(0), VENT, "as grelhas de ventilação mantêm a própria superfície")
		world.free()


func test_zenith_tread_packs_real_color_gl_normal_and_linear_surface_maps() -> void:
	for texture: Texture2D in [TREAD.albedo_texture, TREAD.normal_texture, TREAD.ao_texture]:
		check(texture != null and texture.get_size() == Vector2(1024, 1024), "cada mapa é 1K")
		if texture != null:
			var image := texture.get_image()
			check(image != null and image.has_mipmaps(), "cadeia de mipmaps funciona à distância")
	check(TREAD.normal_enabled and TREAD.normal_texture.resource_path.contains("nor_gl"),
		"normal OpenGL, sem inversão de canal")
	check(TREAD.roughness_texture == TREAD.ao_texture and TREAD.metallic_texture == TREAD.ao_texture,
		"um único mapa compactado abastece as três propriedades")
	check_eq(TREAD.ao_texture_channel, BaseMaterial3D.TEXTURE_CHANNEL_RED, "vermelho: AO")
	check_eq(TREAD.roughness_texture_channel, BaseMaterial3D.TEXTURE_CHANNEL_GREEN, "verde: rugosidade")
	check_eq(TREAD.metallic_texture_channel, BaseMaterial3D.TEXTURE_CHANNEL_BLUE, "azul: metal")
	check(TREAD.uv1_world_triplanar and TREAD.uv1_scale.is_equal_approx(Vector3(2, 2, 2)),
		"0,5 m por ladrilho em todas as rampas, sem distorção")

