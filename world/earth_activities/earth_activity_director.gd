class_name EarthActivityDirector
extends Node3D
## Conecta os sistemas já usados em Zênite às atividades físicas da Terra.

const TERMINAL: PackedScene = preload("res://world/interaction/mission_terminal.tscn")
const DEFENSE_RADIUS := 8.0
const CYAN := Color("#9ae8f4")
const AMBER := Color("#ffcc86")
const COBALTO_STATION := preload("res://world/earth_activities/cobalto_station.gd")
const DEVICE_DATA := [
	[&"earth_scan_lab", &"lab_terminal", "Investigar os registros", "ARQUIVO DE PESQUISA", false],
	[&"earth_recover_case", &"objective_recover", "Recolher caixa", "EQUIPAMENTO DA EXPEDIÇÃO", true],
	[&"earth_search_tag", &"objective_find", "Recolher o transponder", "TRANSPONDER DA EXPEDIÇÃO", true],
]

## Testes podem validar em memória, sem registrar a sua cópia no slot global.
@export var use_save_manager := true
var mission_runner: EarthMissionRunner
var mission_spawner: EncounterSpawner
var record := EarthActivitySave.new()
var _world: Node3D
var _active: EarthActivityDefinition
var _starts: Dictionary = {}
var _devices: Dictionary = {}
var _relay: EarthRelayTarget
var _relay_switch: Interactable
var _defense_ring: MeshInstance3D
var _registered := false


func _ready() -> void:
	_install.call_deferred()


func _exit_tree() -> void:
	if _registered:
		SaveManager.unregister_section(EarthActivitySave.SECTION_ID)


func _install() -> void:
	if not is_inside_tree():
		return
	_world = get_parent() as Node3D
	if _world == null or not _world.has_method(&"get_anchor"):
		push_error("EarthActivityDirector requer um mundo com get_anchor().")
		return
	if use_save_manager:
		SaveManager.register_section(record)
		_registered = true
		SaveManager.slot_loaded.connect(_on_slot_loaded)
	# Preserve in-memory one-time records even when Android cannot write the slot.
	# The elevator only restores its session snapshot at the matching return point.
	var arrival: StringName = SceneManager.get_scene_param(&"spawn_id", &"")
	var snapshot_key: StringName = &"collector_earth_claims" if arrival == &"varzea_collector_return" \
		else (&"aurora_earth_claims" if arrival == &"aurora_surface_return" else &"")
	if snapshot_key != &"":
		var snapshot: Variant = SceneManager.get_scene_param(snapshot_key, {})
		if snapshot is Dictionary:
			var transient := EarthActivitySave.new()
			transient.restore_state(snapshot, transient.get_section_version())
			for claimed: String in transient.capture_state().get("claimed", []):
				record.claim(StringName(claimed))
	mission_spawner = EncounterSpawner.new()
	mission_spawner.name = "EarthEncounterSpawner"
	mission_spawner.min_player_distance = 7.0
	add_child(mission_spawner)
	_install_encounter_markers()
	_install_defense()
	_install_relay()
	for entry: Array in DEVICE_DATA:
		_install_device(entry)
	_install_cobalto_stations()
	# Compartilha runner, HUD e recompensas existentes; apenas uma missão ativa.
	mission_runner = EarthMissionRunner.new()
	mission_runner.auto_start = false
	mission_runner.return_delay_seconds = 0.0
	mission_runner.encounter_spawner_path = ^"../EarthEncounterSpawner"
	mission_runner.state_changed.connect(_on_mission_state)
	mission_runner.objective_started.connect(_on_objective_started)
	mission_runner.objective_completed.connect(_on_objective_completed)
	add_child(mission_runner)
	for definition: GameDefinition in DataRegistry.get_all(MissionDefinition.CATEGORY):
		var activity := definition as EarthActivityDefinition
		if activity != null:
			_install_start(activity)
	_refresh_starts()
	var selected := ActivityLaunch.selected_id()
	if _starts.has(selected):
		var activity := _starts[selected]["def"] as EarthActivityDefinition
		if not activity.cache_pickup:
			_start((_world as WorldRoot).player if _world is WorldRoot else null, activity)


func _install_start(activity: EarthActivityDefinition) -> void:
	var anchor := _anchor(activity.terminal_anchor)
	if anchor == null:
		push_error("Atividade %s sem âncora: %s" % [activity.id, activity.terminal_anchor])
		return
	var trigger_id := StringName("earth_start_%s" % activity.terminal_anchor)
	if activity.cache_pickup:
		trigger_id = &"earth_cache_open"
	var terminal := _make_interactable(anchor, trigger_id, "Iniciar: %s" % activity.display_name, activity.cache_pickup)
	terminal.interaction_performed.connect(_start.bind(activity))
	var prefix := "CAMPANHA" if activity.campaign else ("ACHADO" if activity.cache_pickup else "PATRULHA")
	var rewards: Dictionary = {}
	for id: StringName in activity.reward_items:
		rewards[id] = int(rewards.get(id, 0)) + 1
	var reward_names := PackedStringArray()
	for id: StringName in rewards:
		var item := PlayerData.catalog.get_item(id)
		var title := item.display_name if item != null else String(id)
		reward_names.append("%d× %s" % [rewards[id], title] if rewards[id] > 1 else title)
	var reward := "%d XP" % activity.reward_xp
	if not reward_names.is_empty():
		reward += " · %s" % ", ".join(reward_names)
	var label := _label(terminal, activity.display_name.to_upper(),
		"%s  /  NÍVEL SUGERIDO %d\n%s\n%s" % [prefix, activity.recommended_level, activity.description, reward],
		AMBER if activity.campaign else CYAN, not activity.cache_pickup)
	_starts[activity.id] = {"def": activity, "terminal": terminal, "label": label, "details": label.text}


func _install_device(entry: Array) -> void:
	var anchor := _anchor(entry[1])
	if anchor == null:
		push_error("Objetivo terrestre sem âncora: %s" % entry[1])
		return
	var device := _make_interactable(anchor, entry[0], entry[2], entry[4])
	var marker := _label(device, entry[3], "", CYAN, not bool(entry[4]))
	marker.hide()
	device.enabled = false
	device.availability_changed.connect(func(available: bool) -> void:
		marker.visible = available
		# Um cache fechado não é um marcador visível atravessando paredes.
		if bool(entry[4]):
			device.visible = available
	)
	if bool(entry[4]):
		device.hide()
	_devices[entry[0]] = device


func _install_cobalto_stations() -> void:
	for entry: Array in [
		[&"cobalto_sensor", &"earth_cobalto_sensor", COBALTO_STATION.Mode.SENSOR],
		[&"cobalto_recorder", &"earth_cobalto_recorder", COBALTO_STATION.Mode.RECORDER],
		[&"cobalto_uplink", &"earth_cobalto_uplink", COBALTO_STATION.Mode.UPLINK],
	]:
		var marker := _anchor(entry[0])
		if marker == null:
			push_error("Dispositivo de Cobalto sem âncora: %s" % entry[0])
			continue
		var station := COBALTO_STATION.new()
		station.mode = entry[2]
		station.name = entry[0]
		station.interaction_id = entry[1]
		station.position = to_local(marker.global_position)
		add_child(station)
		_devices[entry[1]] = station


func _install_defense() -> void:
	var anchor := _anchor(&"defense_zone", &"defend")
	if anchor == null:
		return
	var trigger := MissionTrigger.new()
	trigger.area_id = &"earth_defense_zone"
	var hitbox := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = DEFENSE_RADIUS
	cylinder.height = 6.0
	hitbox.shape = cylinder
	hitbox.position.y = 1.0
	trigger.add_child(hitbox)
	trigger.position = to_local(anchor.global_position)
	add_child(trigger)
	_defense_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.outer_radius = DEFENSE_RADIUS
	torus.inner_radius = DEFENSE_RADIUS - 0.13
	torus.rings = 40
	torus.ring_segments = 6
	_defense_ring.mesh = torus
	_defense_ring.material_override = _surface(Color("#4ec2e4"), true)
	_defense_ring.position.y = 0.16
	_defense_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_defense_ring.hide()
	trigger.add_child(_defense_ring)


func _install_relay() -> void:
	var anchor := _anchor(&"relay_target", &"destroy")
	if anchor == null:
		return
	_relay = EarthRelayTarget.new()
	var target_position := anchor.global_position
	if anchor == _anchor(&"destroy"):
		target_position = _ground_point(target_position + Vector3(5, 0, -6))
	_relay.position = to_local(target_position)
	add_child(_relay)
	_relay_switch = Interactable.new()
	_relay_switch.interaction_id = &"earth_relay_destroyed"
	_relay_switch.set_meta(&"objective_navigation_proxy", _relay)
	_relay_switch.enabled = false
	_relay_switch.hide()
	add_child(_relay_switch)
	_relay.destroyed.connect(func() -> void:
		# Defesa da missão contra retentativas ou danos fora da atividade.
		if _relay_switch.is_available():
			_relay_switch.interact(null)
	)
	var label := _label(_relay, "REPETIDOR HOSTIL", "Núcleo do transmissor", AMBER, false)
	label.hide()
	_relay_switch.availability_changed.connect(func(available: bool) -> void:
		_relay.set_armed(available)
		label.visible = available
	)


func _install_encounter_markers() -> void:
	for group: Array in [[&"clear_flanks", &"eliminate", &"forest_patrol"],
			[&"defense_flanks", &"defense_zone", &"defend"],
			[&"campaign_flanks", &"campaign_combat", &"outpost_patrol"]]:
		var anchor := _anchor(group[1], group[2])
		if anchor == null:
			continue
		for offset: Vector3 in [Vector3(-9, 0, -7), Vector3(10, 0, -5), Vector3(-5, 0, 10), Vector3(7, 0, 10)]:
			var marker := EncounterMarker.new()
			marker.group_id = group[0]
			marker.position = mission_spawner.to_local(_ground_point(anchor.global_position + offset, 0.18))
			mission_spawner.add_child(marker)


func _make_interactable(anchor: Marker3D, id: StringName, prompt: String, small: bool) -> Interactable:
	var endpoint: Interactable
	if small:
		endpoint = Interactable.new()
		endpoint.kind = Interactable.KIND_PICKUP
		var crate := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.75, 0.41, 0.55)
		crate.mesh = box
		crate.material_override = _surface(Color("#485464"), false)
		crate.position.y = 0.20
		endpoint.add_child(crate)
		var latch := MeshInstance3D.new()
		var latch_box := BoxMesh.new()
		latch_box.size = Vector3(0.27, 0.09, 0.08)
		latch.mesh = latch_box
		latch.material_override = _surface(CYAN, true)
		latch.position = Vector3(0, 0.28, 0.27)
		endpoint.add_child(latch)
		var pickup := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 1.6
		pickup.shape = sphere
		endpoint.add_child(pickup)
	else:
		endpoint = TERMINAL.instantiate() as Interactable
	endpoint.interaction_id = id
	endpoint.prompt_text = prompt if id != &"earth_cache_open" else "Abrir esconderijo"
	# Os terminais são explícitos; andar perto não aceita uma missão.
	endpoint.single_use = false
	endpoint.proximity_activation_seconds = 0.0
	endpoint.position = to_local(anchor.global_position)
	endpoint.rotation.y = anchor.global_rotation.y - global_rotation.y
	add_child(endpoint)
	return endpoint


func _label(parent: Node3D, title: String, details: String, color: Color, tall: bool) -> Label3D:
	var label := Label3D.new()
	label.text = title if details.is_empty() else "%s\n%s" % [title, details]
	label.position.y = 2.30 if tall else 0.83
	label.font_size = 38 if tall else 32
	label.outline_size = 9
	label.pixel_size = 0.0044 if tall else 0.004
	label.modulate = color
	label.outline_modulate = Color("#0b1521")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 13.0 if tall else 6.5
	parent.add_child(label)
	return label


static func _surface(color: Color, emissive: bool) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = 0.6
	result.roughness = 0.42
	result.emission_enabled = emissive
	if emissive:
		result.emission = color
	return result


func _anchor(id: StringName, alternative: StringName = &"") -> Marker3D:
	var anchor := _world.call(&"get_anchor", id) as Marker3D
	if anchor == null and alternative != &"":
		return _world.call(&"get_anchor", alternative) as Marker3D
	return anchor


func _ground_point(point: Vector3, clearance: float = 0.0) -> Vector3:
	if _world.has_method(&"surface_point"):
		return _world.call(&"surface_point", Vector2(point.x, point.z), clearance) as Vector3
	return point + Vector3.UP * clearance


func _start(_player: Node, activity: EarthActivityDefinition) -> void:
	if mission_runner.is_running() or (activity.one_time and record.has_claimed(activity.id)):
		return
	if activity.cache_pickup and not _can_collect_cache(activity.reward_items):
		var marker := _starts[activity.id]["label"] as Label3D
		marker.text = "%s\nLIBERE ESPAÇO NO INVENTÁRIO" % activity.display_name.to_upper()
		return
	_active = activity
	mission_runner.mission_id = activity.id
	mission_runner.mission_override = activity
	if not mission_runner.start():
		_active = null


## Um achado único não some se a pilha estiver cheia. O jogador pode voltar depois.
func _can_collect_cache(items: Array[StringName]) -> bool:
	var required: Dictionary = {}
	for item: StringName in items:
		required[item] = int(required.get(item, 0)) + 1
	var inventory: Inventory = PlayerData.inventory
	var new_entries := 0
	for item: StringName in required:
		var amount: int = required[item]
		if inventory.get_addable_amount(item, amount) < amount:
			return false
		if inventory.get_amount(item) == 0:
			new_entries += 1
	return inventory.get_entry_count() + new_entries <= inventory.capacity or new_entries == 0


func _on_mission_state(state: MissionRunner.State) -> void:
	if state == MissionRunner.State.RUNNING:
		_refresh_starts()
		return
	if state == MissionRunner.State.COMPLETED and _active != null and _active.one_time:
		# MissionRunner publica o sinal de recompensa logo depois da mudança de
		# estado. PlayerData grava inventário, XP e este registro no mesmo save.
		record.claim(_active.id)
	for device: Interactable in _devices.values():
		device.enabled = false
	if _relay_switch != null:
		_relay_switch.enabled = false
	if _defense_ring != null:
		_defense_ring.hide()
	_active = null
	_refresh_starts()


func _on_objective_started(_index: int, objective: ObjectiveDefinition) -> void:
	if _defense_ring != null:
		_defense_ring.visible = objective.type == ObjectiveDefinition.Type.DEFEND


func _on_objective_completed(_index: int, objective: ObjectiveDefinition) -> void:
	if objective.type == ObjectiveDefinition.Type.INTERACT and _devices.has(objective.target_id):
		(_devices[objective.target_id] as Interactable).enabled = false


func _refresh_starts() -> void:
	for activity_id: StringName in _starts:
		var result: Dictionary = _starts[activity_id]
		var activity := result["def"] as EarthActivityDefinition
		var terminal := result["terminal"] as Interactable
		var claimed := activity.one_time and record.has_claimed(activity_id)
		var running := mission_runner != null and mission_runner.is_running()
		terminal.enabled = not running and not claimed
		var label := result["label"] as Label3D
		label.text = "%s\nCONCLUÍDA" % activity.display_name.to_upper() if claimed else String(result["details"])
		if activity.cache_pickup:
			terminal.visible = not claimed
			label.visible = not running and not claimed
		else:
			label.visible = not running


func _on_slot_loaded(_slot: int, success: bool) -> void:
	if success:
		if mission_runner.is_running():
			mission_runner.abandon()
		_refresh_starts()
