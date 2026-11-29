class_name EncounterSpawner
extends Node3D
## Cria as ondas de inimigos dos objetivos de missão.
##
## O `MissionRunner` chama `start_run(id, ondas)` quando um objetivo com ondas
## começa e `stop_run(id)` quando ele termina. Cada onda (`WaveDefinition`)
## espera o seu atraso, entra numa fila e os inimigos surgem nos
## `EncounterMarker` filhos deste nó, um por vez (`spawn_interval_seconds`) e
## nunca acima de `max_alive` vivos ao mesmo tempo (custo no celular). Os
## marcadores perto demais do jogador são evitados.
##
## Usa só a interface pública do inimigo (`enemies/enemy.tscn`, `enemy_id`,
## `apply_definition`, sinal `died`): não altera nada em `enemies/`. Variações de
## elite (vida, dano, velocidade, percepção, cor dos olhos) são aplicadas numa
## CÓPIA da `EnemyDefinition`.

## Inimigo criado (já na árvore).
signal enemy_spawned(enemy: Node, run_id: StringName, wave: WaveDefinition)
## Inimigo criado por este spawner foi derrotado.
signal encounter_enemy_defeated(enemy: Node, run_id: StringName, wave: WaveDefinition)
## Todas as ondas de `run_id` surgiram e todos os inimigos delas caíram.
signal run_cleared(run_id: StringName)

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const META_RUN := &"encounter_run"
const META_ELITE := &"encounter_elite"
const META_PROVISIONAL := &"encounter_provisional"
const _TAG := "EncounterSpawner"

## Limite de inimigos vivos criados por este spawner.
@export_range(1, 24, 1) var max_alive: int = 6
## Intervalo mínimo entre dois surgimentos (espalha o custo de criar inimigos).
@export_range(0.0, 5.0, 0.05) var spawn_interval_seconds: float = 0.4
## Marcadores mais perto do jogador que isto são evitados (o inimigo não "brota" ao lado).
@export_range(0.0, 40.0, 0.5) var min_player_distance: float = 8.0

## run_id -> {"entries", "elapsed", "alive", "queued", "spawned", "stopped", "cleared"}
var _runs: Dictionary = {}
## Pedidos de surgimento: {"run": StringName, "wave": WaveDefinition}
var _queue: Array[Dictionary] = []
## instance_id -> {"node": Node, "run": StringName, "wave": WaveDefinition}
var _alive: Dictionary = {}
var _cooldown: float = 0.0
var _round_robin: Dictionary = {}
var _scene_cache: Dictionary = {}
var _peak_alive: int = 0
var _total_spawned: int = 0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	for run_id: StringName in _runs.keys():
		_advance_run(run_id, delta)
	while _cooldown <= 0.0 and not _queue.is_empty() and _alive.size() < max_alive:
		var request: Dictionary = _queue.pop_front()
		var run: Dictionary = _runs.get(request["run"], {})
		if run.is_empty() or run["stopped"]:
			continue
		run["queued"] = maxi(0, int(run["queued"]) - 1)
		if _spawn(request["wave"], request["run"]) != null:
			_cooldown = spawn_interval_seconds
	_check_cleared()


## Começa (ou recomeça) as ondas de um objetivo. Ondas desligadas ou de inimigos
## que ainda não existem no `DataRegistry` são ignoradas (com aviso no log).
func start_run(run_id: StringName, waves: Array[WaveDefinition]) -> void:
	var entries: Array[Dictionary] = []
	for wave: WaveDefinition in waves:
		if wave == null or not wave.enabled:
			continue
		if not is_wave_available(wave):
			Log.warn(_TAG, "Onda de '%s' ignorada: inimigo/cena inexistente." % wave.enemy_id)
			continue
		_load_scene(wave.get_scene_path())  # carrega agora, não no meio do combate
		entries.append({"wave": wave, "next": wave.delay_seconds, "bursts": 0})
	stop_run(run_id)
	_runs[run_id] = {"entries": entries, "elapsed": 0.0, "alive": 0, "queued": 0, "spawned": 0,
		"stopped": false, "cleared": false}


## Para de criar inimigos para `run_id` (os vivos continuam lutando).
func stop_run(run_id: StringName) -> void:
	if not _runs.has(run_id):
		return
	_runs[run_id]["stopped"] = true
	var kept: Array[Dictionary] = []
	for request: Dictionary in _queue:
		if request["run"] != run_id:
			kept.append(request)
	_queue = kept
	_runs[run_id]["queued"] = 0


func stop_all() -> void:
	for run_id: StringName in _runs.keys():
		_runs[run_id]["stopped"] = true
		_runs[run_id]["queued"] = 0
	_queue.clear()


## Remove os inimigos vivos (fim de missão), sem contá-los como derrotados.
func clear_alive() -> void:
	var records := _alive.values()
	_alive.clear()
	for run_id: StringName in _runs.keys():
		_runs[run_id]["alive"] = 0
	for record: Dictionary in records:
		var node: Node = record["node"]
		if is_instance_valid(node):
			node.queue_free()


func get_alive_count() -> int:
	return _alive.size()


func get_alive_enemies() -> Array[Node]:
	var result: Array[Node] = []
	for record: Dictionary in _alive.values():
		var node: Node = record["node"]
		if is_instance_valid(node):
			result.append(node)
	return result


func get_queued_count(run_id: StringName = &"") -> int:
	if run_id == &"":
		return _queue.size()
	return int(_runs.get(run_id, {}).get("queued", 0))


func get_spawned_count(run_id: StringName) -> int:
	return int(_runs.get(run_id, {}).get("spawned", 0))


func get_peak_alive() -> int:
	return _peak_alive


func get_total_spawned() -> int:
	return _total_spawned


func is_run_active(run_id: StringName) -> bool:
	return _runs.has(run_id) and not _runs[run_id]["stopped"] and not _runs[run_id]["cleared"]


## Marcadores do grupo (vazio = todos), filhos deste spawner.
func get_markers(group_id: StringName = &"") -> Array[EncounterMarker]:
	var result: Array[EncounterMarker] = []
	if not is_inside_tree():
		return result
	for node: Node in get_tree().get_nodes_in_group(EncounterMarker.GROUP):
		var marker := node as EncounterMarker
		if marker != null and is_ancestor_of(marker) and (group_id == &"" or marker.group_id == group_id):
			result.append(marker)
	return result


## A onda pode ser criada: a cena existe e, para a cena padrão, a definição do inimigo existe.
static func is_wave_available(wave: WaveDefinition) -> bool:
	if not wave.scene_path.is_empty():
		return ResourceLoader.exists(wave.scene_path)
	return DataRegistry.has_definition(EnemyDefinition.CATEGORY, wave.enemy_id)


# --- Interno -----------------------------------------------------------------------

func _advance_run(run_id: StringName, delta: float) -> void:
	var run: Dictionary = _runs[run_id]
	if run["stopped"] or run["cleared"]:
		return
	run["elapsed"] = float(run["elapsed"]) + delta
	for entry: Dictionary in run["entries"]:
		if float(entry["next"]) > float(run["elapsed"]):
			continue
		var wave: WaveDefinition = entry["wave"]
		# Repetições não acumulam fila além do limite de vivos (jogador lento não vira avalanche).
		if int(entry["bursts"]) == 0 or int(run["queued"]) < max_alive:
			for _i in wave.count:
				_queue.append({"run": run_id, "wave": wave})
			run["queued"] = int(run["queued"]) + wave.count
		entry["bursts"] = int(entry["bursts"]) + 1
		var repeats_left := wave.max_repeats == 0 or int(entry["bursts"]) <= wave.max_repeats
		if wave.repeat_interval_seconds > 0.0 and repeats_left:
			entry["next"] = float(entry["next"]) + wave.repeat_interval_seconds
		else:
			entry["next"] = INF


func _check_cleared() -> void:
	for run_id: StringName in _runs.keys():
		var run: Dictionary = _runs[run_id]
		if run["stopped"] or run["cleared"] or int(run["queued"]) > 0 or int(run["alive"]) > 0:
			continue
		var scheduled := true
		for entry: Dictionary in run["entries"]:
			if float(entry["next"]) != INF:
				scheduled = false
				break
		if scheduled:
			run["cleared"] = true
			run_cleared.emit(run_id)


func _spawn(wave: WaveDefinition, run_id: StringName) -> Node:
	var packed := _load_scene(wave.get_scene_path())
	if packed == null:
		return null
	var instance := packed.instantiate()
	var body := instance as Node3D
	if body == null:
		instance.free()
		Log.warn(_TAG, "Cena da onda não é Node3D: %s" % wave.get_scene_path())
		return null
	if &"enemy_id" in instance:
		instance.set(&"enemy_id", wave.enemy_id)
	var marker := _pick_marker(wave.marker_group)
	var spawn_position := marker.global_position if marker != null else global_position
	body.position = to_local(spawn_position)
	if marker != null:
		body.rotation.y = marker.global_rotation.y - global_rotation.y
	instance.set_meta(META_RUN, run_id)
	instance.set_meta(META_ELITE, wave.elite)
	instance.set_meta(META_PROVISIONAL, wave.provisional)
	add_child(instance)
	_apply_wave_modifiers(instance, wave)
	var enemy := instance as Enemy
	if enemy != null:
		enemy.died.connect(func(_dead: Enemy) -> void: _on_enemy_died(instance), CONNECT_ONE_SHOT)
	else:
		var health := HealthComponent.find_on(instance)
		if health != null:
			health.died.connect(func(_info: DamageInfo) -> void: _on_enemy_died(instance), CONNECT_ONE_SHOT)
	instance.tree_exiting.connect(_on_enemy_exiting.bind(instance), CONNECT_ONE_SHOT)
	_alive[instance.get_instance_id()] = {"node": instance, "run": run_id, "wave": wave}
	var run: Dictionary = _runs.get(run_id, {})
	if not run.is_empty():
		run["alive"] = int(run["alive"]) + 1
		run["spawned"] = int(run["spawned"]) + 1
	_total_spawned += 1
	_peak_alive = maxi(_peak_alive, _alive.size())
	enemy_spawned.emit(instance, run_id, wave)
	return instance


func _apply_wave_modifiers(instance: Node, wave: WaveDefinition) -> void:
	var enemy := instance as Enemy
	if enemy == null or enemy.definition == null or not wave.modifies_definition():
		return
	var tuned := enemy.definition.duplicate() as EnemyDefinition
	tuned.max_health *= wave.health_multiplier
	tuned.attack_damage *= wave.damage_multiplier
	tuned.move_speed *= wave.speed_multiplier
	if wave.aggro_range > 0.0:
		tuned.detection_range = maxf(tuned.detection_range, wave.aggro_range)
		tuned.lose_target_range = maxf(tuned.lose_target_range, wave.aggro_range * 1.5)
	if wave.eye_color.a > 0.0:
		tuned.eye_color = Color(wave.eye_color, 1.0)
	enemy.apply_definition(tuned)


func _pick_marker(group_id: StringName) -> EncounterMarker:
	var markers := get_markers(group_id)
	if markers.is_empty():
		markers = get_markers()
	if markers.is_empty():
		return null
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var start: int = _round_robin.get(group_id, 0)
	var fallback: EncounterMarker = null
	var fallback_distance := -1.0
	for offset in markers.size():
		var index := (start + offset) % markers.size()
		var marker := markers[index]
		if player == null:
			_round_robin[group_id] = index + 1
			return marker
		var distance := marker.global_position.distance_to(player.global_position)
		if distance >= min_player_distance:
			_round_robin[group_id] = index + 1
			return marker
		if distance > fallback_distance:
			fallback = marker
			fallback_distance = distance
	_round_robin[group_id] = start + 1
	return fallback


func _load_scene(path: String) -> PackedScene:
	if path == WaveDefinition.DEFAULT_ENEMY_SCENE:
		return ENEMY_SCENE
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path) as PackedScene
	return _scene_cache[path]


func _on_enemy_died(instance: Node) -> void:
	var key := instance.get_instance_id()
	if not _alive.has(key):
		return
	var record: Dictionary = _alive[key]
	_alive.erase(key)
	_decrement_run_alive(record["run"])
	encounter_enemy_defeated.emit(instance, record["run"], record["wave"])


func _on_enemy_exiting(instance: Node) -> void:
	var key := instance.get_instance_id()
	if not _alive.has(key):
		return
	var record: Dictionary = _alive[key]
	_alive.erase(key)
	_decrement_run_alive(record["run"])


func _decrement_run_alive(run_id: StringName) -> void:
	var run: Dictionary = _runs.get(run_id, {})
	if not run.is_empty():
		run["alive"] = maxi(0, int(run["alive"]) - 1)
