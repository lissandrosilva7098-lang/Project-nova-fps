extends TestCase
## Testes das otimizações de desempenho: união de malhas estáticas, efeitos de
## disparo sem alocação nem custo parado, áudio sem criar nós por som e
## atlas de sombras enxuto.
##
## Isto prova que o TRABALHO por quadro diminuiu e que a aparência (geometria)
## foi preservada. Os FPS, ms de CPU/GPU e VRAM reais só podem ser medidos no
## aparelho, pelo painel de desempenho.

const ARENA_SCENE := preload("res://world/arena/nova_arena.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const MAX_ARENA_MESH_OBJECTS := 24


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


func _box(parent: Node, material: Material, position: Vector3, size: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	instance.mesh = mesh
	instance.position = position
	parent.add_child(instance)
	return instance


func _vertex_count(mesh: Mesh) -> int:
	var total := 0
	for surface in mesh.get_surface_count():
		total += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return total


func _total_vertices(root: Node) -> int:
	var total := 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.is_queued_for_deletion() or instance.mesh == null or not instance.visible:
			continue
		total += _vertex_count(instance.mesh)
	return total


func _world_bounds(root: Node) -> AABB:
	var bounds := AABB()
	var first := true
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.is_queued_for_deletion() or instance.mesh == null or not instance.visible:
			continue
		var box := instance.global_transform * instance.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


## Malhas da geometria da arena (lotes na raiz + Props + Decor), sem as do jogador e dos efeitos.
func _arena_meshes(arena: Node) -> Array:
	var result: Array = []
	var batcher := arena.get_node_or_null("StaticMeshBatcher")
	if batcher != null:
		for child: Node in batcher.get_children():
			if child is MeshInstance3D and not child.is_queued_for_deletion():
				result.append(child)
	for root_name in ["Props", "Decor"]:
		result.append_array(_live_meshes(arena.get_node(root_name)))
	return result


func _vertices_of(meshes: Array) -> int:
	var total := 0
	for instance: MeshInstance3D in meshes:
		total += _vertex_count(instance.mesh)
	return total


func _bounds_of(meshes: Array) -> AABB:
	var bounds := AABB()
	var first := true
	for instance: MeshInstance3D in meshes:
		var box := instance.global_transform * instance.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


func _live_meshes(root: Node) -> Array:
	return root.find_children("*", "MeshInstance3D", true, false).filter(
		func(node: Node) -> bool: return not node.is_queued_for_deletion())


func test_batcher_merges_same_material_meshes_and_keeps_the_geometry() -> void:
	var world := Node3D.new()
	var props := Node3D.new()
	props.name = "Props"
	world.add_child(props)
	var shared := _material(Color.RED)
	var other := _material(Color.BLUE)
	_box(props, shared, Vector3(0.0, 0.0, 0.0))
	_box(props, shared, Vector3(5.0, 0.0, 0.0), Vector3(2.0, 1.0, 1.0))
	_box(props, shared, Vector3(0.0, 4.0, -3.0))
	_box(props, other, Vector3(1.0, 1.0, 1.0))
	var lonely := _box(props, _material(Color.GREEN), Vector3(9.0, 0.0, 0.0))
	var batcher := StaticMeshBatcher.new()
	batcher.source_roots = [^"../Props"]
	batcher.enabled = false
	world.add_child(batcher)
	add_node(world)
	var vertices_before := _total_vertices(world)
	var bounds_before := _world_bounds(world)
	batcher.batch_now()
	check_eq(batcher.get_batches_created(), 1, "só o material repetido vira um lote (os que aparecem uma vez ficam como estão)")
	check_eq(batcher.get_meshes_merged(), 3, "três caixas do mesmo material foram unidas")
	await wait_frames(2)
	check(is_instance_valid(lonely) and not lonely.is_queued_for_deletion(), "malha de material único é preservada")
	check_eq(_live_meshes(world).size(), 3, "3 objetos: o lote, a caixa azul e a verde (eram 5)")
	check_eq(_total_vertices(world), vertices_before, "o total de vértices é idêntico")
	check(_world_bounds(world).is_equal_approx(bounds_before), "os limites no mundo são idênticos")


func test_batcher_bakes_transforms_and_keeps_material() -> void:
	var world := Node3D.new()
	world.position = Vector3(10.0, 0.0, 0.0)
	var props := Node3D.new()
	props.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	props.name = "Props"
	world.add_child(props)
	var material := _material(Color.ORANGE)
	_box(props, material, Vector3(3.0, 0.0, 0.0), Vector3(2.0, 1.0, 1.0))
	_box(props, material, Vector3(-3.0, 0.0, 0.0), Vector3(2.0, 1.0, 1.0))
	var batcher := StaticMeshBatcher.new()
	batcher.source_roots = [^"../Props"]
	batcher.enabled = false
	world.add_child(batcher)
	add_node(world)
	var bounds_before := _world_bounds(world)
	batcher.batch_now()
	await wait_frames(2)
	var live := _live_meshes(world)
	check_eq(live.size(), 1, "um único objeto")
	var batch := live[0] as MeshInstance3D
	check_eq(batch.get_active_material(0), material, "o material é o mesmo")
	check(_world_bounds(world).is_equal_approx(bounds_before), "rotação e posição dos pais foram embutidas corretamente")


func test_batcher_respects_opt_out_hidden_and_disabled() -> void:
	var world := Node3D.new()
	var props := Node3D.new()
	props.name = "Props"
	world.add_child(props)
	var material := _material(Color.WHITE)
	var a := _box(props, material, Vector3.ZERO)
	var b := _box(props, material, Vector3(2.0, 0.0, 0.0))
	var excluded := _box(props, material, Vector3(4.0, 0.0, 0.0))
	excluded.add_to_group(StaticMeshBatcher.GROUP_NO_BATCH)
	var hidden := _box(props, material, Vector3(6.0, 0.0, 0.0))
	hidden.visible = false
	var batcher := StaticMeshBatcher.new()
	batcher.source_roots = [^"../Props"]
	world.add_child(batcher)
	add_node(world)
	await wait_frames(2)
	check_eq(batcher.get_meshes_merged(), 2, "só as duas malhas elegíveis foram unidas")
	check(is_instance_valid(excluded) and not excluded.is_queued_for_deletion(), "o grupo no_batch é respeitado")
	check(is_instance_valid(hidden) and not hidden.is_queued_for_deletion(), "malha invisível não é tocada")
	check(not is_instance_valid(a) or a.is_queued_for_deletion(), "a original unida foi removida")
	check(not is_instance_valid(b) or b.is_queued_for_deletion(), "a outra original unida também")
	var disabled_world := Node3D.new()
	var disabled_props := Node3D.new()
	disabled_props.name = "Props"
	disabled_world.add_child(disabled_props)
	_box(disabled_props, material, Vector3.ZERO)
	_box(disabled_props, material, Vector3(2.0, 0.0, 0.0))
	var disabled := StaticMeshBatcher.new()
	disabled.source_roots = [^"../Props"]
	disabled.enabled = false
	disabled_world.add_child(disabled)
	add_node(disabled_world)
	await wait_frames(2)
	check_eq(disabled.get_batches_created(), 0, "desligado, não une nada")
	check_eq(_live_meshes(disabled_world).size(), 2, "e a cena fica intacta")


func test_arena_has_far_fewer_mesh_objects_with_identical_geometry() -> void:
	var reference := ARENA_SCENE.instantiate() as WorldRoot
	reference.get_node("Enemies").free()
	(reference.get_node("StaticMeshBatcher") as StaticMeshBatcher).enabled = false
	add_node(reference)
	await wait_physics_frames(10)
	var meshes_without := _arena_meshes(reference)
	var objects_without := meshes_without.size()
	var vertices_without := _vertices_of(meshes_without)
	var bounds_without := _bounds_of(meshes_without)
	reference.queue_free()
	await wait_frames(3)
	var batched := ARENA_SCENE.instantiate() as WorldRoot
	batched.get_node("Enemies").free()
	add_node(batched)
	await wait_physics_frames(10)
	var meshes_with := _arena_meshes(batched)
	var objects_with := meshes_with.size()
	check(objects_with <= MAX_ARENA_MESH_OBJECTS, "a geometria da arena tem poucos objetos (%d <= %d)" % [objects_with, MAX_ARENA_MESH_OBJECTS])
	check(objects_with < objects_without / 2, "menos da metade dos objetos (%d -> %d)" % [objects_without, objects_with])
	check_eq(_vertices_of(meshes_with), vertices_without, "mesmo total de vértices (a imagem não perde nada)")
	check(_bounds_of(meshes_with).is_equal_approx(bounds_without), "mesmos limites no mundo")
	var bodies := batched.find_children("*", "StaticBody3D", true, false)
	check(bodies.size() >= 25, "as colisões continuam todas lá (%d)" % bodies.size())
	for body: Node in bodies:
		check_eq(body.find_children("*", "CollisionShape3D", false, false).size(), 1, "%s mantém a colisão" % body.name)


func test_idle_shot_effects_cost_nothing_and_wake_up_on_demand() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	await wait_frames(2)
	check(not effects.is_processing(), "parado sem efeitos na tela")
	effects.show_tracer(Vector3.ZERO, Vector3(0.0, 0.0, -10.0), Color.CYAN)
	check(effects.is_processing(), "acorda ao mostrar um rastro")
	check_eq(effects.get_active_counts().x, 1, "um rastro visível")
	await wait_physics_frames(30)
	check_eq(effects.get_active_counts(), Vector2i.ZERO, "o rastro some sozinho")
	check(not effects.is_processing(), "e volta a dormir")
	effects.show_impact(Vector3.ZERO, Vector3.UP, false, Color.CYAN)
	check(effects.is_processing(), "acorda ao mostrar um impacto")
	await wait_physics_frames(30)
	check(not effects.is_processing(), "dorme de novo")


func test_firing_and_sounds_do_not_allocate_nodes() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(40)
	var weapon := player.get_weapon()
	weapon.refill_ammo()
	# Uma rodada de aquecimento cria o que for preguiçoso; depois a contagem não pode crescer.
	for _i in 2:
		Input.action_press(InputActions.FIRE)
		await wait_physics_frames(3)
		Input.action_release(InputActions.FIRE)
		await wait_physics_frames(14)
	var nodes_before := tree.get_node_count()
	for _i in 8:
		Input.action_press(InputActions.FIRE)
		await wait_physics_frames(3)
		Input.action_release(InputActions.FIRE)
		await wait_physics_frames(14)
	for _i in 12:
		AudioManager.play_cue(&"impact_world", Vector3(float(_i), 1.0, -5.0))
		AudioManager.play_cue(&"hit_marker")
		await wait_physics_frames(4)
	check_eq(tree.get_node_count(), nodes_before, "disparos, efeitos e sons não criam nós novos")


func test_shadow_atlas_for_point_lights_is_lean() -> void:
	check_eq(tree.root.positional_shadow_atlas_size, GraphicsSettingsApplier.POSITIONAL_ATLAS_SIZE, "atlas de luzes pontuais enxuto")
	check(GraphicsSettingsApplier.POSITIONAL_ATLAS_SIZE <= 1024, "no máximo 1024 (a arena só tem sombra no sol)")
	var omni_with_shadow := 0
	var arena := ARENA_SCENE.instantiate() as WorldRoot
	arena.get_node("Enemies").free()
	add_node(arena)
	await wait_frames(2)
	for light: Node in arena.find_children("*", "OmniLight3D", true, false):
		if (light as OmniLight3D).shadow_enabled:
			omni_with_shadow += 1
	check_eq(omni_with_shadow, 0, "nenhuma luz pontual usa sombra (então o atlas pequeno não tira nada)")
