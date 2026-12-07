extends RefCounted
## Fluxo do teste de fumaça (`smoke_gameplay.gd`), carregado em tempo de execução
## depois do primeiro quadro: assim os autoloads (`GameManager`...) já existem
## quando este script e as classes do jogo que ele cita são compilados. Se o
## lançador citasse `Player` ou `CameraRig` direto, o Godot compilaria essas
## classes antes dos autoloads e elas ficariam quebradas para o jogo todo.

const TIMEOUT_FRAMES := 1200
const MOVE_FRAMES := 60
const FIRE_FRAMES := 45
const PLAY_SECONDS_AFTER := 2.0

var tree: SceneTree
var failures: int = 0
var checks: int = 0


## Roda o caminho inteiro; o lançador já abriu a cena principal.
## Fluxo real: boot -> tela de entrada -> ENTRAR -> lobby (Bastião Órion) ->
## Atividades -> Arena Zênite (combate) -> volta ao lobby -> tela de entrada.
func run(scene_tree: SceneTree) -> void:
	tree = scene_tree
	var at_title := await _wait_until(func() -> bool:
		return GameManager.state == GameState.Id.MAIN_MENU and SceneManager.get_current_scene_id() == SceneIds.TITLE \
			and not SceneManager.is_changing_scene(), TIMEOUT_FRAMES)
	_check(at_title, "o boot chega à tela de entrada")
	if not at_title:
		return
	var title := tree.current_scene as TitleScreen
	title.skip_intro()
	title.proceed()
	var in_lobby := await _wait_lobby()
	_check(in_lobby, "ENTRAR leva direto ao lobby (Bastião Órion)")
	if not in_lobby:
		return
	var lobby_player := tree.get_first_node_in_group(&"player") as Player
	_check(lobby_player != null and not lobby_player.is_combat_enabled(), "no lobby o protagonista anda sem combate")
	await _enter_arena()
	# Volta ao lobby pela pausa ("Voltar ao Bastião Órion") e depois à entrada
	# (descarrega os mundos antes de sair: sem vazamentos no fim).
	GameManager.return_to_lobby()
	_check(await _wait_lobby(), "volta ao lobby no fim")
	GameManager.return_to_title()
	var back := await _wait_until(func() -> bool:
		return GameManager.state == GameState.Id.MAIN_MENU and not SceneManager.is_changing_scene(), TIMEOUT_FRAMES)
	_check(back, "volta à tela de entrada no fim")
	await _wait_physics(10)


func _wait_lobby() -> bool:
	return await _wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, TIMEOUT_FRAMES)


func _check(condition: bool, message: String) -> void:
	if condition:
		checks += 1
		print("SMOKE_OK ", message)
	else:
		failures += 1
		printerr("SMOKE_FALHA ", message)


func _wait_physics(count: int) -> void:
	for _i in count:
		await tree.physics_frame


func _wait_until(predicate: Callable, timeout_frames: int) -> bool:
	for _i in timeout_frames:
		if predicate.call():
			return true
		await tree.physics_frame
	return predicate.call()


func _tap_action(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	await _wait_physics(3)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await _wait_physics(3)


func _enter_arena() -> void:
	await _wait_physics(10)
	# Atividades do lobby -> treino na Arena Zênite.
	var hud := tree.get_first_node_in_group(LobbyHud.GROUP) as LobbyHud
	_check(hud != null, "o lobby tem a interface do lobby")
	if hud == null:
		return
	hud.open_panel(LobbyPanels.ACTIVITIES)
	await _wait_physics(3)
	var training := hud.get_open_panel().find_child("Start_training", true, false) as Button if hud.get_open_panel() != null else null
	_check(training != null, "as Atividades oferecem o treino na Arena Zênite")
	if training == null:
		return
	training.pressed.emit()
	var in_game := await _wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.DEFAULT_WORLD and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, TIMEOUT_FRAMES)
	_check(in_game, "as Atividades levam à arena em GAMEPLAY")
	var player := tree.get_first_node_in_group(&"player") as Player
	_check(player != null, "o jogador existe na arena")
	if not in_game or player == null:
		return
	await _wait_physics(30)
	var weapon := player.get_weapon()
	_check(weapon.definition != null and weapon.definition.id == &"nemesis_vortex",
		"a arma inicial é a Vórtice Nêmesis (%s)" % (str(weapon.definition.id) if weapon.definition else "nenhuma"))

	# Andar e correr.
	var start := player.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _wait_physics(MOVE_FRAMES / 2)
	Input.action_press(InputActions.SPRINT)
	await _wait_physics(MOVE_FRAMES / 2)
	Input.action_release(InputActions.SPRINT)
	Input.action_release(InputActions.MOVE_FORWARD)
	var walked := Vector2(player.global_position.x - start.x, player.global_position.z - start.z).length()
	_check(walked > 1.0, "andar/correr desloca o jogador (%.2f m)" % walked)

	# Atirar (segurando o gatilho; vale para automática e semiautomática).
	var shots: Array[int] = [0]
	weapon.fired.connect(func(_definition: WeaponDefinition) -> void: shots[0] += 1)
	var magazine_before := weapon.magazine
	for _i in 3:
		Input.action_press(InputActions.FIRE)
		await _wait_physics(FIRE_FRAMES / 3)
		Input.action_release(InputActions.FIRE)
		await _wait_physics(4)
	_check(shots[0] > 0 and weapon.magazine < magazine_before,
		"atirar dispara e gasta munição (%d tiros, %d -> %d)" % [shots[0], magazine_before, weapon.magazine])

	# Recarregar.
	await _tap_action(InputActions.RELOAD)
	_check(weapon.is_reloading(), "a recarga começa")
	var reloaded := await _wait_until(func() -> bool: return not weapon.is_reloading(), TIMEOUT_FRAMES)
	_check(reloaded and weapon.magazine == weapon.definition.magazine_size,
		"a recarga termina com o pente cheio (%d/%d)" % [weapon.magazine, weapon.definition.magazine_size])

	# As duas perspectivas devem funcionar na mesma partida.
	var rig := player.get_camera_rig()
	var previous_camera := GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE)
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "first_person")
	await _tap_action(InputActions.TOGGLE_CAMERA)
	await _wait_physics(30)
	_check(rig.perspective == CameraRig.Perspective.THIRD_PERSON and weapon.is_third_person(),
		"câmera e arma alternam para terceira pessoa")
	await _tap_action(InputActions.TOGGLE_CAMERA)
	await _wait_physics(30)
	_check(rig.perspective == CameraRig.Perspective.FIRST_PERSON and not weapon.is_third_person(),
		"câmera e arma voltam à primeira pessoa")
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, previous_camera)
	Input.action_press(InputActions.FIRE)
	await _wait_physics(10)
	Input.action_release(InputActions.FIRE)

	# Pausar e voltar pela entrada.
	await _tap_action(InputActions.PAUSE)
	_check(GameManager.state == GameState.Id.PAUSED and tree.paused, "a pausa para o jogo")
	await _tap_action(InputActions.PAUSE)
	_check(GameManager.state == GameState.Id.GAMEPLAY and not tree.paused, "a pausa volta ao jogo")

	# Mais alguns segundos de jogo (pular, andar de lado, atirar).
	await _tap_action(InputActions.JUMP)
	Input.action_press(InputActions.MOVE_RIGHT)
	Input.action_press(InputActions.FIRE)
	await tree.create_timer(PLAY_SECONDS_AFTER).timeout
	Input.action_release(InputActions.FIRE)
	Input.action_release(InputActions.MOVE_RIGHT)
	await _wait_physics(10)
	_check(not player.is_dead() and is_instance_valid(player), "o jogador segue vivo e válido")
