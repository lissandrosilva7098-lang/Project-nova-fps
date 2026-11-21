extends Node
## Autoload `GameManager` — fluxo de alto nível do jogo.
##
## Responsabilidades:
## - manter o estado do jogo (`GameState.Id`) e anunciá-lo no `EventBus`;
## - orquestrar novo jogo / continuar / voltar ao menu / sair, combinando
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

func enter_main_menu() -> void:
	SceneManager.change_scene(SceneIds.MAIN_MENU)


func has_saved_game() -> bool:
	return SaveManager.has_slot(ACTIVE_SLOT)


## Começa um jogo novo (sobrescreve o save do slot). Devolve `false` se não
## foi possível criar o save.
func start_new_game() -> bool:
	if not SaveManager.create_new_slot(ACTIVE_SLOT):
		Log.error(_TAG, "Não foi possível criar o save do novo jogo.")
		return false
	_enter_saved_world()
	return true


## Carrega o save e entra no último mundo visitado.
func continue_game() -> bool:
	if not SaveManager.load_slot(ACTIVE_SLOT):
		Log.error(_TAG, "Não foi possível carregar o jogo salvo.")
		return false
	_enter_saved_world()
	return true


func return_to_main_menu() -> void:
	if is_in_gameplay():
		save_progress()
	SceneManager.change_scene(SceneIds.MAIN_MENU)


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
	return state == GameState.Id.GAMEPLAY or state == GameState.Id.PAUSED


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


# --- Botão "voltar" --------------------------------------------------------

## Registra um tratador para o botão "voltar" (ex.: fechar um painel aberto).
## O próprio tratador deve chamar `remove_back_handler()` quando deixar de valer.
func push_back_handler(handler: Callable) -> void:
	_back_handlers.append(handler)


func remove_back_handler(handler: Callable) -> void:
	_back_handlers.erase(handler)


## Trata um pedido de "voltar": painel aberto > pausa > sair pelo menu.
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
			quit_game()


# --- Interno ---------------------------------------------------------------

func _enter_saved_world() -> void:
	var scene_id := profile.current_scene_id
	if not DataRegistry.has_definition(SceneDefinition.CATEGORY, scene_id):
		Log.warn(_TAG, "Mundo salvo '%s' não existe mais; usando o mundo padrão." % scene_id)
		scene_id = SceneIds.DEFAULT_WORLD
	var params := {}
	if profile.spawn_point_id != &"":
		params[&"spawn_id"] = profile.spawn_point_id
	SceneManager.change_scene(scene_id, params)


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
