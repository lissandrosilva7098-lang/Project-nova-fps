extends TestCase
## Testes da Arena Zênite: surgimento do jogador, limites físicos, rampa,
## salto, camadas de colisão e orçamento de desempenho.

const ARENA_SCENE := preload("res://world/arena/nova_arena.tscn")
const ARENA_LIMIT := 32.0
const MAX_MESH_INSTANCES := 120
const MAX_OMNI_LIGHTS := 6


## `with_enemies = false` remove os inimigos para os testes de geometria não
## sofrerem interferência deles.
func _load_arena(with_enemies: bool = false) -> WorldRoot:
	var arena := ARENA_SCENE.instantiate() as WorldRoot
	if not with_enemies:
		arena.get_node("Enemies").free()
	add_node(arena)
	await wait_physics_frames(30)
	return arena


func _yaw_facing(direction: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(-direction.x, -direction.z))


func test_definition_is_registered_and_default() -> void:
	var definition := DataRegistry.get_definition(SceneDefinition.CATEGORY, &"nova_arena") as SceneDefinition
	check(definition != null, "a definição da cena existe no DataRegistry")
	if definition != null:
		check_eq(definition.validate().size(), 0, "a definição é válida")
		check_eq(definition.kind, SceneDefinition.Kind.WORLD, "é um mundo jogável")
	check_eq(SceneIds.DEFAULT_WORLD, &"nova_arena", "Novo jogo entra na Arena Zênite")
	check(DataRegistry.has_definition(SceneDefinition.CATEGORY, &"foundation_sandbox"), "o sandbox da Fase 01 foi preservado")


func test_player_spawns_on_floor_facing_the_arena() -> void:
	var seen: Array[Node3D] = []
	EventBus.player_spawned.connect(func(node: Node3D) -> void: seen.append(node))
	var arena := await _load_arena()
	check(arena.player != null, "o mundo cria o jogador")
	check_eq(seen.size(), 1, "player_spawned emitido uma vez")
	check(arena.player.is_on_floor(), "jogador pousa no chão ao surgir")
	check_near(arena.player.global_position.z, 26.0, 0.6, "surge no ponto sul")
	var forward := -arena.player.global_basis.z
	check(forward.dot(Vector3(0.0, 0.0, -1.0)) > 0.99, "surge olhando para o centro da arena")


func test_perimeter_keeps_player_inside() -> void:
	var arena := await _load_arena()
	var lanes := [
		{"start": Vector3(-20.0, 0.1, -24.0), "direction": Vector3(0.0, 0.0, -1.0), "name": "norte"},
		{"start": Vector3(18.0, 0.1, 24.0), "direction": Vector3(0.0, 0.0, 1.0), "name": "sul"},
		{"start": Vector3(-14.0, 0.1, -16.0), "direction": Vector3(-1.0, 0.0, 0.0), "name": "oeste"},
		{"start": Vector3(20.0, 0.1, -16.0), "direction": Vector3(1.0, 0.0, 0.0), "name": "leste"},
	]
	for lane: Dictionary in lanes:
		var direction: Vector3 = lane["direction"]
		arena.player.place_at_spawn(Transform3D(_yaw_facing(direction), lane["start"]))
		await wait_physics_frames(15)
		Input.action_press(InputActions.MOVE_FORWARD)
		Input.action_press(InputActions.SPRINT)
		await wait_physics_frames(240)
		release_all_input()
		var position := arena.player.global_position
		check(absf(position.x) <= ARENA_LIMIT and absf(position.z) <= ARENA_LIMIT,
			"parede %s contém o jogador (%.1f, %.1f)" % [lane["name"], position.x, position.z])
		check(position.y > -0.5, "parede %s: jogador não caiu (y=%.2f)" % [lane["name"], position.y])


func test_central_ramp_is_walkable() -> void:
	var arena := await _load_arena()
	arena.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 18.0)))
	await wait_physics_frames(15)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(220)
	release_all_input()
	check(arena.player.global_position.y > 1.0, "a rampa leva ao topo da plataforma (y=%.2f)" % arena.player.global_position.y)
	check(arena.player.is_on_floor(), "o jogador está apoiado na plataforma")


func test_jump_step_can_be_climbed_with_a_jump() -> void:
	var arena := await _load_arena()
	arena.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(14.0, 0.1, 10.3)))
	await wait_physics_frames(15)
	Input.action_press(InputActions.MOVE_FORWARD)
	Input.action_press(InputActions.JUMP)
	await wait_physics_frames(3)
	Input.action_release(InputActions.JUMP)
	await wait_physics_frames(21)
	release_all_input()
	await wait_physics_frames(120)
	check(arena.player.global_position.y > 0.4 and arena.player.global_position.y < 0.65,
		"o salto leva o jogador ao degrau de 0,5 m (y=%.2f)" % arena.player.global_position.y)


func test_world_geometry_uses_world_layer() -> void:
	var arena := await _load_arena()
	var bodies := arena.find_children("*", "StaticBody3D", true, false)
	check(bodies.size() >= 20, "a arena tem geometria sólida suficiente (%d corpos)" % bodies.size())
	for node: Node in bodies:
		var body := node as StaticBody3D
		check_eq(body.collision_layer, PhysicsLayers.WORLD, "%s está na camada de mundo" % body.name)
		check_eq(body.collision_mask, 0, "%s não detecta nada" % body.name)
		check(body.find_children("*", "CollisionShape3D", false, false).size() == 1, "%s tem uma forma de colisão" % body.name)


func test_performance_budget() -> void:
	var arena := await _load_arena()
	var meshes := arena.find_children("*", "MeshInstance3D", true, false)
	check(meshes.size() <= MAX_MESH_INSTANCES, "malhas dentro do orçamento (%d <= %d)" % [meshes.size(), MAX_MESH_INSTANCES])
	var omni_lights := arena.find_children("*", "OmniLight3D", true, false)
	check(omni_lights.size() <= MAX_OMNI_LIGHTS, "luzes pontuais dentro do orçamento (%d)" % omni_lights.size())
	for light: Node in omni_lights:
		check(not (light as OmniLight3D).shadow_enabled, "%s sem sombras (custo no celular)" % light.name)
	check_eq(arena.find_children("*", "DirectionalLight3D", true, false).size(), 1, "uma única luz direcional")
	check(arena.find_children("*", "WorldEnvironment", true, false).size() == 1, "um único WorldEnvironment")


func test_enemy_spawners_populate_the_arena() -> void:
	var arena := await _load_arena(true)
	await wait_physics_frames(10)
	var spawners := arena.find_children("*", "Marker3D", true, false).filter(
		func(node: Node) -> bool: return node.is_in_group(&"enemy_spawners"))
	check_eq(spawners.size(), 5, "cinco pontos de surgimento de inimigos")
	var enemies := arena.find_children("*", "CharacterBody3D", true, false).filter(
		func(node: Node) -> bool: return node is Enemy)
	check_eq(enemies.size(), 5, "cada ponto criou um inimigo")
	for node: Node in enemies:
		var enemy := node as Enemy
		check(enemy.global_position.y > -0.5 and absf(enemy.global_position.x) < ARENA_LIMIT and absf(enemy.global_position.z) < ARENA_LIMIT,
			"%s nasce dentro da arena" % enemy.name)
