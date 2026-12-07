extends WorldRoot
## Orquestra a Estação Arquivista no pipeline de missões já existente.
const LAYOUT := preload("res://world/missions/apollo_archive_full/apollo_archive_layout.gd")
const ID := &"apollo_archive_full"
const ICE := Color("#8df1e1")

var station: LAYOUT
var mission_runner: MissionRunner
var encounter: EncounterSpawner


func _ready() -> void:
	_environment()
	station = LAYOUT.new()
	add_child(station)
	station.build()
	_spawn(&"archivist_arrival", station.get_point(&"cupula", Vector3(-0.62, 0.10, 2.38)), 0.0, true)
	_spawn(&"archivist_cp_security", station.get_point(&"seguranca", Vector3(0, 0.10, 2.87)),
		_heading(&"seguranca"))
	_device(&"enfermaria", &"archivist_med", Vector3(-3.20, 1.13, 1.62), "Extrair prontuário de emergência")
	_device(&"sanitario", &"archivist_wash", Vector3(-1.04, 1.12, -1.33), "Validar filtro de descontaminação")
	_device(&"engenharia", &"archivist_energy", Vector3(2.80, 1.12, -0.09), "Religar barramento de emergência")
	_device(&"comando", &"archivist_command", Vector3(2.75, 1.12, 1.47), "Autorizar acesso do posto de segurança")
	_device(&"deposito", &"archivist_dispatch", Vector3(-3.25, 1.12, -1.63), "Transmitir e solicitar extração")
	_security_trigger()
	super()
	_install_mission()


func _install_mission() -> void:
	encounter = EncounterSpawner.new()
	encounter.name = "EncontroArquivista"
	encounter.min_player_distance = 2.80
	add_child(encounter)
	for row: Array in [
		[&"archivist_security", Vector3(-1.56, 0.12, -0.83)],
		[&"archivist_security", Vector3(1.55, 0.12, -0.77)],
		[&"archivist_security_rear", Vector3(0, 0.12, -2.72)],
	]:
		var point := EncounterMarker.new()
		point.group_id = row[0]
		point.position = to_local(station.get_point(&"seguranca", row[1]))
		encounter.add_child(point)
	mission_runner = MissionRunner.new()
	mission_runner.name = "MissionRunner"
	mission_runner.scope_path = ^".."
	mission_runner.encounter_spawner_path = ^"../EncontroArquivista"
	mission_runner.mission_id = ID
	mission_runner.start_delay_seconds = 0.7
	mission_runner.return_delay_seconds = 8.0
	mission_runner.objective_started.connect(_on_stage)
	add_child(mission_runner)
	MissionScore.mount(self, self, ID)


func _on_stage(index: int, _objective: ObjectiveDefinition) -> void:
	if index >= 3:
		station.open_security()


func _security_trigger() -> void:
	var trigger := MissionTrigger.new()
	trigger.area_id = &"archivist_security_door"
	trigger.position = to_local(station.get_point(&"seguranca", Vector3(0, 0.93, 2.49)))
	trigger.rotation.y = _heading(&"seguranca")
	add_child(trigger)
	_profile(trigger, Vector3(4.6, 2.2, 1.40))
	_marker(&"archivist_security_door", trigger.position + Vector3.DOWN * 0.78)


func _device(room: StringName, id: StringName, at: Vector3, title: String) -> void:
	var control := Interactable.new()
	control.name = id
	control.interaction_id = id
	control.prompt_text = title
	control.kind = Interactable.KIND_TERMINAL
	control.enabled = false
	control.position = to_local(station.get_point(room, at))
	control.rotation.y = _heading(room)
	add_child(control)
	_profile(control, Vector3(1.40, 1.5, 1.3))
	var marker := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(0.47, 0.082, 0.037)
	marker.mesh = plate
	marker.position = Vector3(0, 0.12, 0.0)
	var light := StandardMaterial3D.new()
	light.albedo_color = Color("#35435c")
	light.emission_enabled = true
	light.emission = Color("#35435c")
	marker.material_override = light
	control.add_child(marker)
	var screen := Label3D.new()
	screen.position = Vector3(0, 0.25, 0.035)
	screen.text = "CIRCUITO BLOQUEADO"
	screen.font_size = 36
	screen.pixel_size = 0.0041
	screen.modulate = Color("#c5d7e1")
	screen.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	screen.visibility_range_end = 11.0
	control.add_child(screen)
	_marker(id, control.position + Vector3.DOWN * 0.97)
	control.availability_changed.connect(func(available: bool) -> void:
		light.emission = ICE if available else Color("#35435c")
		screen.text = title.to_upper() if available else "CIRCUITO BLOQUEADO"
	)
	control.interaction_performed.connect(func(_actor: Node) -> void:
		control.enabled = false
		screen.text = "REGISTRO TRANSMITIDO"
		light.emission = Color("#ffc578")
	)


func _marker(id: StringName, pos: Vector3) -> void:
	var beacon := ObjectiveBeacon.new()
	beacon.beacon_id = id
	beacon.position = pos
	beacon.beam_color = ICE
	add_child(beacon)


func _heading(room: StringName) -> float:
	var facing := station.get_front(room)
	return atan2(facing.x, facing.z) - global_rotation.y


func _spawn(id: StringName, at: Vector3, yaw: float, first := false) -> void:
	var waypoint := SpawnPoint.new()
	waypoint.name = id
	waypoint.spawn_id = id
	waypoint.position = to_local(at)
	waypoint.rotation.y = yaw
	waypoint.is_default = first
	add_child(waypoint)


func _profile(node: CollisionObject3D, size: Vector3) -> void:
	var volume := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	volume.shape = box
	node.add_child(volume)


func _environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var panorama := ProceduralSkyMaterial.new()
	panorama.sky_top_color = Color("#050a19")
	panorama.sky_horizon_color = Color("#1e344c")
	panorama.ground_horizon_color = Color("#132338")
	panorama.ground_bottom_color = Color("#02060e")
	var sky := Sky.new()
	sky.sky_material = panorama
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#afc6d4")
	env.ambient_light_energy = 0.68
	world.environment = env
	add_child(world)
