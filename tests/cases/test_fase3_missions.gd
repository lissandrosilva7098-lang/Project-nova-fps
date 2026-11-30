extends TestCase
## Fase 3 (A5): sistema de missões, interação e o primeiro assalto.
## Definições válidas; o MissionRunner avança cada tipo de objetivo por sinais
## simulados; ondas respeitam o limite de vivos; recompensas; falha ao abandonar;
## morte não falha; Interactable/MissionTrigger emitem os sinais do contrato; a
## cena do assalto tem todos os marcadores; fluxo inteiro da missão.

const ASSAULT_SCENE := "res://world/missions/assault_zenith_core.tscn"
const MISSION_ID := &"assault_zenith_core"
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const MAX_OMNI_LIGHTS := 6

var _events: Array[Array] = []


func _record(name: String) -> Callable:
	return func(a: Variant = null, b: Variant = null, c: Variant = null, d: Variant = null, e: Variant = null) -> void:
		_events.append([name, a, b, c, d, e])


func _listen() -> void:
	_events.clear()
	EventBus.mission_started.connect(_record("started"))
	EventBus.mission_objective_updated.connect(_record("updated"))
	EventBus.mission_completed.connect(_record("completed"))
	EventBus.mission_failed.connect(_record("failed"))


func _unlisten() -> void:
	for event: Signal in [EventBus.mission_started, EventBus.mission_objective_updated,
			EventBus.mission_completed, EventBus.mission_failed]:
		for connection: Dictionary in event.get_connections():
			if (connection["callable"] as Callable).get_object() == self:
				event.disconnect(connection["callable"])


func _count(name: String) -> int:
	return _events.filter(func(item: Array) -> bool: return item[0] == name).size()


func _last(name: String) -> Array:
	for index in range(_events.size() - 1, -1, -1):
		if _events[index][0] == name:
			return _events[index]
	return []


func _objective(type: ObjectiveDefinition.Type, text: String, target: StringName = &"") -> ObjectiveDefinition:
	var objective := ObjectiveDefinition.new()
	objective.type = type
	objective.text = text
	objective.target_id = target
	return objective


func _mission(objectives: Array[ObjectiveDefinition]) -> MissionDefinition:
	var mission := MissionDefinition.new()
	mission.id = &"test_mission"
	mission.display_name = "Teste"
	mission.scene_id = &"nova_arena"
	mission.objectives = objectives
	mission.reward_xp = 250
	mission.reward_items = [&"eclipse_glaive"]
	mission.objective_transition_seconds = 0.0
	return mission


func _runner(mission: MissionDefinition, scope: Node) -> MissionRunner:
	var runner := MissionRunner.new()
	runner.mission_override = mission
	runner.auto_start = false
	scope.add_child(runner)
	return runner


func _fake_player(position: Vector3) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = PhysicsLayers.PLAYER
	body.collision_mask = 0
	body.position = position
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.4
	shape.shape = sphere
	body.add_child(shape)
	body.add_to_group(&"player")
	return body


func _trigger(area_id: StringName, center: Vector3, size: Vector3) -> MissionTrigger:
	var trigger := MissionTrigger.new()
	trigger.area_id = area_id
	trigger.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	trigger.add_child(shape)
	return trigger


func _interactable(interaction_id: StringName) -> Interactable:
	var device := Interactable.new()
	device.interaction_id = interaction_id
	device.kind = Interactable.KIND_TERMINAL
	device.single_use = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.5
	shape.shape = sphere
	device.add_child(shape)
	return device


func _kill(enemy: Node) -> void:
	var health := HealthComponent.find_on(enemy)
	if health != null and not health.is_dead:
		health.apply_damage(DamageInfo.create(100000.0))


# --- Definições -----------------------------------------------------------------------

func test_assault_definition_is_valid_and_registered() -> void:
	var mission := DataRegistry.get_definition(MissionDefinition.CATEGORY, MISSION_ID) as MissionDefinition
	check(mission != null, "a missão está no DataRegistry (categoria mission)")
	if mission == null:
		return
	check_eq(mission.validate().size(), 0, "a definição é válida %s" % str(mission.validate()))
	check_eq(mission.display_name, "Assalto: Núcleo de Zênite", "nome do contrato")
	var types: Array = mission.objectives.map(func(o: ObjectiveDefinition) -> StringName: return o.get_type_id())
	check_eq(types, [&"reach_area", &"kill_count", &"activate", &"defend", &"kill_boss", &"reach_area"],
		"começo, meio e fim: entrada, patrulha, terminais, defesa, chefe, extração")
	check_eq(mission.objectives[3].duration_seconds, 60.0, "defesa de 60 s")
	check_eq(mission.objectives[4].target_id, &"warden_colossus", "o objetivo final é o Colosso Guardião")
	check(mission.objectives[4].uses_boss_stand_in(), "enquanto o chefe não existe, a Guarda de Elite provisória substitui")
	check_eq(mission.objectives[4].get_goal(), 3, "3 inimigos de elite provisórios")
	var rewards := mission.get_rewards()
	check_eq(rewards["xp"], 1500, "xp da recompensa")
	check_eq(rewards["items"], [&"eclipse_glaive"], "item da recompensa")
	check(rewards["items"] is Array, "items é Array")
	for enemy_id: StringName in mission.get_referenced_enemy_ids(true):
		check(DataRegistry.has_definition(EnemyDefinition.CATEGORY, enemy_id), "inimigo ligado existe: %s" % enemy_id)
	var waiting := mission.get_referenced_enemy_ids(false)
	for future: StringName in [&"stalker_blade", &"sentinel_gunner", &"warden_colossus"]:
		check(waiting.has(future), "%s já está nas ondas (desligado, para a onda B)" % future)
	for objective: ObjectiveDefinition in mission.objectives:
		for wave: WaveDefinition in objective.waves:
			if wave.enemy_id in [&"warden_colossus", &"sentinel_gunner", &"stalker_blade"]:
				check(not wave.enabled, "onda de %s desligada até a onda B" % wave.enemy_id)
	var scene := DataRegistry.get_definition(SceneDefinition.CATEGORY, mission.scene_id) as SceneDefinition
	check(scene != null and scene.validate().is_empty(), "a cena da missão está registrada e é válida")
	if scene != null:
		check_eq(scene.kind, SceneDefinition.Kind.MISSION, "a cena é do tipo MISSION")
	check(DataRegistry.has_definition(SceneDefinition.CATEGORY, &"nova_arena"), "a arena livre continua registrada")


func test_invalid_definitions_report_problems() -> void:
	var mission := MissionDefinition.new()
	mission.id = &"broken"
	check(mission.validate().size() >= 3, "sem nome, cena e objetivos acusa problemas")
	var activate := _objective(ObjectiveDefinition.Type.ACTIVATE, "Ative")
	activate.count = 2
	activate.target_ids = [&"only_one"]
	check(activate.validate().size() > 0, "activate pedindo mais dispositivos do que existem")
	var defend := _objective(ObjectiveDefinition.Type.DEFEND, "Defenda")
	check(defend.validate().size() > 0, "defend sem duração")
	var boss := _objective(ObjectiveDefinition.Type.KILL_BOSS, "Chefe", &"warden_colossus")
	check(boss.validate().size() > 0, "kill_boss sem chefe nem substituto")
	var wave := WaveDefinition.new()
	wave.enemy_id = &"Inválido"
	check(wave.validate().size() > 0, "onda com id inválido")


# --- Runner: cada tipo de objetivo --------------------------------------------------

func test_runner_reach_area_activate_and_interact() -> void:
	_listen()
	var scope := add_node(Node3D.new()) as Node3D
	scope.add_child(make_floor())
	var player := _fake_player(Vector3(0, 1, 20))
	scope.add_child(player)
	scope.add_child(_trigger(&"zone_a", Vector3(0, 1, 0), Vector3(4, 2, 4)))
	var device_a := _interactable(&"dev_a")
	var device_b := _interactable(&"dev_b")
	var console := _interactable(&"console")
	for device: Interactable in [device_a, device_b, console]:
		scope.add_child(device)
	var activate := _objective(ObjectiveDefinition.Type.ACTIVATE, "Ative os dois")
	activate.target_ids = [&"dev_a", &"dev_b"]
	activate.count = 0
	var objectives: Array[ObjectiveDefinition] = [_objective(ObjectiveDefinition.Type.REACH_AREA, "Vá", &"zone_a"),
		activate, _objective(ObjectiveDefinition.Type.INTERACT, "Acesse", &"console")]
	var runner := _runner(_mission(objectives), scope)
	await wait_physics_frames(2)
	check(runner.start(), "a missão começa")
	check_eq(_count("started"), 1, "mission_started emitido")
	check(not device_a.can_interact(player) and not console.can_interact(player),
		"dispositivos bloqueados até a vez do objetivo deles")
	var first := _last("updated")
	check_eq(first[3], "Vá", "texto do primeiro objetivo")
	EventBus.area_reached.emit(&"other_zone")
	check_eq(runner.current_index, 0, "área errada não conta")
	player.global_position = Vector3(0, 1, 0)
	await wait_physics_frames(4)
	check_eq(runner.current_index, 1, "entrar no gatilho conclui o reach_area")
	check(device_a.can_interact(player), "o activate habilita os seus dispositivos")
	device_a.interact(player)
	device_a.interact(player)
	check_eq(runner.progress, 1, "o mesmo dispositivo conta uma vez")
	check_eq(_last("updated")[4], 1, "progresso 1 no sinal")
	check_eq(_last("updated")[5], 2, "meta 2 (todos os dispositivos)")
	EventBus.interacted.emit(&"dev_b", &"terminal")
	check_eq(runner.current_index, 2, "dois dispositivos concluem o activate")
	EventBus.interacted.emit(&"dev_a", &"terminal")
	check_eq(runner.current_index, 2, "interação fora do objetivo não avança")
	console.interact(player)
	check_eq(runner.state, MissionRunner.State.COMPLETED, "interact conclui a última etapa")
	var completed := _last("completed")
	check_eq(completed[1], &"test_mission", "mission_completed com o id")
	check_eq(completed[2], {"xp": 250, "items": [&"eclipse_glaive"]}, "recompensas no formato do contrato")
	_unlisten()


func test_reach_area_completes_when_player_is_already_inside() -> void:
	var scope := add_node(Node3D.new()) as Node3D
	scope.add_child(_fake_player(Vector3(0, 1, 0)))
	scope.add_child(_trigger(&"here", Vector3(0, 1, 0), Vector3(4, 2, 4)))
	var runner := _runner(_mission([_objective(ObjectiveDefinition.Type.REACH_AREA, "Fique", &"here")]), scope)
	await wait_physics_frames(4)
	runner.start()
	check_eq(runner.state, MissionRunner.State.COMPLETED, "jogador já dentro conclui na hora")


func test_kill_count_uses_enemy_defeated_and_falls_back_to_enemy_killed() -> void:
	var scope := add_node(Node3D.new()) as Node3D
	var kills := _objective(ObjectiveDefinition.Type.KILL_COUNT, "Elimine", &"crawler")
	kills.count = 3
	var runner := _runner(_mission([kills, _objective(ObjectiveDefinition.Type.INTERACT, "Fim", &"x")]), scope)
	await wait_frames(1)
	runner.start()
	EventBus.enemy_killed.emit(&"crawler")
	check_eq(runner.progress, 0, "a reserva espera o fim do quadro")
	await wait_frames(2)
	check_eq(runner.progress, 1, "enemy_killed (reserva) conta enquanto o inimigo não emite enemy_defeated")
	EventBus.enemy_killed.emit(&"crawler")
	EventBus.enemy_defeated.emit(&"crawler", Vector3.ZERO, false)
	await wait_frames(2)
	check_eq(runner.progress, 2, "a mesma morte pelos dois sinais conta uma vez")
	EventBus.enemy_defeated.emit(&"stalker_blade", Vector3.ZERO, false)
	check_eq(runner.progress, 2, "outro id não conta")
	EventBus.enemy_killed.emit(&"crawler")
	await wait_frames(2)
	check_eq(runner.progress, 2, "depois do primeiro enemy_defeated, enemy_killed é ignorado")
	EventBus.enemy_defeated.emit(&"crawler", Vector3.ONE, false)
	check_eq(runner.current_index, 1, "3 abates concluem o kill_count")


func test_kill_boss_real_and_provisional_stand_in() -> void:
	var scope := add_node(Node3D.new()) as Node3D
	var real := _objective(ObjectiveDefinition.Type.KILL_BOSS, "Chefe", &"warden_colossus")
	var boss_wave := WaveDefinition.new()
	boss_wave.enemy_id = &"warden_colossus"
	boss_wave.is_boss = true
	boss_wave.enabled = false
	real.waves = [boss_wave]
	var ended := _objective(ObjectiveDefinition.Type.KILL_BOSS, "Chefe 2", &"warden_colossus")
	var runner := _runner(_mission([real, ended, _objective(ObjectiveDefinition.Type.INTERACT, "Fim", &"x")]), scope)
	await wait_frames(1)
	runner.start()
	check(not real.uses_boss_stand_in(), "sem ondas provisórias, espera o chefe real")
	EventBus.enemy_defeated.emit(&"crawler", Vector3.ZERO, false)
	check_eq(runner.current_index, 0, "inimigo comum não conclui o kill_boss")
	EventBus.enemy_defeated.emit(&"warden_colossus", Vector3.ZERO, true)
	check_eq(runner.current_index, 1, "enemy_defeated do chefe conclui")
	EventBus.boss_encounter_ended.emit(&"warden_colossus", false)
	check_eq(runner.current_index, 1, "encontro encerrado sem derrota não conclui")
	EventBus.boss_encounter_ended.emit(&"warden_colossus", true)
	check_eq(runner.current_index, 2, "boss_encounter_ended(derrotado) conclui")


func test_provisional_boss_wave_completes_kill_boss() -> void:
	var scope := add_node(Node3D.new()) as Node3D
	scope.add_child(make_floor())
	var spawner := EncounterSpawner.new()
	spawner.name = "Encounters"
	spawner.spawn_interval_seconds = 0.0
	scope.add_child(spawner)
	for index in 2:
		var marker := EncounterMarker.new()
		marker.group_id = &"boss"
		marker.position = Vector3(index * 3.0, 0.1, -10)
		spawner.add_child(marker)
	var objective := _objective(ObjectiveDefinition.Type.KILL_BOSS, "Chefe", &"warden_colossus")
	objective.alt_text = "Guarda de Elite"
	var stand_in := WaveDefinition.new()
	stand_in.enemy_id = &"crawler"
	stand_in.count = 2
	stand_in.provisional = true
	stand_in.elite = true
	stand_in.health_multiplier = 4.0
	stand_in.eye_color = Color(1, 0.78, 0.2, 1)
	stand_in.marker_group = &"boss"
	var extra := WaveDefinition.new()
	extra.enemy_id = &"crawler"
	extra.count = 1
	objective.waves = [stand_in, extra]
	var runner := MissionRunner.new()
	runner.mission_override = _mission([objective, _objective(ObjectiveDefinition.Type.INTERACT, "Fim", &"x")])
	runner.auto_start = false
	runner.encounter_spawner_path = ^"../Encounters"
	scope.add_child(runner)
	await wait_frames(1)
	runner.start()
	check_eq(runner.get_objective_text(), "Guarda de Elite", "texto alternativo do substituto provisório")
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 3, 30), "3 inimigos surgem")
	var elites := spawner.get_alive_enemies().filter(func(n: Node) -> bool: return n.get_meta(EncounterSpawner.META_PROVISIONAL))
	check_eq(elites.size(), 2, "2 provisórios")
	var elite := elites[0] as Enemy
	check_near(elite.get_health().max_health, 240.0, 0.5, "vida x4 aplicada numa cópia da definição")
	var original := DataRegistry.get_definition(EnemyDefinition.CATEGORY, &"crawler") as EnemyDefinition
	check_near(original.max_health, 60.0, 0.01, "a definição original não muda")
	for node: Node in spawner.get_alive_enemies():
		if not node.get_meta(EncounterSpawner.META_PROVISIONAL):
			_kill(node)
	await wait_frames(2)
	check_eq(runner.progress, 0, "inimigo comum não conta para o substituto")
	_kill(elites[0])
	check_eq(runner.progress, 1, "1/2 provisórios")
	_kill(elites[1])
	check_eq(runner.current_index, 1, "derrotar os provisórios conclui o kill_boss")


func test_defend_counts_only_inside_the_zone() -> void:
	_listen()
	var scope := add_node(Node3D.new()) as Node3D
	var player := _fake_player(Vector3(0, 1, 20))
	scope.add_child(player)
	scope.add_child(_trigger(&"core_zone", Vector3(0, 1, 0), Vector3(6, 2, 6)))
	var defend := _objective(ObjectiveDefinition.Type.DEFEND, "Defenda", &"core_zone")
	defend.alt_text = "Volte"
	defend.duration_seconds = 1.0
	var runner := _runner(_mission([defend, _objective(ObjectiveDefinition.Type.INTERACT, "Fim", &"x")]), scope)
	await wait_physics_frames(2)
	runner.start()
	check_eq(_last("updated")[3], "Volte", "fora da zona, o texto pede para voltar")
	await wait_physics_frames(90)
	check_eq(runner.current_index, 0, "fora da zona o tempo não corre")
	check_near(runner.get_defend_elapsed(), 0.0, 0.001, "tempo parado")
	player.global_position = Vector3(0, 1, 0)
	await wait_physics_frames(6)
	check_eq(_last("updated")[3], "Defenda", "dentro da zona, texto normal")
	check_eq(_last("updated")[5], 1, "meta = duração em segundos")
	check(await wait_until(func() -> bool: return runner.current_index == 1, 120), "a defesa termina depois da duração dentro da zona")
	check(runner.describe_progress() == "" or runner.current_index == 1, "progresso legível")
	_unlisten()


# --- Ondas ------------------------------------------------------------------------------

func test_waves_respect_alive_limit_and_markers() -> void:
	var scope := add_node(Node3D.new()) as Node3D
	scope.add_child(make_floor())
	var player := _fake_player(Vector3(0, 1, 0))
	scope.add_child(player)
	var spawner := EncounterSpawner.new()
	spawner.max_alive = 3
	spawner.spawn_interval_seconds = 0.05
	scope.add_child(spawner)
	var near := EncounterMarker.new()
	near.group_id = &"ring"
	near.position = Vector3(2, 0.1, 0)
	spawner.add_child(near)
	var far := EncounterMarker.new()
	far.group_id = &"ring"
	far.position = Vector3(20, 0.1, 0)
	spawner.add_child(far)
	var cleared: Array[StringName] = []
	spawner.run_cleared.connect(func(run_id: StringName) -> void: cleared.append(run_id))
	var wave := WaveDefinition.new()
	wave.enemy_id = &"crawler"
	wave.count = 6
	wave.marker_group = &"ring"
	var disabled := WaveDefinition.new()
	disabled.enemy_id = &"stalker_blade"
	disabled.enabled = false
	var missing := WaveDefinition.new()
	missing.enemy_id = &"does_not_exist"
	spawner.start_run(&"run", [wave, disabled, missing])
	await wait_physics_frames(40)
	check_eq(spawner.get_alive_count(), 3, "nunca mais que max_alive vivos")
	check_eq(spawner.get_queued_count(&"run"), 3, "o resto espera na fila")
	for enemy: Node in spawner.get_alive_enemies():
		check((enemy as Node3D).global_position.distance_to(far.global_position) < 1.5,
			"marcador perto demais do jogador é evitado")
	while spawner.get_total_spawned() < 6 or spawner.get_alive_count() > 0:
		for enemy: Node in spawner.get_alive_enemies():
			_kill(enemy)
		await wait_physics_frames(5)
		if spawner.get_total_spawned() > 6:
			break
	check_eq(spawner.get_total_spawned(), 6, "a onda cria exatamente 6 (desligada e inexistente ignoradas)")
	check(spawner.get_peak_alive() <= 3, "pico de vivos dentro do limite (%d)" % spawner.get_peak_alive())
	await wait_physics_frames(3)
	check_eq(cleared, [&"run"], "run_cleared quando todos caem")


func test_repeating_wave_does_not_pile_up() -> void:
	var scope := add_node(Node3D.new()) as Node3D
	scope.add_child(make_floor())
	var spawner := EncounterSpawner.new()
	spawner.max_alive = 2
	spawner.spawn_interval_seconds = 0.0
	scope.add_child(spawner)
	var marker := EncounterMarker.new()
	marker.position = Vector3(0, 0.1, -12)
	spawner.add_child(marker)
	var wave := WaveDefinition.new()
	wave.enemy_id = &"crawler"
	wave.count = 2
	wave.repeat_interval_seconds = 0.1
	spawner.start_run(&"pressure", [wave])
	await wait_physics_frames(60)
	check_eq(spawner.get_alive_count(), 2, "limite de vivos")
	check(spawner.get_queued_count(&"pressure") <= 2 + wave.count, "repetições não acumulam fila sem fim (%d)" % spawner.get_queued_count(&"pressure"))
	spawner.stop_run(&"pressure")
	check_eq(spawner.get_queued_count(&"pressure"), 0, "parar a rodada esvazia a fila")
	spawner.clear_alive()
	await wait_frames(2)
	check_eq(spawner.get_alive_count(), 0, "clear_alive remove os vivos")


# --- Falha, morte e abandono -----------------------------------------------------------

func test_abandon_fails_and_death_does_not() -> void:
	_listen()
	var scope := add_node(Node3D.new()) as Node3D
	var checkpoint := SpawnPoint.new()
	checkpoint.spawn_id = &"cp_test"
	checkpoint.position = Vector3(5, 0.1, 5)
	scope.add_child(checkpoint)
	var objective := _objective(ObjectiveDefinition.Type.INTERACT, "Acesse", &"x")
	objective.checkpoint_id = &"cp_test"
	var runner := _runner(_mission([objective]), scope)
	await wait_frames(1)
	runner.start()
	check(runner.get_checkpoint() == checkpoint, "o objetivo define o ponto de reaparecimento")
	EventBus.player_died.emit()
	EventBus.player_respawned.emit()
	check_eq(runner.state, MissionRunner.State.RUNNING, "morrer não falha a missão")
	check_eq(runner.deaths, 1, "a morte é contada")
	check_eq(_count("failed"), 0, "sem mission_failed por morte")
	scope.remove_child(runner)
	check_eq(runner.state, MissionRunner.State.FAILED, "sair da cena com a missão rodando = abandonar")
	check_eq(_last("failed")[2], MissionRunner.ABANDON_REASON, "mission_failed com o motivo")
	runner.free()
	var second := _runner(_mission([_objective(ObjectiveDefinition.Type.INTERACT, "Acesse", &"x")]), scope)
	second.start()
	check(second.abandon("Desistiu"), "abandon() explícito")
	check_eq(_last("failed")[2], "Desistiu", "motivo repassado")
	check(not second.abandon(), "abandonar de novo não faz nada")
	_unlisten()


# --- Interação e gatilhos ----------------------------------------------------------------

func test_interactable_and_trigger_emit_contract_signals() -> void:
	var interactions: Array = []
	var areas: Array[StringName] = []
	var on_interacted := func(target: StringName, kind: StringName) -> void: interactions.append([target, kind])
	var on_area := func(area: StringName) -> void: areas.append(area)
	EventBus.interacted.connect(on_interacted)
	EventBus.area_reached.connect(on_area)
	var scope := add_node(Node3D.new()) as Node3D
	var device := _interactable(&"panel_a")
	device.proximity_activation_seconds = 0.3
	scope.add_child(device)
	var trigger := _trigger(&"gate", Vector3(0, 1, -10), Vector3(3, 2, 3))
	scope.add_child(trigger)
	check(device.is_in_group(Interactable.GROUP), "Interactable no grupo 'interactable'")
	check_eq(device.collision_layer, PhysicsLayers.INTERACTABLES, "camada interactables")
	check_eq(trigger.collision_layer, PhysicsLayers.TRIGGERS, "gatilho na camada triggers")
	check_eq(trigger.collision_mask, PhysicsLayers.PLAYER, "gatilho só vê o jogador")
	device.enabled = false
	device.interact(null)
	check(interactions.is_empty(), "desabilitado não interage")
	device.enabled = true
	device.interact(null)
	check_eq(interactions, [[&"panel_a", &"terminal"]], "interact() emite EventBus.interacted(id, kind)")
	check(not device.can_interact(null), "uso único")
	var holder := _interactable(&"panel_b")
	holder.proximity_activation_seconds = 0.3
	holder.position = Vector3(0, 1, 10)
	scope.add_child(holder)
	var player := _fake_player(Vector3(0, 1, 30))
	scope.add_child(player)
	await wait_physics_frames(3)
	player.global_position = Vector3(0, 1, 10)
	await wait_physics_frames(8)
	check(holder.get_hold_ratio() > 0.0 and interactions.size() == 1, "perto, a ativação por proximidade carrega")
	await wait_physics_frames(25)
	check_eq(interactions.size(), 2, "ficar perto pelo tempo pedido aciona o dispositivo")
	player.global_position = Vector3(0, 1, -10)
	await wait_physics_frames(4)
	check_eq(areas, [&"gate"], "entrar no MissionTrigger emite area_reached(area_id)")
	check(trigger.is_player_inside(), "o gatilho sabe que o jogador está dentro")
	var stranger := CharacterBody3D.new()
	stranger.collision_layer = PhysicsLayers.PLAYER
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	stranger.add_child(shape)
	stranger.position = Vector3(0, 1, -10)
	scope.add_child(stranger)
	await wait_physics_frames(4)
	check_eq(areas.size(), 1, "corpo fora do grupo 'player' não dispara")
	player.global_position = Vector3(0, 1, 30)
	await wait_physics_frames(4)
	check(not trigger.is_player_inside(), "saiu do gatilho")
	EventBus.interacted.disconnect(on_interacted)
	EventBus.area_reached.disconnect(on_area)


func test_terminal_scene_feedback_changes_with_state() -> void:
	var terminal := (load("res://world/interaction/mission_terminal.tscn") as PackedScene).instantiate() as MissionTerminal
	terminal.interaction_id = &"terminal_test"
	add_node(terminal)
	await wait_frames(1)
	var glow := terminal.get_node("ConsoleGlow") as MeshInstance3D
	check_eq(terminal.get_visual_state(), MissionTerminal.VisualState.LOCKED, "começa bloqueado")
	check(glow.material_override == terminal.locked_material, "brilho violeta bloqueado")
	terminal.enabled = true
	check_eq(terminal.get_visual_state(), MissionTerminal.VisualState.READY, "habilitado: pronto")
	check((glow.material_override as StandardMaterial3D).emission.r > 0.9, "brilho âmbar pronto")
	terminal.interact(null)
	check_eq(terminal.get_visual_state(), MissionTerminal.VisualState.ACTIVATED, "ativado")
	check(glow.material_override == terminal.activated_material, "brilho ciano ativado")
	check_eq(terminal.get_node("ConsoleBody").collision_layer, PhysicsLayers.WORLD, "console sólido (camada de mundo)")


# --- Cena do assalto ------------------------------------------------------------------------

func _load_assault(mission: MissionDefinition = null, auto_start: bool = false) -> WorldRoot:
	var scene := (load(ASSAULT_SCENE) as PackedScene).instantiate() as WorldRoot
	var runner := scene.get_node("Mission/MissionRunner") as MissionRunner
	runner.auto_start = auto_start
	runner.start_delay_seconds = 0.2
	if mission != null:
		runner.mission_override = mission
	add_node(scene)
	await wait_physics_frames(10)
	return scene


func test_assault_scene_has_every_marker_the_mission_uses() -> void:
	var scene := await _load_assault()
	var runner := scene.get_node("Mission/MissionRunner") as MissionRunner
	check(runner.mission != null and runner.mission.id == MISSION_ID, "o runner carrega a missão pelo id")
	check(scene.player != null, "o jogador surge na entrada")
	check(scene.find_children("*", "EnemySpawner", true, false).is_empty() and not scene.has_node("Enemies"),
		"sem os pontos de inimigo fixos da arena livre")
	var spawner := scene.get_node("Mission/Encounters") as EncounterSpawner
	for objective: ObjectiveDefinition in runner.mission.objectives:
		match objective.type:
			ObjectiveDefinition.Type.REACH_AREA, ObjectiveDefinition.Type.DEFEND:
				check(runner.find_trigger(objective.target_id) != null, "gatilho '%s' existe" % objective.target_id)
			ObjectiveDefinition.Type.ACTIVATE:
				for target: StringName in objective.target_ids:
					check(runner.find_interactable(target) is MissionTerminal, "terminal '%s' existe" % target)
		for beacon_id: StringName in objective.beacon_ids:
			check(runner.find_beacon(beacon_id) != null, "sinalização '%s' existe" % beacon_id)
		if objective.checkpoint_id != &"":
			check(runner._find_spawn_point(objective.checkpoint_id) != null, "ponto '%s' existe" % objective.checkpoint_id)
		for wave: WaveDefinition in objective.waves:
			if wave.marker_group != &"":
				check(not spawner.get_markers(wave.marker_group).is_empty(), "marcadores do grupo '%s'" % wave.marker_group)
	for marker: EncounterMarker in spawner.get_markers():
		var position := marker.global_position
		check(absf(position.x) < 32.0 and absf(position.z) < 32.0, "%s dentro da arena" % marker.name)
	for node: Node in scene.find_children("*", "StaticBody3D", true, false):
		var body := node as StaticBody3D
		check_eq(body.collision_layer, PhysicsLayers.WORLD, "%s na camada de mundo" % body.name)
		check_eq(body.find_children("*", "CollisionShape3D", false, false).size(), 1, "%s tem uma colisão" % body.name)


func test_assault_scene_keeps_light_and_mesh_budget() -> void:
	var scene := await _load_assault()
	var lights := scene.find_children("*", "Light3D", true, false)
	var omnis: Array = lights.filter(func(n: Node) -> bool: return n is OmniLight3D)
	var spots: Array = lights.filter(func(n: Node) -> bool: return n is SpotLight3D)
	check(omnis.size() <= MAX_OMNI_LIGHTS, "orçamento de luzes pontuais (%d)" % omnis.size())
	check_eq(lights.size(), 8, "nenhuma luz nova além das da arena (sol + 4 postes + 3 spots)")
	# Acende todas as sinalizações para medir o pior caso.
	for node: Node in scene.find_children("*", "", true, false):
		if node is ObjectiveBeacon:
			(node as ObjectiveBeacon).set_state(ObjectiveBeacon.State.ACTIVE)
	await wait_frames(2)
	var meshes: Array[MeshInstance3D] = []
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		if not node.is_queued_for_deletion() and not _under_player(node, scene.player):
			meshes.append(node as MeshInstance3D)
	for instance: MeshInstance3D in meshes:
		var box := instance.global_transform * instance.get_aabb()
		var omni_count := 0
		for light: OmniLight3D in omnis:
			if (light.light_cull_mask & instance.layers) != 0 and _reaches(light, light.omni_range, box):
				omni_count += 1
		var spot_count := 0
		for light: SpotLight3D in spots:
			if (light.light_cull_mask & instance.layers) != 0 and _reaches(light, light.spot_range, box):
				spot_count += 1
		check(omni_count <= 1 and spot_count <= 1, "%s: no máximo 1 omni e 1 spot (%d, %d)" % [instance.name, omni_count, spot_count])
	check(meshes.size() <= 60, "objetos de malha da missão com tudo aceso, depois do batcher (%d <= 60)" % meshes.size())


func _under_player(node: Node, player: Node) -> bool:
	return player != null and player.is_ancestor_of(node)


func _reaches(light: Light3D, light_range: float, box: AABB) -> bool:
	var center := light.global_position
	return center.clamp(box.position, box.end).distance_to(center) <= light_range


# --- Fluxo completo ------------------------------------------------------------------------

## Cópia da missão com tempos curtos (a defesa de 60 s vira 3 s), mesmas etapas e ondas.
func _fast_copy() -> MissionDefinition:
	var original := DataRegistry.get_definition(MissionDefinition.CATEGORY, MISSION_ID) as MissionDefinition
	var fast := original.duplicate(true) as MissionDefinition
	fast.objective_transition_seconds = 0.2
	for objective: ObjectiveDefinition in fast.objectives:
		if objective.type == ObjectiveDefinition.Type.DEFEND:
			objective.duration_seconds = 3.0
		for wave: WaveDefinition in objective.waves:
			wave.delay_seconds = minf(wave.delay_seconds, 0.5)
			wave.repeat_interval_seconds = 0.0
	return fast


func _clear_enemies(spawner: EncounterSpawner) -> void:
	for enemy: Node in spawner.get_alive_enemies():
		_kill(enemy)


func test_full_assault_flow_with_simulated_events() -> void:
	_listen()
	var scene := await _load_assault(_fast_copy(), true)
	var runner := scene.get_node("Mission/MissionRunner") as MissionRunner
	var spawner := runner.get_node("../Encounters") as EncounterSpawner
	var player := scene.player
	player.get_health().invulnerable = true
	check(await wait_until(func() -> bool: return runner.is_running(), 60), "a missão começa sozinha ao entrar na cena")
	check_eq(_last("updated")[3], "Infiltre-se: alcance o mirante oeste", "1. entrada e exploração")
	check(runner.find_beacon(&"overlook_west").is_beam_visible(), "o feixe marca o mirante")
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(-22, 1.7, -8)))
	check(await wait_until(func() -> bool: return runner.current_index == 1, 120), "subir ao mirante conclui a etapa 1")
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 3, 120), "2. a patrulha (3) surge")
	_clear_enemies(spawner)
	check(await wait_until(func() -> bool: return runner.current_index == 2, 120), "derrotar a patrulha conclui a etapa 2")
	check(await wait_until(func() -> bool: return spawner.get_alive_count() > 0, 120), "3. ondas pressionam nos terminais")
	var north := runner.find_interactable(&"terminal_north") as MissionTerminal
	var east := runner.find_interactable(&"terminal_east") as MissionTerminal
	check(north.can_interact(player) and east.can_interact(player), "terminais habilitados")
	player.place_at_spawn(Transform3D(Basis.IDENTITY, north.global_position + Vector3(0, 0.2, 1.6)))
	check(await wait_until(func() -> bool: return north.was_used(), 240), "ficar no terminal norte o sobrecarrega (proximidade)")
	check(not runner.find_beacon(&"terminal_north").is_beam_visible(), "o feixe do terminal apaga ao ativar")
	east.interact(player)
	check(await wait_until(func() -> bool: return runner.current_index == 3, 60), "dois terminais concluem a etapa 3")
	check(runner.find_beacon(&"core").is_beam_visible(), "4. o núcleo acende para a defesa")
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -13)))
	var defend_step := func() -> bool:
		_clear_enemies(spawner)
		return runner.current_index == 4
	var defended := await wait_until(defend_step, 600)
	check(defended, "a defesa na zona do núcleo termina")
	check(spawner.get_peak_alive() <= runner.mission.max_alive_enemies, "pico de vivos dentro do limite (%d)" % spawner.get_peak_alive())
	check_eq(_last("updated")[3], "Derrote a Guarda de Elite do Núcleo", "5. encontro final com o substituto provisório")
	EventBus.player_died.emit()
	EventBus.player_respawned.emit()
	await wait_physics_frames(2)
	check(player.global_position.distance_to(runner.get_checkpoint().global_position) < 1.0,
		"ao reaparecer, o jogador volta ao ponto de controle do objetivo")
	check_eq(runner.state, MissionRunner.State.RUNNING, "morrer não falhou a missão")
	var boss_step := func() -> bool:
		_clear_enemies(spawner)
		return runner.current_index == 5
	var fought := await wait_until(boss_step, 600)
	check(fought, "derrotar a Guarda de Elite conclui a etapa 5")
	check(runner.find_beacon(&"extraction").is_beam_visible(), "6. a extração acende")
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -29.6)))
	check(await wait_until(func() -> bool: return runner.state == MissionRunner.State.COMPLETED, 120), "a extração conclui a missão")
	var completed := _last("completed")
	check(not completed.is_empty() and completed[1] == MISSION_ID, "mission_completed(assault_zenith_core)")
	if not completed.is_empty():
		check_eq(completed[2], {"xp": 1500, "items": [&"eclipse_glaive"]}, "recompensas do assalto")
	check_eq(_count("failed"), 0, "nenhuma falha no fluxo")
	check_eq(spawner.get_alive_count(), 0, "inimigos restantes removidos ao terminar")
	var indices: Array = []
	for event: Array in _events:
		if event[0] == "updated" and not indices.has(event[2]):
			indices.append(event[2])
	check_eq(indices, [0, 1, 2, 3, 4, 5], "as 6 etapas passaram em ordem")
	_unlisten()
