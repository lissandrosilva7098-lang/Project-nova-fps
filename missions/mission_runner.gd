class_name MissionRunner
extends Node
## Executa uma `MissionDefinition` dentro da cena da missão.
##
## Avança os objetivos, em ordem, pelos sinais do `EventBus` (contrato da Fase 3):
## `enemy_defeated` (com `enemy_killed` como reserva enquanto o inimigo não emitir o
## novo sinal), `boss_encounter_ended`, `area_reached`, `interacted`,
## `player_died`/`player_respawned`. Emite `mission_started`,
## `mission_objective_updated` (texto em português, progresso, meta),
## `mission_completed(id, {"xp", "items"})` e `mission_failed(id, motivo)`.
##
## Regras: morrer NÃO falha a missão (o jogador reaparece no ponto de controle do
## objetivo); abandonar (sair da cena, ou `abandon()`) falha. Não conhece HUD,
## jogador nem inimigos: procura gatilhos (`MissionTrigger`), dispositivos
## (`Interactable`), sinalizações (`ObjectiveBeacon`) e pontos de reaparecimento
## (`SpawnPoint`) pelos grupos, dentro de `scope_path`, e pede as ondas ao
## `EncounterSpawner`.

signal state_changed(new_state: State)
signal objective_started(index: int, objective: ObjectiveDefinition)
signal objective_completed(index: int, objective: ObjectiveDefinition)

enum State { IDLE, RUNNING, COMPLETED, FAILED }

const GROUP := &"mission_runner"
const ABANDON_REASON := "Missão abandonada"
const _TAG := "MissionRunner"

## Id da `MissionDefinition` (categoria `mission`).
@export var mission_id: StringName = &""
## Definição usada no lugar do `DataRegistry` (testes, variações). Vazio = pelo id.
@export var mission_override: MissionDefinition = null
@export var auto_start: bool = true
## Espera antes de começar (a tela de carregamento some e o jogador surge).
@export_range(0.0, 10.0, 0.1) var start_delay_seconds: float = 1.5
@export var encounter_spawner_path: NodePath = ^""
## Onde procurar gatilhos, dispositivos, sinalizações e pontos de reaparecimento
## (vazio = a raiz da cena dona deste nó, ou o pai).
@export var scope_path: NodePath = ^""
## Depois de concluir, volta sozinho para `return_scene_id` da missão (o lobby) após
## este tempo, com o painel de resultado à vista. 0 = não volta (o jogador sai pela
## pausa). Só vale quando a missão é a cena ativa do `SceneManager`.
@export_range(0.0, 60.0, 0.5) var return_delay_seconds: float = 10.0

var mission: MissionDefinition = null
var state: State = State.IDLE
var current_index: int = -1
var progress: int = 0
var deaths: int = 0

var _spawner: EncounterSpawner = null
var _objective_active: bool = false
var _start_timer: float = -1.0
var _transition_timer: float = -1.0
var _return_timer: float = -1.0
var _defend_elapsed: float = 0.0
var _defend_inside: bool = false
var _activated: Array[StringName] = []
var _checkpoint: SpawnPoint = null
var _run_id: StringName = &""
## Verdadeiro depois do primeiro `enemy_defeated`: a partir daí `enemy_killed` é ignorado.
var _defeated_supported: bool = false
var _pending_fallback_kills: Array[StringName] = []
var _fallback_flush_queued: bool = false


func _enter_tree() -> void:
	add_to_group(GROUP)
	_connect_events(true)


func _exit_tree() -> void:
	if state == State.RUNNING:
		abandon(ABANDON_REASON)
	_connect_events(false)


func _ready() -> void:
	_resolve_mission()
	if auto_start:
		_start_timer = start_delay_seconds


func _physics_process(delta: float) -> void:
	if _return_timer >= 0.0:
		_return_timer -= delta
		if _return_timer < 0.0:
			_return_to_hub()
		return
	if _start_timer >= 0.0:
		_start_timer -= delta
		if _start_timer < 0.0:
			start()
		return
	if state != State.RUNNING:
		return
	if _transition_timer >= 0.0:
		_transition_timer -= delta
		if _transition_timer < 0.0:
			_begin_objective(current_index + 1)
		return
	var objective := get_current_objective()
	if _objective_active and objective != null and objective.type == ObjectiveDefinition.Type.DEFEND:
		_tick_defend(objective, delta)


# --- Interface pública ----------------------------------------------------------

## Começa a missão do zero. Devolve falso se já estiver rodando ou sem definição.
func start() -> bool:
	_start_timer = -1.0
	if state == State.RUNNING:
		return false
	_resolve_mission()
	if mission == null or mission.objectives.is_empty():
		Log.error(_TAG, "Missão inexistente ou sem objetivos: %s" % mission_id)
		return false
	_spawner = get_node_or_null(encounter_spawner_path) as EncounterSpawner
	if _spawner != null:
		_spawner.max_alive = mission.max_alive_enemies
		if not _spawner.encounter_enemy_defeated.is_connected(_on_encounter_enemy_defeated):
			_spawner.encounter_enemy_defeated.connect(_on_encounter_enemy_defeated)
	current_index = -1
	deaths = 0
	_checkpoint = null
	_reset_world()
	_set_state(State.RUNNING)
	EventBus.mission_started.emit(mission.id)
	_begin_objective(0)
	return true


## Abandona a missão (falha). Sair da cena com a missão rodando chama isto.
func abandon(reason: String = ABANDON_REASON) -> bool:
	if state != State.RUNNING:
		return false
	fail(reason)
	return true


## Falha a missão com um motivo exibível.
func fail(reason: String) -> void:
	if state != State.RUNNING:
		return
	_objective_active = false
	_transition_timer = -1.0
	_stop_encounters(true)
	_set_state(State.FAILED)
	EventBus.mission_failed.emit(mission.id, reason)


func is_running() -> bool:
	return state == State.RUNNING


func get_current_objective() -> ObjectiveDefinition:
	if mission == null:
		return null
	return mission.get_objective(current_index)


## Trocando de etapa, não volte a mostrar o alvo que acabou de ser concluído.
func has_active_navigation_objective() -> bool:
	return is_running() and _objective_active


func has_activated_navigation_target(id: StringName) -> bool:
	return _activated.has(id)


func get_goal() -> int:
	var objective := get_current_objective()
	return objective.get_goal() if objective != null else 0


## Texto atual do objetivo (alterna para `alt_text` fora da área de defesa ou
## quando o chefe ainda é o substituto provisório).
func get_objective_text() -> String:
	var objective := get_current_objective()
	if objective == null:
		return ""
	var use_alt := false
	if objective.type == ObjectiveDefinition.Type.DEFEND:
		use_alt = _objective_active and not _defend_inside
	elif objective.type == ObjectiveDefinition.Type.KILL_BOSS:
		use_alt = objective.uses_boss_stand_in()
	return objective.alt_text if use_alt and not objective.alt_text.is_empty() else objective.text


## Progresso legível para o HUD: "2/3" nos contadores, "0:42" (restante) na defesa.
func describe_progress() -> String:
	var objective := get_current_objective()
	if objective == null:
		return ""
	var goal := objective.get_goal()
	match objective.type:
		ObjectiveDefinition.Type.DEFEND:
			var remaining := maxi(0, int(ceilf(objective.duration_seconds - _defend_elapsed)))
			return "%d:%02d" % [floori(remaining / 60.0), remaining % 60]
		ObjectiveDefinition.Type.KILL_COUNT, ObjectiveDefinition.Type.ACTIVATE:
			return "%d/%d" % [progress, goal]
		ObjectiveDefinition.Type.KILL_BOSS:
			return "%d/%d" % [progress, goal] if goal > 1 else ""
	return ""


func get_defend_elapsed() -> float:
	return _defend_elapsed


func get_checkpoint() -> SpawnPoint:
	return _checkpoint


func get_encounter_spawner() -> EncounterSpawner:
	return _spawner


## Id da rodada de ondas do objetivo atual (para o `EncounterSpawner`).
func get_run_id() -> StringName:
	return _run_id


# --- Objetivos -------------------------------------------------------------------

func _begin_objective(index: int) -> void:
	var objective := mission.get_objective(index)
	if objective == null:
		_finish_success()
		return
	current_index = index
	progress = 0
	_activated.clear()
	_defend_elapsed = 0.0
	_objective_active = true
	if objective.checkpoint_id != &"":
		var checkpoint := _find_spawn_point(objective.checkpoint_id)
		if checkpoint != null:
			_checkpoint = checkpoint
		else:
			Log.warn(_TAG, "Ponto de reaparecimento inexistente: %s" % objective.checkpoint_id)
	_set_beacons(objective.beacon_ids, ObjectiveBeacon.State.ACTIVE)
	match objective.type:
		ObjectiveDefinition.Type.ACTIVATE:
			for target: StringName in objective.target_ids:
				_set_interactable_enabled(target, true)
		ObjectiveDefinition.Type.INTERACT:
			_set_interactable_enabled(objective.target_id, true)
	_run_id = StringName("%s_%d" % [mission.id, index])
	if _spawner != null and not objective.get_enabled_waves().is_empty():
		_spawner.start_run(_run_id, objective.get_enabled_waves())
	_defend_inside = _is_player_defending(objective)
	objective_started.emit(index, objective)
	_emit_update()
	if objective.type == ObjectiveDefinition.Type.REACH_AREA and _is_player_in_area(objective.target_id):
		_complete_objective()


func _complete_objective() -> void:
	if state != State.RUNNING or not _objective_active:
		return
	var objective := get_current_objective()
	_objective_active = false
	progress = maxi(progress, objective.get_goal())
	_emit_update()
	_set_beacons(objective.beacon_ids, ObjectiveBeacon.State.DONE)
	if objective.stop_waves_on_complete and _spawner != null:
		_spawner.stop_run(_run_id)
	objective_completed.emit(current_index, objective)
	if current_index + 1 >= mission.objectives.size():
		_finish_success()
		return
	if mission.objective_transition_seconds <= 0.0:
		_begin_objective(current_index + 1)
	else:
		_transition_timer = mission.objective_transition_seconds


func _finish_success() -> void:
	_objective_active = false
	_stop_encounters(true)
	_set_state(State.COMPLETED)
	EventBus.mission_completed.emit(mission.id, mission.get_rewards())
	if return_delay_seconds > 0.0 and _is_active_scene_mission():
		_return_timer = return_delay_seconds


## Missão carregada como a cena ativa (não num teste/ferramenta que a instanciou à parte).
func _is_active_scene_mission() -> bool:
	var current := get_tree().current_scene
	return current != null and (current == self or current.is_ancestor_of(self)) \
		and mission.return_scene_id != &"" and DataRegistry.has_definition(SceneDefinition.CATEGORY, mission.return_scene_id)


func _return_to_hub() -> void:
	if not _is_active_scene_mission() or SceneManager.is_changing_scene():
		return
	GameManager.save_progress()
	SceneManager.change_scene(mission.return_scene_id)


func _tick_defend(objective: ObjectiveDefinition, delta: float) -> void:
	var inside := _is_player_defending(objective)
	if inside:
		_defend_elapsed += delta
	var whole := mini(int(floorf(_defend_elapsed)), objective.get_goal())
	if whole != progress or inside != _defend_inside:
		progress = whole
		_defend_inside = inside
		_emit_update()
	if _defend_elapsed >= objective.duration_seconds:
		_complete_objective()


func _register_kill(enemy_id: StringName, _is_boss: bool) -> void:
	var objective := get_current_objective()
	if not _objective_active or objective == null:
		return
	match objective.type:
		ObjectiveDefinition.Type.KILL_COUNT:
			if objective.target_id == &"" or objective.target_id == enemy_id:
				progress += 1
				_emit_update()
				if progress >= objective.get_goal():
					_complete_objective()
		ObjectiveDefinition.Type.KILL_BOSS:
			if not objective.uses_boss_stand_in() and enemy_id == objective.target_id:
				_complete_objective()


func _emit_update() -> void:
	if mission == null:
		return
	EventBus.mission_objective_updated.emit(mission.id, current_index, get_objective_text(), progress, get_goal())


# --- Eventos ------------------------------------------------------------------------

func _connect_events(connect_now: bool) -> void:
	var pairs := [
		[EventBus.enemy_defeated, _on_enemy_defeated], [EventBus.enemy_killed, _on_enemy_killed],
		[EventBus.boss_encounter_ended, _on_boss_encounter_ended], [EventBus.area_reached, _on_area_reached],
		[EventBus.interacted, _on_interacted], [EventBus.player_died, _on_player_died],
		[EventBus.player_respawned, _on_player_respawned],
	]
	for pair: Array in pairs:
		var event: Signal = pair[0]
		var handler: Callable = pair[1]
		if connect_now and not event.is_connected(handler):
			event.connect(handler)
		elif not connect_now and event.is_connected(handler):
			event.disconnect(handler)


func _on_enemy_defeated(enemy_id: StringName, _position: Vector3, is_boss: bool) -> void:
	_defeated_supported = true
	var pending := _pending_fallback_kills.find(enemy_id)
	if pending >= 0:
		_pending_fallback_kills.remove_at(pending)  # a mesma morte chegou pelos dois sinais
	_register_kill(enemy_id, is_boss)


## Reserva: o inimigo atual só emite `enemy_killed`. A contagem espera o fim do
## quadro para não contar duas vezes quando ele também emitir `enemy_defeated`.
func _on_enemy_killed(enemy_id: StringName) -> void:
	if _defeated_supported:
		return
	_pending_fallback_kills.append(enemy_id)
	if not _fallback_flush_queued:
		_fallback_flush_queued = true
		_flush_fallback_kills.call_deferred()


func _flush_fallback_kills() -> void:
	_fallback_flush_queued = false
	var kills := _pending_fallback_kills.duplicate()
	_pending_fallback_kills.clear()
	if _defeated_supported:
		return
	for enemy_id: StringName in kills:
		_register_kill(enemy_id, false)


func _on_boss_encounter_ended(boss_id: StringName, defeated: bool) -> void:
	var objective := get_current_objective()
	if (defeated and _objective_active and objective != null and objective.type == ObjectiveDefinition.Type.KILL_BOSS
			and boss_id == objective.target_id):
		_complete_objective()


func _on_encounter_enemy_defeated(_enemy: Node, run_id: StringName, wave: WaveDefinition) -> void:
	var objective := get_current_objective()
	if not _objective_active or objective == null or run_id != _run_id:
		return
	if objective.uses_boss_stand_in() and wave != null and wave.provisional:
		progress += 1
		_emit_update()
		if progress >= objective.get_goal():
			_complete_objective()


func _on_area_reached(area_id: StringName) -> void:
	var objective := get_current_objective()
	if _objective_active and objective != null and objective.type == ObjectiveDefinition.Type.REACH_AREA \
			and area_id == objective.target_id:
		_complete_objective()


func _on_interacted(target_id: StringName, _kind: StringName) -> void:
	var objective := get_current_objective()
	if not _objective_active or objective == null:
		return
	match objective.type:
		ObjectiveDefinition.Type.ACTIVATE:
			if objective.target_ids.has(target_id) and not _activated.has(target_id):
				_activated.append(target_id)
				progress = _activated.size()
				_emit_update()
				if progress >= objective.get_goal():
					_complete_objective()
		ObjectiveDefinition.Type.INTERACT:
			if target_id == objective.target_id:
				_complete_objective()


func _on_player_died() -> void:
	if state == State.RUNNING:
		deaths += 1


## Morte não falha a missão: o jogador volta no ponto de controle do objetivo.
func _on_player_respawned() -> void:
	if state != State.RUNNING or _checkpoint == null or not is_instance_valid(_checkpoint):
		return
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and player.has_method(&"place_at_spawn"):
		player.call(&"place_at_spawn", _checkpoint.global_transform)


# --- Mundo ---------------------------------------------------------------------------

func _resolve_mission() -> void:
	if mission_override != null:
		mission = mission_override
		if mission_id == &"":
			mission_id = mission.id
	elif mission == null and mission_id != &"":
		mission = DataRegistry.get_definition(MissionDefinition.CATEGORY, mission_id) as MissionDefinition


func _get_scope() -> Node:
	if not scope_path.is_empty():
		var node := get_node_or_null(scope_path)
		if node != null:
			return node
	if owner != null:
		return owner
	return get_parent()


func _scoped_nodes(group: StringName) -> Array[Node]:
	var result: Array[Node] = []
	var scope := _get_scope()
	if scope == null or not is_inside_tree():
		return result
	for node: Node in get_tree().get_nodes_in_group(group):
		if node == scope or scope.is_ancestor_of(node):
			result.append(node)
	return result


func find_trigger(area_id: StringName) -> MissionTrigger:
	for node: Node in _scoped_nodes(MissionTrigger.GROUP):
		var trigger := node as MissionTrigger
		if trigger != null and trigger.area_id == area_id:
			return trigger
	return null


func find_interactable(interaction_id: StringName) -> Interactable:
	for node: Node in _scoped_nodes(Interactable.GROUP):
		var interactable := node as Interactable
		if interactable != null and interactable.interaction_id == interaction_id:
			return interactable
	return null


func find_beacon(beacon_id: StringName) -> ObjectiveBeacon:
	for node: Node in _scoped_nodes(ObjectiveBeacon.GROUP):
		var beacon := node as ObjectiveBeacon
		if beacon != null and beacon.beacon_id == beacon_id:
			return beacon
	return null


func _find_spawn_point(spawn_id: StringName) -> SpawnPoint:
	for node: Node in _scoped_nodes(&"spawn_points"):
		var spawn := node as SpawnPoint
		if spawn != null and spawn.spawn_id == spawn_id:
			return spawn
	return null


func _is_player_in_area(area_id: StringName) -> bool:
	var trigger := find_trigger(area_id)
	return trigger != null and trigger.is_player_inside()


func _is_player_defending(objective: ObjectiveDefinition) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") if is_inside_tree() else null
	if player == null:
		return false
	var health := HealthComponent.find_on(player)
	if health != null and health.is_dead:
		return false
	return objective.target_id == &"" or _is_player_in_area(objective.target_id)


func _set_interactable_enabled(interaction_id: StringName, value: bool) -> void:
	var interactable := find_interactable(interaction_id)
	if interactable != null:
		interactable.enabled = value
	else:
		Log.warn(_TAG, "Dispositivo inexistente: %s" % interaction_id)


func _set_beacons(ids: Array[StringName], beacon_state: ObjectiveBeacon.State) -> void:
	for beacon_id: StringName in ids:
		var beacon := find_beacon(beacon_id)
		if beacon != null:
			beacon.set_state(beacon_state)


## Começo limpo: sinalizações apagadas e dispositivos dos objetivos bloqueados até a vez deles.
func _reset_world() -> void:
	for node: Node in _scoped_nodes(ObjectiveBeacon.GROUP):
		(node as ObjectiveBeacon).set_state(ObjectiveBeacon.State.DORMANT)
	for objective: ObjectiveDefinition in mission.objectives:
		if objective == null:
			continue
		if objective.type == ObjectiveDefinition.Type.ACTIVATE:
			for target: StringName in objective.target_ids:
				_set_interactable_enabled(target, false)
		elif objective.type == ObjectiveDefinition.Type.INTERACT:
			_set_interactable_enabled(objective.target_id, false)


func _stop_encounters(remove_alive: bool) -> void:
	if _spawner == null or not is_instance_valid(_spawner):
		return
	_spawner.stop_all()
	if remove_alive:
		_spawner.clear_alive()


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	state_changed.emit(new_state)
