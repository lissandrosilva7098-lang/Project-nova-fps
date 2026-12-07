extends WorldRoot
## Convés fechado. Os nove equipamentos são FBXs originais convertidos para
## GLB PBR; a arquitetura apenas os posiciona e dá função à operação.
const ID := &"campaign_support_deck"
const ASSETS := "res://assets/thirdparty/scifiprops_native/"
const AMBER := Color("#ffbe76")
const CYAN := Color("#8ae7ee")

var mission_runner: MissionRunner
var _shells: Node3D
var _equipment: Node3D
var _devices: Node3D
var _steel: StandardMaterial3D
var _matte: StandardMaterial3D
var _deck: StandardMaterial3D
var _marker: StandardMaterial3D
var _signal: StandardMaterial3D
var _warning: StandardMaterial3D
var _lamps: Array[OmniLight3D] = []
var _gates: Array[StaticBody3D] = []


func _ready() -> void:
	_shells = _branch("Compartimentos")
	_equipment = _branch("ScifiProps")
	_devices = _branch("Operacao")
	_steel = _paint(Color("#49535a"), .68)
	_matte = _paint(Color("#25292e"), .52)
	_deck = _paint(Color("#35383a"), .39)
	_marker = _paint(AMBER, .2, .83)
	_signal = _paint(Color("#172c31"), .38, .3)
	_warning = _paint(Color("#ba5349"), .2, 1.03)
	_environment()
	_build()
	_spawn(&"support_spawn", Vector3(0, .065, 2.8), true)
	_spawn(&"support_cp_cargo", Vector3(0, .065, -8.58))
	_spawn(&"support_cp_lab", Vector3(0, .065, -25.76))
	super()
	_mission()


func _build() -> void:
	_room(-1.5, 12.4, 6.40, 4.1, 1)
	_room(-15.9, 16.5, 7.05, 4.6, 2)
	_room(-34.9, 21.6, 7.40, 5.12, 3)
	_shutter(-7.64, 6.65)
	_shutter(-24.08, 7.19)
	_bulkhead(4.74, 6.40, 4.1)
	_bulkhead(-45.81, 7.40, 5.12)
	_prop("generator", "Gerador", Vector3(-4.31, 0, -3.13), .58, 0)
	_prop("bench", "Banco", Vector3(5.49, 0, 2.19), 1.08, 0)
	_prop("chair", "Cadeira", Vector3(4.88, 0, -.27), .28, .95)
	_prop("lamp", "LampadaEntrada", Vector3(3.28, 2.54, -4.10), 1.6, PI / 2.0, false)
	_prop("barrel", "BarrilEntrada", Vector3(5.17, 0, -4.89), .94, .53)
	_prop("barrel", "BarrilCargaA", Vector3(-4.34, 0, -13.13), 1.13, -.28)
	_prop("barrel", "BarrilCargaB", Vector3(4.37, 0, -18.3), 1.13, .66)
	_prop("container", "ContainerLacrado", Vector3(-4.52, 0, -20.91), 1.33, -.02)
	_prop("locker", "Armario", Vector3(5.66, 0, -36.16), 1.08, PI / 2.0)
	_prop("chamber", "Camara", Vector3(-4.72, 0, -38.47), 1.25, PI * .43)
	_prop("control_panel", "PainelDeControle", Vector3(.0, 0, -43.35), 1.1, 0)
	_prop("lamp", "LampadaInspecao", Vector3(-4.07, 2.91, -39.32), 1.68, PI / 2.0, false)
	_comm(&"support_generator", "Religar gerador", Vector3(-3.99, 0, -1.59), "ENERGIA   /   VOLTAR AO SERVIÇO")
	_comm(&"support_container", "Retirar módulo de dados", Vector3(-4.47, 0, -19.98), "CARGA   /   MÓDULO LACRADO")
	_comm(&"support_locker", "Recolher célula de alimentação", Vector3(5.59, 0, -35.04), "ARMÁRIO   /   CÉLULA DE RESERVA")
	_comm(&"support_chamber", "Sincronizar câmara", Vector3(-4.59, 0, -37.41), "INSPEÇÃO   /   CÂMARA DE LEITURA")
	_comm(&"support_panel", "Enviar relatório a Limiar", Vector3(.0, 0, -42.71), "TELEMETRIA   /   TRANSMISSÃO")
	_sign("01  /  ENERGIA", Vector3(0, 3.11, -7.40), AMBER)
	_sign("02  /  CARGA E RECURSOS", Vector3(0, 3.15, -23.91), AMBER)
	_sign("03  /  CÂMARA DE INSPEÇÃO", Vector3(0, 3.28, -44.97), CYAN)
	_cover(Vector3(-3.58, .55, -12.15))
	_cover(Vector3(3.48, .55, -15.1))
	_cover(Vector3(-3.65, .55, -29.85))
	_cover(Vector3(3.67, .55, -32.24))
	for point: Vector3 in [Vector3(-3.0, 3.0, -.98), Vector3(2.8, 3.12, -5.2),
		Vector3(-4.06, 3.78, -12.5), Vector3(4.08, 3.78, -18.8),
		Vector3(-4.62, 4.2, -30.4), Vector3(4.67, 4.2, -38.88)]:
		_lamp(point)


func _room(z: float, depth: float, half: float, ceiling: float, panel: int) -> void:
	_solid(_shells, Vector3(0, -.17, z), Vector3(half * 2.0, .34, depth), _deck)
	_solid(_shells, Vector3(0, ceiling, z), Vector3(half * 2.0, .3, depth), _matte)
	for side: float in [-1.0, 1.0]:
		_solid(_shells, Vector3(side * half, ceiling * .5, z), Vector3(.35, ceiling, depth), _steel)
		_mesh(_shells, Vector3(side * (half - .16), .30, z),
			Vector3(.065, .12, depth - .12), _marker if panel <= 2 else _signal)
		_mesh(_shells, Vector3(side * 1.61, .016, z), Vector3(.038, .016, depth - .12), _signal)
		for row: int in range(1, ceili(depth / 2.7)):
			var bay := z - depth / 2.0 + row * 2.7
			_mesh(_shells, Vector3(side * (half - .17), ceiling * .50, bay),
				Vector3(.30, ceiling * .87, .40), _matte)
			_mesh(_shells, Vector3(0, ceiling - .205, bay), Vector3(half * 1.94, .22, .22), _steel)
			_mesh(_shells, Vector3(side * 2.05, ceiling - .328, bay), Vector3(1.22, .027, .18), _signal)


func _bulkhead(z: float, half: float, height: float) -> void:
	_solid(_shells, Vector3(0, height * .5, z), Vector3(half * 2.06, height, .44), _steel)


func _shutter(z: float, half: float) -> void:
	for side: float in [-1.0, 1.0]:
		var w := half - 2.65
		_solid(_shells, Vector3(side * (2.65 + w * .5), 2.25, z), Vector3(w, 4.52, .40), _matte)
	_solid(_shells, Vector3(0, 3.56, z), Vector3(5.42, .42, .40), _matte)
	var gate := StaticBody3D.new()
	gate.position = Vector3(0, 1.68, z)
	gate.name = "Comporta"
	gate.collision_mask = 0
	_shells.add_child(gate, true)
	_gates.append(gate)
	_shape(gate, Vector3.ZERO, Vector3(5.31, 3.38, .27))
	_mesh(gate, Vector3.ZERO, Vector3(5.31, 3.38, .29), _steel)
	for x: float in [-2.10, -1.31, 1.31, 2.10]:
		_mesh(gate, Vector3(x, 0, .17), Vector3(.11, 2.84, .05), _matte)
	_mesh(gate, Vector3(0, .45, .181), Vector3(.66, .104, .046), _warning)


func _prop(item: String, node_name: String, pos: Vector3, scale_by: float, yaw: float,
		solid := true) -> void:
	var path := ASSETS + item + ".glb"
	var source := load(path) as PackedScene
	if source == null:
		return
	var model := source.instantiate() as Node3D
	model.name = node_name
	model.position = pos
	model.scale = Vector3.ONE * scale_by
	model.rotation.y = yaw
	_equipment.add_child(model)
	# A rigid, inexpensive collider fitted to the actual imported model.
	var bounds: AABB
	var found := false
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		var art := part as MeshInstance3D
		var offset := model.global_transform.affine_inverse() * art.global_transform
		var local_bounds: AABB = offset * art.get_aabb()
		bounds = bounds.merge(local_bounds) if found else local_bounds
		found = true
		art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if found and solid:
		var body := StaticBody3D.new()
		body.collision_mask = 0
		body.position = pos
		body.rotation.y = yaw
		_equipment.add_child(body, true)
		var dimensions := bounds.size * scale_by * Vector3(.94, .985, .94)
		_shape(body, bounds.get_center() * scale_by, dimensions)


func _comm(id: StringName, text: String, pos: Vector3, description: String) -> void:
	var action := Interactable.new()
	action.name = id
	action.interaction_id = id
	action.prompt_text = text
	action.enabled = false
	action.kind = Interactable.KIND_TERMINAL
	action.position = pos + Vector3.UP
	_devices.add_child(action)
	_shape(action, Vector3.ZERO, Vector3(1.8, 1.45, 1.28))
	var strip := _mesh(action, Vector3(0, .07, -.14), Vector3(.44, .028, .044), _warning)
	_sign(description, pos + Vector3(0, 1.8, -.18), AMBER)
	var guide := ObjectiveBeacon.new()
	guide.beacon_id = id
	guide.beam_color = CYAN
	guide.position = pos + Vector3.UP * .1
	_devices.add_child(guide, true)
	action.availability_changed.connect(func(available: bool) -> void:
		strip.material_override = _marker if available else _warning
	)
	action.interaction_performed.connect(func(_user: Node) -> void: action.enabled = false)


func _mission() -> void:
	var spawner := EncounterSpawner.new()
	spawner.name = "Encounters"
	spawner.min_player_distance = 2.5
	add_child(spawner)
	for mark: Array in [
		[&"support_cargo_patrol", Vector3(-4.89, .08, -15.3)],
		[&"support_cargo_patrol", Vector3(4.93, .08, -16.22)],
		[&"support_cargo_rear", Vector3(.1, .08, -20.95)],
		[&"support_lab_watch", Vector3(.25, .08, -37.35)],
	]:
		var spawn := EncounterMarker.new()
		spawn.group_id = mark[0]
		spawn.position = mark[1]
		spawner.add_child(spawn, true)
	mission_runner = MissionRunner.new()
	mission_runner.name = "MissionRunner"
	mission_runner.mission_id = ID
	mission_runner.scope_path = ^".."
	mission_runner.encounter_spawner_path = ^"../Encounters"
	mission_runner.start_delay_seconds = .66
	mission_runner.return_delay_seconds = 9.0
	mission_runner.objective_started.connect(_stage)
	add_child(mission_runner)
	MissionScore.mount(self, self, ID)


func _stage(index: int, _objective: ObjectiveDefinition) -> void:
	if index >= 1:
		for light: OmniLight3D in _lamps:
			light.light_energy = 1.43
		_signal.albedo_color = CYAN
		_signal.emission = CYAN
		_signal.emission_energy_multiplier = 1.05
	for i: int in _gates.size():
		var gate := _gates[i]
		var hit := gate.get_child(0) as CollisionShape3D
		if index >= [1, 3][i] and not hit.disabled:
			hit.set_deferred(&"disabled", true)
			create_tween().tween_property(gate, ^"position:y", 6.1, .53).set_trans(Tween.TRANS_CUBIC)


func _sign(text: String, at: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.position = at
	label.font_size = 40
	label.pixel_size = .0058
	label.outline_size = 5
	_shells.add_child(label, true)


func _spawn(id: StringName, at: Vector3, first := false) -> void:
	var marker := SpawnPoint.new()
	marker.name = id
	marker.spawn_id = id
	marker.is_default = first
	marker.position = at
	add_child(marker)


func _branch(title: String) -> Node3D:
	var child := Node3D.new()
	child.name = title
	add_child(child)
	return child


func _lamp(at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = CYAN
	lamp.light_energy = .22
	lamp.omni_range = 9.25
	lamp.shadow_enabled = false
	_shells.add_child(lamp)
	_lamps.append(lamp)


func _cover(at: Vector3) -> void:
	_solid(_shells, at, Vector3(1.24, 1.1, 1.68), _matte)
	_mesh(_shells, at + Vector3(0, .39, .85), Vector3(1.09, .105, .06), _steel)


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#131a22")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#afadb9")
	env.ambient_light_energy = .72
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = env
	add_child(atmosphere)


func _solid(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	_mesh(parent, pos, size, material)
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_mask = 0
	parent.add_child(body, true)
	_shape(body, Vector3.ZERO, size)


func _shape(parent: CollisionObject3D, at: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.position = at
	collider.shape = box
	parent.add_child(collider)


func _mesh(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var node := MeshInstance3D.new()
	node.position = pos
	node.mesh = box
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)
	return node


static func _paint(color: Color, metal: float, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .56
	material.metallic = metal
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material
