extends TestCase
## Rota real, pelo console e pelo SceneManager. Não substitui o teste físico.

class FlightPresenterProbe extends TransitionPresenter:
	var cover_count := 0
	var reveal_count := 0
	func cover(_scene: SceneDefinition) -> void:
		cover_count += 1
		await get_tree().process_frame
	func reveal() -> void:
		reveal_count += 1
		await get_tree().process_frame

func test_console_charts_earth_then_lands_at_the_correct_pad_and_returns() -> void:
	var previous_presenter := SceneManager.get("_presenter") as TransitionPresenter
	var presenter := FlightPresenterProbe.new()
	add_node(presenter)
	SceneManager.set_transition_presenter(presenter)
	var saved := LobbyTestSupport.backup()
	# The headless renderer can resolve the hub's shader includes only after
	# a main-thread load. Keep the real scene cached; the route still runs
	# through the console, the threaded flight curtain and the scene manager.
	var hub_resource := load("res://world/hub/hub_orion.tscn") as PackedScene
	check(hub_resource != null, "Bastião original disponível para teste")
	var during_flight: Array[int] = []
	var on_state := func(_previous: int, next: int) -> void:
		during_flight.append(next)
	EventBus.game_state_changed.connect(on_state)
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true, &"spawn_id": &"orion_hangar"})
	if await _await_landing(SceneIds.LOBBY):
		var hub := tree.current_scene as HubWorld
		_check_ship_finish(hub, true)
		check_near(hub.player.global_position.distance_to((hub.get_node("HangarTravelSpawn") as Marker3D).global_position), 0.0, 1.2,
			"o spawn de viagem no Bastião fica no hangar")
		during_flight.clear()
		if await _fly_from(hub, &"earth_frontier"):
			await _check_planet_streams_behind_orbit(&"earth_frontier", ^"OrbitalEarth")
			if await _await_landing(&"earth_frontier"):
				check(not during_flight.has(GameState.Id.PAUSED), "embarque e pouso nunca entram no menu de pausa")
				check(during_flight.count(GameState.Id.CINEMATIC) == 2, "saída e chegada congelam o mundo sem pausar o menu")
				var earth := tree.current_scene as WorldRoot
				var pause := earth.find_child("PauseMenu", true, false) as Control
				check(pause != null and not pause.is_visible_in_tree(), "pouso entrega o HUD sem menu na tela")
				GameManager.toggle_pause()
				check(pause != null and pause.is_visible_in_tree(), "pausa solicitada continua funcionando após o pouso")
				GameManager.toggle_pause()
				_check_ship_finish(earth, false)
				var anchor := _spawn(earth, &"earth_landfall")
				check(anchor != null and earth.player.global_position.distance_to(anchor.global_position) < 4.0,
					"o jogador desembarca no ponto terra earth_landfall")
				check(earth.find_child("TouchControls", true, false) != null, "Terra inclui controles de toque")
				check(earth.player.is_combat_enabled(), "Terra restaura combate")
				var atlas := earth.get_node_or_null(^"AtlasTerra") as NovaEarthAtlas
				check(atlas != null, "Terra instala o mapa de exploração")
				if atlas != null:
					atlas.call("_open")
					check(tree.paused and GameManager.state == GameState.Id.PAUSED, "mapa pausa o jogador real")
					atlas.call("_close")
					check(not tree.paused and GameManager.state == GameState.Id.GAMEPLAY, "voltar ao mapa devolve o controle")
				during_flight.clear()
				if await _fly_from(earth, &"hub_orion"):
					if await _await_landing(SceneIds.LOBBY):
						check(not during_flight.has(GameState.Id.PAUSED), "retorno também não abre a pausa")
						hub = tree.current_scene as HubWorld
						anchor = _spawn(hub, &"orion_hangar")
						check(anchor != null and hub.player.global_position.distance_to(anchor.global_position) < 4.0,
							"a volta realmente desembarca no hangar oeste do Bastião")
	check_eq(presenter.cover_count, 1, "somente entrada normal exibe a tela genérica")
	check_eq(presenter.reveal_count, 1, "os dois voos revelam o destino sem a tela genérica")
	EventBus.game_state_changed.disconnect(on_state)
	SceneManager.set_transition_presenter(previous_presenter)
	LobbyTestSupport.leave_current_scene(tree)
	LobbyTestSupport.restore(saved)


func test_mars_route_registers_red_globe_and_returns_from_explorable_world() -> void:
	var saved := LobbyTestSupport.backup()
	var previous_presenter := SceneManager.get("_presenter") as TransitionPresenter
	var presenter := FlightPresenterProbe.new()
	add_node(presenter)
	SceneManager.set_transition_presenter(presenter)
	var cached_hub := load("res://world/hub/hub_orion.tscn") as PackedScene
	check(cached_hub != null, "hub pode voltar a ser carregado sem perder os recursos")
	var port := DataRegistry.get_definition(TravelPortDefinition.CATEGORY, &"mars_cinder") as TravelPortDefinition
	check(port != null and port.spawn_id == &"mars_landing", "Marte está registrado como destino real")
	if port != null:
		check(NovaStarmapView.MARS_CHART.get_width() >= 240, "o ícone marciano carrega a arte licenciada em alta densidade")
		var globe := NovaStarmapView.new()
		globe.cinematic = true
		globe.active = port
		add_node(globe)
		var face := globe.get_node_or_null(^"OrbitalMars") as ColorRect
		check(face != null and face.material is ShaderMaterial, "a órbita de Marte usa seu próprio globo")
		if face != null:
			check((face.material as ShaderMaterial).shader.resource_path.ends_with("/mars_orbit.gdshader"),
				"o planeta vermelho não reaproveita o material da Terra")
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true, &"spawn_id": &"orion_hangar"})
	if await _await_landing(SceneIds.LOBBY):
		var hub := tree.current_scene as WorldRoot
		var orion_port := DataRegistry.get_definition(TravelPortDefinition.CATEGORY, &"hub_orion") as TravelPortDefinition
		check(PlanetTravel.available_ports(orion_port).size() >= 2, "Terra e Marte coexistem na carta do Órion")
		if await _fly_from(hub, &"mars_cinder"):
			await _check_planet_streams_behind_orbit(&"mars_cinder", ^"OrbitalMars")
			if await _await_landing(&"mars_cinder"):
				var mars := tree.current_scene as WorldRoot
				var landing := _spawn(mars, &"mars_landing")
				check(landing != null and mars.player.global_position.distance_to(landing.global_position) < 3.0,
					"o player pousa e ganha controle na Fenda Rubra")
				check(mars.player.can_call_exploration_vehicle(), "Marte inclui suporte ao rover do jogo")
				check(mars.player.is_combat_enabled(), "o pouso deixa o combate habilitado")
				var map_layer := mars.get_node_or_null(^"AtlasMarte")
				check(map_layer != null and map_layer.is_in_group(&"pause_map"), "a pausa oferece a carta de Marte")
				if map_layer != null:
					map_layer.call(&"_open")
					check(GameManager.state == GameState.Id.PAUSED, "a carta pausa a exploração")
					map_layer.call(&"_close")
					check(GameManager.state == GameState.Id.GAMEPLAY, "fechar restaura os controles")
				if await _fly_from(mars, &"hub_orion"):
					if await _await_landing(SceneIds.LOBBY):
						hub = tree.current_scene as WorldRoot
						var hangar := _spawn(hub, &"orion_hangar")
						check(hangar != null and hub.player.global_position.distance_to(hangar.global_position) < 4.0,
							"voo de Marte para Órion retorna ao hangar")
	check_eq(presenter.cover_count, 1, "só a entrada inicial usa a tela genérica")
	check_eq(presenter.reveal_count, 1, "os voos seguem a própria transição")
	SceneManager.set_transition_presenter(previous_presenter)
	LobbyTestSupport.leave_current_scene(tree)
	LobbyTestSupport.restore(saved)


func _check_planet_streams_behind_orbit(scene_id: StringName, globe_path: NodePath) -> void:
	var longitudes: Array[float] = []
	var concealed: Array[bool] = []
	var sampled_frames: Array[int] = []
	var staged := await wait_until(func() -> bool:
		var process_frame := Engine.get_process_frames()
		if sampled_frames.has(process_frame):
			return false
		var world := tree.current_scene as WorldRoot
		if world == null or SceneManager.get_current_scene_id() != scene_id \
				or not world.has_method(&"is_flight_setup_pending") or not world.call(&"is_flight_setup_pending"):
			return false
		var curtain := tree.root.get_node_or_null(^"OrbitalFlightCurtain") as CanvasLayer
		if curtain == null:
			return false
		var map := curtain.get_child(0) as NovaStarmapView
		var globe := map.get_node_or_null(globe_path) as ColorRect if map != null else null
		if globe == null:
			return false
		sampled_frames.append(process_frame)
		concealed.append(not world.visible and world.player == null and map.modulate.a >= 0.99)
		longitudes.append(float((globe.material as ShaderMaterial).get_shader_parameter(&"longitude")))
		return longitudes.size() >= 3,
		1200)
	check(staged, "a montagem de %s avança por múltiplos quadros atrás da órbita" % scene_id)
	if staged:
		check(not concealed.has(false), "a órbita cobre terreno parcial sem liberar jogador antes da hora")
		check(not is_equal_approx(longitudes.front(), longitudes.back()), "o planeta continua girando durante a montagem")


func _await_landing(id: StringName) -> bool:
	var scene_ready := await wait_until(func() -> bool:
		if SceneManager.get_current_scene_id() != id or SceneManager.is_changing_scene():
			return false
		var world := tree.current_scene as WorldRoot
		if world == null or not is_instance_valid(world.player):
			return false
		var travel := world.get_node_or_null(^"FlightPad") as PlanetTravel
		return travel != null and not bool(travel.get("_in_flight")) and GameManager.state == GameState.Id.GAMEPLAY,
		1600)
	check(scene_ready, "SceneManager conclui a troca e devolve o controle em " + String(id))
	if scene_ready:
		check(not tree.root.disable_3d, "o viewport do mundo volta a desenhar em " + String(id))
	return scene_ready


func _fly_from(world: WorldRoot, destination: StringName) -> bool:
	var flight := world.get_node_or_null(^"FlightPad") as PlanetTravel
	var console := flight.get_node_or_null(^"NavigationConsole") as Interactable if flight != null else null
	if console == null:
		check(false, "há console físico de navegação")
		return false
	var approach := console.global_position + Vector3(0.0, -0.85, 1.35)
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, approach))
	await wait_frames(2)
	var event := InputEventAction.new()
	event.action = InputActions.INTERACT
	event.pressed = true
	Input.parse_input_event(event)
	await wait_frames(2)
	event = InputEventAction.new()
	event.action = InputActions.INTERACT
	Input.parse_input_event(event)
	var panel := flight.get("_panel") as NovaNavigationPanel
	check(panel != null and tree.paused and GameManager.state == GameState.Id.CINEMATIC,
		"Interagir abre a carta e bloqueia o mundo sem estado de pausa")
	GameManager.toggle_pause()
	check(GameManager.state == GameState.Id.CINEMATIC, "pausa manual não interrompe a carta")
	if panel == null:
		return false
	var confirm := panel.find_child("ConfirmFlight", true, false) as Button
	var choice := panel.find_child(String(destination), true, false) as Button
	check(choice != null and confirm != null and confirm.disabled, "há destino real e confirmação exige escolha")
	if confirm == null or choice == null:
		return false
	choice.pressed.emit()
	check(not confirm.disabled, "selecionar habilita a decolagem")
	confirm.pressed.emit()
	check(not tree.root.disable_3d, "a confirmação mantém o cenário da decolagem visível")
	var hears_orbit := await wait_until(func() -> bool:
		var track := flight.get_node_or_null(^"OrbitalAmbient") as AudioStreamPlayer
		return (track != null and track.playing and track.bus == AudioManager.BUS_MUSIC
			and track.stream is AudioStreamOggVorbis),
		700)
	check(hears_orbit, "trânsito real toca o trecho de Kerr no barramento de música")
	var covered := await wait_until(func() -> bool: return tree.root.disable_3d, 180)
	check(covered, "a órbita opaca suspende só a renderização 3D do mundo de origem")
	check(bool(flight.get("_in_flight")), "confirmar inicia o embarque")
	return true


func _spawn(world: WorldRoot, id: StringName) -> SpawnPoint:
	for node: Node in tree.get_nodes_in_group(&"spawn_points"):
		var spawn := node as SpawnPoint
		if spawn != null and world.is_ancestor_of(spawn) and spawn.spawn_id == id:
			return spawn
	return null


func _check_ship_finish(world: WorldRoot, parked_in_hangar: bool) -> void:
	var flight := world.get_node_or_null(^"FlightPad") as PlanetTravel
	check(flight != null, "nave conserva o terminal e o controlador de viagem")
	if flight == null:
		return
	var ship := flight.get_node_or_null(^"FlightShip")
	var hull := ship.get_child(0) as MeshInstance3D if ship != null else null
	var engines := ship.get_child(1) as MeshInstance3D if ship != null else null
	check(hull != null and hull.material_override == PlanetTravel.SHIP_HULL, "casco de voo usa a liga preta compartilhada")
	check(engines != null and engines.mesh == PlanetTravel.SHIP_GLOW, "motores de voo usam a malha compartilhada")
	var material := PlanetTravel.SHIP_HULL as ShaderMaterial
	check(material != null and material.shader != null, "material da liga carrega no Godot")
	if material != null and material.shader != null:
		var color: Color = material.get_shader_parameter(&"black_alloy")
		check(maxf(color.r, maxf(color.g, color.b)) < 0.16, "casco preto, não cinza ou pintado")
		check_near(float(material.get_shader_parameter(&"alloy_metallic")), 0.89, 0.01, "metal com refletância alta")
		check_near(float(material.get_shader_parameter(&"alloy_roughness")), 0.28, 0.01, "reflexo suave, sem acabamento áspero")
	var light_box := PlanetTravel.SHIP_GLOW.get_aabb()
	check(light_box.position.z > 6.6 and light_box.size.z < 0.2, "sem faixas luminosas na asa ou no dorso")
	if parked_in_hangar:
		var parked := world.get_node_or_null(^"Geometry/ParkedShip") as MeshInstance3D
		check(parked != null and parked.material_override == PlanetTravel.SHIP_HULL, "casco no hangar usa o mesmo metal preto")
