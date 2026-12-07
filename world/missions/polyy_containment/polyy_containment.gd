extends WorldRoot
## Dedicated rescue interior. The nine civilians are behind protective panes,
## never part of the hostile/loot groups. Nearby bays stream original models.
const ROSTER := preload("res://world/missions/polyy_containment/crew_manifest.gd")
const ID := &"assault_polyy_containment"
const ICE := Color("#91eff7")
const GOLD := Color("#ffb677")
const AMETHYST := Color("#b881f1")
const BAY_Z: Array[float] = [-1.2, -24.9, -49.7]
const CONTROL_SCENES := {&"polyy_call": "diplomat", &"polyy_power": "mechanic", &"polyy_extract": "pilot"}

var mission_runner: MissionRunner
var _arch: Node3D
var _devices: Node3D
var _crew: Node3D
var _alloy: StandardMaterial3D
var _carbon: StandardMaterial3D
var _floor: StandardMaterial3D
var _glass: StandardMaterial3D
var _bead: StandardMaterial3D
var _amber: StandardMaterial3D
var _violet: StandardMaterial3D
var _lock: StandardMaterial3D
var _gates: Array[StaticBody3D] = []
var _bays: Array[Node3D] = []
var _timer := 0.0
var _pending: Dictionary = {}
var _actors: Dictionary = {}


func _ready() -> void:
	_arch = _branch("Estrutura")
	_devices = _branch("Controles")
	_crew = _branch("TripulacaoResgatada")
	_alloy = _paint(Color("#48535d"), .64)
	_carbon = _paint(Color("#1c232b"), .45)
	_floor = _paint(Color("#252d37"), .22)
	_glass = _paint(Color(.18, .60, .75, .092), .06)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bead = _paint(ICE, .14, .95)
	_amber = _paint(GOLD, .16, 1.0)
	_violet = _paint(AMETHYST, .15, .75)
	_lock = _paint(Color("#de6e63"), .20, 1.2)
	_atmosphere()
	_geometry()
	_spawn(&"polyy_insertion", Vector3(0, .062, 3.35), true)
	_spawn(&"polyy_cp_ramp", Vector3(0, .062, -7.55))
	_spawn(&"polyy_cp_cargo", Vector3(0, .062, -30.6))
	_spawn(&"polyy_cp_nexus", Vector3(0, .062, -44.8))
	_comm(&"polyy_call", "Ouvir o diplomata", "01   /   RESGATE", Vector3(-3.56, 0, -.85))
	_comm(&"polyy_power", "Restaurar alimentação", "02   /   MANUTENÇÃO", Vector3(3.66, 0, -25.6))
	_comm(&"polyy_extract", "Autorizar a retirada", "03   /   CONTROLE DE SAÍDA", Vector3(-3.58, 0, -52.0))
	for i: int in BAY_Z.size():
		_bays.append(_branch("Abrigados_%02d" % (i + 1), _crew))
	super()
	_wire_mission()
	_tick_crew()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = .21
	_tick_crew()


func _tick_crew() -> void:
	if player == null:
		return
	for i: int in ROSTER.CREW.size():
		var entry: Array = ROSTER.CREW[i]
		var side: Node3D = _bays[floori(i / 3.0)]
		var role := String(entry[0])
		var depth := absf(player.position.z - BAY_Z[floori(i / 3.0)])
		var root := _actors.get(role) as Node3D
		if depth >= 25.0 and is_instance_valid(root):
			_actors.erase(role)
			root.queue_free()
		if depth > 14.2 or is_instance_valid(root):
			continue
		var path := ROSTER.path_for(role)
		if not _pending.has(role):
			if ResourceLoader.load_threaded_request(path, "PackedScene", false) == OK:
				_pending[role] = true
			continue
		var status := ResourceLoader.load_threaded_get_status(path)
		if status != ResourceLoader.THREAD_LOAD_LOADED:
			continue
		_pending.erase(role)
		var model := ResourceLoader.load_threaded_get(path) as PackedScene
		if model == null:
			continue
		var visual := model.instantiate() as Node3D
		visual.name = "Civil_" + role
		visual.position = entry[3]
		visual.rotation.y = float(entry[4])
		side.add_child(visual)
		_actors[role] = visual
		var native_player := _animator(visual)
		var idle := ROSTER.clip(native_player, entry[2])
		if idle != &"":
			native_player.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
			native_player.play(idle)
			native_player.seek(float(i % 5) * .48)
		var plaque := Label3D.new()
		plaque.position.y = 2.1
		plaque.text = entry[1]
		plaque.modulate = ICE
		plaque.pixel_size = .0041
		plaque.font_size = 38
		plaque.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		visual.add_child(plaque)


func _geometry() -> void:
	# Continuous main corridor, recessed and fully sealed crew pockets on alternating sides.
	_hall(0.0, 11.0, 3.8, _bead)
	_hall(-14.0, 17.0, 4.2, _amber)
	_hall(-25.7, 6.4, 4.3, _bead)
	_hall(-36.1, 14.5, 5.25, _amber)
	_hall(-50.2, 13.85, 4.7, _violet)
	_wall(Vector3(0, 1.94, 5.64), Vector3(10.12, 3.89, .4), _carbon)
	_wall(Vector3(0, 2.22, -57.31), Vector3(10.12, 4.44, .38), _carbon)
	for side: float in [-1.0, 1.0]:
		var bays: Array = [Vector2(-54.48, -44.80), Vector2(-5.15, 4.98)] if side < 0.0 else [Vector2(-28.45, -20.74)]
		var border := -57.4
		for bay: Vector2 in bays:
			_edge(side, border, bay.x, _carbon)
			_bay(side, bay.x, bay.y)
			border = bay.y
		_edge(side, border, 5.63, _carbon)
	_gate(-5.98)
	_gate(-29.02)
	_gate(-43.25)
	for side: float in [-1.0, 1.0]:
		_cover(Vector3(side * 3.32, 0, -11.7))
		_cover(Vector3(side * 2.8, 0, -17.9))
		_cover(Vector3(side * 3.31, 0, -33.7))
		_cover(Vector3(side * 2.78, 0, -39.05))
		_cover(Vector3(side * 2.55, 0, -48.8))
	_sign("ALA 01    /    TRIAGEM", Vector3(0, 3.04, -5.77), ICE)
	_sign("ALA 02    /    DEPÓSITOS", Vector3(0, 3.36, -28.86), GOLD)
	_sign("ALA 03    /    NÓ DE CONTENÇÃO", Vector3(0, 3.6, -43.08), AMETHYST)
	_rail_lamps()


func _hall(z: float, extent: float, roof: float, strip: Material) -> void:
	_wall(Vector3(0, -.15, z), Vector3(10.18, .3, extent), _floor)
	_wall(Vector3(0, roof, z), Vector3(10.18, .3, extent), _carbon)
	for edge: float in [-1.0, 1.0]:
		_box(_arch, Vector3(edge * 2.6, .016, z), Vector3(.038, .02, extent - .12), strip)
	for row: int in range(1, ceili(extent / 2.75)):
		var at := z - extent * .5 + row * 2.75
		if at > z + extent * .5 - .25:
			break
		_box(_arch, Vector3(0, roof - .19, at), Vector3(9.79, .30, .24), _alloy)
		_box(_arch, Vector3(0, roof - .356, at), Vector3(2.17, .034, .15), strip)
		_box(_arch, Vector3(0, .012, at), Vector3(9.9, .018, .031), _alloy)


func _edge(side: float, start: float, stop: float, fill: Material) -> void:
	if stop > start:
		_wall(Vector3(side * 5.01, 2.34, (start + stop) * .5), Vector3(.26, 4.68, stop - start), fill)


func _bay(side: float, start: float, stop: float) -> void:
	var middle := (start + stop) / 2.0
	var extent := stop - start
	var x := side * 7.13
	_wall(Vector3(x, -.145, middle), Vector3(4.3, .29, extent), _floor)
	_wall(Vector3(x, 3.35, middle), Vector3(4.25, .23, extent), _carbon)
	_wall(Vector3(side * 9.29, 1.58, middle), Vector3(.25, 3.26, extent), _alloy)
	for z: float in [start + .05, stop - .05]:
		_wall(Vector3(x, 1.57, z), Vector3(4.24, 3.17, .24), _alloy)
	_wall(Vector3(side * 5.02, 2.3, middle), Vector3(.11, 4.60, extent), _glass)
	_box(_arch, Vector3(side * 5.01, .30, middle), Vector3(.31, .61, extent), _alloy)
	_box(_arch, Vector3(side * 5.01, 3.15, middle), Vector3(.31, .36, extent), _alloy)
	for fraction: float in [.02, .35, .66, .98]:
		var z := lerpf(start, stop, fraction)
		_box(_arch, Vector3(side * 5.01, 1.57, z), Vector3(.32, 3.15, .14), _carbon)
	_light(Vector3(side * 7.14, 2.94, middle), ICE, 1.13, 6.7)


func _gate(z: float) -> void:
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(side * 3.68, 1.84, z), Vector3(2.69, 3.69, .5), _carbon)
	_wall(Vector3(0, 3.64, z), Vector3(10.04, .51, .5), _carbon)
	var body := StaticBody3D.new()
	body.name = "PortaBlindada"
	body.position = Vector3(0, 1.69, z)
	body.collision_mask = 0
	_arch.add_child(body, true)
	_gates.append(body)
	_shape(body, Vector3.ZERO, Vector3(4.72, 3.4, .32))
	_box(body, Vector3.ZERO, Vector3(4.72, 3.38, .338), _alloy)
	for x: float in [-1.72, -1.25, 1.25, 1.72]:
		_box(body, Vector3(x, 0, .18), Vector3(.12, 2.69, .08), _carbon)
	_box(body, Vector3(0, .34, .20), Vector3(.73, .08, .045), _lock)


func _cover(at: Vector3) -> void:
	_wall(at + Vector3.UP * .56, Vector3(1.16, 1.12, 1.48), _carbon)
	_box(_arch, at + Vector3(0, .93, .75), Vector3(1.11, .08, .022), _alloy)
	_box(_arch, at + Vector3(0, .13, .75), Vector3(1.11, .08, .022), _alloy)


func _comm(id: StringName, text: String, title: String, at: Vector3) -> void:
	var terminal := Interactable.new()
	terminal.name = id
	terminal.interaction_id = id
	terminal.prompt_text = text
	terminal.kind = Interactable.KIND_TERMINAL
	terminal.enabled = false
	terminal.position = at + Vector3.UP
	_devices.add_child(terminal)
	_shape(terminal, Vector3.ZERO, Vector3(1.7, 1.54, 1.38))
	_box(terminal, Vector3(0, -.51, 0), Vector3(.25, .96, .41), _alloy)
	_box(terminal, Vector3(0, -.02, 0), Vector3(.96, .2, .53), _carbon)
	var light := _box(terminal, Vector3(0, .084, .09), Vector3(.73, .035, .24), _lock)
	_sign(title, at + Vector3(0, 1.76, -.05), ICE)
	var beacon := ObjectiveBeacon.new()
	beacon.beacon_id = id
	beacon.position = at + Vector3.UP * .14
	beacon.beam_color = ICE
	_devices.add_child(beacon, true)
	terminal.availability_changed.connect(func(active: bool) -> void:
		light.material_override = _bead if active else _lock
	)
	terminal.interaction_performed.connect(func(_actor: Node) -> void:
		terminal.enabled = false
		_gesture(String(CONTROL_SCENES[id]))
	)


func _gesture(role: String) -> void:
	var actor := _actors.get(role) as Node3D
	if actor == null:
		return
	var anim := _animator(actor)
	var gest := ROSTER.clip(anim, "Hand Over" if role == "diplomat" else "Interact")
	if gest != &"":
		var idle := anim.current_animation
		anim.play(gest, .16)
		anim.queue(idle)


func _wire_mission() -> void:
	var encounter := EncounterSpawner.new()
	encounter.name = "Encounters"
	encounter.min_player_distance = 2.6
	add_child(encounter)
	var spots: Array[Vector3] = [
		Vector3(-3.06, .08, -15.0), Vector3(3.32, .08, -15.9), Vector3(.10, .08, -20.01),
		Vector3(3.28, .08, -35.12), Vector3(-3.25, .08, -36.9), Vector3(0, .08, -40.8),
		Vector3(.10, .08, -51.2),
	]
	for i: int in spots.size():
		var marker := EncounterMarker.new()
		marker.group_id = StringName("polyy_wave_%d" % i)
		marker.position = spots[i]
		encounter.add_child(marker, true)
	mission_runner = MissionRunner.new()
	mission_runner.name = "MissionRunner"
	mission_runner.mission_id = ID
	mission_runner.scope_path = ^".."
	mission_runner.encounter_spawner_path = ^"../Encounters"
	mission_runner.start_delay_seconds = .9
	mission_runner.return_delay_seconds = 9.0
	mission_runner.objective_started.connect(_sync_stage)
	add_child(mission_runner)
	MissionScore.mount(self, self, ID)


func _sync_stage(index: int, _objective: ObjectiveDefinition) -> void:
	for i: int in _gates.size():
		var gate := _gates[i]
		var shape := gate.get_child(0) as CollisionShape3D
		if index < [1, 3, 4][i] or shape.disabled:
			continue
		shape.set_deferred(&"disabled", true)
		create_tween().tween_property(gate, ^"position:y", 6.1, .56).set_trans(Tween.TRANS_CUBIC)


func _atmosphere() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#10131c")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a4b0c4")
	environment.ambient_light_energy = .8
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	add_child(world_env)


func _rail_lamps() -> void:
	for index: int in 6:
		var z := 3.22 - index * 10.32
		_light(Vector3(-1.25 if index % 2 == 0 else 1.25, 3.44, z),
			ICE if index % 2 == 0 else GOLD, 1.62, 9.5)


func _light(at: Vector3, color: Color, energy: float, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.shadow_enabled = false
	_arch.add_child(lamp)


func _spawn(id: StringName, at: Vector3, first := false) -> void:
	var point := SpawnPoint.new()
	point.spawn_id = id
	point.is_default = first
	point.position = at
	add_child(point, true)


func _sign(text: String, at: Vector3, color: Color) -> void:
	var sign := Label3D.new()
	sign.text = text
	sign.position = at
	sign.modulate = color
	sign.font_size = 42
	sign.pixel_size = .0059
	sign.outline_size = 5
	_arch.add_child(sign)


func _wall(at: Vector3, size: Vector3, material: Material) -> void:
	_box(_arch, at, size, material)
	var solid := StaticBody3D.new()
	solid.position = at
	solid.collision_mask = 0
	_arch.add_child(solid, true)
	_shape(solid, Vector3.ZERO, size)


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var piece := BoxMesh.new()
	piece.size = size
	var geometry := MeshInstance3D.new()
	geometry.mesh = piece
	geometry.material_override = material
	geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	geometry.position = at
	parent.add_child(geometry, true)
	return geometry


func _shape(body: CollisionObject3D, at: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	body.add_child(shape)


func _branch(title: String, parent: Node3D = null) -> Node3D:
	var node := Node3D.new()
	node.name = title
	(parent if parent != null else self).add_child(node)
	return node


static func _animator(visual: Node3D) -> AnimationPlayer:
	var matches := visual.find_children("*", "AnimationPlayer", true, false)
	return (matches[0] as AnimationPlayer) if not matches.is_empty() else null


static func _paint(color: Color, metal: float, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .52
	material.metallic = metal
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material
