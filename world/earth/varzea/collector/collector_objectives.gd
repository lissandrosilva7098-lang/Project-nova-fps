extends Node3D
## Encadeia as salas reais, o encontro do poço e o prêmio persistente.
## O fluxo padrão de missões e PlayerData continuam donos de HUD e recompensas.

const DEVICE := preload("res://world/earth/varzea/collector/collector_device.gd")
const RECORD := preload("res://world/earth/varzea/collector/collector_progress.gd")
const MISSION_ID := &"collector_calibration"
const SESSION_STATE := &"collector_calibration_unsaved"
const INTAKE_ID := &"collector_intake"
const MACHINERY_ID := &"collector_machinery"
const CHEST_ID := &"collector_reward"
const REQUIRED_ANCHORS := [&"RelayIntake", &"RelayMachinery", &"Finale", &"RewardChest", &"EnemyFinaleA", &"EnemyFinaleB"]
const COMBAT_OBJECTIVE_INDEX := 3

## Quando a arquitetura fornece o Guardião verificado, ele ocupa a baliza A.
## Sem ele, a segunda vigia é um Óculo real do catálogo já existente.
@export var guardian_scene: PackedScene
@export var guardian_enemy_id: StringName = &"terra_coletor_guardiao"
@export var use_save_manager := true

var record := RECORD.new()
var mission_runner: EarthMissionRunner
var encounter: EncounterSpawner
var _world: Node3D
var _mission: MissionDefinition
var _devices: Dictionary = {}
var _registered := false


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
		push_error("Poço de Calibração exige um WorldRoot com âncoras.")
		return
	for id: StringName in REQUIRED_ANCHORS:
		if _anchor(id) == null:
			push_error("Âncora obrigatória do Poço ausente: %s" % id)
			return
	var registered := DataRegistry.get_definition(MissionDefinition.CATEGORY, MISSION_ID) as MissionDefinition
	if registered == null:
		push_error("Definição do Poço de Calibração ausente.")
		return
	_mission = _prepare_encounter(registered)
	if use_save_manager:
		SaveManager.register_section(record)
		_registered = true
		SaveManager.slot_loaded.connect(_on_slot_loaded)
		_restore_unsaved_progress()
	var intake := _install_device(INTAKE_ID, &"RelayIntake", DEVICE.Role.INTAKE)
	intake.interaction_performed.connect(_start_from_intake)
	_install_device(MACHINERY_ID, &"RelayMachinery", DEVICE.Role.MACHINERY)
	_install_device(CHEST_ID, &"RewardChest", DEVICE.Role.CHEST)
	_install_finale_trigger()
	encounter = EncounterSpawner.new()
	encounter.name = "CollectorEncounter"
	encounter.spawn_interval_seconds = 0.35
	encounter.min_player_distance = 3.0
	add_child(encounter)
	_install_encounter_marker(&"EnemyFinaleA", &"collector_guard")
	_install_encounter_marker(&"EnemyFinaleB", &"collector_sentry")
	mission_runner = EarthMissionRunner.new()
	mission_runner.name = "CollectorMission"
	mission_runner.auto_start = false
	mission_runner.return_delay_seconds = 0.0
	mission_runner.encounter_spawner_path = ^"../CollectorEncounter"
	mission_runner.scope_path = ^".."
	mission_runner.objective_completed.connect(_on_objective_completed)
	mission_runner.state_changed.connect(_on_mission_state_changed)
	add_child(mission_runner)
	PlayerData.inventory.item_added.connect(_on_inventory_changed)
	PlayerData.inventory.item_removed.connect(_on_inventory_changed)
	PlayerData.inventory.cleared.connect(_refresh_chest)
	_reset_devices_to_saved_state()
	_resume_claim_if_pending()
	if ActivityLaunch.selected_id() == MISSION_ID and not record.cleared and not record.claimed:
		# Same interaction as the physical route; this starts the runner and
		# completes its intake objective exactly once.
		intake.interact((_world as WorldRoot).player if _world is WorldRoot else null)


func _prepare_encounter(definition: MissionDefinition) -> MissionDefinition:
	if guardian_scene == null or guardian_scene.resource_path.is_empty() or not DataRegistry.has_definition(EnemyDefinition.CATEGORY, guardian_enemy_id):
		return definition
	# Trabalha em cópias: outros mundos e slots compartilham o catálogo global.
	var configured := definition.duplicate() as MissionDefinition
	var objectives: Array[ObjectiveDefinition] = definition.objectives.duplicate()
	var fight := (objectives[COMBAT_OBJECTIVE_INDEX] as ObjectiveDefinition).duplicate() as ObjectiveDefinition
	var waves: Array[WaveDefinition] = fight.waves.duplicate()
	var guardian := (waves[0] as WaveDefinition).duplicate() as WaveDefinition
	guardian.scene_path = guardian_scene.resource_path
	guardian.enemy_id = guardian_enemy_id
	guardian.elite = true
	waves[0] = guardian
	fight.waves = waves
	objectives[COMBAT_OBJECTIVE_INDEX] = fight
	configured.objectives = objectives
	return configured


func _install_device(interaction_id: StringName, marker_id: StringName, role: DEVICE.Role) -> Interactable:
	var device := DEVICE.new()
	device.name = marker_id
	device.interaction_id = interaction_id
	device.role = role
	device.enabled = false
	if role == DEVICE.Role.CHEST:
		device.reward_fits = _reward_fits
	add_child(device)
	device.global_transform = _anchor(marker_id).global_transform
	_devices[interaction_id] = device
	return device


func _install_finale_trigger() -> void:
	var trigger := MissionTrigger.new()
	trigger.name = "CollectorFinaleTrigger"
	trigger.area_id = &"collector_finale"
	var volume := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 3.2
	cylinder.height = 3.0
	volume.shape = cylinder
	volume.position.y = 1.0
	trigger.add_child(volume)
	add_child(trigger)
	trigger.global_transform = _anchor(&"Finale").global_transform


func _install_encounter_marker(marker_id: StringName, spawn_group: StringName) -> void:
	var marker := EncounterMarker.new()
	marker.name = marker_id
	marker.group_id = spawn_group
	encounter.add_child(marker)
	marker.global_transform = _anchor(marker_id).global_transform


func _anchor(id: StringName) -> Marker3D:
	return _world.call(&"get_anchor", id) as Marker3D


func _start_from_intake(_player: Node) -> void:
	if record.cleared or record.claimed or mission_runner.is_running():
		return
	mission_runner.mission_override = _mission
	mission_runner.start()
	# O Interactable emite o evento depois deste callback, concluindo a
	# admissão nesse mesmo acionamento; a máquina fica em outra sala.


func _resume_claim_if_pending() -> void:
	if not record.cleared or record.claimed:
		return
	var resume := _mission.duplicate() as MissionDefinition
	var last := _mission.get_objective(_mission.get_objective_count() - 1)
	var only_claim: Array[ObjectiveDefinition] = [last]
	resume.objectives = only_claim
	mission_runner.mission_override = resume
	mission_runner.start()


func _on_objective_completed(_index: int, objective: ObjectiveDefinition) -> void:
	if objective.type == ObjectiveDefinition.Type.KILL_COUNT:
		record.cleared = true
		# Se o jogador precisar liberar espaço na superfície, não perde a luta.
		if use_save_manager and SaveManager.get_active_slot() > 0:
			SaveManager.save_active_slot()
		else:
			_remember_unsaved_progress()
	elif objective.target_id == INTAKE_ID or objective.target_id == MACHINERY_ID:
		var device := get_device(objective.target_id) as DEVICE
		device.enabled = false
		device.set_completed(true)


func _on_mission_state_changed(state: MissionRunner.State) -> void:
	if state == MissionRunner.State.COMPLETED:
		# MissionRunner emite mission_completed após este sinal. PlayerData
		# salva este marco no mesmo arquivo em que credita saque e XP.
		record.claimed = true
		record.cleared = true
		_remember_unsaved_progress()
		_reset_devices_to_saved_state()
	elif state == MissionRunner.State.FAILED:
		_reset_devices_to_saved_state()


func _reset_devices_to_saved_state() -> void:
	for id: StringName in [INTAKE_ID, MACHINERY_ID, CHEST_ID]:
		var device := get_device(id) as DEVICE
		device.enabled = id == INTAKE_ID and not record.cleared
		device.set_completed(record.claimed if id == CHEST_ID else record.cleared)


func _reward_fits() -> bool:
	var required: Dictionary = {}
	for id: StringName in _mission.reward_items:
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
	var chest := get_device(CHEST_ID) as DEVICE
	if chest != null:
		chest.refresh()


## Sessão sem slot: manter o aporte nesta execução sem escrever um save
## ilegível. PlayerData e a data de criação identificam o perfil; qualquer
## restauração/reset invalida o cache, mesmo se o componente já saiu da cena.
func _remember_unsaved_progress() -> void:
	if not use_save_manager or SaveManager.get_active_slot() > 0:
		return
	var discard := Callable(PlayerData, &"remove_meta").bind(SESSION_STATE)
	if not PlayerData.data_restored.is_connected(discard):
		PlayerData.data_restored.connect(discard, CONNECT_ONE_SHOT)
	PlayerData.set_meta(SESSION_STATE, {"profile_created": GameManager.profile.created_at_unix,
		"progress": record.capture_state()})


func _restore_unsaved_progress() -> void:
	if SaveManager.get_active_slot() > 0:
		return
	var snapshot: Variant = PlayerData.get_meta(SESSION_STATE, {})
	if snapshot is not Dictionary or snapshot.get("profile_created", -1) != GameManager.profile.created_at_unix:
		return
	var progress: Variant = snapshot.get("progress", {})
	if progress is Dictionary:
		record.restore_state(progress, record.get_section_version())


func _on_slot_loaded(_slot: int, success: bool) -> void:
	if not success or mission_runner == null:
		return
	mission_runner.abandon()
	_reset_devices_to_saved_state()
	_resume_claim_if_pending()
