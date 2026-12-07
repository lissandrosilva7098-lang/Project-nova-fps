extends WorldRoot
const LAYOUT := preload("res://world/missions/kenney_lookout/lookout_layout.gd")
const ID := &"assault_kenney_lookout"
const BRIDGE_DEFENSE := &"lookout_transmission"
const PLATFORM := Vector3(0, LAYOUT.ELEVATED, -14.72)

var layout: LAYOUT
var mission_runner: EarthMissionRunner
var encounter: EncounterSpawner
var _devices: Node3D
var _defense_ring: Node3D


func _ready() -> void:
	layout = LAYOUT.new()
	layout.name = &"Vigilia"
	add_child(layout)
	layout.build()
	_devices = Node3D.new()
	_devices.name = &"RotinaDeEvacuacao"
	add_child(_devices)
	_spawn(&"lookout_dock", Vector3(0, 0.06, 6.34), true)
	_spawn(&"lookout_balcony_checkpoint", Vector3(0, LAYOUT.ELEVATED + 0.06, -7.15))
	_terminal(&"lookout_lifesupport", "Ler prontuário da tripulação",
		"REGISTRO  /  EMERGÊNCIA", Vector3(-15.91, 0, -4.62))
	_terminal(&"lookout_probe", "Analisar cápsula mineral",
		"TRIAGEM  /  CAIXA RECOLHIDA", Vector3(18.80, 0, -4.17))
	_terminal(&"lookout_extract", "Encerrar resgate e voltar",
		"EXTRAÇÃO  /  LIMIAR", Vector3(0, LAYOUT.ELEVATED, -29.97))
	_trigger(&"lookout_bridge", Vector3(0, LAYOUT.ELEVATED + 0.95, -10.82), 9.68, 1.7)
	_trigger(BRIDGE_DEFENSE, PLATFORM + Vector3.UP, 5.96, 5.96, true)
	_defense_ring = Node3D.new()
	_defense_ring.name = &"CírculoDeEnlace"
	_defense_ring.visible = false
	_devices.add_child(_defense_ring)
	layout.navigation_ring(_defense_ring, PLATFORM + Vector3.UP * 0.06)
	super()
	_mission()


func _mission() -> void:
	encounter = EncounterSpawner.new()
	encounter.name = &"LookoutThreats"
	encounter.min_player_distance = 4.85
	add_child(encounter)
	for point: Vector3 in [
		Vector3(-4.20, LAYOUT.ELEVATED + 0.08, -19.55),
		Vector3(4.21, LAYOUT.ELEVATED + 0.08, -19.55),
		Vector3(-3.76, LAYOUT.ELEVATED + 0.08, -17.69),
	]:
		var slot := EncounterMarker.new()
		slot.group_id = &"lookout_bridge"
		slot.position = point
		encounter.add_child(slot)
	mission_runner = EarthMissionRunner.new()
	mission_runner.name = &"MissionRunner"
	mission_runner.scope_path = ^".."
	mission_runner.encounter_spawner_path = ^"../LookoutThreats"
	mission_runner.mission_id = ID
	mission_runner.start_delay_seconds = 0.65
	mission_runner.return_delay_seconds = 8.0
	mission_runner.objective_started.connect(_stage)
	add_child(mission_runner)
	MissionScore.mount(self, self, ID)


func _stage(index: int, _objective: ObjectiveDefinition) -> void:
	if index >= 2:
		layout.open_bridge()
	_defense_ring.visible = index == 3


func _spawn(id: StringName, at: Vector3, first: bool = false) -> void:
	var marker := SpawnPoint.new()
	marker.position = at
	marker.name = id
	marker.spawn_id = id
	marker.is_default = first
	add_child(marker)


func _terminal(id: StringName, prompt: String, title: String, at: Vector3) -> void:
	var interface := Interactable.new()
	interface.name = id
	interface.position = at + Vector3.UP
	interface.interaction_id = id
	interface.prompt_text = prompt
	interface.enabled = false
	interface.kind = Interactable.KIND_TERMINAL
	_devices.add_child(interface)
	LAYOUT._add_shape(interface, Vector3(0, 0, 0.30), Vector3(2.1, 1.67, 1.6))
	layout.kit.fit(_devices, &"computer-system", at, Vector3(1.43, 1.05, 0.78))
	layout.kit.flush()
	layout._box_collider(_devices, at + Vector3.UP * 0.43, Vector3(1.25, 0.90, 0.69))
	LAYOUT._label(_devices, title, at + Vector3(0, 1.58, 0.34), LAYOUT.CYAN, 0.0047)
	var status := layout.project_box(interface, Vector3(0, 0.08, 0.40),
		Vector3(0.58, 0.042, 0.054), "fire")
	interface.availability_changed.connect(func(active: bool) -> void:
		status.material_override = layout.paint("blue" if active else "fire"))
	interface.interaction_performed.connect(func(_body: Node) -> void: interface.enabled = false)
	_beacon(id, at + Vector3(0, 0.10, 0.60))


func _trigger(id: StringName, position_at: Vector3, width: float, depth: float, circular := false) -> void:
	var sensor := MissionTrigger.new()
	sensor.name = id
	sensor.position = position_at
	sensor.area_id = id
	_devices.add_child(sensor)
	if circular:
		var boundary := CollisionShape3D.new()
		var circle := CylinderShape3D.new()
		circle.radius = width * 0.5
		circle.height = 2.0
		boundary.shape = circle
		sensor.add_child(boundary)
	else:
		LAYOUT._add_shape(sensor, Vector3.ZERO, Vector3(width, 2.0, depth))
	_beacon(id, position_at + Vector3.DOWN * 0.84)


func _beacon(id: StringName, at: Vector3) -> void:
	var indicator := ObjectiveBeacon.new()
	indicator.beacon_id = id
	indicator.position = at
	indicator.beam_color = LAYOUT.CYAN
	_devices.add_child(indicator)
