extends WorldRoot
## Layout independente. O exterior Station 02 tem suas duas malhas originais;
## o circuito de alimentação/retorno usa os três módulos da Kenney.
const STATION := preload("res://assets/thirdparty/viktor_space_stations/orbital_relay.glb")
const STRAIGHT := preload("res://assets/thirdparty/kenney_station/pipe.glb")
const COUPLING := preload("res://assets/thirdparty/kenney_station/pipe-ring-colored.glb")
const CAP := preload("res://assets/thirdparty/kenney_station/pipe-end-colored.glb")
const SPACE := preload("res://world/missions/orbital/orbital_stars.gdshader")
const WAVE := &"assault_orbital_relay"
const ICE := Color("#89ecff")
const AMBER := Color("#ffb276")
const DIM_RED := Color("#ad4747")

var mission_runner: MissionRunner
var _geo: Node3D
var _devices: Node3D
var _window: StandardMaterial3D
var _alloy: StandardMaterial3D
var _rib: StandardMaterial3D
var _floor: StandardMaterial3D
var _cold: StandardMaterial3D
var _warm: StandardMaterial3D
var _alarm: StandardMaterial3D
var _circuit: StandardMaterial3D
var _gate: StaticBody3D
var _gate_shape: CollisionShape3D
var _defense: MeshInstance3D
var _orbit_ring: Node3D


func _ready() -> void:
	_geo = _branch("EstruturaOrbital")
	_devices = _branch("Operacao")
	_alloy = _paint(Color("#414b58"), 0.73)
	_rib = _paint(Color("#242c37"), 0.52)
	_floor = _paint(Color("#232e36"), 0.48)
	_cold = _paint(ICE, 0.12, 1.4)
	_warm = _paint(AMBER, 0.16, 1.1)
	_alarm = _paint(DIM_RED, 0.22, 0.85)
	_circuit = _paint(Color("#657286"), 0.46, 0.16)
	_window = _paint(Color(0.22, 0.59, 0.69, 0.095), 0.12)
	_window.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_window.roughness = 0.19
	_setup_space()
	_build_interior()
	_spawn(&"relay_insert", Vector3(0, 0.065, 2.7), true)
	_spawn(&"relay_cp_gallery", Vector3(0, 0.065, -9.1))
	_spawn(&"relay_cp_chamber", Vector3(0, 0.065, -24.1))
	_terminal(&"relay_airlock", "Despressurizar e abrir", "01 / ECLUSA", Vector3(-2.58, 0, -4.05))
	_terminal(&"relay_feed", "Abrir alimentação", "02A / IDA", Vector3(-7.1, 0, -26.6))
	_terminal(&"relay_return", "Abrir retorno", "02B / RETORNO", Vector3(7.1, 0, -26.6))
	_terminal(&"relay_uplink", "Transmitir novo enlace", "03 / TRANSMISSÃO", Vector3(0, 0, -41.0))
	_defense_area()
	super()
	_connect_mission()


func _process(delta: float) -> void:
	if _orbit_ring != null:
		_orbit_ring.rotate_x(delta * 0.13)


func _setup_space() -> void:
	var shader := ShaderMaterial.new()
	shader.shader = SPACE
	var sky := Sky.new()
	sky.sky_material = shader
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#96a9bf")
	env.ambient_light_energy = 0.68
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29, 72, -22)
	sun.light_color = Color("#f1ddc9")
	sun.light_energy = 1.18
	sun.shadow_enabled = false
	add_child(sun)
	var station := STATION.instantiate() as Node3D
	station.name = "Station02Exterior"
	station.position = Vector3(35, 4.6, -14.6)
	station.rotation.y = -0.76
	station.scale = Vector3.ONE * 5.5
	_geo.add_child(station)
	_orbit_ring = station.find_child("Station02_ring", true, false) as Node3D


func _build_interior() -> void:
	_deck(4.15, -0.7, 10.5, 3.7)
	_deck(7.15, -14.0, 16.3, 4.4)
	_deck(9.75, -32.1, 20.1, 5.8)
	_wall(Vector3(0, 1.9, 4.6), Vector3(8.5, 3.8, 0.32))
	_wall(Vector3(0, 2.9, -42.25), Vector3(19.6, 5.8, 0.4))
	_box(_geo, Vector3(-4.18, 1.87, -0.72), Vector3(.30, 3.74, 10.55), _alloy, true)
	_box(_geo, Vector3(4.18, 1.87, -0.72), Vector3(.30, 3.74, 10.55), _alloy, true)
	_box(_geo, Vector3(-7.18, 2.2, -14.02), Vector3(.30, 4.4, 16.3), _alloy, true)
	_gallery_window()
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(side * 9.8, 2.9, -32.06), Vector3(.33, 5.8, 20.1))
		_wall(Vector3(side * 5.25, 2.2, -6.02), Vector3(3.88, 4.4, 0.32))
		_wall(Vector3(side * 8.50, 2.9, -22.01), Vector3(2.64, 5.8, 0.36))
		_wall(Vector3(side * 7.14, 1.65, -23.2), Vector3(.24, 3.3, 2.34))
		_box(_geo, Vector3(side * 1.63, 0.014, -14.0), Vector3(0.035, 0.018, 15.56), _cold)
		_box(_geo, Vector3(side * 4.98, 0.014, -32.0), Vector3(0.045, 0.018, 18.95), _warm)
		for z: float in [-10.1, -17.6, -25.9, -33.4, -39.1]:
			_box(_geo, Vector3(side * (6.96 if z > -22.0 else 9.62), 1.4, z), Vector3(.42, 2.8, 0.49), _rib)
		for z: float in [-11.4, -18.45, -28.6, -37.2]:
			_cover(Vector3(side * (3.5 if z > -22.0 else 5.9), 0.0, z), Vector3(1.10, 1.30, 1.3))
		_light(Vector3(side * 4.64, 3.28, -14.0), ICE, 1.35, 9.0)
		_light(Vector3(side * 5.42, 4.90, -32.2), AMBER, 1.45, 11.7)
	_light(Vector3(0, 3.10, -1.8), ICE, 1.15, 8.0)
	_light(Vector3(0, 4.27, -39.4), ICE, 1.32, 8.5)
	_make_gate()
	_coolant()
	_sign("DOCA 02   /   REVEZAMENTO", Vector3(0, 3.25, -5.78), ICE)
	_sign("GALERIA DE MANUTENÇÃO", Vector3(0, 3.94, -21.88), ICE)
	_sign("ENLACE 02    /    CIRCUITO PRESSURIZADO", Vector3(0, 3.26, -41.87), AMBER)


func _deck(half: float, z: float, length: float, roof: float) -> void:
	_box(_geo, Vector3(0, -.16, z), Vector3(half * 2.0, .32, length), _floor, true)
	_box(_geo, Vector3(0, roof, z), Vector3(half * 2.0, .26, length), _rib, true)
	for step: int in range(ceili(length / 2.6)):
		var cross := z - length * .5 + 1.0 + float(step) * 2.6
		if cross >= z + length * 0.5:
			break
		_box(_geo, Vector3(0, .012, cross), Vector3(half * 1.98, .017, .045), _alloy)
		_box(_geo, Vector3(0, roof - .18, cross), Vector3(half * 1.94, .22, .24), _alloy)
		_box(_geo, Vector3(0, roof - .307, cross), Vector3(1.3, .035, .16), _cold)


func _gallery_window() -> void:
	var at := Vector3(7.19, 2.24, -14.06)
	_box(_geo, at, Vector3(.12, 4.35, 16.20), _window, true)
	_box(_geo, at + Vector3(0, -1.98, 0), Vector3(.34, .55, 16.21), _alloy)
	_box(_geo, at + Vector3(0, 1.95, 0), Vector3(.31, .36, 16.21), _alloy)
	for z: float in [-22.03, -18.0, -14.0, -10.0, -6.06]:
		_box(_geo, Vector3(7.16, 2.2, z), Vector3(.34, 4.32, .31), _rib)


func _make_gate() -> void:
	_gate = StaticBody3D.new()
	_gate.name = "EclusaPrincipal"
	_gate.position = Vector3(0, 1.65, -5.98)
	_gate.collision_mask = 0
	_geo.add_child(_gate)
	_gate_shape = _collision(_gate, Vector3.ZERO, Vector3(6.42, 3.31, .27))
	_box(_gate, Vector3.ZERO, Vector3(6.45, 3.3, .30), _alloy)
	for x: float in [-2.42, -1.68, -0.94, 0.94, 1.68, 2.42]:
		_box(_gate, Vector3(x, 0, .17), Vector3(.085, 2.85, .045), _rib)
	_box(_gate, Vector3(0, .46, .177), Vector3(.30, .075, .047), _alarm)
	_wall(Vector3(0, 3.47, -5.98), Vector3(6.52, .33, .4))
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(side * 3.65, 1.65, -5.98), Vector3(.90, 3.3, .4))


func _coolant() -> void:
	var bank := _branch("CircuitoRefrigeracao", _geo)
	for side: float in [-1.0, 1.0]:
		var axis := Basis(Vector3.FORWARD, -side * PI * .5).scaled(Vector3.ONE * 1.63)
		for row: int in 2:
			var rail := Node3D.new()
			rail.name = ("Alimentacao" if side < 0 else "Retorno") + str(row + 1)
			rail.position = Vector3(side * 8.36, 2.74 + row * .74, -26.75)
			bank.add_child(rail)
			for slot: int in 8:
				var source := CAP if slot == 0 or slot == 7 else (COUPLING if slot == 1 or slot == 5 else STRAIGHT)
				var link := source.instantiate() as Node3D
				rail.add_child(link, true)
				link.transform = Transform3D(axis, Vector3(-side * slot * .815, 0, 0))
			_box(rail, Vector3(-side * 3.1, .24, 0), Vector3(6.08, .036, .059), _circuit)
		_box(bank, Vector3(side * 8.52, 3.13, -26.9), Vector3(.64, 1.55, .78), _rib)
		_box(bank, Vector3(side * 1.67, 3.15, -26.92), Vector3(.70, 1.69, .79), _alloy)
		_box(bank, Vector3(side * 1.67, 3.51, -26.46), Vector3(.37, .12, .036), _circuit)


func _cover(at: Vector3, size: Vector3) -> void:
	var center := at + Vector3.UP * size.y * .5
	_box(_geo, center, size, _rib, true)
	_box(_geo, center + Vector3(0, size.y * .38, size.z * .51),
		Vector3(size.x * .74, .10, .024), _alloy)
	for shift: float in [-.36, .36]:
		_box(_geo, center + Vector3(0, shift * size.y, 0),
			Vector3(size.x + .08, .055, size.z + .05), _alloy)


func _terminal(id: StringName, prompt: String, label: String, at: Vector3) -> void:
	var endpoint := Interactable.new()
	endpoint.name = id
	endpoint.interaction_id = id
	endpoint.prompt_text = prompt
	endpoint.kind = Interactable.KIND_TERMINAL
	endpoint.enabled = false
	endpoint.position = at + Vector3.UP
	_devices.add_child(endpoint)
	_collision(endpoint, Vector3.ZERO, Vector3(1.9, 1.5, 1.35))
	_box(endpoint, Vector3(0, -.45, 0), Vector3(.32, 1.04, .43), _alloy)
	_box(endpoint, Vector3(0, -.055, 0), Vector3(1.06, .20, .53), _rib)
	var signal_strip := _box(endpoint, Vector3(0, .07, .13), Vector3(.78, .035, .22), _alarm)
	_sign(label, at + Vector3(0, 1.76, -.04), ICE)
	_beacon(id, at)
	endpoint.availability_changed.connect(func(active: bool) -> void:
		signal_strip.material_override = _cold if active else _alarm
	)
	endpoint.interaction_performed.connect(func(_actor: Node) -> void: endpoint.enabled = false)


func _defense_area() -> void:
	var center := Vector3(0, 0, -32.4)
	var zone := MissionTrigger.new()
	zone.name = "relay_hold"
	zone.area_id = &"relay_hold"
	zone.position = center + Vector3(0, 1.1, 0)
	_devices.add_child(zone)
	var hit := _collision(zone, Vector3.ZERO, Vector3(1,1,1))
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 4.5
	cylinder.height = 2.2
	hit.shape = cylinder
	_beacon(&"relay_hold", center)
	_defense = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 4.37
	ring.outer_radius = 4.47
	ring.rings = 24
	ring.ring_segments = 5
	_defense.mesh = ring
	_defense.material_override = _warm
	_defense.position = center + Vector3.UP * 0.045
	_defense.visible = false
	_geo.add_child(_defense)


func _connect_mission() -> void:
	var encounter := EncounterSpawner.new()
	encounter.name = "Encounters"
	encounter.min_player_distance = 2.5
	add_child(encounter)
	for mark: Array in [
		[&"relay_gallery", Vector3(-4.7, .10, -16.1)],
		[&"relay_gallery", Vector3(4.7, .10, -16.1)],
		[&"relay_gallery_rear", Vector3(.2, .10, -20.1)],
		[&"relay_breach", Vector3(-7.4, .10, -35.0)],
		[&"relay_breach", Vector3(7.4, .10, -35.0)],
		[&"relay_breach", Vector3(-4.0, .10, -39.1)],
		[&"relay_breach", Vector3(4.0, .10, -39.1)],
	]:
		var point := EncounterMarker.new()
		point.group_id = mark[0]
		point.position = mark[1]
		encounter.add_child(point, true)
	mission_runner = MissionRunner.new()
	mission_runner.name = "MissionRunner"
	mission_runner.mission_id = WAVE
	mission_runner.encounter_spawner_path = ^"../Encounters"
	mission_runner.scope_path = ^".."
	mission_runner.start_delay_seconds = 0.65
	mission_runner.return_delay_seconds = 9.0
	mission_runner.objective_started.connect(_stage)
	add_child(mission_runner)
	MissionScore.mount(self, self, WAVE)


func _stage(index: int, _objective: ObjectiveDefinition) -> void:
	if index >= 1 and not _gate_shape.disabled:
		_gate_shape.set_deferred(&"disabled", true)
		create_tween().tween_property(_gate, ^"position:y", 5.3, .64).set_trans(Tween.TRANS_CUBIC)
	_defense.visible = index == 3
	if index >= 3:
		_circuit.albedo_color = ICE
		_circuit.emission = ICE
		_circuit.emission_energy_multiplier = 1.55


func _spawn(id: StringName, at: Vector3, first := false) -> void:
	var point := SpawnPoint.new()
	point.name = id
	point.spawn_id = id
	point.is_default = first
	point.position = at
	add_child(point)


func _beacon(id: StringName, at: Vector3) -> void:
	var beacon := ObjectiveBeacon.new()
	beacon.beacon_id = id
	beacon.beam_color = ICE
	beacon.position = at + Vector3.UP * .1
	_devices.add_child(beacon, true)


func _sign(text: String, at: Vector3, color: Color) -> void:
	var sign := Label3D.new()
	sign.text = text
	sign.modulate = color
	sign.position = at
	sign.pixel_size = 0.0065
	sign.font_size = 42
	sign.outline_size = 5
	_geo.add_child(sign)


func _light(at: Vector3, color: Color, strength: float, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = strength
	lamp.omni_range = radius
	lamp.shadow_enabled = false
	_geo.add_child(lamp)


func _branch(title: String, parent: Node3D = null) -> Node3D:
	var node := Node3D.new()
	node.name = title
	(parent if parent != null else self).add_child(node)
	return node


func _wall(at: Vector3, size: Vector3) -> void:
	_box(_geo, at, size, _alloy, true)


func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, solid := false) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.position = pos
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual, true)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		body.collision_layer = PhysicsLayers.WORLD
		body.collision_mask = 0
		parent.add_child(body, true)
		_collision(body, Vector3.ZERO, size)
	return visual


func _collision(parent: CollisionObject3D, at: Vector3, dimensions: Vector3) -> CollisionShape3D:
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	hit.shape = shape
	hit.position = at
	parent.add_child(hit)
	return hit


static func _paint(color: Color, metal: float, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = .60
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material
