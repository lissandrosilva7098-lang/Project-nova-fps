extends WorldRoot
## Missão autônoma do estaleiro, incluindo três portas nativas de funções distintas.
const SHELL := preload("res://world/missions/apollo_refit/apollo_refit_layout.gd")
const ID := &"apollo_refit"
const MINT := Color("#8edfd2")

var refit: SHELL
var mission_runner: MissionRunner
var encounter: EncounterSpawner


func _ready() -> void:
	_environment()
	refit = SHELL.new()
	add_child(refit)
	refit.build()
	_spawn(&"refit_arrival", refit.get_point(&"hub_refit", Vector3(1.5, 0.10, 0.04)), -PI * 0.5, true)
	_spawn(&"refit_cp_factory", refit.get_point(&"refit_hall", Vector3(0.0, 0.10, 4.08)),
		_door_yaw(&"refit_hall"))
	_terminal(&"refit_power_room", &"refit_power", Vector3(2.80, 1.14, -0.09), "Religar reator")
	_terminal(&"refit_hall", &"refit_med", Vector3(-6.78, 1.14, 0.89), "Certificar bancada médica")
	_terminal(&"refit_hall", &"refit_nav", Vector3(6.79, 1.14, 1.63), "Certificar navegação")
	_terminal(&"refit_cargo_bay", &"refit_cargo", Vector3(0.75, 1.12, -2.26), "Emitir autorização de despacho")
	_terminal(&"refit_end", &"refit_exit", Vector3(0.0, 1.12, -0.92), "Enviar registro e extrair")
	_factory_entry_trigger()
	super()
	_install_mission()


func _install_mission() -> void:
	encounter = EncounterSpawner.new()
	encounter.name = &"EncontroEstaleiro"
	encounter.min_player_distance = 3.55
	add_child(encounter)
	for row: Array in [
		[&"refit_flanks", Vector3(-4.14, 0.11, -1.78)],
		[&"refit_flanks", Vector3(4.40, 0.11, -1.86)],
		[&"refit_cradles", Vector3(-2.17, 0.11, -4.47)],
		[&"refit_cradles", Vector3(2.34, 0.11, -4.55)],
	]:
		var entry := EncounterMarker.new()
		entry.group_id = row[0]
		entry.position = to_local(refit.get_point(&"refit_hall", row[1]))
		encounter.add_child(entry)
	mission_runner = MissionRunner.new()
	mission_runner.name = &"MissionRunner"
	mission_runner.mission_id = ID
	mission_runner.scope_path = ^".."
	mission_runner.encounter_spawner_path = ^"../EncontroEstaleiro"
	mission_runner.start_delay_seconds = 0.68
	mission_runner.return_delay_seconds = 9.0
	mission_runner.objective_started.connect(_on_stage)
	add_child(mission_runner)
	MissionScore.mount(self, self, ID)


func _on_stage(index: int, _objective: ObjectiveDefinition) -> void:
	if index >= 1:
		refit.open_refit(&"factory")
	if index >= 4:
		refit.open_refit(&"cargo")
	if index >= 5:
		refit.open_refit(&"dispatch")


func _factory_entry_trigger() -> void:
	var trigger := MissionTrigger.new()
	trigger.area_id = &"refit_entry"
	trigger.position = to_local(refit.get_point(&"refit_hall", Vector3(0, 0.98, 3.91)))
	trigger.rotation.y = _door_yaw(&"refit_hall")
	add_child(trigger)
	_shape(trigger, Vector3(7.3, 2.2, 1.26))
	_marker(&"refit_entry", trigger.position + Vector3.DOWN * 0.88)


func _terminal(place: StringName, id: StringName, position: Vector3, title: String) -> void:
	var device := Interactable.new()
	device.name = id
	device.interaction_id = id
	device.prompt_text = title
	device.kind = Interactable.KIND_TERMINAL
	device.position = to_local(refit.get_point(place, position))
	device.rotation.y = _door_yaw(place)
	device.enabled = false
	add_child(device)
	_shape(device, Vector3(1.66, 1.52, 1.20))
	var badge := Label3D.new()
	badge.position = Vector3(0, 0.49, 0)
	badge.font_size = 38
	badge.pixel_size = 0.0039
	badge.modulate = MINT
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.visibility_range_end = 18.0
	badge.text = "CIRCUITO EM ESPERA"
	device.add_child(badge)
	device.availability_changed.connect(func(open: bool) -> void:
		badge.text = title.to_upper() if open else "CIRCUITO EM ESPERA"
	)
	device.interaction_performed.connect(func(_actor: Node) -> void:
		device.enabled = false
		badge.text = "REGISTRO ACEITO"
	)
	_marker(id, device.position + Vector3.DOWN * 1.0)


func _marker(id: StringName, point: Vector3) -> void:
	var guide := ObjectiveBeacon.new()
	guide.beacon_id = id
	guide.position = point
	guide.beam_color = MINT
	add_child(guide)


func _door_yaw(section: StringName) -> float:
	var facing := refit.get_front(section)
	return atan2(facing.x, facing.z) - global_rotation.y


func _spawn(id: StringName, at: Vector3, angle: float, first := false) -> void:
	var checkpoint := SpawnPoint.new()
	checkpoint.name = id
	checkpoint.spawn_id = id
	checkpoint.position = to_local(at)
	checkpoint.rotation.y = angle
	checkpoint.is_default = first
	add_child(checkpoint)


func _shape(target: CollisionObject3D, dims: Vector3) -> void:
	var profile := BoxShape3D.new()
	profile.size = dims
	var collision := CollisionShape3D.new()
	collision.shape = profile
	target.add_child(collision)


func _environment() -> void:
	var world := WorldEnvironment.new()
	var atmosphere := Environment.new()
	var orbit := ProceduralSkyMaterial.new()
	orbit.sky_top_color = Color("#070d23")
	orbit.sky_horizon_color = Color("#213249")
	orbit.ground_bottom_color = Color("#040917")
	var sky := Sky.new()
	sky.sky_material = orbit
	atmosphere.sky = sky
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#b5bbcf")
	atmosphere.ambient_light_energy = 0.67
	world.environment = atmosphere
	add_child(world)
