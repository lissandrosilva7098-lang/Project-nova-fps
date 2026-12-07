extends WorldRoot
## Pátio orbital de dois níveis, desenhado para emboscadas laterais e defesa
## de uma faixa aberta, sem reaproveitar o layout linear do Arquivo.
const APOLLO := "res://assets/thirdparty/apollo_orion/"
const PIPES := "res://assets/thirdparty/kenney_station/"
const MEGA := "res://assets/thirdparty/quaternius_megakit/"
const ID := &"apollo_meridian"
const TEAL := Color("#7be7d5")
const AMBER := Color("#ffbb70")
const HIGH := 4.25
const RAMP_TOP := 0.52
const RAMP_BOTTOM := -11.05
const BANKS := [
	[&"meridian_a1", Vector3(-8.17, HIGH, 7.64), "A1  /  ANCORAGEM BOREAL"],
	[&"meridian_a2", Vector3(-8.17, HIGH, 3.61), "A2  /  DESVIO BOREAL"],
	[&"meridian_b1", Vector3(8.17, HIGH, 7.64), "B1  /  ANCORAGEM AUSTRAL"],
	[&"meridian_b2", Vector3(8.17, HIGH, 3.61), "B2  /  DESVIO AUSTRAL"],
]

var mission_runner: MissionRunner
var encounter: EncounterSpawner
var _structure: Node3D
var _devices: Node3D
var _gate: StaticBody3D
var _gate_shape: CollisionShape3D
var _rim: StandardMaterial3D
var _steel: StandardMaterial3D
var _hull: StandardMaterial3D
var _amber: StandardMaterial3D
var _teal: StandardMaterial3D
var _red: StandardMaterial3D
var _window: StandardMaterial3D
var _hold_tint: StandardMaterial3D
var _resources: Dictionary = {}
var _bounds: Dictionary = {}
var _instances: Dictionary = {}


func _ready() -> void:
	_rim = _metal(Color("#2a353e"), 0.53)
	_steel = _metal(Color("#4b5362"), 0.67)
	_hull = _metal(Color("#161f31"), 0.46)
	_amber = _metal(AMBER, 0.19, 0.94)
	_teal = _metal(TEAL, 0.16, 0.77)
	_red = _metal(Color("#f37668"), 0.29, 0.64)
	_hold_tint = _metal(Color("#39646c"), 0.34, 0.70)
	_window = _metal(Color(0.22, 0.37, 0.48, 0.45), 0.19, 0.38)
	_window.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_window.roughness = 0.29
	_structure = _branch("TerminalAPOLLO")
	_devices = _branch("Dispositivos")
	_environment()
	_architecture()
	_spawn(&"meridian_arrival", Vector3(0.0, HIGH + 0.08, 10.43), true)
	_spawn(&"meridian_cp_lower", Vector3(0.0, 0.085, -4.35))
	_device(&"meridian_restore", Vector3(3.45, HIGH, 7.83), "Rearmar distribuidor", "DISTRIBUIÇÃO  /  APOLLO")
	for row: Array in BANKS:
		_device(row[0], row[1], "Sincronizar braço %s" % String(row[0]).right(2).to_upper(), row[2])
	_area(&"meridian_lower", Vector3(0.0, 0.94, -11.82), Vector3(19.5, 2.2, 2.25))
	_area(&"meridian_hold", Vector3(0.0, 0.96, -9.33), Vector3(7.5, 2.1, 7.25))
	_device(&"meridian_extract", Vector3(0.0, 0.0, -19.42), "Encerrar transferência", "ECLUSA  /  DESPACHO")
	super()
	_install_run()


func _install_run() -> void:
	encounter = EncounterSpawner.new()
	encounter.name = "MeridianEncounter"
	encounter.min_player_distance = 3.6
	add_child(encounter)
	for row: Array in [
		[&"meridian_flank", Vector3(-8.63, 0.09, -16.47)],
		[&"meridian_flank", Vector3(8.63, 0.09, -16.47)],
		[&"meridian_center", Vector3(0, 0.09, -16.84)],
		[&"meridian_rear", Vector3(-5.47, 0.09, -4.73)],
		[&"meridian_rear", Vector3(5.47, 0.09, -4.73)],
	]:
		var marker := EncounterMarker.new()
		marker.group_id = row[0]
		marker.position = row[1]
		encounter.add_child(marker)
	mission_runner = MissionRunner.new()
	mission_runner.mission_id = ID
	mission_runner.name = "MissionRunner"
	mission_runner.encounter_spawner_path = ^"../MeridianEncounter"
	mission_runner.scope_path = ^".."
	mission_runner.start_delay_seconds = 0.7
	mission_runner.return_delay_seconds = 8.0
	mission_runner.objective_started.connect(_on_stage)
	add_child(mission_runner)
	MissionScore.mount(self, self, ID)


func _on_stage(index: int, _objective: ObjectiveDefinition) -> void:
	_hold_tint.emission = TEAL if index >= 3 else Color("#39646c")
	_hold_tint.emission_energy_multiplier = 1.06 if index == 3 else 0.44
	if index != 4:
		return
	_gate_shape.set_deferred(&"disabled", true)
	var transition := create_tween()
	transition.tween_property(_gate, "position:y", 4.31, 0.64).set_trans(Tween.TRANS_CUBIC)
	_red.albedo_color = TEAL
	_red.emission = TEAL


func _architecture() -> void:
	var decks := _branch("Convés")
	_box(decks, Vector3(0, -0.25, -3.35), Vector3(21.0, 0.5, 35.30), _hull, true)
	_box(decks, Vector3(0, HIGH - 0.21, 7.18), Vector3(20.75, 0.42, 10.38), _rim, true)
	for side: float in [-1.0, 1.0]:
		_box(decks, Vector3(side * 7.42, HIGH - 0.21, 1.25), Vector3(5.97, 0.42, 1.85), _rim, true)
	for side: float in [-1.0, 1.0]:
		for z: float in [3.2, 6.24, 9.32]:
			for x: float in [1.7, 5.16, 8.63]:
				_import(decks, APOLLO + "HoneycombFloor.gltf", Vector3(side * x, HIGH - 0.16, z),
					Vector3(3.44, 0.18, 3.01))
		_import(decks, APOLLO + "HoneycombFloor.gltf", Vector3(side * 7.52, HIGH - 0.16, 1.25),
			Vector3(5.47, 0.18, 1.77))
	for z: float in [-17.03, -13.96, -10.89, -7.82, -4.75, -1.68]:
		for x: float in [-8.70, -5.20, -1.74, 1.74, 5.20, 8.70]:
			_import(_structure, APOLLO + "HoneycombFloor.gltf", Vector3(x, -0.16, z),
				Vector3(3.43, 0.18, 3.04))
	# Face aberta com guarda-corpo e linha de visão para o piso embaixo.
	_box(decks, Vector3(0, HIGH + 0.62, 2.0), Vector3(10.89, 1.18, 0.13), _window, true)
	_box(decks, Vector3(0, HIGH + 1.23, 2.0), Vector3(10.96, 0.095, 0.18), _teal)
	for x: float in [-9.0, -5.82, -2.64, 2.64, 5.82, 9.0]:
		_box(_structure, Vector3(x, 2.02, 4.03), Vector3(0.38, 4.04, 0.52), _steel, true)
	for side: float in [-1.0, 1.0]:
		_ramp(side * 7.42)
		_box(decks, Vector3(side * 9.78, HIGH + 0.56, 1.91), Vector3(1.06, 1.12, 0.14), _window, true)
		_box(_structure, Vector3(side * 10.42, 4.0, -3.35), Vector3(0.34, 8.0, 35.3), _rim, true)
		for z: float in [-17.34, -12.35, -7.36, -2.37, 2.62, 7.61, 12.60]:
			_import(_structure, APOLLO + "UtilityBulkhead.gltf", Vector3(side * 10.20, 0.13, z),
				Vector3(4.91, 5.15, 0.31), -side * PI * 0.5)
		for z: float in [-13.5, -4.95, 5.15]:
			_import(_structure, PIPES + "pipe-ring-colored.glb", Vector3(side * 9.42, 6.85, z),
				Vector3(0.94, 0.98, 0.49), PI * 0.5)
			_import(_structure, PIPES + "pipe.glb", Vector3(side * 9.43, 7.06, z + 0.43),
				Vector3(0.72, 0.79, 5.58), 0.0)
			_import(_structure, PIPES + "pipe-end-colored.glb", Vector3(side * 9.41, 6.89, z - 2.69),
				Vector3(0.90, 0.93, 0.43), PI)
		_cover(Vector3(side * 4.84, 0, -12.35), Vector3(1.18, 1.41, 2.59))
		_cover(Vector3(side * 3.85, 0, -5.33), Vector3(1.95, 1.31, 1.04))
		_cover(Vector3(side * 7.18, 0, -17.75), Vector3(1.66, 1.36, 2.20))
		_chandelier(Vector3(side * 4.9, 7.65, -9.13), side)
	for z: float in [8.1, 1.9, -4.3, -14.1]:
		_import(_structure, APOLLO + "ServiceCanopy.gltf", Vector3(0, 8.6, z),
			Vector3(18.5, 0.93, 3.25))
	_box(_structure, Vector3(0, 4.6, 14.08), Vector3(20.90, 9.2, 0.29), _rim, true)
	_box(_structure, Vector3(0, 4.85, -20.92), Vector3(20.90, 9.7, 0.32), _hull, true)
	_box(_structure, Vector3(0, 9.65, -3.35), Vector3(20.86, 0.29, 35.3), _hull, true)
	_box(_structure, Vector3(0, 6.86, -20.65), Vector3(17.46, 3.19, 0.18), _window)
	_sign("MERIDIANO  /  TERMINAL ORBITAL DE LASTRO", Vector3(0, 7.05, 0.94), TEAL, 0.0088)
	_sign("←  RAMPA BOREAL     CONVÉS     RAMPA AUSTRAL  →", Vector3(0, HIGH + 1.75, 2.14), AMBER, 0.0051)
	_sign("MANTENHA O VÍNCULO   /   VÃO DE TRANSFERÊNCIA", Vector3(0, 3.12, -13.61),
		AMBER, 0.0049)
	_sign("PROCEDIMENTO 17 · LIBERE OS QUATRO BRAÇOS ANTES DA DESCIDA.",
		Vector3(0, HIGH + 2.12, 13.61), TEAL, 0.0049, PI)

	for xy: Vector2 in [Vector2(-5.43, 10.54), Vector2(5.73, 10.15), Vector2(8.6, -15.4)]:
		var at := Vector3(xy.x, HIGH if xy.y > 0 else 0.0, xy.y)
		_import(_structure, APOLLO + "ServiceCart.gltf", at, Vector3(1.31, 1.14, 0.93), PI / 2.0)
		_collider(_structure, at + Vector3.UP * 0.53, Vector3(1.02, 1.06, 1.24))
	_build_transfer()
	_service_airlock()
	_flush_batches()
	_lamp(Vector3(0, 7.4, 7.77), AMBER, 13.5, 1.10)
	_lamp(Vector3(0, 6.52, -1.08), TEAL, 16.0, 1.46)
	_lamp(Vector3(0, 5.08, -14.13), AMBER, 12.8, 1.78)
	_lamp(Vector3(0, 3.86, -18.46), TEAL, 7.3, 1.05)


func _ramp(x: float) -> void:
	var tip := Vector3(x, HIGH + 0.012, RAMP_TOP)
	var foot := Vector3(x, 0.022, RAMP_BOTTOM)
	var difference := foot - tip
	var rot := Basis(Vector3.RIGHT, -atan2(difference.y, difference.z) + PI)
	var center := (tip + foot) * 0.5
	var span := difference.length()
	_box(_structure, center - rot.y * 0.145, Vector3(3.68, 0.29, span + 0.16), _steel, true, rot)
	for side: float in [-1.0, 1.0]:
		_box(_structure, center + Vector3(side * 1.79, 0.49, 0),
			Vector3(0.13, 0.97, span + 0.10), _rim, true, rot)
		_box(_structure, center + Vector3(side * 1.74, 0.98, 0),
			Vector3(0.095, 0.080, span), _amber, false, rot)
	for i: int in 13:
		var t := float(i) / 13.0
		var at := tip.lerp(foot, t) + Vector3.UP * 0.023
		_box(_structure, at, Vector3(3.17, 0.024, 0.075), _rim if i % 3 else _teal, false, rot)


func _chandelier(at: Vector3, side: float) -> void:
	var boom := _box(_structure, at, Vector3(5.80, 0.60, 0.86), _steel)
	boom.rotation_degrees.z = side * -5.7
	_box(_structure, at + Vector3(side * 2.2, -0.44, 0), Vector3(0.80, 0.45, 1.16), _hull)
	_box(_structure, at + Vector3(side * 2.2, -0.70, 0), Vector3(0.61, 0.07, 0.58), _amber)
	_box(_structure, at + Vector3(side * 0.18, -1.7, 0), Vector3(0.09, 2.93, 0.095), _rim)
	_box(_structure, at + Vector3(side * 0.18, -3.34, 0), Vector3(0.40, 0.50, 0.46), _amber)


func _build_transfer() -> void:
	for side: float in [-1.0, 1.0]:
		_box(_structure, Vector3(side * 3.75, 0.022, -9.33), Vector3(0.08, 0.028, 7.25), _hold_tint)
		_box(_structure, Vector3(0, 0.022, -9.33 + side * 3.62), Vector3(7.49, 0.028, 0.075), _hold_tint)
		_box(_structure, Vector3(side * 3.7, 0.14, -10.81), Vector3(0.26, 0.27, 0.26), _hold_tint)
	var drum := CylinderMesh.new()
	drum.top_radius = 0.86
	drum.bottom_radius = 1.03
	drum.height = 0.76
	drum.radial_segments = 12
	var pedestal := MeshInstance3D.new()
	pedestal.mesh = drum
	pedestal.material_override = _steel
	pedestal.position = Vector3(0, 0.38, -9.23)
	_structure.add_child(pedestal)
	_collider(_structure, pedestal.position, Vector3(1.55, 0.76, 1.47))
	for side: float in [-1.0, 1.0]:
		_box(_structure, Vector3(side * 0.60, 0.81, -9.22), Vector3(0.30, 0.17, 1.08), _hold_tint)


func _service_airlock() -> void:
	for side: float in [-1.0, 1.0]:
		_box(_structure, Vector3(side * 5.58, 1.73, -17.72), Vector3(7.50, 3.46, 0.30), _rim, true)
		_box(_structure, Vector3(side * 1.64, 1.76, -18.92), Vector3(0.29, 3.52, 2.6), _hull, true)
	_box(_structure, Vector3(0, 3.83, -17.72), Vector3(3.66, 0.77, 0.29), _rim, true)
	_gate = StaticBody3D.new()
	_gate.name = "EclusaFechada"
	_gate.position = Vector3(0, 1.75, -17.72)
	_structure.add_child(_gate)
	_gate_shape = _collision(_gate, Vector3.ZERO, Vector3(3.50, 3.50, 0.29))
	_import(_gate, MEGA + "Platforms/Door_DarkMetal.gltf", Vector3(0, -1.75, 0),
		Vector3(3.55, 3.53, 0.34), 0.0, false)
	_box(_structure, Vector3(0, 3.32, -17.50), Vector3(2.18, 0.063, 0.090), _red)


func _cover(at: Vector3, dims: Vector3) -> void:
	_import(_structure, MEGA + "Props/Prop_Crate4.gltf", at, dims)
	_collider(_structure, at + Vector3.UP * dims.y * 0.5, dims * Vector3(0.98, 1, 0.98))
	_box(_structure, at + Vector3(0, dims.y + 0.013, 0), Vector3(dims.x * 0.81, 0.018, 0.1), _amber)


func _device(id: StringName, ground: Vector3, action: String, label: String) -> void:
	var endpoint := Interactable.new()
	endpoint.name = String(id)
	endpoint.position = ground + Vector3.UP * 1.11
	endpoint.kind = Interactable.KIND_TERMINAL
	endpoint.interaction_id = id
	endpoint.prompt_text = action
	endpoint.enabled = false
	_devices.add_child(endpoint)
	_collision(endpoint, Vector3.ZERO, Vector3(2.04, 1.5, 1.6))
	_import(endpoint, APOLLO + "PowerDiagnosticsDesk.gltf", Vector3(0, -1.11, 0),
		Vector3(1.38, 1.40, 0.87), 0.0, false)
	var state_strip := _box(endpoint, Vector3(0, 0.32, 0.43), Vector3(0.87, 0.048, 0.077), _rim)
	endpoint.availability_changed.connect(func(on: bool) -> void:
		state_strip.material_override = _teal if on else _rim
	)
	endpoint.interaction_performed.connect(func(_actor: Node) -> void:
		endpoint.enabled = false
		state_strip.material_override = _amber
	)
	_sign(label, ground + Vector3(0, 1.77, 0.05), TEAL, 0.0036)
	_beacon(id, ground + Vector3.UP * 0.13)


func _area(id: StringName, at: Vector3, dimensions: Vector3) -> void:
	var trigger := MissionTrigger.new()
	trigger.area_id = id
	trigger.position = at
	_devices.add_child(trigger)
	_collision(trigger, Vector3.ZERO, dimensions)
	_beacon(id, at + Vector3.DOWN * 0.84)


func _beacon(id: StringName, at: Vector3) -> void:
	var beacon := ObjectiveBeacon.new()
	beacon.beacon_id = id
	beacon.beam_color = TEAL
	beacon.position = at
	_devices.add_child(beacon)


func _spawn(id: StringName, at: Vector3, default := false) -> void:
	var marker := SpawnPoint.new()
	marker.name = id
	marker.spawn_id = id
	marker.is_default = default
	marker.position = at
	add_child(marker)


## As malhas/UVs originais continuam presentes. Somente a escala de montagem
## e a orientação mudam. Sem carregar cópia 512px ou gerar um prédio substituto.
func _import(parent: Node3D, path: String, at: Vector3, size: Vector3, yaw := 0.0,
		batch := true) -> void:
	if not _resources.has(path):
		_resources[path] = load(path) as PackedScene
	var source := _resources[path] as PackedScene
	if source == null:
		return
	var part := Node3D.new()
	part.name = path.get_file().get_basename()
	part.position = at
	part.rotation.y = yaw
	parent.add_child(part, true)
	var asset := source.instantiate() as Node3D
	part.add_child(asset)
	var views := asset.find_children("*", "MeshInstance3D", true, false)
	if asset is MeshInstance3D:
		views.push_front(asset)
	if not _bounds.has(path):
		var overall := AABB()
		var local := part.global_transform.affine_inverse()
		for item: MeshInstance3D in views:
			var footprint := (local * item.global_transform) * item.get_aabb()
			overall = overall.merge(footprint) if overall.has_volume() else footprint
		_bounds[path] = overall
	var box: AABB = _bounds[path]
	var ratio := size / box.size.max(Vector3.ONE * 0.01)
	asset.scale *= ratio
	asset.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z) * ratio
	if not batch:
		return
	for node: MeshInstance3D in views:
		if node.mesh == null or node.skin != null or node.material_override != null or not node.visible:
			continue
		var bounds_center := node.global_position
		var sector := 0 if bounds_center.y > HIGH + 0.1 or bounds_center.z > 0.0 else (1 if bounds_center.z > -10.0 else 2)
		var key := "%d|%d" % [node.mesh.get_instance_id(), sector]
		if not _instances.has(key):
			_instances[key] = []
		(_instances[key] as Array).append(node)


func _flush_batches() -> void:
	var local := _structure.global_transform.affine_inverse()
	for originals: Array in _instances.values():
		if originals.size() < 2:
			continue
		var template := originals[0] as MeshInstance3D
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = template.mesh
		multimesh.instance_count = originals.size()
		for i: int in originals.size():
			var geometry := originals[i] as MeshInstance3D
			multimesh.set_instance_transform(i, local * geometry.global_transform)
			geometry.hide()
		var display := MultiMeshInstance3D.new()
		display.name = "LoteAPOLLO"
		display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		display.multimesh = multimesh
		_structure.add_child(display, true)
	_instances.clear()


func _branch(label: String) -> Node3D:
	var branch := Node3D.new()
	branch.name = label
	add_child(branch)
	return branch


func _box(parent: Node3D, at: Vector3, size: Vector3, paint: Material, solid := false,
		basis := Basis.IDENTITY) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = paint
	view.transform = Transform3D(basis, at)
	parent.add_child(view)
	if solid:
		_collider(view, Vector3.ZERO, size)
	return view


func _collider(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	_collision(body, Vector3.ZERO, size)


func _collision(parent: Node3D, at: Vector3, size: Vector3) -> CollisionShape3D:
	var collision := CollisionShape3D.new()
	var profile := BoxShape3D.new()
	profile.size = size
	collision.shape = profile
	collision.position = at
	parent.add_child(collision)
	return collision


func _sign(text: String, at: Vector3, color: Color, pixel: float, yaw := 0.0) -> void:
	var notice := Label3D.new()
	notice.text = text
	notice.position = at
	notice.rotation.y = yaw
	notice.modulate = color
	notice.pixel_size = pixel
	notice.font_size = 48
	notice.outline_size = 5
	notice.visibility_range_end = 29.0
	_structure.add_child(notice)


func _lamp(at: Vector3, color: Color, radius: float, power: float) -> void:
	var point := OmniLight3D.new()
	point.position = at
	point.light_color = color
	point.light_energy = power
	point.omni_range = radius
	point.shadow_enabled = false
	_structure.add_child(point)


func _environment() -> void:
	var wrapper := WorldEnvironment.new()
	var scene := Environment.new()
	scene.background_mode = Environment.BG_COLOR
	scene.background_color = Color("#070d18")
	scene.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	scene.ambient_light_color = Color("#899caf")
	scene.ambient_light_energy = 0.67
	wrapper.environment = scene
	add_child(wrapper)


static func _metal(tone: Color, metal: float, glow := 0.0) -> StandardMaterial3D:
	var shader := StandardMaterial3D.new()
	shader.albedo_color = tone
	shader.metallic = metal
	shader.roughness = 0.69
	if glow > 0.0:
		shader.emission_enabled = true
		shader.emission = tone
		shader.emission_energy_multiplier = glow
	return shader
