extends TestCase

const INDUSTRY := preload("res://world/mars/mars_industry.gd")
const RIM := preload("res://world/mars/mars_rim_art.gd")
const MARS := preload("res://world/mars/mars.tscn")
const EARTH_ART := preload("res://world/earth/earth_landscape_art.gd")
const UNDERSTORY := preload("res://world/earth/earth_understory.gd")


func test_mars_landscapes_have_depth_and_native_dressing() -> void:
	var world := MARS.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(7)
	var close := world.find_child("EscarpasArgyre", true, false) as MeshInstance3D
	var far := world.find_child("CordilheiraHellas", true, false) as MeshInstance3D
	check(close != null and far != null, "dois anéis 3D apoiam a silhueta marciana")
	if close != null and far != null:
		check(close.get_aabb().size.y > 22.0, "escarpa perto tem relevo")
		check(far.get_aabb().size.y > 30.0, "cordilheira distante tem relevo")
		check(far.get_aabb().size.x > close.get_aabb().size.x * 1.4, "profundidade independente")
		for layer: MeshInstance3D in [close, far]:
			check(layer.get_child_count() == 0, "anéis decorativos não incluem colisão")
			check_eq(layer.mesh.surface_get_array_index_len(0), RIM.BANDS * RIM.SIDES * 6, "orçamento de triângulos fixo")
			var normals: PackedVector3Array = layer.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
			check(normals[int(normals.size() / 4)].y > 0.0, "face visível orientada para cima")
	var colonies := world.find_children("ColoniasMinerais_*", "MultiMeshInstance3D", true, false)
	check(colonies.size() > 3 and colonies.size() <= 7, "vegetação alienígena em bolsões, não no mapa todo")
	for cell: MultiMeshInstance3D in colonies:
		check(cell.multimesh.instance_count <= 68 and cell.get_child_count() == 0, "pequeno lote visual sem física")
	var names := ["GeradorTermicoDoRele", "BancoDeDescontaminacao", "CilindroDeReserva"]
	for i: int in names.size():
		var prop := world.find_child(names[i], true, false) as Node3D
		check(prop != null, "%s montado no mapa" % names[i])
		if prop != null:
			check_eq(prop.get_child(0).scene_file_path, INDUSTRY.model_paths()[i], "GLB nativo, sem cópia")
			check(prop.get_node_or_null("Collision") is StaticBody3D, "objeto real com colisão barata")


func test_earth_landmarks_and_understory_support_expanded_bounds() -> void:
	var test_root := Node3D.new()
	add_node(test_root)
	var bounds := Rect2(-288.0, -240.0, 432.0, 384.0)
	var surface := func(p: Vector2, height: float) -> Vector3: return Vector3(p.x, height, p.y)
	EARTH_ART.mount(test_root, test_root, surface, bounds.position, bounds.end)
	await wait_physics_frames(1)
	var sites := test_root.get_node_or_null("InfraestruturaDaFronteira")
	check(sites != null, "nova infraestrutura de exploração")
	if sites != null:
		check_eq(sites.get_child_count(), 3, "três silhuetas industriais distintas")
		for site: Node3D in sites.get_children():
			check(bounds.has_point(Vector2(site.position.x, site.position.z)), "estrutura dentro do chão físico")
			check(site.find_children("*", "StaticBody3D", true, false).size() > 0, "alicerce tem colisão")
	await UNDERSTORY.new().install(test_root, func(_p: Vector2) -> float: return 0.0,
		func(p: Vector2) -> bool: return p.x < -200.0 and p.y < -160.0, PackedVector2Array(), 0, bounds)
	var ground := test_root.get_node_or_null("CoberturaRasteira")
	check(ground != null and ground.get_child_count() > 4, "cobertura instalada nos novos setores")
	if ground != null:
		var cell := ground.get_child(0)
		var grass := cell.get_node_or_null("GramaDetalhe") as MultiMeshInstance3D
		check(grass != null and grass.visibility_range_end < 56.0, "vegetação distante troca cedo a geometria LOD")
