extends TestCase

const COMPONENT := preload("res://world/earth/varzea/collector/collector_objectives.gd")
const MISSION := &"collector_calibration"
const SHARDS := PlayerDataService.SALVAGE_ITEM_ID

class CalibrationBench extends Node3D:
	const POINTS := {
		&"RelayIntake": Vector3(-17, 0, 0), &"RelayMachinery": Vector3(-8, 0, 0),
		&"Finale": Vector3(0, 0, 0), &"RewardChest": Vector3(4, 0, -4),
		&"EnemyFinaleA": Vector3(-5, 0.1, -4), &"EnemyFinaleB": Vector3(5, 0.1, 4),
	}

	func _ready() -> void:
		for id: StringName in POINTS:
			var marker := Marker3D.new()
			marker.name = id
			marker.position = POINTS[id]
			add_child(marker)

	func get_anchor(id: StringName) -> Marker3D:
		return get_node_or_null(String(id)) as Marker3D


var _prior_save := {}
var _restore_save := false
var _memory_inventory: Array = []
var _memory_progression := {}
var _restore_memory := false


func test_collector_definition_declares_real_scoped_encounter() -> void:
	var definition := DataRegistry.get_definition(MissionDefinition.CATEGORY, MISSION) as MissionDefinition
	check(definition != null and definition.validate().is_empty(), "Poço registrado com dados válidos")
	if definition == null:
		return
	check_eq(definition.objectives.size(), 5, "dois terminais, passagem, encontro e cofre")
	for id: StringName in definition.reward_items:
		check(PlayerData.catalog.has_item(id), "recompensa usa catálogo real")
	for wave: WaveDefinition in definition.get_objective(3).waves:
		check(ResourceLoader.exists(wave.scene_path, "PackedScene"), "cada onda usa ator importado")
		check(DataRegistry.has_definition(EnemyDefinition.CATEGORY, wave.enemy_id), "ator tem definição de dano")


func test_collector_two_controls_fight_and_chest_persist_without_double_reward() -> void:
	_prior_save = LobbyTestSupport.backup()
	_restore_save = true
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var world := CalibrationBench.new()
	world.add_child(make_floor(Vector2(90, 90)))
	var component := COMPONENT.new()
	world.add_child(component)
	add_node(world)
	await wait_physics_frames(3)
	var intake := component.get_device(&"collector_intake")
	var machinery := component.get_device(&"collector_machinery")
	var chest := component.get_device(&"collector_reward")
	if intake == null or machinery == null or chest == null:
		check(false, "todos os dispositivos inicializaram")
		return
	check(intake.is_available() and not machinery.is_available() and not chest.is_available(), "sequência começa bloqueada")
	chest.interact(null)
	check(not component.record.claimed, "cofre lacrado não entrega nada")
	intake.interact(null)
	check(component.mission_runner.is_running(), "admissão inicia o Poço")
	check(await wait_until(func() -> bool: return machinery.is_available(), 90), "só após a admissão a máquina aceita")
	machinery.interact(null)
	check(await wait_until(func() -> bool: return component.mission_runner.current_index == 2, 90), "a máquina libera a trilha")
	var body := CharacterBody3D.new()
	body.collision_layer = PhysicsLayers.PLAYER
	body.add_to_group(&"player")
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	body.add_child(shape)
	body.position = Vector3(0, 0.32, 0)
	add_node(body)
	check(await wait_until(func() -> bool: return component.encounter.get_alive_count() == 2, 220), "a chegada física chama duas vigias")
	if component.encounter.get_alive_count() != 2:
		return
	check(not chest.is_available(), "combate mantém cofre fechado")
	EventBus.enemy_killed.emit(&"terra_oculo")
	check_eq(component.mission_runner.progress, 0, "morte global não conta como vigia do encontro")
	for raw: Node in component.encounter.get_alive_enemies():
		var actor := raw as Enemy
		check(actor != null, "combatente físico é Enemy")
		if actor == null:
			return
		var health := actor.get_health()
		health.apply_damage(DamageInfo.create(health.max_health * 2.0))
	check(await wait_until(func() -> bool: return chest.is_available(), 90), "só derrotar as duas vigias solta a tranca")
	check(component.record.cleared and not component.record.claimed, "encontro e saque têm marcas separadas")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "a vitória foi salva antes do cofre")
	check(component.record.cleared and not component.record.claimed and chest.is_available(), "recarregar retoma apenas o saque")
	var inventory := PlayerData.inventory
	var filler := inventory.get_max_stack(SHARDS) - inventory.get_amount(SHARDS)
	inventory.add_item(SHARDS, filler)
	check(not chest.can_interact(null), "pilha cheia bloqueia sem consumir recompensa")
	chest.interact(null)
	check(not component.record.claimed, "cofre permanece aberto para nova tentativa")
	inventory.remove_item(SHARDS, filler)
	var before := inventory.get_amount(SHARDS)
	var previous_xp := PlayerData.progression.get_total_xp()
	chest.interact(null)
	check(component.record.claimed and not chest.can_interact(null), "cofre físico abriu e não paga novamente")
	check_eq(inventory.get_amount(SHARDS), before + 3, "três fragmentos entram no inventário")
	check_eq(PlayerData.progression.get_total_xp(), previous_xp + 140, "XP da missão creditado")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "recompensa gravada")
	check_eq(inventory.get_amount(SHARDS), before + 3, "recarregar preserva o prêmio")
	world.remove_child(component)
	component.queue_free()
	await wait_frames(1)
	var revisit := COMPONENT.new()
	world.add_child(revisit)
	await wait_frames(2)
	var opened := revisit.get_device(&"collector_reward")
	check(revisit.record.cleared and revisit.record.claimed, "nova subcena restaura as duas marcas")
	check(opened != null and not opened.is_available(), "cofre recolhido não fica acionável")
	if opened != null:
		check(String(opened.call(&"get_readout")).contains("ABERTO"), "cofre já recolhido parece aberto")
		opened.interact(null)
	check_eq(inventory.get_amount(SHARDS), before + 3, "segunda visita não repete material")
	check_eq(PlayerData.progression.get_total_xp(), previous_xp + 140, "segunda visita não repete XP")


func test_collector_no_slot_survives_same_session_only() -> void:
	_prior_save = LobbyTestSupport.backup()
	_restore_save = true
	_memory_inventory = PlayerData.inventory.to_save_data()
	_memory_progression = PlayerData.progression_section.capture_state()
	_restore_memory = true
	LobbyTestSupport.deactivate_slot()
	var world := CalibrationBench.new()
	add_node(world)
	var component := COMPONENT.new()
	world.add_child(component)
	await wait_frames(3)
	# A luta física anterior cobre a derrota. Este caso isola a continuidade
	# de sessão e o caminho real de saque na ausência de um slot gravável.
	component.record.cleared = true
	component._remember_unsaved_progress()
	world.remove_child(component)
	component.queue_free()
	await wait_frames(1)
	var retry := COMPONENT.new()
	world.add_child(retry)
	await wait_frames(3)
	var chest := retry.get_device(&"collector_reward")
	check(retry.record.cleared and not retry.record.claimed and chest.is_available(), "sem slot, voltar na mesma sessão retoma o cofre")
	PlayerData.inventory.remove_item(SHARDS, 9999)
	chest.interact(null)
	check(retry.record.claimed and PlayerData.inventory.get_amount(SHARDS) == 3, "saque único continua utilizável sem escrita")
	world.remove_child(retry)
	retry.queue_free()
	await wait_frames(1)
	var returned := COMPONENT.new()
	world.add_child(returned)
	await wait_frames(3)
	chest = returned.get_device(&"collector_reward")
	check(returned.record.claimed and not chest.is_available(), "cofre não duplica no mesmo perfil sem save")
	chest.interact(null)
	check_eq(PlayerData.inventory.get_amount(SHARDS), 3, "segunda visita não duplica material")
	world.remove_child(returned)
	returned.queue_free()
	PlayerData.reset_to_new_game()
	await wait_frames(1)
	var renewed := COMPONENT.new()
	world.add_child(renewed)
	await wait_frames(3)
	check(not renewed.record.cleared and not renewed.record.claimed
		and renewed.get_device(&"collector_intake").is_available(), "novo jogo invalida a memória do perfil antigo")


func cleanup() -> void:
	super()
	if _restore_save:
		LobbyTestSupport.restore(_prior_save)
		_restore_save = false
	if _restore_memory:
		PlayerData.inventory.load_save_data(_memory_inventory)
		PlayerData.progression_section.restore_state(_memory_progression, PlayerData.progression_section.get_section_version())
		_restore_memory = false
