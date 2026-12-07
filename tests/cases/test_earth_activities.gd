extends TestCase
## Fluxos do mundo persistente: terminais, objetivos jogáveis e inventário real.

class ActivityRange extends Node3D:
	const IDS := [&"campaign", &"eliminate", &"investigate", &"recover", &"defend", &"destroy", &"find",
		&"signal_cache", &"mirante_s17_cache", &"lab_terminal", &"objective_recover", &"objective_find",
		&"defense_zone", &"relay_target", &"campaign_combat", &"cobalto_mission_start", &"cobalto_sensor",
		&"cobalto_recorder", &"cobalto_uplink"]

	func _ready() -> void:
		for index in IDS.size():
			var anchor := Marker3D.new()
			anchor.name = IDS[index]
			anchor.position = Vector3((index % 5) * 24.0, 0.0, floorf(index / 5.0) * -25.0)
			add_child(anchor)

	func get_anchor(id: StringName) -> Marker3D:
		return get_node_or_null(String(id)) as Marker3D

	func surface_point(planar: Vector2, clearance: float) -> Vector3:
		return Vector3(planar.x, clearance, planar.y)


var _saved_inventory: Array = []
var _saved_progression: Dictionary = {}


func _range() -> EarthActivityDirector:
	_saved_inventory = PlayerData.inventory.to_save_data()
	_saved_progression = PlayerData.progression_section.capture_state()
	var world := ActivityRange.new()
	var director := EarthActivityDirector.new()
	director.use_save_manager = false
	world.add_child(director)
	var floor := make_floor(Vector2(320, 320))
	world.add_child(floor)
	add_node(world)
	await wait_frames(2)
	return director


func _terminal(director: EarthActivityDirector, id: StringName) -> Interactable:
	return director._starts[id]["terminal"] as Interactable


func test_earth_activities_all_records_valid_and_known_rewards() -> void:
	var found := 0
	for definition: GameDefinition in DataRegistry.get_all(MissionDefinition.CATEGORY):
		var activity := definition as EarthActivityDefinition
		if activity == null:
			continue
		found += 1
		check_eq(activity.scene_id, &"earth_frontier", "atividade usa a Terra")
		check(activity.validate().is_empty(), "definição válida: " + String(activity.id))
		for id: StringName in activity.reward_items:
			check(PlayerData.catalog.has_item(id), "recompensa existe no catálogo")
	check_eq(found, 10, "duas missões, seis patrulhas e dois achados")


func test_earth_scan_recovery_and_search_require_physical_devices() -> void:
	var director := await _range()
	var ids := [&"earth_patrol_investigate", &"earth_patrol_recover", &"earth_patrol_search"]
	var devices := [&"earth_scan_lab", &"earth_recover_case", &"earth_search_tag"]
	for index in ids.size():
		var terminal := _terminal(director, ids[index])
		var device := director.mission_runner.find_interactable(devices[index])
		check(not device.is_available(), "dispositivo bloqueado antes da patrulha")
		terminal.interact(null)
		check_eq(director.mission_runner.mission.id, ids[index], "console ativou missão correta")
		check(director.mission_runner.is_running() and device.is_available(), "objetivo físico liberado")
		device.interact(null)
		check_eq(director.mission_runner.state, MissionRunner.State.COMPLETED, "objetivo concluiu missão")
		check(not device.is_available(), "não permite receber prêmio de novo tocando no objetivo")


func test_earth_elimination_counts_only_encounter_enemies() -> void:
	var director := await _range()
	_terminal(director, &"earth_patrol_clear").interact(null)
	EventBus.enemy_killed.emit(&"crawler")
	EventBus.enemy_defeated.emit(&"crawler", Vector3.ZERO, false)
	await wait_physics_frames(2)
	check_eq(director.mission_runner.progress, 0, "morte externa não conta")
	var spawned := await wait_until(func() -> bool:
		return director.mission_spawner.get_alive_count() == 3, 175)
	check(spawned, "as três unidades da rota apareceram")
	for node: Node in director.mission_spawner.get_alive_enemies():
		var health := (node as Enemy).get_health()
		health.apply_damage(DamageInfo.create(health.max_health * 2.0))
	check_eq(director.mission_runner.state, MissionRunner.State.COMPLETED, "derrotas específicas completam a rota")


func test_earth_defense_requires_staying_in_collision_area() -> void:
	var director := await _range()
	var defense := director.mission_runner.find_trigger(&"earth_defense_zone")
	var player_body := CharacterBody3D.new()
	player_body.collision_layer = PhysicsLayers.PLAYER
	player_body.add_to_group(&"player")
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	player_body.add_child(shape)
	add_node(player_body)
	_terminal(director, &"earth_patrol_defense").interact(null)
	await wait_physics_frames(4)
	check_eq(director.mission_runner.get_defend_elapsed(), 0.0, "tempo não passa fora do perímetro")
	player_body.global_position = defense.global_position + Vector3.UP
	await wait_physics_frames(5)
	check(defense.is_player_inside(), "colisão de defesa reconhece o jogador")
	check(director.mission_runner.get_defend_elapsed() > 0.0, "tempo passa com o jogador dentro")
	director.mission_runner._physics_process(33.0)
	check_eq(director.mission_runner.state, MissionRunner.State.COMPLETED, "tempo mantido conclui a patrulha")


func test_earth_sabotage_uses_damage_and_cache_goes_to_inventory_once() -> void:
	var director := await _range()
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	var health := HealthComponent.find_on(director._relay)
	check_eq(health.apply_damage(DamageInfo.create(250.0)), 0.0, "repetidor não avança missão ainda fechada")
	_terminal(director, &"earth_patrol_sabotage").interact(null)
	check_eq(health.apply_damage(DamageInfo.create(250.0)), 90.0, "o repetidor recebe dano real")
	check_eq(director.mission_runner.state, MissionRunner.State.COMPLETED, "destruir repetidor conclui")
	var cache := _terminal(director, &"earth_cache_signal")
	PlayerData.inventory.add_item(&"ion_shard", PlayerData.inventory.get_max_stack(&"ion_shard"))
	cache.interact(null)
	check(not director.record.has_claimed(&"earth_cache_signal") and cache.is_available(),
		"achado não desaparece se o inventário não comporta o item")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	var previous := PlayerData.inventory.get_amount(&"ion_shard")
	cache.interact(null)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), previous + 3, "o baú entrega material real")
	check(director.record.has_claimed(&"earth_cache_signal"), "baú entra no registro")
	var restored := EarthActivitySave.new()
	restored.restore_state(director.record.capture_state(), director.record.get_section_version())
	check(restored.has_claimed(&"earth_cache_signal"), "registro persiste no formato do save")
	var inventory_copy := Inventory.new(PlayerData.catalog)
	inventory_copy.load_save_data(PlayerData.inventory.to_save_data())
	check_eq(inventory_copy.get_amount(&"ion_shard"), previous + 3, "recompensa persiste com o inventário")
	cache.interact(null)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), previous + 3, "baú não paga duas vezes")


func test_earth_campaign_completes_all_three_objectives_once() -> void:
	var director := await _range()
	var campaign := _terminal(director, &"earth_campaign_broken_signal")
	campaign.interact(null)
	check_eq(director.mission_runner.current_index, 0, "começa no arquivo de pesquisa")
	director.mission_runner.find_interactable(&"earth_scan_lab").interact(null)
	var spawned := await wait_until(func() -> bool:
		return director.mission_spawner.get_alive_count() == 3, 240)
	check(spawned, "bloqueio de campanha aparece após investigação")
	for node: Node in director.mission_spawner.get_alive_enemies():
		var health := (node as Enemy).get_health()
		health.apply_damage(DamageInfo.create(health.max_health * 2.0))
	check(await wait_until(func() -> bool: return director.mission_runner.current_index == 2, 65),
		"recuperação só sucede depois da luta")
	director.mission_runner.find_interactable(&"earth_recover_case").interact(null)
	check_eq(director.mission_runner.state, MissionRunner.State.COMPLETED, "luta e recuperação encerram o capítulo")
	check(director.record.has_claimed(&"earth_campaign_broken_signal"), "registrou capítulo concluído")
	check(not campaign.is_available(), "capítulo único não paga de novo")


func cleanup() -> void:
	if not _saved_inventory.is_empty():
		PlayerData.inventory.load_save_data(_saved_inventory)
	if not _saved_progression.is_empty():
		PlayerData.progression_section.restore_state(_saved_progression, PlayerData.progression_section.get_section_version())
	_saved_inventory.clear()
	_saved_progression.clear()
	super()
