extends Node3D
## Liga o reator, controla a ala de segurança e entrega a reserva da estação.
## O fluxo padrão de missões e PlayerData continuam donos de HUD e recompensas.

const DEVICE := preload("res://world/earth/megakit/sector_device.gd")
const RECORD := preload("res://world/earth/megakit/sector_progress.gd")
const MISSION_ID := &"aurora_reactor_recovery"
const DIAGNOSTIC_ID := &"aurora_cold_lines"
const READOUT_ID := &"aurora_sector_cold_readout"
const ARCHIVE_ID := &"aurora_sector_cold_archive"
const SESSION_STATE := &"aurora_sector_recovery_unsaved"
const TRANSIT_PARAM := &"aurora_checkpoint"
const REACTOR_ID := &"aurora_sector_reactor"
const CACHE_ID := &"aurora_sector_cache"
const REQUIRED_ANCHORS := [&"ReactorConsole", &"SecurityTrigger", &"SecurityEnemyA", &"SecurityEnemyB", &"ServiceCache"]

signal reactor_power_changed(powered: bool)
signal security_cleared

@export var use_save_manager := true

var record := RECORD.new()
var mission_runner: EarthMissionRunner
var encounter: EncounterSpawner
var _world: Node3D
var _mission: MissionDefinition
var _diagnostic: MissionDefinition
var _active_mission: StringName
var _devices: Dictionary = {}
var _registered := false
var _reactor_on := false


class SessionCheckpoint extends RefCounted:
	var profile_created := -1
	var epoch := -1
	var progress: Dictionary = {}

	func invalidate() -> void:
		epoch = -1
		progress.clear()



func _ready() -> void:
	_install.call_deferred()


func _exit_tree() -> void:
	if _registered:
		SaveManager.unregister_section(RECORD.ID)


func get_device(interaction_id: StringName) -> Interactable:
	return _devices.get(interaction_id) as Interactable


func _install() -> void:
	if not is_inside_tree():
		return
	_world = get_parent() as Node3D
	if _world == null or not _world.has_method(&"get_anchor"):
		push_error("Estação Aurora exige um WorldRoot com âncoras.")
		return
	for id: StringName in REQUIRED_ANCHORS:
		if _anchor(id) == null:
			push_error("Âncora obrigatória da Estação ausente: %s" % id)
			return
	var registered := DataRegistry.get_definition(MissionDefinition.CATEGORY, MISSION_ID) as MissionDefinition
	if registered == null:
		push_error("Definição de Pulso de Reserva ausente.")
		return
	_mission = registered
	if use_save_manager:
		SaveManager.register_section(record)
		_registered = true
		SaveManager.slot_loaded.connect(_on_slot_loaded)
		_restore_unsaved_progress()
		_merge_transit_checkpoint(SceneManager.get_scene_param(TRANSIT_PARAM, {}))
	var reactor := _install_device(REACTOR_ID, &"ReactorConsole", DEVICE.Role.REACTOR)
	reactor.interaction_performed.connect(_start_from_reactor)
	_install_device(CACHE_ID, &"ServiceCache", DEVICE.Role.CACHE, _reward_fits.bind(_mission))
	_install_diagnostic_devices()
	_install_security_trigger()
	encounter = EncounterSpawner.new()
	encounter.name = "AuroraSecurityEncounter"
	encounter.spawn_interval_seconds = 0.35
	encounter.min_player_distance = 3.0
	add_child(encounter)
	_install_encounter_marker(&"SecurityEnemyA", &"aurora_sector_eye")
	_install_encounter_marker(&"SecurityEnemyB", &"aurora_sector_cyclop")
	mission_runner = EarthMissionRunner.new()
	mission_runner.name = "AuroraSectorMission"
	mission_runner.auto_start = false
	mission_runner.return_delay_seconds = 0.0
	mission_runner.encounter_spawner_path = ^"../AuroraSecurityEncounter"
	mission_runner.scope_path = ^".."
	mission_runner.objective_completed.connect(_on_objective_completed)
	mission_runner.state_changed.connect(_on_mission_state_changed)
	add_child(mission_runner)
	PlayerData.inventory.item_added.connect(_on_inventory_changed)
	PlayerData.inventory.item_removed.connect(_on_inventory_changed)
	PlayerData.inventory.cleared.connect(_refresh_chest)
	_reset_devices_to_saved_state()
	_resume_claim_if_pending()
	var by := (_world as WorldRoot).player if _world is WorldRoot else null
	match ActivityLaunch.selected_id():
		MISSION_ID:
			if not record.cleared and not record.claimed:
				reactor.interact(by)
		DIAGNOSTIC_ID:
			var readout := get_device(READOUT_ID)
			if record.claimed and not record.diagnostic_read and readout != null:
				readout.interact(by)


## O elevador pode carregar este estado quando o armazenamento falhar.
## Um selo de sessão invalida o transporte ao carregar ou trocar de perfil.
func capture_checkpoint() -> Dictionary:
	if not record.cleared:
		return {}
	var session := _checkpoint_session(true)
	return {"epoch": session.epoch, "profile_created": session.profile_created, "progress": record.capture_state()}


func _merge_transit_checkpoint(value: Variant) -> void:
	var session := _checkpoint_session(false)
	if value is not Dictionary or session == null:
		return
	if value.get("epoch", -1) != session.epoch or value.get("profile_created", -1) != session.profile_created:
		return
	var progress: Variant = value.get("progress", {})
	if progress is not Dictionary:
		return
	# O transporte só acrescenta o progresso mais recente. Nunca zera marca
	# durável previamente restaurada pelo slot ou pela memória da sessão.
	record.claimed = record.claimed or progress.get("claimed", false) == true
	record.cleared = record.cleared or record.claimed or progress.get("cleared", false) == true
	if record.claimed:
		record.diagnostic_claimed = record.diagnostic_claimed or progress.get("diagnostic_claimed", false) == true
		record.diagnostic_read = record.diagnostic_read or record.diagnostic_claimed or progress.get("diagnostic_read", false) == true


func _checkpoint_session(create: bool) -> SessionCheckpoint:
	var state: SessionCheckpoint
	if PlayerData.has_meta(SESSION_STATE):
		var previous: Variant = PlayerData.get_meta(SESSION_STATE)
		if previous is SessionCheckpoint:
			state = previous
	var profile_created := GameManager.profile.created_at_unix
	if state != null and state.epoch >= 0 and state.profile_created == profile_created:
		return state
	if not create:
		return null
	state = SessionCheckpoint.new()
	state.profile_created = profile_created
	state.epoch = Time.get_ticks_usec()
	PlayerData.set_meta(SESSION_STATE, state)
	# O objeto de sessão vive no perfil, não no nó da sala. Este callback
	# permanece conectado mesmo depois de descarregar a Estação.
	PlayerData.data_restored.connect(state.invalidate, CONNECT_ONE_SHOT)
	return state


## O cenário pode refletir o estado usando o sinal sem mandar na missão.
func is_reactor_powered() -> bool:
	return _reactor_on


func _set_reactor_powered(powered: bool) -> void:
	if _reactor_on == powered:
		return
	_reactor_on = powered
	reactor_power_changed.emit(_reactor_on)


func _install_device(interaction_id: StringName, marker_id: StringName, role: DEVICE.Role, can_fit: Callable = Callable()) -> Interactable:
	var device := DEVICE.new()
	device.name = marker_id
	device.interaction_id = interaction_id
	device.role = role
	device.enabled = false
	device.reward_fits = can_fit
	add_child(device)
	device.global_transform = _anchor(marker_id).global_transform
	_devices[interaction_id] = device
	return device


func _install_diagnostic_devices() -> void:
	if _anchor(&"ColdReadoutA") == null or _anchor(&"ColdReadoutB") == null:
		return
	_diagnostic = DataRegistry.get_definition(MissionDefinition.CATEGORY, DIAGNOSTIC_ID) as MissionDefinition
	if _diagnostic == null:
		push_error("Definição de Linhas Frias ausente.")
		return
	var readout := _install_device(READOUT_ID, &"ColdReadoutA", DEVICE.Role.READOUT)
	readout.interaction_performed.connect(_start_diagnostic)
	_install_device(ARCHIVE_ID, &"ColdReadoutB", DEVICE.Role.ARCHIVE, _reward_fits.bind(_diagnostic))


func _install_security_trigger() -> void:
	var trigger := MissionTrigger.new()
	trigger.name = "AuroraSecurityTrigger"
	trigger.area_id = &"aurora_sector_security"
	var volume := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 2.4
	cylinder.height = 3.0
	volume.shape = cylinder
	volume.position.y = 1.0
	trigger.add_child(volume)
	add_child(trigger)
	trigger.global_transform = _anchor(&"SecurityTrigger").global_transform


func _install_encounter_marker(marker_id: StringName, spawn_group: StringName) -> void:
	var marker := EncounterMarker.new()
	marker.name = marker_id
	marker.group_id = spawn_group
	encounter.add_child(marker)
	marker.global_transform = _anchor(marker_id).global_transform


func _anchor(id: StringName) -> Marker3D:
	return _world.call(&"get_anchor", id) as Marker3D


func _start_from_reactor(_player: Node) -> void:
	if record.cleared or record.claimed or mission_runner.is_running():
		return
	_start_mission(_mission)
	# O Interactable emite seu evento depois de iniciar a missão. O mesmo toque
	# liga o reator, mas o encontro só começa ao entrar na sala seguinte.


func _start_diagnostic(_player: Node) -> void:
	if _diagnostic != null and record.claimed and not record.diagnostic_read and not mission_runner.is_running():
		_start_mission(_diagnostic)


func _start_mission(definition: MissionDefinition) -> void:
	_active_mission = definition.id
	mission_runner.mission_id = definition.id
	mission_runner.mission_override = definition
	mission_runner.start()


func _resume_claim_if_pending() -> void:
	var original: MissionDefinition
	if record.cleared and not record.claimed:
		original = _mission
	elif _diagnostic != null and record.claimed and record.diagnostic_read and not record.diagnostic_claimed:
		original = _diagnostic
	if original == null:
		return
	var resume := original.duplicate() as MissionDefinition
	var last := original.get_objective(original.get_objective_count() - 1)
	var only_claim: Array[ObjectiveDefinition] = [last]
	resume.objectives = only_claim
	_start_mission(resume)


func _on_objective_completed(_index: int, objective: ObjectiveDefinition) -> void:
	if objective.type == ObjectiveDefinition.Type.KILL_COUNT:
		record.cleared = true
		security_cleared.emit()
		_keep_checkpoint()
	elif objective.target_id == REACTOR_ID or objective.target_id == READOUT_ID:
		var device := get_device(objective.target_id) as DEVICE
		device.enabled = false
		device.set_completed(true)
		if objective.target_id == REACTOR_ID:
			_set_reactor_powered(true)
			AudioManager.play_cue(AudioCueLibrary.AURORA_REACTOR_ENGAGE, device.global_position)
		else:
			AudioManager.play_cue(AudioCueLibrary.AURORA_READOUT_CONFIRM, device.global_position)
			record.diagnostic_read = true
			_keep_checkpoint()


func _keep_checkpoint() -> void:
	# Liberar espaço ou voltar à superfície não elimina a leitura ou a vitória.
	if use_save_manager and SaveManager.get_active_slot() > 0:
		SaveManager.save_active_slot()
	else:
		_remember_unsaved_progress()


func _on_mission_state_changed(state: MissionRunner.State) -> void:
	if state == MissionRunner.State.COMPLETED:
		# MissionRunner publica o resultado logo depois deste sinal. PlayerData
		# salva o marco e os prêmios como parte do mesmo perfil.
		if _active_mission == DIAGNOSTIC_ID:
			record.diagnostic_claimed = true
			record.diagnostic_read = true
		else:
			record.claimed = true
			record.cleared = true
		_remember_unsaved_progress()
		_reset_devices_to_saved_state()
	elif state == MissionRunner.State.FAILED:
		_reset_devices_to_saved_state()


func _reset_devices_to_saved_state() -> void:
	for id: StringName in [REACTOR_ID, CACHE_ID]:
		var device := get_device(id) as DEVICE
		device.enabled = id == REACTOR_ID and not record.cleared
		device.set_completed(record.claimed if id == CACHE_ID else record.cleared)
	var readout := get_device(READOUT_ID) as DEVICE
	if readout != null:
		readout.enabled = record.claimed and not record.diagnostic_read
		readout.set_completed(record.diagnostic_read)
	var archive := get_device(ARCHIVE_ID) as DEVICE
	if archive != null:
		archive.enabled = false
		archive.set_completed(record.diagnostic_claimed)
	_set_reactor_powered(record.cleared)


func _reward_fits(definition: MissionDefinition) -> bool:
	var required: Dictionary = {}
	for id: StringName in definition.reward_items:
		required[id] = int(required.get(id, 0)) + 1
	var inventory := PlayerData.inventory
	var additional_entries := 0
	for id: StringName in required:
		var count: int = required[id]
		if inventory.get_addable_amount(id, count) < count:
			return false
		if inventory.get_amount(id) == 0:
			additional_entries += 1
	return additional_entries == 0 or inventory.get_entry_count() + additional_entries <= inventory.capacity


func _on_inventory_changed(_id: StringName, _amount: int) -> void:
	_refresh_chest()


func _refresh_chest() -> void:
	for id: StringName in [CACHE_ID, ARCHIVE_ID]:
		var device := get_device(id) as DEVICE
		if device != null:
			device.refresh()


## Sessão sem slot: manter o aporte nesta execução sem escrever um save
## ilegível. PlayerData e a data de criação identificam o perfil; qualquer
## restauração/reset invalida o cache, mesmo se o componente já saiu da cena.
func _remember_unsaved_progress() -> void:
	if not use_save_manager or SaveManager.get_active_slot() > 0:
		return
	_checkpoint_session(true).progress = record.capture_state()


func _restore_unsaved_progress() -> void:
	if SaveManager.get_active_slot() > 0:
		return
	var session := _checkpoint_session(false)
	if session != null:
		record.restore_state(session.progress, record.get_section_version())


func _on_slot_loaded(_slot: int, success: bool) -> void:
	if not success or mission_runner == null:
		return
	mission_runner.abandon()
	_reset_devices_to_saved_state()
	_resume_claim_if_pending()
