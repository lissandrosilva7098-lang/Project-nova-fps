extends TestCase

const NAV := preload("res://missions/mission_navigation.gd")
const BEARING := preload("res://ui/hud/objective_bearing.gd")
const RELIEF := preload("res://world/earth/atlas_relief.gd")
const MARS := preload("res://world/mars/mars_world.gd")
const EARTH_SCENE := "res://world/earth/earth_frontier.tscn"
const MARS_SCENE := "res://world/mars/mars.tscn"

var _old_state := GameState.Id.BOOT


func _load_world(path: String) -> WorldRoot:
	var scene := load(path) as PackedScene
	var result := add_node(scene.instantiate()) as WorldRoot
	await wait_frames(4)
	return result


func test_atlas_both_planets_use_cached_high_resolution_vector_geometry() -> void:
	for entry: Array in [[EARTH_SCENE, ^"AtlasTerra", &"cobalto", 6],
			[MARS_SCENE, ^"AtlasMarte", &"observatory", 2]]:
		var world := await _load_world(entry[0])
		var atlas := world.get_node_or_null(entry[1]) as NovaEarthAtlas
		check(atlas != null, "mundo instalou seu atlas real")
		if atlas == null:
			continue
		var plot := atlas._plot
		var relief := plot._relief
		check(relief.terrain == null, "a malha é preparada só ao abrir, não pesa na viagem")
		var steps := 0
		while not relief.advance() and steps < 30:
			steps += 1
		check(steps >= 15, "amostras e contornos não são criados num único quadro")
		check(relief.terrain != null and relief.terrain.get_surface_count() == 1, "apenas uma malha do fundo")
		check_eq(relief._vertices.size(), 97 * 97, "9409 pontos reais de relevo")
		check_eq(relief._indices.size(), 96 * 96 * 6, "duas faces suaves por trecho")
		check(relief.major.size() > 100 and relief.minor.size() > 100, "curvas de nível em vetor")
		check(plot._routes.size() >= entry[3], "rotas do terreno existentes, não traços inventados")
		var point := world.call(&"get_anchor", entry[2]) as Marker3D
		var actual := world.to_local(point.global_position)
		check_eq(plot._points[entry[2]], Vector2(actual.x, actual.z), "marco igual à posição no jogo")
		check(not plot._points.has(&"hidden_cache") and not plot._points.has(&"shelter"),
			"não revela locais secretos por padrão")
		var box := Rect2(20, 30, 400, 400)
		check_eq(plot.map_point(box, relief.bounds.position), box.position, "limite cartográfico inicial exato")
		check_eq(plot.map_point(box, relief.bounds.end), box.end, "limite cartográfico final exato")
		atlas._show_atlas()
		await wait_frames(4)
		check(plot.is_visible_in_tree(), "atlas abre seu controle de desenho")
		check_eq(plot._minor_screen.size(), relief.minor.size(), "camada de contorno foi desenhada na escala da tela")
		atlas._close()
		if world.has_method(&"surface_height") and entry[1] == ^"AtlasMarte":
			check_eq(relief.bounds, Rect2(MARS.GRID_START, Vector2.ONE * MARS.SIZE), "Marte usa a extensão de colisão real")
		world.queue_free()
		await wait_frames(2)


func test_atlas_live_mission_advances_to_next_device_and_clears_after_abandon() -> void:
	_old_state = GameManager.state
	GameManager.state = GameState.Id.GAMEPLAY
	var world := await _load_world(EARTH_SCENE)
	var director := world.find_children("*", "", false, false).filter(func(node: Node) -> bool:
		return node is EarthActivityDirector).front() as EarthActivityDirector
	var runner := director.mission_runner
	var navigation := add_node(BEARING.new()) as BEARING
	var player := world.player
	check(NAV.current(player).is_empty(), "fora de uma missão o mapa não inventa pontos")
	var terminal := director._starts[&"earth_cobalto_echo"]["terminal"] as Interactable
	terminal.interact(player)
	var sensor := runner.find_interactable(&"earth_cobalto_sensor")
	var initial := NAV.current(player)
	check_eq(initial.get("mission_id"), &"earth_cobalto_echo", "marcador da campanha efetivamente iniciada")
	check_eq(initial.get("position"), sensor.global_position, "posiciona no sensor real")
	await wait_frames(3)
	navigation._refresh_now()
	check_eq(navigation.get_tracked_position(), sensor.global_position, "HUD e mapa compartilham o destino")
	var meters := roundi(player.global_position.distance_to(sensor.global_position))
	check(navigation.get_distance_readout().begins_with("%d m" % meters), "distância em metros reais")
	sensor.interact(player)
	check(NAV.current(player).is_empty(), "não mantém o objetivo antigo durante a transição")
	await wait_physics_frames(53)
	var recorder := runner.find_interactable(&"earth_cobalto_recorder")
	check_eq(NAV.current(player).get("position"), recorder.global_position, "passa ao gravador real após ativação")
	runner.abandon()
	navigation._refresh_now()
	check(NAV.current(player).is_empty() and not navigation.visible, "abandonar remove guia no mapa e HUD")
	GameManager.state = _old_state


func test_atlas_bearing_rotates_at_world_cardinals() -> void:
	check_near(BEARING.angle_to_waypoint(Vector3.FORWARD, Vector3.RIGHT * 100.0), PI * 0.5, 0.0001,
		"objetivo ao leste fica à direita para câmera virada ao norte")
	check_near(BEARING.angle_to_waypoint(Vector3.RIGHT, Vector3.FORWARD * 100.0), -PI * 0.5, 0.0001,
		"objetivo ao norte fica à esquerda quando vira ao leste")
	check_near(BEARING.angle_to_waypoint(Vector3.FORWARD, Vector3.UP * 13.0), 0.0, 0.0001,
		"mesma horizontal usa indicação vertical, sem girar o ícone")


func test_atlas_sabotage_leads_to_actual_destructible_not_invisible_switch() -> void:
	var world := await _load_world(EARTH_SCENE)
	var director := world.find_children("*", "", false, false).filter(func(node: Node) -> bool:
		return node is EarthActivityDirector).front() as EarthActivityDirector
	var terminal := director._starts[&"earth_patrol_sabotage"]["terminal"] as Interactable
	terminal.interact(world.player)
	var relay := director._relay
	var switch := director._relay_switch
	var mark := NAV.current(world.player)
	check(relay.global_position.distance_to(switch.global_position) > 3.0,
		"mesa lógica invisível e equipamento real não são o mesmo lugar")
	check_eq(mark.get("position"), relay.global_position, "marcador lidera até o repetidor que recebe dano")
	director.mission_runner.abandon()
