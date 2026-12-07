extends TestCase
## Fluxo completo pelo jogo real (serviços de cena e de estado): entrar na
## Arena Zênite, jogar, pausar pelo botão de toque, retomar e voltar ao lobby
## ("Voltar ao Bastião Órion" na pausa; o menu principal intermediário foi removido).
## Roda por último (prefixo `zz`) porque troca a cena atual.

const ENTER_TIMEOUT_FRAMES := 900
const KILL_TIMEOUT_FRAMES := 360


func _touch(pressed: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.pressed = pressed
	return event


func _find_in_scene(root: Node, node_class: String) -> Node:
	var found := root.find_children("*", node_class, true, false)
	return found[0] if not found.is_empty() else null


func test_full_flow_enter_arena_fight_pause_and_return_to_lobby() -> void:
	var saved := LobbyTestSupport.backup()
	# --- Entrar na arena pelo SceneManager.
	SceneManager.change_scene(SceneIds.DEFAULT_WORLD)
	var entered := await wait_until(func() -> bool: return GameManager.state == GameState.Id.GAMEPLAY, ENTER_TIMEOUT_FRAMES)
	check(entered, "o estado do jogo chega a GAMEPLAY")
	if not entered:
		return
	var world := tree.current_scene as WorldRoot
	check(world != null, "a cena atual é um mundo jogável")
	if world == null:
		return
	check_eq(SceneManager.get_current_scene_id(), &"nova_arena", "a arena é o mundo padrão")
	var player := world.player
	check(player != null and not player.is_dead(), "o jogador existe e está vivo")
	check(_find_in_scene(world, "CanvasLayer") != null, "o HUD está na cena")
	var enemies := world.find_children("*", "CharacterBody3D", true, false).filter(
		func(node: Node) -> bool: return node is Enemy)
	check_eq(enemies.size(), 5, "a arena tem cinco inimigos")
	if enemies.is_empty() or player == null:
		return

	# --- Combate: mirar em um inimigo e derrubá-lo com a entrada real.
	var enemy := enemies[0] as Enemy
	enemy.set_physics_process(false)
	var distance := 7.0
	var spot := enemy.global_position + Vector3(0.0, 0.1, distance)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, spot))
	await wait_physics_frames(20)
	# Em 3ª pessoa a câmera fica ao lado do ombro: alinha a câmera (a mira) com o inimigo.
	var camera_offset := player.get_camera_rig().get_camera().global_position.x - player.global_position.x
	spot.x -= camera_offset
	player.place_at_spawn(Transform3D(Basis.IDENTITY, spot))
	await wait_physics_frames(20)
	var kills: Array[StringName] = []
	EventBus.enemy_killed.connect(func(enemy_id: StringName) -> void: kills.append(enemy_id))
	var ammo_before := player.get_weapon().magazine
	# A Pulso Zéfiro é semiautomática: cada disparo exige um toque novo.
	var killed := false
	for _tap in 40:
		Input.action_press(InputActions.FIRE)
		await wait_physics_frames(3)
		Input.action_release(InputActions.FIRE)
		await wait_physics_frames(10)
		if enemy.is_dead():
			killed = true
			break
	release_all_input()
	check(killed, "a entrada de disparo derruba o inimigo (distância %.1f m)" % distance)
	check(player.get_weapon().magazine < ammo_before or player.get_weapon().is_reloading(), "o disparo gastou munição")
	check(kills.has(&"crawler"), "o evento de abate foi emitido")

	# --- Pausa pelo botão de toque.
	var pause_button := world.find_child("PauseButton", true, false) as TouchButton
	check(pause_button != null, "o botão de pausa existe")
	if pause_button != null:
		pause_button._gui_input(_touch(true))
		pause_button._gui_input(_touch(false))
		await wait_frames(4)
		check_eq(GameManager.state, GameState.Id.PAUSED, "o botão de pausa pausa o jogo")
		check(tree.paused, "a árvore está pausada")
	var pause_menu := world.find_child("PauseMenu", true, false) as Control
	check(pause_menu != null and pause_menu.visible, "o menu de pausa aparece")
	check(world.find_child("TouchControls", true, false) != null, "controles de toque instanciados")

	# --- Retomar.
	if pause_menu != null:
		(pause_menu.get_node("%ResumeButton") as Button).pressed.emit()
		await wait_frames(3)
		check_eq(GameManager.state, GameState.Id.GAMEPLAY, "Continuar retoma o jogo")
		check(not tree.paused, "a árvore volta a rodar")
		check(not pause_menu.visible, "o menu de pausa some")

	# --- Voltar ao lobby pela opção do menu de pausa.
	GameManager.set_paused(true)
	await wait_frames(2)
	if pause_menu != null:
		var lobby_button := pause_menu.get_node("%LobbyButton") as Button
		check(lobby_button != null and lobby_button.text.contains("Estação Limiar"), "a pausa oferece voltar ao Bastião Órion")
		lobby_button.pressed.emit()
	var at_lobby := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, ENTER_TIMEOUT_FRAMES)
	check(at_lobby, "voltou ao lobby")
	check_eq(SceneManager.get_current_scene_id(), SceneIds.LOBBY, "a cena ativa é o lobby")
	await wait_physics_frames(5)
	var players := tree.get_nodes_in_group(&"player")
	check_eq(players.size(), 1, "só o protagonista do lobby existe (o da arena foi descarregado)")
	check(players.size() == 1 and not (players[0] as Player).is_combat_enabled(), "o jogador ativo é o do lobby, sem combate")
	check(not tree.paused, "a árvore não ficou pausada")
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(2)
	LobbyTestSupport.restore(saved)
