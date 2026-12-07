extends WorldRoot
## Recorte próprio do bairro Hélix. Nenhum acesso depende do mundo aberto.
## Seis edifícios originais, com suas fachadas/materiais e colisão do próprio mesh.
const MISSION_ID := &"assault_helix_blackout"
const CITY := preload("res://assets/thirdparty/niko_city/district_buildings.glb")
const DESK := preload("res://assets/thirdparty/apollo_orion/PowerDiagnosticsDesk.gltf")
const CANOPY := preload("res://assets/thirdparty/apollo_orion/ServiceCanopy.gltf")
const CRATE := preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Crate3.gltf")
const CONCRETE := preload("res://assets/thirdparty/polyhaven/concrete/concrete_diff_1k.jpg")
const CONCRETE_NORMAL := preload("res://assets/thirdparty/polyhaven/concrete/concrete_nor_gl_1k.jpg")
const CONCRETE_ARM := preload("res://assets/thirdparty/polyhaven/concrete/concrete_arm_1k.jpg")

const ACHROMATIC := Color("#252c31")
const AMBER := Color("#ffc482")
const AQUA := Color("#67d4ca")
const RED := Color("#f37450")
const GAP := 4.7
const SITE_LAYOUT := {
	&"Dispatch": [Vector3(-11.0, 0.0, -6.3), "01  /  DESPACHO", Vector3(-6.4, 3.05, -0.8)],
	&"Clinic": [Vector3(-16.2, 0.0, -26.7), "02  /  CLÍNICA", Vector3(-15.8, 3.2, -22.67)],
	&"TransitAnnexe": [Vector3(-16.0, 0.0, -46.8), "03-A  /  ANEXO DE TRÂNSITO", Vector3(-15.1, 3.2, -42.84)],
	&"Workshop": [Vector3(13.9, 0.0, -33.8), "03-B  /  OFICINA", Vector3(8.47, 3.3, -33.0)],
	&"Residential": [Vector3(19.3, 0.0, -61.4), "04  /  HABITAÇÃO", Vector3(15.3, 4.3, -59.8)],
	&"CivicTower": [Vector3(0.0, 0.0, -70.0), "05  /  TORRE CÍVICA", Vector3(0.0, 4.6, -65.72)],
}
const SPAWNS := {
	&"helix_insertion": Vector3(0, 0.04, 5.8),
	&"helix_cp_clinic": Vector3(0, 0.04, -21.4),
	&"helix_cp_plaza": Vector3(0, 0.04, -55.3),
}
const DEVICES := {
	&"helix_dispatch": Vector3(-4.8, 0.0, -4.2),
	&"helix_transit_link": Vector3(-11.5, 0.0, -41.82),
	&"helix_workshop_link": Vector3(7.05, 0.0, -33.8),
	&"helix_extract": Vector3(0.0, 0.0, -64.2),
}

var mission_runner: MissionRunner
var encounter: EncounterSpawner
var _architecture: Node3D
var _road_markings: Node3D
var _devices: Node3D
var _gate_nodes: Array[AnimatableBody3D] = []
var _gate_status: Array[StandardMaterial3D] = []
var _ground: StandardMaterial3D
var _walkway: StandardMaterial3D
var _wall: StandardMaterial3D
var _steel: StandardMaterial3D
var _warning: StandardMaterial3D
var _guide: StandardMaterial3D
var _road_dash: StandardMaterial3D
var _asset_bounds: Dictionary = {}


func _ready() -> void:
	_architecture = _branch(&"Arquitetura")
	_road_markings = _branch(&"Sinalizacao")
	_devices = _branch(&"Dispositivos")
	_ground = _pbr_concrete(Color("#494949"))
	_walkway = _pbr_concrete(Color("#9a9fa1"))
	_wall = _pbr_concrete(Color("#60656a"))
	_steel = _paint(ACHROMATIC, 0.60)
	_warning = _paint(AMBER, 0.22, 0.72)
	_guide = _paint(AQUA, 0.16, 0.78)
	_road_dash = _paint(Color("#a09680"), 0.03)
	_install_environment()
	_install_street()
	_install_city()
	_install_checkpoints()
	var batch := StaticMeshBatcher.new()
	batch.source_roots = [^"../Sinalizacao"]
	add_child(batch)
	for id: StringName in SPAWNS:
		_spawn(id, SPAWNS[id], id == &"helix_insertion")
	_install_devices()
	super()
	_install_mission()


func _install_city() -> void:
	var district := CITY.instantiate() as Node3D
	district.name = "EdificiosHelix"
	_architecture.add_child(district)
	for child: Node in district.get_children():
		var model := child as MeshInstance3D
		if model == null or not SITE_LAYOUT.has(model.name):
			continue
		var site: Array = SITE_LAYOUT[model.name]
		model.position = site[0]
		model.visibility_range_end = 118.0
		model.visibility_range_end_margin = 12.0
		var shell := StaticBody3D.new()
		shell.name = "Casco"
		shell.collision_layer = PhysicsLayers.WORLD
		shell.collision_mask = 0
		model.add_child(shell)
		var hit := CollisionShape3D.new()
		var skin := model.mesh.create_trimesh_shape()
		skin.backface_collision = true
		hit.name = "Fachada"
		hit.shape = skin
		shell.add_child(hit)
		var board: Vector3 = site[2]
		var side_facing := model.name in [&"Workshop", &"Residential"]
		_sign(site[1], board, AQUA if model.name == &"Clinic" else AMBER,
			-PI * 0.5 if side_facing else 0.0, 0.0095)


func _install_street() -> void:
	_box(_architecture, Vector3(0, -0.27, -32), Vector3(69.0, 0.54, 90.0), _ground, true)
	for side: float in [-1, 1]:
		_box(_architecture, Vector3(side * 7.65, 0.065, -24.0), Vector3(4.6, 0.13, 65.4), _walkway, true)
		_box(_architecture, Vector3(side * 32.68, 2.25, -32.0), Vector3(0.66, 4.50, 89.2), _wall, true)
		_box(_architecture, Vector3(side * 32.31, 3.17, -32.0), Vector3(0.14, 0.16, 89.0), _steel)
		for z: float in [3.0, -9.0, -22.0, -35.0, -47.0, -60.0, -72.0]:
			_box(_architecture, Vector3(side * 32.20, 1.15, z), Vector3(0.30, 2.45, 0.38), _steel)
			_box(_architecture, Vector3(side * 32.04, 1.92, z + 0.2), Vector3(0.055, 0.13, 0.33), _warning)
	for z: float in [12.4, -77.0]:
		_box(_architecture, Vector3(0, 2.30, z), Vector3(65.3, 4.6, 0.65), _wall, true)
		_box(_architecture, Vector3(0, 3.15, z + (0.37 if z < 0 else -0.37)), Vector3(64.8, 0.11, 0.12), _steel)
	for z: float in [4.0, 0.0, -4.0, -8.0, -17.0, -21.0, -25.0, -29.0, -33.0, -37.0, -41.0, -45.0]:
		_box(_road_markings, Vector3(0, 0.012, z), Vector3(0.10, 0.018, 1.50), _road_dash)
	for z: float in [-18.6, -30.2, -42.1, -59.9]:
		for lane: int in 13:
			_box(_road_markings, Vector3(-4.72 + lane * 0.79, 0.018, z),
				Vector3(0.28, 0.012, 1.35), _road_dash)
	_box(_architecture, Vector3(0, 0.046, -61.25), Vector3(25.4, 0.092, 11.6), _walkway, true)
	for side: float in [-1, 1]:
		_box(_road_markings, Vector3(side * 5.45, 0.103, -61.2), Vector3(0.070, 0.034, 9.2), _guide)
		_box(_road_markings, Vector3(side * 5.45, 0.103, -55.7), Vector3(0.84, 0.03, 0.090), _road_dash)
	for offset: Vector3 in [Vector3(-3.20, 0, -17.9), Vector3(3.48, 0, -28.8), Vector3(-3.55, 0, -36.5),
		Vector3(3.58, 0, -44.8), Vector3(-4.2, 0.092, -61.3), Vector3(4.25, 0.092, -56.5),
		Vector3(-22.5, 0, -38.0), Vector3(23.3, 0, -24.9)]:
		_crate_cover(offset, 0.38 if offset.x > 0 else -0.34)
	_canopy_at(Vector3(-7.4, 3.15, -2.0), Vector3(5.3, 0.57, 2.05), -0.03)
	_canopy_at(Vector3(-14.4, 3.40, -21.9), Vector3(6.25, 0.66, 2.38), 0.0)
	_canopy_at(Vector3(-11.5, 3.15, -41.7), Vector3(5.45, 0.68, 2.22), 0.0)
	_canopy_at(Vector3(7.60, 3.15, -33.8), Vector3(5.1, 0.61, 2.28), -PI * 0.5)
	for position: Vector3 in [Vector3(-6.3, 0, -7.9), Vector3(6.38, 0, -18.0), Vector3(-6.05, 0, -25.1),
		Vector3(6.25, 0, -39.5), Vector3(-7.0, 0, -46.6), Vector3(9.7, 0, -58.1), Vector3(-9.7, 0, -64.2)]:
		_streetlight(position, position.z < -20.0)


func _install_checkpoints() -> void:
	_build_gate(-13.05, "01  /  BARREIRA MUNICIPAL", 0)
	_build_gate(-51.88, "02  /  SETOR CÍVICO", 1)


func _build_gate(z: float, title: String, index: int) -> void:
	for side: float in [-1.0, 1.0]:
		_box(_architecture, Vector3(side * (GAP + 14.1), 2.24, z),
			Vector3(28.2, 4.48, 1.12), _wall, true)
		_box(_architecture, Vector3(side * (GAP + 0.65), 2.35, z + 0.55),
			Vector3(1.28, 4.70, 1.85), _steel, true)
		for line: int in 5:
			var x := side * (7.5 + line * 4.95)
			_box(_architecture, Vector3(x, 2.63, z + 0.585), Vector3(0.11, 1.25, 0.10), _steel)
			_box(_architecture, Vector3(x + side * 0.66, 1.72, z + 0.60), Vector3(0.36, 0.08, 0.065), _warning)
	_box(_architecture, Vector3(0, 4.55, z), Vector3(11.3, 0.56, 1.52), _steel, true)
	_sign(title, Vector3(0, 4.56, z + 0.80), AMBER)
	var gate := AnimatableBody3D.new()
	gate.name = "Barreira%d" % (index + 1)
	gate.position = Vector3(0, 1.93, z)
	gate.collision_layer = PhysicsLayers.WORLD
	gate.collision_mask = 0
	_architecture.add_child(gate)
	_gate_nodes.append(gate)
	_box(gate, Vector3.ZERO, Vector3(GAP * 2.0 - 0.05, 3.86, 0.36), _steel)
	_add_box_shape(gate, Vector3.ZERO, Vector3(GAP * 2.0, 3.86, 0.36))
	var lens := _paint(RED, 0.20, 1.20)
	_gate_status.append(lens)
	for column: int in 7:
		var x := -3.96 + column * 1.32
		_box(gate, Vector3(x, 0, 0.23), Vector3(1.22, 3.04, 0.11), _wall)
		_box(gate, Vector3(x, 0, 0.30), Vector3(0.98, 0.075, 0.05), lens)
	_box(_architecture, Vector3(0, 0.026, z + 1.12), Vector3(8.75, 0.031, 0.125), _warning)


func _install_devices() -> void:
	_terminal(&"helix_dispatch", "Abrir o acesso ao distrito", "DESPACHO  /  ACESSO",
		DEVICES[&"helix_dispatch"], PI * 0.18)
	_terminal(&"helix_transit_link", "Reativar enlace do trânsito", "ENLACE A",
		DEVICES[&"helix_transit_link"], 0.0)
	_terminal(&"helix_workshop_link", "Reativar enlace da oficina", "ENLACE B",
		DEVICES[&"helix_workshop_link"], -PI * 0.5)
	_terminal(&"helix_extract", "Transmitir o arquivo de apagão", "TORRE  /  TRANSMISSÃO",
		DEVICES[&"helix_extract"], 0.0)
	_trigger(&"helix_clinic_crossing", Vector3(0, 0.95, -22.0), Vector3(16.4, 2.2, 5.3))
	_trigger(&"helix_civic_defense", Vector3(0, 0.95, -58.95), Vector3(10.0, 2.4, 9.7))
	_beacon(&"helix_civic_defense", Vector3(0.0, 0.10, -58.7))
	_beacon(&"helix_clinic_crossing", Vector3(0.0, 0.05, -21.8))


func _install_mission() -> void:
	encounter = EncounterSpawner.new()
	encounter.name = "Encounters"
	encounter.min_player_distance = 3.55
	add_child(encounter)
	for row: Array in [
		[&"helix_patrol", Vector3(-7.2, 0.07, -27.2)], [&"helix_patrol", Vector3(6.8, 0.07, -25.1)],
		[&"helix_observer", Vector3(0.0, 0.05, -32.7)],
		[&"helix_plaza_west", Vector3(-10.5, 0.14, -62.2)],
		[&"helix_plaza_east", Vector3(10.2, 0.14, -59.0)],
		[&"helix_plaza_reserve", Vector3(12.3, 0.14, -64.9)],
	]:
		var marker := EncounterMarker.new()
		marker.group_id = row[0]
		marker.position = row[1]
		encounter.add_child(marker)
	mission_runner = MissionRunner.new()
	mission_runner.name = "MissionRunner"
	mission_runner.mission_id = MISSION_ID
	mission_runner.encounter_spawner_path = ^"../Encounters"
	mission_runner.scope_path = ^".."
	mission_runner.start_delay_seconds = 0.7
	mission_runner.return_delay_seconds = 9.0
	mission_runner.objective_started.connect(_sync_checkpoint)
	add_child(mission_runner)
	MissionScore.mount(self, self, MISSION_ID)


func _sync_checkpoint(index: int, _objective: ObjectiveDefinition) -> void:
	_open_gate(0, index >= 1)
	_open_gate(1, index >= 4)


func _open_gate(index: int, open: bool) -> void:
	var gate := _gate_nodes[index]
	if bool(gate.get_meta(&"released", false)) == open:
		return
	gate.set_meta(&"released", open)
	# The box is created independently from facade accents. Look it up by path.
	var collision := gate.get_node(^"Collider") as CollisionShape3D
	collision.set_deferred(&"disabled", open)
	var slide := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide.tween_property(gate, ^"position:y", 6.81 if open else 1.93, 0.58)
	var lamp := _gate_status[index]
	lamp.albedo_color = AQUA if open else RED
	lamp.emission = lamp.albedo_color


func _terminal(id: StringName, prompt: String, panel: String, at: Vector3, yaw: float) -> void:
	var device := Interactable.new()
	device.name = id
	device.interaction_id = id
	device.prompt_text = prompt
	device.kind = Interactable.KIND_TERMINAL
	device.enabled = false
	device.position = at + Vector3.UP * 1.16
	device.rotation.y = yaw
	_devices.add_child(device)
	_add_box_shape(device, Vector3.ZERO, Vector3(1.88, 1.6, 1.35))
	_fit(device, DESK, Vector3(0, -1.16, 0), Vector3(1.48, 1.35, 0.82), 0)
	var lamp := _box(device, Vector3(0, 0.13, 0.34), Vector3(0.66, 0.046, 0.07), _steel)
	_sign(panel, at + Vector3.UP * 1.87, AQUA, yaw, 0.0063)
	_beacon(id, at + Vector3.UP * 0.06)
	device.availability_changed.connect(func(enabled: bool) -> void:
		lamp.material_override = _guide if enabled else _steel)
	device.interaction_performed.connect(func(_by: Node) -> void: device.enabled = false)


func _trigger(id: StringName, at: Vector3, size: Vector3) -> void:
	var trigger := MissionTrigger.new()
	trigger.name = id
	trigger.area_id = id
	trigger.position = at
	_devices.add_child(trigger)
	_add_box_shape(trigger, Vector3.ZERO, size)


func _beacon(id: StringName, at: Vector3) -> void:
	var beacon := ObjectiveBeacon.new()
	beacon.beacon_id = id
	beacon.position = at
	beacon.beam_color = AQUA
	_devices.add_child(beacon)


func _spawn(id: StringName, position: Vector3, primary: bool) -> void:
	var start := SpawnPoint.new()
	start.name = id
	start.spawn_id = id
	start.position = position
	start.is_default = primary
	add_child(start)


func _crate_cover(at: Vector3, yaw: float) -> void:
	var cover := Node3D.new()
	cover.position = at
	cover.rotation.y = yaw
	_architecture.add_child(cover)
	_fit(cover, CRATE, Vector3.ZERO, Vector3(1.48, 1.15, 1.32), 0.0)
	# Shape fits the authored crate rather than inserting a visible cube over it.
	var blocker := StaticBody3D.new()
	cover.add_child(blocker)
	_add_box_shape(blocker, Vector3(0, 0.56, 0), Vector3(1.41, 1.12, 1.26))


func _canopy_at(at: Vector3, size: Vector3, yaw: float) -> void:
	_fit(_architecture, CANOPY, at, size, yaw)


func _streetlight(at: Vector3, cold: bool) -> void:
	_box(_architecture, at + Vector3.UP * 1.95, Vector3(0.21, 3.91, 0.23), _steel)
	_box(_architecture, at + Vector3(0, 3.77, 0.41), Vector3(0.40, 0.19, 0.94), _steel)
	_box(_architecture, at + Vector3(0, 3.66, 0.42), Vector3(0.30, 0.052, 0.72),
		_guide if cold else _warning)
	if at.z in [-7.9, -25.1, -39.5, -58.1, -64.2]:
		var bulb := OmniLight3D.new()
		bulb.position = at + Vector3(0, 3.52, 0.39)
		bulb.light_color = AQUA if cold else AMBER
		bulb.light_energy = 1.40
		bulb.omni_range = 8.7
		_architecture.add_child(bulb)


func _install_environment() -> void:
	var atmosphere := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var overcast := ProceduralSkyMaterial.new()
	overcast.sky_top_color = Color("#28373d")
	overcast.sky_horizon_color = Color("#9f9f90")
	overcast.ground_horizon_color = Color("#777a73")
	overcast.ground_bottom_color = Color("#242727")
	overcast.sun_angle_max = 6.5
	sky.sky_material = overcast
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9bbb9")
	env.ambient_light_energy = 0.82
	env.fog_enabled = true
	env.fog_light_color = Color("#6f7977")
	env.fog_density = 0.0065
	atmosphere.environment = env
	add_child(atmosphere)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-23, -45, 0)
	sun.light_energy = 1.35
	sun.light_color = Color("#ffe1ae")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 72.0
	add_child(sun)


func _pbr_concrete(tint: Color) -> StandardMaterial3D:
	var material := _paint(tint, 0.04)
	material.albedo_texture = CONCRETE
	material.normal_enabled = true
	material.normal_texture = CONCRETE_NORMAL
	material.ao_enabled = true
	material.ao_texture = CONCRETE_ARM
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness_texture = CONCRETE_ARM
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.41
	return material


func _paint(tint: Color, steelness: float, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = steelness
	material.roughness = 0.66
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = glow
	return material


func _fit(parent: Node3D, pack: PackedScene, at: Vector3, size: Vector3, yaw: float) -> void:
	var model := pack.instantiate() as Node3D
	var wrapper := Node3D.new()
	wrapper.position = at
	wrapper.rotation.y = yaw
	parent.add_child(wrapper)
	wrapper.add_child(model)
	var key := pack.resource_path
	if not _asset_bounds.has(key):
		var original := model.global_transform.affine_inverse()
		var merged := AABB()
		var started := false
		for part: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			var rect := (original * mesh.global_transform) * mesh.get_aabb()
			merged = merged.merge(rect) if started else rect
			started = true
		if model is MeshInstance3D:
			merged = (model as MeshInstance3D).get_aabb()
		_asset_bounds[key] = merged
	var bounds: AABB = _asset_bounds[key]
	var span := bounds.size.max(Vector3.ONE * 0.001)
	model.scale = size / span
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * model.scale


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material,
		collision: bool = false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = material
	if not collision:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	if collision:
		var blocker := StaticBody3D.new()
		blocker.collision_layer = PhysicsLayers.WORLD
		blocker.collision_mask = 0
		mesh.add_child(blocker)
		_add_box_shape(blocker, Vector3.ZERO, size)
	return mesh


func _add_box_shape(parent: Node3D, at: Vector3, dimensions: Vector3) -> void:
	var collider := CollisionShape3D.new()
	collider.name = "Collider"
	collider.position = at
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collider.shape = shape
	parent.add_child(collider)


func _sign(text: String, at: Vector3, tint: Color, yaw: float = 0.0, pixel: float = 0.008) -> void:
	var sign := Label3D.new()
	sign.position = at
	sign.rotation.y = yaw
	sign.text = text
	sign.font_size = 46
	sign.outline_size = 10
	sign.pixel_size = pixel
	sign.modulate = tint
	sign.visibility_range_end = 50.0
	_architecture.add_child(sign)


func _branch(node_name: StringName) -> Node3D:
	var branch := Node3D.new()
	branch.name = node_name
	add_child(branch)
	return branch
