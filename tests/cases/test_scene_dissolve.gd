extends TestCase

func test_quick_dissolve_never_shows_a_loading_panel_and_slow_path_is_readable() -> void:
	var presenter := tree.root.get_node(^"LoadingScreen") as TransitionPresenter
	var destination := DataRegistry.get_definition(SceneDefinition.CATEGORY, SceneIds.ASSAULT) as SceneDefinition
	check(presenter != null and destination != null, "usa a camada real e uma atividade registrada")
	if presenter == null or destination == null:
		return
	var cover := presenter.get_node(^"Cover") as ColorRect
	var status := cover.get_node(^"Status") as Control
	var caption := status.get_node(^"Caption") as Label
	await presenter.cover(destination)
	check(cover.visible and not status.visible, "somente o fade está visível na troca normal")
	check(cover.find_children("*", "ProgressBar", true, false).is_empty(), "nenhuma barra/tela genérica")
	presenter.update_progress(0.40)
	check(not status.visible, "progresso rápido não interrompe a imagem")
	# Exercise the long-wait branch without slowing test runs or faking a
	# loading progress report outside the real presenter contract.
	presenter.set(&"_started_msec", Time.get_ticks_msec() - 1300)
	presenter.call(&"_process", 0.0)
	check(status.is_visible_in_tree() and caption.text.contains("40%"), "uma espera real tem status textual")
	presenter.update_progress(1.0)
	check(not caption.text.contains("%"), "montagem após leitura não finge ficar travada em uma porcentagem")
	await presenter.reveal()
	check(not cover.visible and not status.visible, "sem quadro de espera imposto depois da troca")


func test_cold_gameplay_assault_and_cached_return_use_the_same_dissolve() -> void:
	var saved := LobbyTestSupport.backup()
	var presenter := tree.root.get_node(^"LoadingScreen") as TransitionPresenter
	var cover := presenter.get_node(^"Cover") as ColorRect
	var progress: Array[float] = []
	var collect := func(value: float) -> void: progress.append(value)
	SceneManager.load_progress_changed.connect(collect)
	var definition := DataRegistry.get_definition(SceneDefinition.CATEGORY, SceneIds.ASSAULT) as SceneDefinition
	check(definition != null, "Assalto está disponível pelo registro verdadeiro")
	if definition != null:
		var first_result := SceneManager.call(&"_take_ready_scene", definition.scene_path) as PackedScene
		check(first_result == null, "o primeiro Assalto usa o caminho frio")
		first_result = null
		SceneManager.change_scene(SceneIds.ASSAULT)
		var reached := await wait_until(_ready_at.bind(SceneIds.ASSAULT), 1100)
		check(reached, "o Assalto real inicia pelo SceneManager")
		var world := tree.current_scene as WorldRoot
		check(world != null and is_instance_valid(world.player), "cena jogável e piloto prontos antes de devolver os controles")
		check(not cover.visible and not tree.paused, "mostra o jogo, não uma tela intermediária")
		check(progress.has(1.0), "o caminho frio continua publicando progresso real")
		if reached:
			var hub := DataRegistry.get_definition(SceneDefinition.CATEGORY, SceneIds.LOBBY) as SceneDefinition
			var cached := ResourceLoader.load(hub.scene_path, "PackedScene") as PackedScene
			check(cached != null and SceneManager.call(&"_take_ready_scene", hub.scene_path) == cached,
				"o retorno reaproveita o recurso em cache sem iniciar outro carregamento")
			progress.clear()
			GameManager.return_to_lobby()
			check(await wait_until(_ready_at.bind(SceneIds.LOBBY), 1100), "a volta real termina no hub")
			check_eq(progress, [1.0], "destino pronto evita novo ciclo de leitura")
			check(not cover.visible and not tree.paused, "chegada no hub sem painel e sem pausa automática")
	SceneManager.load_progress_changed.disconnect(collect)
	LobbyTestSupport.leave_current_scene(tree)
	LobbyTestSupport.restore(saved)


func _ready_at(scene_id: StringName) -> bool:
	return SceneManager.get_current_scene_id() == scene_id and not SceneManager.is_changing_scene() \
		and GameManager.state == GameState.Id.GAMEPLAY
