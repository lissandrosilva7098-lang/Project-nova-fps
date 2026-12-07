extends Node
## Autoload `SceneManager` — troca de cenas com carregamento em segundo plano.
##
## Fluxo de `change_scene()`:
##   1. cobre a tela (TransitionPresenter);
##   2. descarrega a cena atual e espera a liberação efetiva;
##   3. reutiliza um destino já preparado ou carrega em segundo plano;
##   4. instancia, termina a preparação do mundo e revela a cena.
##
## Cenas frias liberam a instância anterior antes de ler a próxima em threads.
## Cenas já em cache não repetem a leitura. Em nenhum caso convivem duas
## instâncias de mundo, preservando o orçamento de memória no celular.
##
## As cenas são identificadas pelo `id` de uma `SceneDefinition` registrada no
## `DataRegistry`.

## Progresso do carregamento em andamento (0.0 a 1.0).
signal load_progress_changed(progress: float)
## A troca falhou; `reason` descreve o motivo.
signal scene_change_failed(scene_id: StringName, reason: String)
## Flight-only preactivation failure; the departure world is still alive.
signal flight_change_aborted

## Parâmetro da cena de recuperação com o texto da falha (lido pela tela de entrada).
const LOAD_ERROR_PARAM := &"load_error"
## Opt-in world preparation during the still-opaque orbital shot.
const FLIGHT_STAGE_PARAM := &"staged_flight_bootstrap"
const _TAG := "SceneManager"
const _LOAD_STALL_MSEC := 45000

var _presenter: TransitionPresenter = null
var _current_scene_id: StringName = &""
var _current_params: Dictionary = {}
var _is_changing: bool = false
var _flight_warm_epoch := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Registra quem desenha a transição (tela de carregamento). Opcional.
func set_transition_presenter(presenter: TransitionPresenter) -> void:
	_presenter = presenter


func is_changing_scene() -> bool:
	return _is_changing


## Id da cena ativa (vazio durante o boot e durante uma troca).
func get_current_scene_id() -> StringName:
	return _current_scene_id


## Parâmetro passado em `change_scene()` para a cena ativa.
func get_scene_param(key: StringName, default_value: Variant = null) -> Variant:
	return _current_params.get(key, default_value)


## Troca para a cena identificada por `scene_id`.
## `params` fica disponível para a nova cena via `get_scene_param()`.
func change_scene(scene_id: StringName, params: Dictionary = {}) -> void:
	if _is_changing:
		Log.warn(_TAG, "Troca para '%s' ignorada: já existe uma troca em andamento." % scene_id)
		return
	var definition := DataRegistry.get_definition(SceneDefinition.CATEGORY, scene_id) as SceneDefinition
	if definition == null:
		_fail(scene_id, "cena não registrada no DataRegistry")
		return
	_is_changing = true
	await _run_change(definition, params)
	_is_changing = false


## Recarrega a cena ativa com os mesmos parâmetros.
func reload_current_scene() -> void:
	if _current_scene_id == &"":
		Log.warn(_TAG, "Nenhuma cena ativa para recarregar.")
		return
	change_scene(_current_scene_id, _current_params)


func _run_change(definition: SceneDefinition, params: Dictionary) -> void:
	var scene_id := definition.id
	Log.info(_TAG, "Trocando para '%s' (%s)." % [scene_id, definition.scene_path])
	EventBus.scene_change_started.emit(scene_id)
	# Sai da pilha de chamadas de quem pediu a troca (ex.: sinal de um botão
	# que pertence à cena que será removida).
	await get_tree().process_frame
	var inline_title := _current_scene_id == SceneIds.TITLE and scene_id == SceneIds.LOBBY
	var has_curtain := not inline_title and is_instance_valid(_presenter)
	# Keep a strong reference only when the packed resource was already
	# resident or the threaded request has finished. This never blocks.
	var packed := _take_ready_scene(definition.scene_path)
	if has_curtain:
		await _presenter.cover(definition)

	if not inline_title:
		await _unload_current_scene()
	if packed != null:
		_report_progress(1.0)
	else:
		packed = await _load_packed_scene(definition.scene_path, scene_id == SceneIds.LOBBY)
	if packed == null:
		if inline_title:
			await _unload_current_scene()
		_fail(scene_id, "falha ao carregar %s" % definition.scene_path)
		await _recover_after_failure(scene_id)
		return

	var station_textures := await _prepare_station_textures(scene_id)
	if inline_title:
		await _unload_current_scene()
	# A direct activity insertion on a planet has the same world-generation
	# cost as an orbital arrival. Spread it across frames under the dissolve.
	var streamed_planet := has_curtain and scene_id in [&"earth_frontier", &"mars_cinder"]
	var ready := await _stage_destination(packed, scene_id, params, streamed_planet)
	station_textures.clear()
	if not ready:
		await _unload_current_scene()
		await _recover_after_failure(scene_id)
		return
	# First rendered frames let the destination prepare shaders and materials
	# behind the dissolve instead of delaying gameplay for a fixed minimum.
	await get_tree().process_frame
	await get_tree().process_frame
	if has_curtain and is_instance_valid(_presenter):
		await _presenter.reveal()
	Log.info(_TAG, "Cena '%s' ativa." % scene_id)
	EventBus.scene_change_finished.emit(scene_id)


func _take_ready_scene(path: String) -> PackedScene:
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		return ResourceLoader.load_threaded_get(path) as PackedScene
	if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE and ResourceLoader.has_cached(path):
		return ResourceLoader.get_cached_ref(path) as PackedScene
	return null


func _stage_destination(packed: PackedScene, scene_id: StringName, params: Dictionary, stage_world: bool) -> bool:
	var staged_params := params.duplicate()
	if stage_world:
		staged_params[FLIGHT_STAGE_PARAM] = true
	_activate_scene(packed, scene_id, staged_params)
	# Only the first _ready observes the internal flag. Reloading never
	# leaves it in saved/runtime context or waits behind an absent curtain.
	_current_params.erase(FLIGHT_STAGE_PARAM)
	var destination := get_tree().current_scene
	if not is_instance_valid(destination):
		_fail(scene_id, "a cena de destino não foi instanciada")
		return false
	if destination.has_method(&"is_flight_setup_pending"):
		var started := Time.get_ticks_msec()
		while is_instance_valid(destination) and bool(destination.call(&"is_flight_setup_pending")):
			if Time.get_ticks_msec() - started >= _LOAD_STALL_MSEC:
				_fail(scene_id, "preparação da cena não terminou")
				return false
			await get_tree().process_frame
	return is_instance_valid(destination)


func _unload_current_scene() -> void:
	var tree := get_tree()
	var current := tree.current_scene
	if current != null:
		tree.root.remove_child(current)
		current.queue_free()
	_current_scene_id = &""
	_current_params = {}
	# Espera a liberação efetiva antes de carregar a próxima cena.
	await tree.process_frame
	await tree.process_frame


## Keep Godot's background loader, but do not fan out the large hub scene across
## child workers on Android, including desktop/secondary-display activities.
static func uses_parallel_load(is_android: bool, is_headless: bool, is_hub: bool) -> bool:
	return not is_headless and not (is_android and is_hub)


func _load_packed_scene(path: String, is_hub: bool = false) -> PackedScene:
	var use_sub_threads := uses_parallel_load(OS.has_feature("android"), DisplayServer.get_name() == "headless", is_hub)
	return await _load_in_background(path, "PackedScene", use_sub_threads, true) as PackedScene


func _prepare_station_textures(scene_id: StringName) -> Array[Resource]:
	if scene_id != SceneIds.LOBBY:
		return []
	var ultra := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	var photo := GameSettings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO)
	var surfaces := load("res://world/environment/orion_surface_quality.gd") as Script
	return await prepare_resources(surfaces.station_texture_paths(ultra, photo), "Texture2D")


## Prepara apenas os arquivos do trecho ativo. O chamador mantém as referências
## até aplicar materiais ou instanciar os modelos, sem carregá-los outra vez.
func prepare_resources(paths: PackedStringArray, resource_type: String) -> Array[Resource]:
	var resources: Array[Resource] = []
	for path: String in paths:
		if not ResourceLoader.exists(path, resource_type):
			continue
		var resource := ResourceLoader.get_cached_ref(path)
		if resource == null:
			resource = await _load_in_background(path, resource_type, false, false)
		if resource != null:
			resources.append(resource)
	return resources


func _load_in_background(path: String, resource_type: String, use_sub_threads: bool, report_progress: bool) -> Resource:
	var request_error := OK
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		request_error = ResourceLoader.load_threaded_request(path, resource_type, use_sub_threads)
	if request_error != OK:
		Log.error(_TAG, "load_threaded_request falhou (%s): %s" % [error_string(request_error), path])
		return null
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(path, progress)
	var last_progress := -1.0
	var last_advance_at := Time.get_ticks_msec()
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if not progress.is_empty() and float(progress[0]) > last_progress:
			last_progress = float(progress[0])
			last_advance_at = Time.get_ticks_msec()
			if report_progress:
				_report_progress(last_progress)
		elif Time.get_ticks_msec() - last_advance_at >= _LOAD_STALL_MSEC:
			# Do not call the blocking getter after a timeout. A retry can reuse
			# the existing request if the driver eventually resumes it.
			Log.error(_TAG, "Carregamento sem progresso por 45 s: %s" % path)
			return null
		await get_tree().process_frame
		status = ResourceLoader.load_threaded_get_status(path, progress)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		Log.error(_TAG, "Carregamento em segundo plano falhou: %s" % path)
		return null
	if report_progress:
		_report_progress(1.0)
	return ResourceLoader.load_threaded_get(path)


func _activate_scene(packed: PackedScene, scene_id: StringName, params: Dictionary) -> void:
	var instance := packed.instantiate()
	# Definidos antes de a cena entrar na árvore: o `_ready` dela já pode
	# consultar `get_scene_param()`.
	_current_scene_id = scene_id
	_current_params = params.duplicate()
	var tree := get_tree()
	tree.root.add_child(instance)
	tree.current_scene = instance


## Evita deixar o jogador em uma tela preta ou num carregamento sem fim: se
## uma missão/mundo falhou, volta ao lobby; se o próprio lobby falhou, volta à
## tela de entrada, que mostra o aviso (parâmetro `load_error`). A cena de
## recuperação é carregada de forma síncrona, ainda com a tela coberta.
func _recover_after_failure(failed_scene_id: StringName) -> void:
	var fallback_id := SceneIds.TITLE if failed_scene_id == SceneIds.LOBBY else SceneIds.LOBBY
	var params := {}
	if fallback_id == SceneIds.TITLE:
		params[LOAD_ERROR_PARAM] = "Não foi possível carregar a Estação Limiar. Tente de novo."
	if failed_scene_id != SceneIds.TITLE:
		var fallback := DataRegistry.get_definition(SceneDefinition.CATEGORY, fallback_id) as SceneDefinition
		var packed: PackedScene = null
		if fallback != null and ResourceLoader.exists(fallback.scene_path):
			packed = ResourceLoader.load(fallback.scene_path) as PackedScene
		if packed == null and fallback_id != SceneIds.TITLE:
			fallback = DataRegistry.get_definition(SceneDefinition.CATEGORY, SceneIds.TITLE) as SceneDefinition
			params[LOAD_ERROR_PARAM] = "Não foi possível carregar a cena pedida."
			packed = ResourceLoader.load(fallback.scene_path) as PackedScene if fallback != null else null
		if packed != null:
			_activate_scene(packed, fallback.id, params)
			await get_tree().process_frame
			EventBus.scene_change_finished.emit(fallback.id)
	if is_instance_valid(_presenter):
		await _presenter.reveal()


func _report_progress(progress: float) -> void:
	load_progress_changed.emit(progress)
	if is_instance_valid(_presenter):
		_presenter.update_progress(progress)


func _fail(scene_id: StringName, reason: String) -> void:
	Log.error(_TAG, "Troca para '%s' falhou: %s." % [scene_id, reason])
	scene_change_failed.emit(scene_id, reason)


## Flight prewarm. Scenes still instantiate after the previous world is released.
func warm_flight_scene(scene_id: StringName) -> void:
	_flight_warm_epoch += 1
	var definition := DataRegistry.get_definition(SceneDefinition.CATEGORY, scene_id) as SceneDefinition
	if definition == null:
		return
	var path := definition.scene_path
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path, "PackedScene", uses_parallel_load(
			OS.has_feature("android"), DisplayServer.get_name() == "headless", scene_id == SceneIds.LOBBY))


func discard_flight_warmup(scene_id: StringName) -> void:
	var epoch := _flight_warm_epoch
	var definition := DataRegistry.get_definition(SceneDefinition.CATEGORY, scene_id) as SceneDefinition
	if definition == null:
		return
	var path := definition.scene_path
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if not _is_changing and epoch == _flight_warm_epoch and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		ResourceLoader.load_threaded_get(path)


## A portal owns the last rendered frame via `curtain`. No generic presenter
## interrupts it. If the world is not ready, keep the current cinematic running.
func change_scene_in_flight(scene_id: StringName, params: Dictionary, curtain: CanvasLayer) -> void:
	if _is_changing or not is_instance_valid(curtain):
		flight_change_aborted.emit()
		return
	var definition := DataRegistry.get_definition(SceneDefinition.CATEGORY, scene_id) as SceneDefinition
	if definition == null:
		flight_change_aborted.emit()
		return
	_is_changing = true
	warm_flight_scene(scene_id)
	var path := definition.scene_path
	var started := Time.get_ticks_msec()
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if Time.get_ticks_msec() - started >= _LOAD_STALL_MSEC:
			Log.warn(_TAG, "Rota de voo sem resposta: %s." % scene_id)
			_is_changing = false
			flight_change_aborted.emit()
			return
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
		Log.warn(_TAG, "Destino de voo não disponível: %s." % scene_id)
		_is_changing = false
		flight_change_aborted.emit()
		return
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	if packed == null:
		_is_changing = false
		flight_change_aborted.emit()
		return
	curtain.reparent(get_tree().root)
	EventBus.scene_change_started.emit(scene_id)
	await _unload_current_scene()
	var station_textures := await _prepare_station_textures(scene_id)
	var ready := await _stage_destination(packed, scene_id, params, true)
	station_textures.clear()
	if not ready:
		await _unload_current_scene()
		await _recover_after_failure(scene_id)
		if is_instance_valid(curtain):
			curtain.queue_free()
		_is_changing = false
		return
	# Let arrival mount its actual camera, then submit early surface frames
	# beneath the opaque orbital layer rather than during its fade.
	await get_tree().process_frame
	EventBus.scene_change_finished.emit(scene_id)
	for frame in 3:
		await get_tree().process_frame
	if is_instance_valid(curtain):
		var dissolve := get_tree().create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		var count := 0
		for layer in curtain.get_children():
			if layer is CanvasItem:
				count += 1
				dissolve.tween_property(layer, ^"modulate:a", 0.0, 0.48)
		if count > 0:
			await dissolve.finished
		else:
			dissolve.kill()
		curtain.queue_free()
	_is_changing = false

