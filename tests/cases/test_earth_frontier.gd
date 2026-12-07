extends TestCase
## Exercita cena, malha/colisões, entrada e pontos consumidos pelas atividades.

const EARTH := preload("res://world/earth/earth_frontier.tscn")
const ROUTES: Array[Vector2] = [
	Vector2(0, 111), Vector2(-6, 81), Vector2(-23, 59), Vector2(-27, 34),
	Vector2(-49, 12), Vector2(-58, -13), Vector2(-66, -44),
	Vector2(-59, -70), Vector2(-46, -89), Vector2(16, 9), Vector2(65, 0),
	Vector2(84, -18), Vector2(91, -35), Vector2(91, -52), Vector2(91, -65),
]


func test_earth_landing_routes_and_activities() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(6)
	check(is_instance_valid(world.player), "a Terra usa o personagem e a entrada de mundo padrão")
	var spawn := world.get_node_or_null("EarthLandfall") as SpawnPoint
	check(is_instance_valid(spawn), "ponto de chegada explícito")
	if spawn == null or world.player == null:
		return
	check_eq(spawn.spawn_id, &"earth_landfall", "id de viagem")
	check(world.player.global_position.distance_to(spawn.global_position) < 2.0, "jogador na área de pouso")
	check_eq(world.get_node("Terrain").get_child_count(), 72, "72 células contíguas, o dobro da área original")
	var state := world.get_world_3d().direct_space_state
	for p: Vector2 in ROUTES:
		var origin: Vector3 = world.call(&"surface_point", p, 0.0)
		var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 2.4,
			origin - Vector3.UP * 1.3, PhysicsLayers.WORLD)
		var hit := state.intersect_ray(query)
		check(not hit.is_empty(), "colisão contínua no percurso em %s" % p)
	var secret := world.call(&"get_anchor", &"objective_find") as Marker3D
	var approach := world.call(&"get_anchor", &"lab_surface") as Marker3D
	check(secret != null and approach != null and secret.position.y < approach.position.y - 1.0,
		"segredo do Arquivo abaixo do nível de entrada")
	for id: StringName in [&"campaign", &"eliminate", &"investigate", &"recover", &"defend", &"destroy",
			&"find", &"objective_recover", &"return_ship", &"campaign_combat", &"defense_zone", &"relay_target"]:
		check(world.call(&"get_anchor", id) is Marker3D, "marcador real: %s" % id)
	check_eq(world.get_node("PatrulhasLocais").get_child_count(), 8, "oito bases fixas em vez de atores dispersos")

func test_new_frontier_roads_cross_real_terrain() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(4)
	var state := world.get_world_3d().direct_space_state
	var bounds := Rect2(-288.0, -240.0, 432.0, 384.0)
	check_eq(bounds.get_area(), 2.0 * 288.0 * 288.0, "a área real não apenas duplica a escala visual")
	var script := world.get_script() as Script
	var constants := script.get_script_constant_map()
	var travels: Array[Array] = [constants.FRONTIER_ROAD, constants.FRONTIER_FOREST, constants.FRONTIER_PASS]
	for route: Array in travels:
		for n: int in route.size() - 1:
			var a: Vector2 = route[n]
			var b: Vector2 = route[n + 1]
			var last: Vector3 = world.call(&"surface_point", a, 0.0)
			for step: int in range(1, 7):
				var p := a.lerp(b, float(step) / 6.0)
				check(bounds.has_point(p), "trilha não sai do mapa")
				var at: Vector3 = world.call(&"surface_point", p, 0.0)
				var hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(
					at + Vector3.UP * 0.3, at - Vector3.UP * 0.45, PhysicsLayers.WORLD))
				check(not hit.is_empty(), "o chão e a colisão coincidem em %s" % p)
				check(absf(at.y - last.y) / (a.distance_to(b) / 6.0) < 0.5,
					"declive transitável entre pontos consecutivos em %s" % p)
				last = at
	for landmark: StringName in [&"delta_oeste", &"estufa_boreal", &"espinha_norte"]:
		check(world.call(&"get_anchor", landmark) is Marker3D, "atlas localiza o marco %s" % landmark)
	for path: NodePath in [^"PatioDoEstuario/Prop_Fan_Small", ^"EstufaBoreal/ShortWall_DarkMetal2_Straight",
			^"EspinhaNorte/Prop_Rail_Round_Big"]:
		check(world.get_node("Instalacoes").has_node(path), "GLTF real presente no mapa: %s" % path)
	var atlas := world.get_node("AtlasTerra")
	check_eq(atlas.get("_plot").get("_bounds"), bounds, "a cartografia usa os limites expandidos")


func test_walk_into_underground_archive() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(8)
	if world.player == null:
		check(false, "jogador necessário para caminhar no arquivo")
		return
	var start: Vector3 = world.call(&"surface_point", Vector2(91, -36), 0.09)
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, start))
	await wait_physics_frames(12)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(285)
	release_all_input()
	var arrived := world.player.global_position
	check(arrived.z < -53.0, "entrou a pé sob a cobertura (%s)" % arrived)
	check(arrived.y < start.y - 2.0, "entrada desce mais de dois metros")
	check(world.player.is_on_floor(), "entrada não atravessa buraco nem despenca")


func test_earth_imported_vegetation_is_instanced() -> void:
	check(ResourceLoader.exists("res://assets/earth/tree_small_02.glb", "PackedScene"),
		"árvore fornecida e preparada para a cena")
	var world := EARTH.instantiate()
	add_node(world)
	await wait_physics_frames(2)
	var batches: int = 0
	var tree_instances: int = 0
	for node: Node in world.get_node("Vegetacao").find_children("*", "MultiMeshInstance3D", true, false):
		if not String(node.name).begins_with("Arvores"):
			continue
		var batch := node as MultiMeshInstance3D
		if batch != null and batch.multimesh != null:
			batches += 1
			tree_instances += batch.multimesh.instance_count
	check(batches > 12 and tree_instances > 180, "floresta real agrupada em lotes por célula")


func test_earth_understory_batches_use_near_far_meshes_and_sky() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(2)
	var cover := world.get_node_or_null("Vegetacao/CoberturaRasteira")
	check(is_instance_valid(cover), "cobertura 3D separada do material de terreno")
	if cover == null:
		return
	var detailed: int = 0
	var plant_count: int = 0
	var distant_count: int = 0
	var lod_errors: int = 0
	for cell: Node in cover.get_children():
		var near := cell.get_node_or_null("GramaDetalhe") as MultiMeshInstance3D
		var middle := cell.get_node_or_null("GramaMedia") as MultiMeshInstance3D
		var far := cell.get_node_or_null("GramaDistante") as MultiMeshInstance3D
		var plants := cell.get_node_or_null("Samambaias") as MultiMeshInstance3D
		if near != null and middle != null and far != null:
			detailed += near.multimesh.instance_count
			distant_count += far.multimesh.instance_count
			if (near.multimesh.instance_count < middle.multimesh.instance_count
					or middle.multimesh.instance_count < far.multimesh.instance_count
					or near.multimesh.mesh == middle.multimesh.mesh
					or middle.multimesh.mesh == far.multimesh.mesh
					or near.visibility_range_end != middle.visibility_range_begin
					or middle.visibility_range_end != far.visibility_range_begin
					or far.visibility_range_end <= far.visibility_range_begin
					or not near.multimesh.use_colors or not far.multimesh.use_colors
					or near.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					or middle.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					or far.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
				lod_errors += 1
		else:
			lod_errors += 1
		if plants != null:
			plant_count += plants.multimesh.instance_count
	check(cover.get_child_count() > 100, "Cobertura distribuída por células, não um lote gigante")
	check(detailed > 44000 and plant_count > 600, "Grama e plantas 3D mais densas")
	check(distant_count > 0 and distant_count < int(detailed / 2.0), "LOD distante reduz instâncias")
	check_eq(lod_errors, 0, "Configurações de LOD e sombra corretas")
	check(not world.call(&"_can_place_understory", Vector2(0, 111)), "área de pouso sem grama sobre o piso")
	check(not world.call(&"_can_place_understory", Vector2(91, -56)), "arquivo subterrâneo livre de vegetação")
	check(not world.call(&"_can_place_understory", Vector2(-27, 34)), "estrada livre de vegetação")
	var sky_world := world.get_node("Environment") as WorldEnvironment
	var sky_mat := sky_world.environment.sky.sky_material as ShaderMaterial
	check(sky_mat != null and sky_mat.get_shader_parameter(&"cloud_density") is NoiseTexture2D,
		"céu procedural usa mapa de densidade de nuvem")
	check(sky_world.environment.fog_enabled and sky_world.environment.fog_density > 0.0
			and sky_world.environment.fog_density < 0.002,
		"neblina atmosférica nas serras")


func test_earth_imported_foliage_keeps_cutout_and_pbr() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(2)
	var vegetation := world.get_node("Vegetacao")
	var found: Dictionary = {}
	var checked_meshes: Dictionary = {}
	for candidate: Node in vegetation.find_children("*", "MultiMeshInstance3D", true, false):
		var label := String(candidate.name)
		var species := ""
		for prefix: String in ["ArvoresBaixas", "ArvoresAltas", "FolhasLargas"]:
			if label.begins_with(prefix):
				species = prefix
				break
		if species.is_empty():
			continue
		var mesh := (candidate as MultiMeshInstance3D).multimesh.mesh
		if checked_meshes.has(mesh):
			continue
		checked_meshes[mesh] = true
		for surface: int in mesh.get_surface_count():
			var mat := mesh.surface_get_material(surface) as StandardMaterial3D
			if mat == null or mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			check_eq(mat.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,
				"%s escreve profundidade, sem ordenação por lote" % species)
			check_eq(mat.cull_mode, BaseMaterial3D.CULL_DISABLED, "folhas visíveis de ambos os lados")
			check(mat.albedo_texture != null and mat.normal_texture != null, "PBR e transparência da textura")
			found[species] = true
	check_eq(found.size(), 3, "todas as três espécies renderizam folhas recortadas")



func test_earth_camera_shows_both_textured_mountain_layers() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(3)
	if not is_instance_valid(world.player):
		check(false, "câmera do jogador no mundo")
		return
	var camera := world.player.get_camera_rig().get_camera()
	check(camera.far >= 560.0, "distância de renderização maior somente na Terra")
	var inner := world.get_node_or_null("CordilheiraDistante") as MeshInstance3D
	var outer := world.get_node_or_null("CordilheiraExterior") as MeshInstance3D
	check(inner != null and outer != null, "duas camadas de relevo real na distância")
	if inner == null or outer == null:
		return
	check(outer.mesh.get_aabb().size.x > inner.mesh.get_aabb().size.x, "segunda camada atrás da primeira")
	var material := inner.mesh.surface_get_material(0) as ShaderMaterial
	var albedo := material.get_shader_parameter(&"rock_surface") as Texture2D
	check(albedo != null and albedo.get_width() == 1024, "textura de rocha de 1K na serra")
	var terrain := world.get_node("Terrain").get_child(0) as MeshInstance3D
	var ground := terrain.mesh.surface_get_material(0) as ShaderMaterial
	var normal_map := ground.get_shader_parameter(&"forest_normal") as Texture2D
	check(normal_map != null and normal_map.get_width() == 1024, "detalhe físico 1K do chão")


func test_earth_foothills_have_far_stable_canopies_and_ridged_cliffs() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(3)
	var count := 0
	var checked: Dictionary = {}
	for candidate: Node in world.get_node("Vegetacao").find_children("*", "MultiMeshInstance3D", true, false):
		if not String(candidate.name).begins_with("ArvoresSopé"):
			continue
		var batch := candidate as MultiMeshInstance3D
		count += batch.multimesh.instance_count
		check(batch.visibility_range_end >= 212.0, "a extensão da floresta continua ao longe")
		check_eq(batch.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "lote cenográfico econômico")
		if checked.has(batch.multimesh.mesh):
			continue
		checked[batch.multimesh.mesh] = true
		for index: int in batch.multimesh.mesh.get_surface_count():
			var mat := batch.multimesh.mesh.surface_get_material(index) as StandardMaterial3D
			if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				continue
			check(mat.roughness >= 0.86 and mat.alpha_antialiasing_edge < mat.alpha_scissor_threshold,
				"recorte de folha sem reflexos especulares que piscam")
			if world.get_viewport().msaa_3d != Viewport.MSAA_DISABLED:
				check_eq(mat.alpha_antialiasing_mode,
					BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE_AND_TO_ONE,
					"as bordas de folha acompanham a cobertura do MSAA")
	check(count >= 64, "floresta cenográfica além do limite de caminhada")
	var inner := world.get_node("CordilheiraDistante") as MeshInstance3D
	var outer := world.get_node("CordilheiraExterior") as MeshInstance3D
	check(inner.mesh.surface_get_array_len(0) >= 15000, "novo relevo de cristas próximo")
	check(outer.mesh.surface_get_array_len(0) >= 13000, "novo relevo de cristas distante")
	var material := outer.mesh.surface_get_material(0) as ShaderMaterial
	var cliff_color := material.get_shader_parameter(&"cliff_diffuse") as Texture2D
	var cliff_bump := material.get_shader_parameter(&"cliff_normal") as Texture2D
	check(cliff_color != null and cliff_color.get_width() == 1024, "difuso 1K das escarpas")
	check(cliff_bump != null and cliff_bump.get_width() == 1024, "normal de escarpas 1K")
	var ultra := load("res://resources/definitions/graphics_presets/ultra.tres") as GraphicsPreset
	check(ultra.msaa == 4 and is_equal_approx(ultra.render_scale, 1.0)
		and ultra.ultra_textures and ultra.draw_distance >= 1000.0,
		"Ultra mantém MSAA 4×, resolução nativa, texturas completas e distância máxima")
