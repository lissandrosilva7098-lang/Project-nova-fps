extends Node
## Autoload `GameManager` — fluxo de alto nível do jogo.
##
## Responsabilidades:
## - manter o estado do jogo (`GameState.Id`) e anunciá-lo no `EventBus`;
## - orquestrar a entrada no lobby (continuar automático ou primeira
##   inicialização), novo jogo, voltar ao lobby e sair, combinando
##   `SaveManager` e `SceneManager`;
## - pausa;
## - botão "voltar" (Android, Esc, botão B do controle);
## - ciclo de vida do aplicativo: pausar e salvar ao ir para segundo plano.
##
## Não contém regras de gameplay.

## Slot usado pelo jogo. A Fase 01 trabalha com um perfil; o `SaveManager` já
## suporta vários slots para uma futura tela de seleção.
## Emitido quando o jogador pede o menu de opções (Select no controle, F1).
## O menu de pausa abre as configurações em resposta.
signal options_requested

const ACTIVE_SLOT := 1
const _BACK_DEBOUNCE_MSEC := 250
const _TAG := "GameManager"

var state: GameState.Id = GameState.Id.BOOT
## Dados persistentes do perfil em uso.
var profile: ProfileSaveSection = ProfileSaveSection.new()

## Pilha de tratadores do botão "voltar"; o último registrado tem prioridade.
var _back_handlers: Array[Callable] = []
var _last_back_request_msec: int = -_BACK_DEBOUNCE_MSEC


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	tree.auto_accept_quit = false
	tree.quit_on_go_back = false
	SaveManager.register_section(profile)
	EventBus.scene_change_started.connect(_on_scene_change_started)
	EventBus.scene_change_finished.connect(_on_scene_change_finished)


func _process(delta: float) -> void:
	if state == GameState.Id.GAMEPLAY:
		profile.playtime_seconds += delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		request_back()
	elif event.is_action_pressed(InputActions.PAUSE):
		get_viewport().set_input_as_handled()
		toggle_pause()
	elif event.is_action_pressed(InputActions.OPTIONS):
		get_viewport().set_input_as_handled()
		request_options()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if not InputService.should_ignore_back_request():
				request_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			quit_game()
		NOTIFICATION_APPLICATION_PAUSED:
			_on_application_backgrounded()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if PlatformInfo.is_mobile():
				_on_application_backgrounded()


# --- Fluxo -----------------------------------------------------------------

## Resultado da última preparação de save feita por `enter_lobby()`.
enum LobbyEntry {
	## Havia save no slot ativo e ele foi carregado (continuar automático).
	CONTINUED,
	## Não havia save: um slot novo foi criado (primeira inicialização).
	FIRST_RUN,
	## Havia save, mas ele não pôde ser lido. O arquivo foi PRESERVADO (nada é
	## sobrescrito) e o lobby abre sem slot ativo: o progresso da sessão não é
	## gravado até o jogador escolher "Novo jogo" no menu do lobby.
	SAVE_UNREADABLE,
	## Sem save e sem conseguir criar um (armazenamento): lobby sem slot ativo.
	SAVE_UNAVAILABLE,
}

var last_lobby_entry: LobbyEntry = LobbyEntry.CONTINUED


## ENTRAR na tela inicial: prepara o save e vai direto ao lobby (Bastião Órion).
## Com save no slot ativo, carrega-o (continuar automático); sem save, cria um
## slot novo. NUNCA apaga nem sobrescreve um save existente neste caminho: se o
## arquivo estiver ilegível, ele fica intacto e o lobby abre sem slot ativo.
func enter_lobby() -> LobbyEntry:
	last_lobby_entry = prepare_lobby_save()
	SceneManager.change_scene(SceneIds.LOBBY)
	return last_lobby_entry


## Parte de `enter_lobby()` que só cuida do save (separada para os testes).
func prepare_lobby_save() -> LobbyEntry:
	if SaveManager.get_active_slot() == ACTIVE_SLOT:
		return LobbyEntry.CONTINUED
	if has_saved_game():
		if SaveManager.load_slot(ACTIVE_SLOT):
			return LobbyEntry.CONTINUED
		Log.error(_TAG, "O save do slot %d não pôde ser lido; ele foi preservado e não será sobrescrito." % ACTIVE_SLOT)
		return LobbyEntry.SAVE_UNREADABLE
	if SaveManager.create_new_slot(ACTIVE_SLOT):
		Log.info(_TAG, "Primeira inicialização: slot %d criado." % ACTIVE_SLOT)
		return LobbyEntry.FIRST_RUN
	Log.error(_TAG, "Não foi possível criar o save da primeira inicialização.")
	return LobbyEntry.SAVE_UNAVAILABLE


## Verdadeiro quando o lobby está ativo (o hub é um mundo com o combate desligado).
func is_in_lobby() -> bool:
	return SceneManager.get_current_scene_id() == SceneIds.LOBBY


func has_saved_game() -> bool:
	return SaveManager.has_slot(ACTIVE_SLOT)


## Começa um jogo novo: APAGA o progresso do slot (o menu do lobby pede
## confirmação dupla antes de chamar isto) e recarrega o lobby. Devolve `false`
## se não foi possível criar o save.
func start_new_game() -> bool:
	if not SaveManager.create_new_slot(ACTIVE_SLOT):
		Log.error(_TAG, "Não foi possível criar o save do novo jogo.")
		return false
	last_lobby_entry = LobbyEntry.FIRST_RUN
	SceneManager.change_scene(SceneIds.LOBBY)
	return true


## Carrega o save e entra no lobby.
func continue_game() -> bool:
	if not SaveManager.load_slot(ACTIVE_SLOT):
		Log.error(_TAG, "Não foi possível carregar o jogo salvo.")
		return false
	last_lobby_entry = LobbyEntry.CONTINUED
	SceneManager.change_scene(SceneIds.LOBBY)
	return true


## "Sair" da pausa de uma missão/mundo: salva e volta ao lobby.
func return_to_lobby() -> void:
	if is_in_gameplay():
		save_progress()
	SceneManager.change_scene(SceneIds.LOBBY)


## Volta à tela inicial (usado quando o próprio lobby não carrega).
func return_to_title() -> void:
	if is_in_gameplay():
		save_progress()
	SceneManager.change_scene(SceneIds.TITLE)


## Grava o progresso no slot ativo. Devolve `false` se não havia slot ativo
## ou se a gravação falhou.
func save_progress() -> bool:
	if SaveManager.get_active_slot() < 0:
		return false
	return SaveManager.save_active_slot()


func quit_game() -> void:
	if is_in_gameplay():
		save_progress()
	GameSettings.save_now()
	get_tree().quit()


# --- Pausa -----------------------------------------------------------------

func is_in_gameplay() -> bool:
	return state in [GameState.Id.GAMEPLAY, GameState.Id.PAUSED, GameState.Id.CINEMATIC]


## Pausa (se estiver jogando) e pede ao menu de pausa que abra as opções.
func request_options() -> void:
	if state == GameState.Id.GAMEPLAY:
		set_paused(true)
	if state == GameState.Id.PAUSED:
		options_requested.emit()


func toggle_pause() -> void:
	if state == GameState.Id.GAMEPLAY:
		set_paused(true)
	elif state == GameState.Id.PAUSED:
		set_paused(false)


func set_paused(should_pause: bool) -> void:
	if should_pause and state == GameState.Id.GAMEPLAY:
		get_tree().paused = true
		_set_state(GameState.Id.PAUSED)
	elif not should_pause and state == GameState.Id.PAUSED:
		get_tree().paused = false
		_set_state(GameState.Id.GAMEPLAY)


## Reserva o mundo para uma sequência, sem emitir o estado público de pausa.
func begin_cinematic() -> bool:
	if state != GameState.Id.GAMEPLAY:
		return false
	InputService.release_gameplay_actions()
	InputService.clear_look_delta()
	get_tree().paused = true
	_set_state(GameState.Id.CINEMATIC)
	return true


func end_cinematic() -> void:
	if state != GameState.Id.CINEMATIC:
		return
	InputService.release_gameplay_actions()
	InputService.clear_look_delta()
	get_tree().paused = false
	_set_state(GameState.Id.GAMEPLAY)


# --- Botão "voltar" --------------------------------------------------------

## Registra um tratador para o botão "voltar" (ex.: fechar um painel aberto).
## O próprio tratador deve chamar `remove_back_handler()` quando deixar de valer.
func push_back_handler(handler: Callable) -> void:
	_back_handlers.append(handler)


func remove_back_handler(handler: Callable) -> void:
	_back_handlers.erase(handler)


## Trata um pedido de "voltar": painel aberto > pausa > sair pela tela inicial.
## No lobby, "pausar" abre o menu do lobby (ele é o menu de pausa do hub) e o
## "voltar" seguinte o fecha: o jogo nunca fecha de surpresa no lobby.
func request_back() -> void:
	# No Android, alguns controles geram o gesto de voltar e o botão B juntos.
	var now := Time.get_ticks_msec()
	if now - _last_back_request_msec < _BACK_DEBOUNCE_MSEC:
		return
	_last_back_request_msec = now

	while not _back_handlers.is_empty():
		var handler: Callable = _back_handlers.back()
		if handler.is_valid():
			handler.call()
			return
		_back_handlers.pop_back()

	match state:
		GameState.Id.GAMEPLAY:
			set_paused(true)
		GameState.Id.PAUSED:
			set_paused(false)
		GameState.Id.MAIN_MENU:
			# Tela inicial: "voltar" fecha o jogo (salva antes, se houver o que salvar).
			quit_game()


# --- Interno ---------------------------------------------------------------

func _set_state(new_state: GameState.Id) -> void:
	if new_state == state:
		return
	var previous_state := state
	state = new_state
	Log.debug(_TAG, "Estado: %s -> %s" % [GameState.describe(previous_state), GameState.describe(new_state)])
	EventBus.game_state_changed.emit(previous_state, new_state)


func _on_scene_change_started(_scene_id: StringName) -> void:
	get_tree().paused = false
	_set_state(GameState.Id.LOADING)


func _on_scene_change_finished(scene_id: StringName) -> void:
	var definition := DataRegistry.get_definition(SceneDefinition.CATEGORY, scene_id) as SceneDefinition
	if definition == null or not definition.is_gameplay_scene():
		_set_state(GameState.Id.MAIN_MENU)
		return
	if definition.kind == SceneDefinition.Kind.WORLD:
		profile.current_scene_id = scene_id
	_set_state(GameState.Id.GAMEPLAY)
	save_progress()


func _on_application_backgrounded() -> void:
	if state == GameState.Id.GAMEPLAY:
		set_paused(true)
	if is_in_gameplay():
		save_progress()
	GameSettings.save_now()
