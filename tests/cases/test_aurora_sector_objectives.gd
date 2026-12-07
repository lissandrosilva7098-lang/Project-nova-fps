extends TestCase

const COMPONENT := preload("res://world/earth/megakit/sector_objectives.gd")
const MISSION := &"aurora_reactor_recovery"
const SHARDS := PlayerDataService.SALVAGE_ITEM_ID

class AuroraBench extends Node3D:
	const POINTS := {
		&"ReactorConsole": Vector3(-17, 0, 0),
		&"SecurityTrigger": Vector3(0, 0, 0), &"ServiceCache": Vector3(4, 0, -4),
		&"SecurityEnemyA": Vector3(-5, 0.1, -4), &"SecurityEnemyB": Vector3(5, 0.1, 4),
		&"ColdReadoutA": Vector3(-4, 0, 8), &"ColdReadoutB": Vector3(7, 0, -10),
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


func test_aurora_sector_definition_declares_real_scoped_encounter() -> void:
	var definition := DataRegistry.get_definition(MissionDefinition.CATEGORY, MISSION) as MissionDefinition
	check(definition != null and definition.validate().is_empty(), "Pulso de Reserva registrado com dados válidos")
	if definition == null:
		return
	check_eq(definition.objectives.size(), 4, "reator, passagem, encontro e reserva")
	for id: StringName in definition.reward_items:
		check(PlayerData.catalog.has_item(id), "recompensa usa catálogo real")
	for wave: WaveDefinition in definition.get_objective(2).waves:
		check(ResourceLoader.exists(wave.get_scene_path(), "PackedScene"), "cada onda usa ator importado")
		check(DataRegistry.has_definition(EnemyDefinition.CATEGORY, wave.enemy_id), "ator tem definição de dano")


func test_aurora_sector_reactor_fight_and_cache_persist_without_double_reward() -> void:
	_prior_save = LobbyTestSupport.backup()
	_restore_save = true
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var world := AuroraBench.new()
	world.add_child(make_floor(Vector2(90, 90)))
	var component := COMPONENT.new()
	world.add_child(component)
	add_node(world)
	await wait_physics_frames(3)
	var reactor := component.get_device(&"aurora_sector_reactor")
	var chest := component.get_device(&"aurora_sector_cache")
	if reactor == null or chest == null:
		check(false, "reator e reserva inicializaram")
		return
	check(not component.get_device(&"aurora_sector_cold_readout").is_available(), "contrato curto aguarda o Pulso")
	check(reactor.is_available() and not chest.is_available() and not component.is_reactor_powered(),
		"reserva lacrada e reator apagado antes de agir")
	chest.interact(null)
	check(not component.record.claimed, "reserva lacrada não entrega nada")
	reactor.interact(null)
	check(component.mission_runner.is_running() and component.is_reactor_powered(), "reator real inicia o Pulso")
	check(await wait_until(func() -> bool: return component.mission_runner.current_index == 1, 90), "reator libera a entrada")
	check_eq(component.encounter.get_alive_count(), 0, "não há combate remoto antes de entrar na sala")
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
	var spawned: Array[StringName] = []
	for raw: Node in component.encounter.get_alive_enemies():
		var actor := raw as Enemy
		check(actor != null, "combatente físico é Enemy")
		if actor == null:
			return
		spawned.append(actor.enemy_id)
		var health := actor.get_health()
		health.apply_damage(DamageInfo.create(health.max_health * 2.0))
	check(spawned.has(&"terra_oculo") and spawned.has(&"cyclop"), "duas espécies reais na ala")
	check(await wait_until(func() -> bool: return chest.is_available(), 90), "só derrotar as duas vigias solta a tranca")
	check(component.record.cleared and not component.record.claimed, "encontro e saque têm marcas separadas")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "a vitória foi salva antes do cofre")
	check(component.record.cleared and not component.record.claimed and chest.is_available(), "recarregar retoma apenas a reserva")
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
	check_eq(inventory.get_amount(SHARDS), before + 2, "dois fragmentos entram no inventário")
	check_eq(PlayerData.progression.get_total_xp(), previous_xp + 110, "XP da missão creditado")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "recompensa gravada")
	check_eq(inventory.get_amount(SHARDS), before + 2, "recarregar preserva o prêmio")
	world.remove_child(component)
	component.queue_free()
	await wait_frames(1)
	var revisit := COMPONENT.new()
	world.add_child(revisit)
	await wait_frames(2)
	var opened := revisit.get_device(&"aurora_sector_cache")
	check(revisit.record.cleared and revisit.record.claimed, "nova subcena restaura as duas marcas")
	check(opened != null and not opened.is_available(), "cofre recolhido não fica acionável")
	if opened != null:
		check(String(opened.call(&"get_readout")).contains("ABERTO"), "cofre já recolhido parece aberto")
		opened.interact(null)
	check_eq(inventory.get_amount(SHARDS), before + 2, "segunda visita não repete material")
	check_eq(PlayerData.progression.get_total_xp(), previous_xp + 110, "segunda visita não repete XP")

	var readout := revisit.get_device(&"aurora_sector_cold_readout")
	var archive := revisit.get_device(&"aurora_sector_cold_archive")
	if readout == null or archive == null:
		check(false, "as duas leituras existem como terminais separados")
		return
	check(readout.is_available() and not archive.is_available(), "coletar a reserva libera apenas a primeira leitura")
	readout.interact(null)
	check_eq(revisit.mission_runner.mission.id, &"aurora_cold_lines", "Linhas Frias usa um contrato separado")
	check(await wait_until(func() -> bool: return archive.is_available(), 110), "leitura de fluxo libera o arquivo")
	check(revisit.record.diagnostic_read and not revisit.record.diagnostic_claimed, "leitura tem marco separado")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "perfil salva após a primeira leitura")
	check(archive.is_available() and not readout.is_available(), "arquivo retoma sem repetir a leitura")
	var storage := inventory.get_max_stack(SHARDS) - inventory.get_amount(SHARDS)
	inventory.add_item(SHARDS, storage)
	check(not archive.can_interact(null), "capacidades lotadas deixam o arquivo pendente")
	archive.interact(null)
	check(not revisit.record.diagnostic_claimed, "arquivo não consome recompensa bloqueada")
	inventory.remove_item(SHARDS, storage)
	var previous := inventory.get_amount(SHARDS)
	var xp_before_archive := PlayerData.progression.get_total_xp()
	archive.interact(null)
	check(revisit.record.diagnostic_claimed and not archive.is_available(), "diagnóstico fica concluído")
	check_eq(inventory.get_amount(SHARDS), previous + 1, "contrato curto credita um fragmento próprio")
	check_eq(PlayerData.progression.get_total_xp(), xp_before_archive + 55, "contrato curto credita XP próprio")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "carrega o arquivo após o diagnóstico")
	archive.interact(null)
	check_eq(inventory.get_amount(SHARDS), previous + 1, "repetir o arquivo não duplica material")
	check_eq(PlayerData.progression.get_total_xp(), xp_before_archive + 55, "repetir o arquivo não duplica XP")


func test_aurora_sector_no_slot_survives_same_session_only() -> void:
	_prior_save = LobbyTestSupport.backup()
	_restore_save = true
	_memory_inventory = PlayerData.inventory.to_save_data()
	_memory_progression = PlayerData.progression_section.capture_state()
	_restore_memory = true
	LobbyTestSupport.deactivate_slot()
	var world := AuroraBench.new()
	add_node(world)
	var component := COMPONENT.new()
	world.add_child(component)
	await wait_frames(3)
	# A luta física anterior cobre a derrota. Este caso isola a continuidade
	# de sessão e o caminho real de saque na ausência de um slot gravável.
	component.record.cleared = true
	component._remember_unsaved_progress()
	var in_transit := component.capture_checkpoint()
	world.remove_child(component)
	component.queue_free()
	await wait_frames(1)
	var retry := COMPONENT.new()
	world.add_child(retry)
	await wait_frames(3)
	var chest := retry.get_device(&"aurora_sector_cache")
	check(retry.record.cleared and not retry.record.claimed and chest.is_available(), "sem slot, voltar na mesma sessão retoma o cofre")
	PlayerData.inventory.remove_item(SHARDS, 9999)
	chest.interact(null)
	check(retry.record.claimed and PlayerData.inventory.get_amount(SHARDS) == 2, "saque único continua utilizável sem escrita")
	world.remove_child(retry)
	retry.queue_free()
	await wait_frames(1)
	var returned := COMPONENT.new()
	world.add_child(returned)
	await wait_frames(3)
	chest = returned.get_device(&"aurora_sector_cache")
	returned._merge_transit_checkpoint(in_transit)
	check(returned.record.claimed and not chest.is_available(), "checkpoint anterior não reabre cofre recolhido")
	chest.interact(null)
	check_eq(PlayerData.inventory.get_amount(SHARDS), 2, "segunda visita não duplica material")
	world.remove_child(returned)
	returned.queue_free()
	PlayerData.reset_to_new_game()
	await wait_frames(1)
	var renewed := COMPONENT.new()
	world.add_child(renewed)
	await wait_frames(3)
	renewed._merge_transit_checkpoint(in_transit)
	check(not renewed.record.cleared and not renewed.record.claimed
		and renewed.get_device(&"aurora_sector_reactor").is_available(), "novo jogo invalida a memória do perfil antigo")


func cleanup() -> void:
	super()
	if _restore_save:
		LobbyTestSupport.restore(_prior_save)
		_restore_save = false
	if _restore_memory:
		PlayerData.inventory.load_save_data(_memory_inventory)
		PlayerData.progression_section.restore_state(_memory_progression, PlayerData.progression_section.get_section_version())
		_restore_memory = false
