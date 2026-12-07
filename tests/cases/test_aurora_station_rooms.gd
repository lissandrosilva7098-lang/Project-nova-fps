extends TestCase

const STATION := "res://world/earth/megakit/estacao_aurora.tscn"
const KIT_PREFIX := "res://assets/thirdparty/quaternius_megakit/"
const ANCHORS: Array[StringName] = [&"Spawn", &"Exit", &"ReactorConsole", &"SecurityTrigger",
	&"SecurityEnemyA", &"SecurityEnemyB", &"ServiceCache", &"ColdReadoutA", &"ColdReadoutB"]


func _real_station() -> WorldRoot:
	var packed := load(STATION) as PackedScene
	check(packed != null, "cena da Estação Aurora carrega")
	return add_node(packed.instantiate()) as WorldRoot if packed != null else null


func test_aurora_station_uses_real_megakit_geometry_in_batched_rooms() -> void:
	var station := _real_station()
	if station == null:
		return
	var architecture := station.get_node(^"Architecture")
	var unique := {}
	var pieces := 0
	var batches := 0
	for area: Node in architecture.get_children():
		for piece: Node in area.get_children():
			if piece.scene_file_path.begins_with(KIT_PREFIX):
				pieces += 1
				unique[piece.scene_file_path] = true
			elif piece is MultiMeshInstance3D:
				batches += 1
	check(pieces >= 150, "arquitetura vem de instâncias reais do pacote Quaternius")
	check(unique.size() >= 23, "vários módulos originais, não só uma peça repetida")
	check(batches >= 15, "instâncias repetidas agrupadas por sala, mantendo culling")
	check(architecture.has_node(^"Lab") and architecture.has_node(^"ServiceLoop"), "laboratório e rota de serviço são salas físicas")
	await wait_physics_frames(8)
	check(station.player != null, "WorldRoot cria o jogador real")
	if station.player != null:
		check(not station.player.can_call_exploration_vehicle(), "interior não permite chamar o rover")


func test_aurora_station_clear_routes_and_solid_structure() -> void:
	var station := _real_station()
	if station == null:
		return
	await wait_physics_frames(7)
	for id: StringName in ANCHORS:
		var anchor := station.call(&"get_anchor", id) as Marker3D
		check(anchor != null, "referência acessível: %s" % id)
	var spawn := station.call(&"get_anchor", &"Spawn") as SpawnPoint
	check(spawn != null and spawn.spawn_id == &"aurora_ingress" and spawn.is_default,
		"ponto de chegada da Terra é o padrão real")
	_check_route(station, "Da doca ao reator e à quarentena", [
		Vector2(0, 0.5), Vector2(0, -6.8), Vector2(1.44, -9.51), Vector2(0, -14),
		Vector2(0, -19.35), Vector2(0, -27.0), Vector2(0, -35.5), Vector2(1.8, -37.35),
	])
	_check_route(station, "Galeria de retorno do arquivo ao reator", [
		Vector2(1.8, -37.35), Vector2(0.25, -40.65), Vector2(-8, -40.02),
		Vector2(-8, -8), Vector2(-3.0, -8.00), Vector2(0, -7.10),
	])
	_check_route(station, "Entrada lateral do laboratório de observação", [
		Vector2(1.8, -37.35), Vector2(4.55, -39.98), Vector2(7.22, -39.98),
	])
	var physics := station.get_world_3d().direct_space_state
	var hull := PhysicsRayQueryParameters3D.create(Vector3(0, 1, 1.0), Vector3(0, 1, 4.5), PhysicsLayers.WORLD)
	check(not physics.intersect_ray(hull).is_empty(), "casco selado atrás da doca")
	var wall := PhysicsRayQueryParameters3D.create(Vector3(5.2, 1.4, -36), Vector3(7.0, 1.4, -36), PhysicsLayers.WORLD)
	check(not physics.intersect_ray(wall).is_empty(), "vidro da observação tem bloqueio real")
	var cover := PhysicsRayQueryParameters3D.create(Vector3(-2.43, .72, -19.0), Vector3(-2.43, .72, -24.0), PhysicsLayers.WORLD)
	check(not physics.intersect_ray(cover).is_empty(), "cobertura da quarentena bloqueia passagem")
	var ceiling := PhysicsRayQueryParameters3D.create(Vector3(0, 4.35, -22.0), Vector3(0, 5.4, -22.0), PhysicsLayers.WORLD)
	check(not physics.intersect_ray(ceiling).is_empty(), "teto sólido evita sair para fora")
	check(station.has_node(^"SectorObjectives"), "controlador de objetivos montado após o spawn")


func _check_route(station: WorldRoot, label: String, points: Array[Vector2]) -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.78
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = PhysicsLayers.WORLD
	var space := station.get_world_3d().direct_space_state
	for i: int in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var count := maxi(1, ceili(a.distance_to(b) / .35))
		for step: int in count + 1:
			var at := a.lerp(b, float(step) / count)
			var ray := PhysicsRayQueryParameters3D.create(
				Vector3(at.x, .25, at.y), Vector3(at.x, -.29, at.y), PhysicsLayers.WORLD)
			if space.intersect_ray(ray).is_empty():
				check(false, "%s: piso interrompido em %.2f, %.2f" % [label, at.x, at.y])
				return
			query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, .94, at.y))
			if not space.intersect_shape(query, 1).is_empty():
				check(false, "%s: passagem da cápsula obstruída em %.2f, %.2f" % [label, at.x, at.y])
				return
	check(true, "%s: trajeto inteiro com piso e espaço para o jogador" % label)


func test_aurora_coolant_manifold_glb_stays_above_the_walkway() -> void:
	var station := _real_station()
	if station == null:
		return
	var manifold := station.get_node_or_null(^"Architecture/ServiceLoop/CoolantManifold") as Node3D
	check(manifold != null, "dutos da galeria estão na cena jogável")
	if manifold == null:
		return
	check(manifold.get_child_count() == 12, "dois circuitos com terminais e abraçadeiras")
	check(manifold.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"equipamento suspenso não altera as colisões de rota")
	var meshes := manifold.find_children("*", "MeshInstance3D", true, false)
	check(meshes.size() == 12, "todos os GLBs de Kenney importaram")
	for entry in meshes:
		var piece := entry as MeshInstance3D
		var bounds: AABB = piece.global_transform * piece.get_aabb()
		check(piece.mesh != null and bounds.position.y > 3.25 and bounds.end.y < 4.35
			and bounds.position.x > -9.55 and bounds.end.x < -8.95,
			"peça permanece no alto junto à parede: %s" % piece.name)
