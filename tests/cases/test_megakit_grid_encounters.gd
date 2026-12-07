extends TestCase

const ENCOUNTERS := preload("res://world/missions/megakit_grid/encounters.gd")
const SCENE := "res://world/missions/megakit_grid/megakit_grid.tscn"
const SCENE_ID := &"megakit_grid"
const MODEL_PATHS := {
	&"knighty": "res://assets/models/enemies/aurora/knighty.glb",
	&"wolf": "res://assets/models/enemies/aurora/wolf.glb",
	&"scolitex": "res://assets/models/enemies/aurora/scolitex.glb",
	&"carapaca": "res://assets/models/enemies/quaternius/carapaca.glb",
	&"trilobita": "res://assets/models/enemies/quaternius/trilobita.glb",
}

var _inventory_before: Array = []
var _progression_before: Dictionary = {}


func test_megakit_grid_mount_respects_real_local_sockets_and_does_not_spawn_by_itself() -> void:
	var holder := Node3D.new()
	holder.position = Vector3(10.0, 1.0, 13.0)
	holder.rotate_y(0.5)
	add_node(holder)
	var rotated := Marker3D.new()
	rotated.position = Vector3(-5.0, 0.08, -16.0)
	holder.add_child(rotated)
	var sockets := {
		ENCOUNTERS.GATE: [rotated, Vector3(4.0, 0.08, -18.0)],
		ENCOUNTERS.FLANK: [Vector3(-7.0, 0.08, -22.0), Vector3(7.0, 0.08, -21.0)],
		ENCOUNTERS.CORE: [Vector3(-7.2, 0.08, -37.0), Vector3(7.2, 0.08, -39.0)],
	}
	var spawner := ENCOUNTERS.mount(holder, sockets)
	check(spawner != null, "montagem física disponível na cena que a chama")
	if spawner == null:
		return
	check_eq(ENCOUNTERS.mount(holder, sockets), spawner, "montagem repetida não cria outro encontro")
	check_eq(spawner.max_alive, 3, "no máximo três inimigos ativos por vez no celular")
	check_eq(spawner.get_markers().size(), 6, "não usa um único ponto genérico")
	var guard := spawner.get_markers(ENCOUNTERS.GATE)[0]
	check(guard.global_position.is_equal_approx(rotated.global_position), "preserva transformação da âncora do mundo")
	await wait_physics_frames(30)
	check_eq(spawner.get_total_spawned(), 0, "carregar mapa não ativa ondas fora de um objetivo")


func test_megakit_grid_registered_encounters_spawn_the_five_native_variants_on_supported_floor() -> void:
	_inventory_before = PlayerData.inventory.to_save_data()
	_progression_before = PlayerData.progression_section.capture_state()
	var route := DataRegistry.get_definition(SceneDefinition.CATEGORY, SCENE_ID) as SceneDefinition
	check(route != null and route.scene_path == SCENE, "Atividades aponta para a cena MegaKit registrada")
	var scene := load(SCENE) as PackedScene
	check(scene != null, "mapa MegaKit dedicado carrega do mesmo recurso da Atividade")
	if scene == null:
		return
	var world := add_node(scene.instantiate()) as WorldRoot
	await wait_physics_frames(12)
	var spawner := world.get_node_or_null(^"GridEncounterSpawner") as EncounterSpawner
	check(spawner != null, "o mapa monta o spawner no próprio interior")
	if spawner == null:
		return
	check(world.player != null, "é uma cena jogável com protagonista real")
	check_eq(spawner.get_total_spawned(), 0, "pouso no interior não deixa tropas antes dos selos")
	for marker: EncounterMarker in spawner.get_markers():
		var ray := PhysicsRayQueryParameters3D.create(marker.global_position + Vector3.UP * 0.33,
			marker.global_position - Vector3.UP * 0.52, PhysicsLayers.WORLD)
		var hit := world.get_world_3d().direct_space_state.intersect_ray(ray)
		check(not hit.is_empty() and Vector3(hit.get("normal", Vector3.ZERO)).dot(Vector3.UP) > 0.85,
			"piso físico sob %s" % marker.name)
		check(marker.global_position.distance_to(world.player.global_position) >= 7.0,
			"nenhuma sentinela nasce no jogador na chegada")

	var mission: MissionDefinition
	for definition: GameDefinition in DataRegistry.get_all(MissionDefinition.CATEGORY):
		if definition is MissionDefinition and definition.scene_id == SCENE_ID:
			mission = definition
			break
	check(mission != null, "a missão está registrada, não é uma sala órfã")
	if mission == null:
		return
	var runner: MissionRunner
	for node: Node in tree.get_nodes_in_group(MissionRunner.GROUP):
		if world.is_ancestor_of(node) and node is MissionRunner and (node as MissionRunner).mission_id == mission.id:
			runner = node as MissionRunner
			break
	check(runner != null, "mapa registra runner real para a missão")
	if runner == null:
		return
	if not runner.is_running():
		runner.start()
	check(runner.is_running(), "runner padrão ativa a missão dedicada")
	check_eq(runner.get_encounter_spawner(), spawner, "missão controla o spawner da sala")
	var physical_pool: Dictionary = {}
	var combat_count := 0
	for step in mission.get_objective_count():
		var objective := runner.get_current_objective()
		if objective == null or not runner.is_running():
			break
		var objective_index := runner.current_index
		match objective.type:
			ObjectiveDefinition.Type.ACTIVATE:
				for id: StringName in objective.target_ids:
					_use_device(world.player, runner.find_interactable(id))
					if step == 0:
						check_eq(spawner.get_total_spawned(), 0, "acionar relés não injeta inimigos antes da etapa de combate")
			ObjectiveDefinition.Type.INTERACT:
				_use_device(world.player, runner.find_interactable(objective.target_id))
			ObjectiveDefinition.Type.REACH_AREA:
				var trigger := runner.find_trigger(objective.target_id)
				check(trigger != null, "objetivo tem gatilho físico no mapa")
				if trigger != null:
					world.player.place_at_spawn(trigger.global_transform.translated(Vector3.UP * 0.05))
					await wait_physics_frames(8)
			ObjectiveDefinition.Type.KILL_COUNT:
				combat_count += 1
				var waves := objective.get_enabled_waves()
				var planned := 0
				for wave: WaveDefinition in waves:
					planned += wave.count
					check(not spawner.get_markers(wave.marker_group).is_empty(), "onda %s usa encaixe desta sala" % wave.enemy_id)
				var before := runner.progress
				EventBus.enemy_defeated.emit(&"crawler", Vector3.ZERO, false)
				check_eq(runner.progress, before, "um inimigo de fora do encontro não é contabilizado")
				check(await wait_until(func() -> bool: return spawner.get_alive_count() == planned, 180),
					"ondas de missão entram em combate real usando EncounterSpawner")
				if combat_count == 1 and spawner.get_alive_count() > 0:
					var guard := spawner.get_alive_enemies()[0] as Enemy
					var assert_health := HealthComponent.find_on(world.player)
					var hits: Array[float] = []
					var on_damage := func(info: DamageInfo, amount: float) -> void:
						if info.source is Enemy:
							hits.append(amount)
					assert_health.damaged.connect(on_damage)
					world.player.place_at_spawn(Transform3D(Basis.IDENTITY, guard.global_position + Vector3.BACK * 1.25))
					check(await wait_until(func() -> bool: return not hits.is_empty(), 115),
						"um guarda detecta e acerta o protagonista real na sala")
					assert_health.damaged.disconnect(on_damage)
				for unit: Node in spawner.get_alive_enemies():
					var enemy := unit as Enemy
					check(enemy != null and enemy.is_in_group(&"radar_hostiles"), "IA real com vida e radar")
					if enemy == null:
						continue
					var visual := enemy.get_node(^"Model") as CharacterVisual
					check(visual != null and visual.model_scene.resource_path == MODEL_PATHS.get(enemy.enemy_id),
						"usa o GLB nativo aprovado de %s, sem robô genérico" % enemy.enemy_id)
					check(visual.has_animation(&"idle") or visual.has_animation(&"walk"),
						"importou os clipes da variante, incluindo a animação rígida do lobo")
					physical_pool[enemy.enemy_id] = true
					enemy.get_health().apply_damage(DamageInfo.create(enemy.get_health().max_health + 1.0, world.player))
				await wait_physics_frames(8)
				check_eq(spawner.get_alive_count(), 0, "derrotas saem do contador original do encontro")
		var moved := func() -> bool: return not runner.is_running() or runner.current_index != objective_index
		check(await wait_until(moved, 125), "objetivo progride com ação física real: %s" % objective.text)
	check_eq(combat_count, 2, "dois combates de missão separados")
	check_eq(physical_pool.size(), MODEL_PATHS.size(), "cinco variantes recuperadas realmente chegam ao jogo")
	for id: StringName in MODEL_PATHS:
		check(physical_pool.has(id), "a missão inclui %s" % id)
	check_eq(runner.state, MissionRunner.State.COMPLETED, "missão real termina no último objetivo")


func _use_device(player: Player, device: Interactable) -> void:
	check(device != null and device.is_available(), "equipamento físico habilitado na fase correspondente")
	if is_instance_valid(device) and device.is_available():
		player.place_at_spawn(device.global_transform.translated(Vector3.UP * 0.045))
		device.interact(player)

func cleanup() -> void:
	super()
	if not _progression_before.is_empty():
		PlayerData.inventory.load_save_data(_inventory_before)
		PlayerData.progression_section.restore_state(_progression_before, PlayerData.progression_section.get_section_version())
		_progression_before = {}
