extends WorldRoot
## Dedicated Quaternius facility, playable only as the registered campaign map.
const ID := &"megakit_grid"
const Architecture := preload("res://world/missions/megakit_grid/grid_architecture.gd")
const ArenaEncounters := preload("res://world/missions/megakit_grid/encounters.gd")

var architecture: Architecture
var mission_runner: EarthMissionRunner
var encounter: EncounterSpawner
var _devices: Node3D


func _ready() -> void:
	architecture = Architecture.new()
	architecture.name = &"Rede_Meridiana"
	add_child(architecture)
	architecture.build()
	_devices = Node3D.new()
	_devices.name = &"Perifericos"
	add_child(_devices)
	_terminal(&"grid_start", "Liberar distribuição", "ATIVAR DISTRIBUIÇÃO",
		Vector3(-2.16, 0, -4.16), 0)
	_terminal(&"grid_coolant", "Reativar arrefecimento", "RAMAL 03  /  ARREFECIMENTO",
		Vector3(-19.6, 0, -19.85), 1)
	_terminal(&"grid_switching", "Rearmar subestação", "RAMAL 04  /  SUBESTAÇÃO",
		Vector3(19.6, 0, -19.85), 2)
	_terminal(&"grid_extract", "Transmitir leitura", "ENLACE  /  TRANSMITIR LEITURA",
		Vector3(0, 0, -57.6), 3)
	_trigger(&"grid_distribution", Vector3(0, 0.95, -10.0), Vector3(17.5, 1.9, 2.05))
	_spawn(&"grid_entry", Vector3(0, 0.06, 2.5), true)
	_spawn(&"grid_transfer_cp", Vector3(0, 0.06, -10.2))
	_spawn(&"grid_reactor_cp", Vector3(0, 0.06, -23.55))
	architecture.flush()
	super()
	var slots := {
		ArenaEncounters.GATE: [Vector3(-4.0, 0.08, -16.5), Vector3(4.0, 0.08, -18.0)],
		ArenaEncounters.FLANK: [Vector3(-7.0, 0.08, -22.0), Vector3(7.0, 0.08, -21.0)],
		ArenaEncounters.CORE: [Vector3(-7.2, 0.08, -37.0), Vector3(7.2, 0.08, -39.0),
			Vector3(0.0, 0.08, -43.0)],
	}
	encounter = ArenaEncounters.mount(self, slots)
	mission_runner = EarthMissionRunner.new()
	mission_runner.name = &"MissionRunner"
	mission_runner.mission_id = ID
	mission_runner.encounter_spawner_path = ^"../GridEncounterSpawner"
	mission_runner.scope_path = ^".."
	mission_runner.start_delay_seconds = 0.65
	mission_runner.return_delay_seconds = 8.0
	mission_runner.objective_started.connect(_sync_entrances)
	add_child(mission_runner)
	MissionScore.mount(self, self, ID)


func _sync_entrances(index: int, _objective: ObjectiveDefinition) -> void:
	architecture.set_gate(0, index >= 1)
	architecture.set_gate(1, index >= 4)
	architecture.set_gate(2, index >= 5)


func _terminal(id: StringName, prompt: String, title: String, at: Vector3, variant: int) -> void:
	var unit := Interactable.new()
	unit.name = id
	unit.interaction_id = id
	unit.prompt_text = prompt
	unit.kind = Interactable.KIND_TERMINAL
	unit.enabled = false
	unit.position = at + Vector3.UP
	_devices.add_child(unit)
	_shape(unit, Vector3(0, 0, 0.22), Vector3(2.4, 1.62, 1.74))
	var lamp := architecture.console_lamp(unit)
	architecture.stage_console(_devices, at, lamp, variant)
	_label(title, at + Vector3(0, 1.77, 0.09))
	_beacon(id, at + Vector3(0, 0.10, 0.58))
	# Reached through the same player action and mission event as all NOVA terminals.
	unit.availability_changed.connect(func(live: bool) -> void: architecture.set_console_lamp(lamp, live))
	unit.interaction_performed.connect(func(_by: Node) -> void: unit.enabled = false)


func _trigger(id: StringName, at: Vector3, extents: Vector3) -> void:
	var detector := MissionTrigger.new()
	detector.name = id
	detector.area_id = id
	detector.position = at
	_devices.add_child(detector)
	_shape(detector, Vector3.ZERO, extents)
	_beacon(id, at + Vector3(0, -0.87, -0.58))


func _beacon(id: StringName, at: Vector3) -> void:
	var beacon := ObjectiveBeacon.new()
	beacon.beacon_id = id
	beacon.beam_color = Architecture.CYAN
	beacon.position = at
	_devices.add_child(beacon)


func _spawn(id: StringName, at: Vector3, first := false) -> void:
	var spot := SpawnPoint.new()
	spot.name = id
	spot.spawn_id = id
	spot.is_default = first
	spot.position = at
	add_child(spot)


static func _shape(target: Node3D, at: Vector3, extent: Vector3) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = extent
	collision.shape = shape
	collision.position = at
	target.add_child(collision)


func _label(line: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = line
	label.modulate = Architecture.CYAN
	label.outline_size = 4
	label.font_size = 45
	label.pixel_size = 0.004
	label.position = at
	label.visibility_range_end = 18.0
	_devices.add_child(label)
