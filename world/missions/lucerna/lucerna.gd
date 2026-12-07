extends WorldRoot
## Reserva experimental isolada das Planícies de Vidro: vale, travessia física e
## estufa construída sobre terreno contínuo, com pontos de campo jogáveis.
const ID := &"terra_biodome_lucerna"
const FOREST := preload("res://world/missions/lucerna/lucerna_forest.gd")
const GROUND := preload("res://world/earth/earth_ground.gdshader")
const FOREST_FLOOR := preload("res://assets/earth/terrain/forest_ground_04_diff_1k.webp")
const FOREST_NORMAL := preload("res://assets/earth/terrain/forest_ground_04_nor_gl_1k.webp")
const STONE := preload("res://assets/earth/terrain/aerial_grass_rock_diff_1k.webp")
const HONEY := preload("res://assets/thirdparty/apollo_orion/HoneycombFloor.gltf")
const DESK := preload("res://assets/thirdparty/apollo_orion/PowerDiagnosticsDesk.gltf")
const CART := preload("res://assets/thirdparty/apollo_orion/ServiceCart.gltf")
const CANOPY := preload("res://assets/thirdparty/apollo_orion/ServiceCanopy.gltf")
const COLUMN := preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_Pipes.gltf")
const CUPBOARD := preload("res://assets/thirdparty/earth_bastille/service_cupboard.glb")
const ARCHIVE := preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Computer.gltf")
const DAY_HDR := "res://assets/thirdparty/ambientcg_day_sky/DaySkyHDRI054A_4K_HDR.exr"
const DAY_LDR := "res://assets/thirdparty/ambientcg_day_sky/DaySkyHDRI054A_4K_TONEMAPPED.jpg"
const DAY_RESERVE := preload("res://assets/thirdparty/allsky/overcast_low_4096.webp")
const MIN_X := -43.0
const MIN_Z := -60.0
const CELL_SIZE := 2.0
const CELLS_X := 43
const CELLS_Z := 43
const GREENHOUSE := Vector2(-7.0, -30.0)
const GLASS_DECK := 0.69
const CAUSEWAY := 0.88
const WATERLINE := -0.63
const AQUA := Color("#9de5c7")
const GOLD := Color("#facc87")
const OUTPOST := Vector2(13.0, -46.0)
const TRAILS := [
	[Vector2(-11.4, 20.0), Vector2(-10.6, 11.3), Vector2(-7.0, 3.0), Vector2(-7.0, -22.3)],
	[Vector2(-7.0, -22.3), Vector2(-14.8, -22.3), Vector2(-21.8, -23.9)],
	[Vector2(-7.0, -37.4), Vector2(-6.0, -42.9), Vector2(3.3, -43.0), Vector2(13.0, -46.0)],
]

var mission_runner: MissionRunner
var encounter: EncounterSpawner
var _structures: Node3D
var _devices: Node3D
var _woodland: Node3D
var _ground_heights: PackedFloat32Array
var _fit_bounds: Dictionary = {}
var _steel: StandardMaterial3D
var _tread: StandardMaterial3D
var _glass: StandardMaterial3D
var _guide: StandardMaterial3D
var _warning: StandardMaterial3D
var _panorama: PanoramaSkyMaterial


func _ready() -> void:
	_structures = _branch(&"Pesquisa")
	_devices = _branch(&"Dispositivos")
	_woodland = _branch(&"Bosque")
	_steel = _make_paint(Color("#333e3d"), 0.58)
	_tread = _make_paint(Color("#787469"), 0.22)
	_guide = _make_paint(AQUA, 0.1, 0.66)
	_warning = _make_paint(GOLD, 0.2, 0.72)
	_glass = _make_paint(Color(0.40, 0.71, 0.67, 0.25), 0.08)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_environment()
	_terrain()
	_water()
	_paths()
	_boundaries()
	_bridge()
	_greenhouse()
	_field_stations()
	FOREST.new().scatter(_woodland, height_at, _avoid_disturbance)
	_spawn(&"lucerna_entry", Vector2(-11.4, 17.75), true)
	_spawn(&"lucerna_cp_glass", Vector2(-7.0, -24.1), false, GLASS_DECK)
	_spawn(&"lucerna_cp_relay", Vector2(-5.4, -39.8))
	_trigger(&"lucerna_crossing", Vector3(-7.0, 1.55, -24.65), Vector3(7.4, 2.0, 4.0))
	_beacon(&"lucerna_crossing", Vector3(-7, GLASS_DECK + 0.03, -24.8))
	_trigger(&"lucerna_defense", Vector3(-4.8, 1.05, -41.6), Vector3(11.8, 2.9, 10.4))
	_beacon(&"lucerna_defense", _surface(Vector2(-5.0, -41.4), 0.10))
	super()
	_install_mission()


func _branch(branch_name: StringName) -> Node3D:
	var branch := Node3D.new()
	branch.name = branch_name
	add_child(branch)
	return branch


func _river(x: float) -> float:
	return -10.7 + 2.7 * sin(x * 0.091 + 0.45)


func _profile(p: Vector2) -> float:
	var bend := absf(p.y - _river(p.x))
	var soil := 0.55 + sin(p.x * 0.124 + 0.5) * 0.39 + cos(p.y * 0.143 + p.x * 0.074) * 0.30
	var boundary := maxf(0.0, absf(p.x) - 29.0)
	soil += boundary * 0.093 * (1.0 + 0.24 * sin(p.y * 0.12))
	soil -= 2.43 * (1.0 - smoothstep(2.1, 7.65, bend))
	var glass_edge := maxf(absf(p.x - GREENHOUSE.x) - 5.8, absf(p.y - GREENHOUSE.y) - 8.1)
	soil = lerpf(0.43, soil, smoothstep(0.0, 3.35, glass_edge))
	var shelter_edge := maxf(absf(p.x - OUTPOST.x) - 4.6, absf(p.y - OUTPOST.y) - 3.9)
	soil = lerpf(0.46, soil, smoothstep(0.0, 2.40, shelter_edge))
	return soil


func _terrain() -> void:
	_ground_heights.resize((CELLS_X + 1) * (CELLS_Z + 1))
	var mat := ShaderMaterial.new()
	mat.shader = GROUND
	mat.set_shader_parameter(&"forest_floor", FOREST_FLOOR)
	mat.set_shader_parameter(&"forest_normal", FOREST_NORMAL)
	mat.set_shader_parameter(&"rock_surface", STONE)
	var verts := SurfaceTool.new()
	verts.begin(Mesh.PRIMITIVE_TRIANGLES)
	verts.set_material(mat)
	for row: int in CELLS_Z + 1:
		for col: int in CELLS_X + 1:
			var p := Vector2(MIN_X + col * CELL_SIZE, MIN_Z + row * CELL_SIZE)
			var y := _profile(p)
			_ground_heights[_offset(col, row)] = y
			verts.add_vertex(Vector3(p.x, y, p.y))
	for row: int in CELLS_Z:
		for col: int in CELLS_X:
			var a := _offset(col, row)
			var b := _offset(col, row + 1)
			for v: int in [a, a + 1, b, a + 1, b + 1, b]:
				verts.add_index(v)
	verts.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.name = &"SoloContinuo"
	terrain.mesh = verts.commit()
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain)
	terrain.create_trimesh_collision()


func _offset(x: int, z: int) -> int:
	return x + z * (CELLS_X + 1)


func height_at(p: Vector2) -> float:
	var grid := (p - Vector2(MIN_X, MIN_Z)) / CELL_SIZE
	var x := clampi(floori(grid.x), 0, CELLS_X - 1)
	var z := clampi(floori(grid.y), 0, CELLS_Z - 1)
	var ux := clampf(grid.x - x, 0.0, 1.0)
	var uz := clampf(grid.y - z, 0.0, 1.0)
	var a := _ground_heights[_offset(x, z)]
	var b := _ground_heights[_offset(x + 1, z)]
	var c := _ground_heights[_offset(x, z + 1)]
	if ux + uz <= 1.0:
		return a * (1.0 - ux - uz) + b * ux + c * uz
	var d := _ground_heights[_offset(x + 1, z + 1)]
	return d * (ux + uz - 1.0) + b * (1.0 - uz) + c * (1.0 - ux)


func _surface(p: Vector2, offset: float = 0.0) -> Vector3:
	return Vector3(p.x, height_at(p) + offset, p.y)


func _avoid_disturbance(p: Vector2, margin: float) -> bool:
	if absf(p.y - _river(p.x)) < 4.8 + margin:
		return true
	for region: Rect2 in [Rect2(-13.0, -39.0, 12.0, 17.0), Rect2(-11.0, -50.2, 20.5, 12.5),
		Rect2(7.8, -50.0, 10.0, 8.2), Rect2(-24.0, -26.0, 5.7, 4.2)]:
		if region.grow(margin).has_point(p):
			return true
	for route: Array in TRAILS:
		for i: int in route.size() - 1:
			var nearest := Geometry2D.get_closest_point_to_segment(p, route[i], route[i + 1])
			if p.distance_to(nearest) < 1.55 + margin:
				return true
	return false


func _water() -> void:
	var stream := SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/missions/lucerna/lucerna_water.gdshader")
	stream.set_material(material)
	for i: int in 42:
		var x := MIN_X + i * 2.10
		var xn := x + 2.10
		for p: Vector2 in [Vector2(x, _river(x) - 6.1), Vector2(xn, _river(xn) - 6.1),
			Vector2(x, _river(x) + 6.1), Vector2(xn, _river(xn) - 6.1), Vector2(xn, _river(xn) + 6.1), Vector2(x, _river(x) + 6.1)]:
			stream.add_vertex(Vector3(p.x, WATERLINE, p.y))
	stream.generate_normals()
	var river := MeshInstance3D.new()
	river.name = &"RiachoLucerna"
	river.mesh = stream.commit()
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)


func _paths() -> void:
	var trail := SurfaceTool.new()
	trail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soil := _make_paint(Color("#94866d"), 0.01)
	soil.albedo_texture = STONE
	soil.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	trail.set_material(soil)
	for path: Array in TRAILS:
		for i in path.size() - 1:
			var from: Vector2 = path[i]
			var to: Vector2 = path[i + 1]
			var direction := (to - from).normalized()
			var side := Vector2(-direction.y, direction.x) * 1.14
			var pieces := ceili(from.distance_to(to) / 0.92)
			for k: int in pieces:
				var a := from.lerp(to, float(k) / pieces)
				var b := from.lerp(to, float(k + 1) / pieces)
				if absf(a.y - _river(a.x)) < 7.0:
					continue
				for p: Vector2 in [a - side, b - side, a + side, b - side, b + side, a + side]:
					trail.set_uv(p * 0.42)
					trail.add_vertex(_surface(p, 0.041))
	trail.generate_normals()
	var route := MeshInstance3D.new()
	route.name = &"TrilhasDePesquisa"
	route.mesh = trail.commit()
	route.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(route)


func _boundaries() -> void:
	# The outer preserve has a real safety fence. Shrubs hide the lower footing.
	var fence := _make_paint(Color("#5a6359"), 0.37)
	for x: float in [-41.5, 41.5]:
		_box(_structures, Vector3(x, 1.5, -18.0), Vector3(0.22, 5.9, 83.2), fence, true)
		_box(_structures, Vector3(x, 4.48, -18.0), Vector3(0.57, 0.20, 82.6), _steel)
	for z: float in [-58.8, 23.7]:
		_box(_structures, Vector3(0, 1.55, z), Vector3(82.9, 5.8, 0.22), fence, true)
		_box(_structures, Vector3(0, 4.48, z), Vector3(82.8, 0.20, 0.51), _steel)


func _bridge() -> void:
	var py := CAUSEWAY - 0.15
	var causeway := _branch(&"Travessia")
	_box(causeway, Vector3(-7, py, -10.5), Vector3(4.25, 0.3, 17.0), _tread, true)
	for side: float in [-1.0, 1.0]:
		var x := -7.0 + side * 2.02
		_box(causeway, Vector3(x, CAUSEWAY + 0.56, -10.6), Vector3(0.14, 1.12, 16.9), _glass, true)
		_box(causeway, Vector3(x, CAUSEWAY + 1.14, -10.6), Vector3(0.25, 0.11, 16.95), _steel)
		for z: float in [-18.7, -16.0, -13.3, -10.6, -7.9, -5.2, -2.5]:
			_box(causeway, Vector3(x, CAUSEWAY + 0.56, z), Vector3(0.23, 1.12, 0.22), _steel)
			_box(causeway, Vector3(x - side * 0.13, CAUSEWAY + 0.66, z + 0.17), Vector3(0.057, 0.10, 0.082), _warning)
	for z: float in [-16.3, -5.3]:
		for x: float in [-8.35, -5.65]:
			var bed := height_at(Vector2(x, z)) - 0.3
			_box(causeway, Vector3(x, (py + bed) * 0.5, z), Vector3(0.58, py - bed, 0.63), _steel)
	_ramp(causeway, -22.15, -19.0, height_at(Vector2(-7, -22.15)) + 0.025, CAUSEWAY)
	_ramp(causeway, -2.0, 2.45, CAUSEWAY, height_at(Vector2(-7, 2.45)) + 0.025)
	_sign("TRAVESSIA  /  RESERVA LUCERNA", Vector3(-7, 2.40, -1.6), GOLD)


func _ramp(parent: Node3D, za: float, zb: float, ya: float, yb: float) -> void:
	var length := Vector2(zb - za, yb - ya).length()
	var ramp := _box(parent, Vector3(-7.0, (ya + yb) * 0.5 - 0.12, (za + zb) * 0.5),
		Vector3(4.22, 0.24, length + 0.09), _tread, true)
	ramp.rotation.x = -atan2(yb - ya, zb - za)


func _greenhouse() -> void:
	var dome := _branch(&"EstufaLucerna")
	_box(dome, Vector3(-7.0, GLASS_DECK - 0.21, -30.0), Vector3(11.7, 0.42, 15.8), _tread, true)
	for x: float in [-9.9, -4.1]:
		for z: float in [-35.35, -30.0, -24.65]:
			_fit(dome, HONEY, Vector3(x, GLASS_DECK - 0.115, z), Vector3(5.82, 0.13, 5.31))
	for side: float in [-1.0, 1.0]:
		var x := -7.0 + side * 5.87
		_box(dome, Vector3(x, GLASS_DECK + 1.83, -30.0), Vector3(0.11, 3.66, 15.7), _glass, true)
		_box(dome, Vector3(x, GLASS_DECK + 0.32, -30.0), Vector3(0.31, 0.64, 15.7), _steel)
		_box(dome, Vector3(x, GLASS_DECK + 3.65, -30.0), Vector3(0.30, 0.22, 15.8), _steel)
		var roof := _box(dome, Vector3(-7.0 + side * 2.96, GLASS_DECK + 4.88, -30.0),
			Vector3(6.44, 0.09, 15.8), _glass)
		roof.rotation.z = -side * 0.395
		for z: float in [-37.87, -33.9, -30.0, -26.1, -22.13]:
			_box(dome, Vector3(x, GLASS_DECK + 1.82, z), Vector3(0.26, 3.67, 0.27), _steel)
			var truss := _box(dome, Vector3(-7.0 + side * 2.96, GLASS_DECK + 4.84, z),
				Vector3(6.44, 0.23, 0.22), _steel)
			truss.rotation.z = -side * 0.395
		for z: float in [-37.9, -22.1]:
			_box(dome, Vector3(-7.0 + side * 4.05, GLASS_DECK + 1.84, z),
				Vector3(3.64, 3.69, 0.12), _glass, true)
			_box(dome, Vector3(-7.0 + side * 2.27, GLASS_DECK + 1.84, z),
				Vector3(0.23, 3.72, 0.25), _steel)
	_box(dome, Vector3(-7, GLASS_DECK + 6.03, -30.0), Vector3(0.35, 0.22, 16.0), _steel)
	for z: float in [-22.1, -37.9]:
		_box(dome, Vector3(-7, GLASS_DECK + 3.36, z), Vector3(4.69, 0.34, 0.31), _steel)
		_box(dome, Vector3(-7, GLASS_DECK + 3.09, z + 0.20), Vector3(2.44, 0.061, 0.085), _guide)
	_ramp(dome, -39.3, -37.9, height_at(Vector2(-7, -39.3)) + 0.03, GLASS_DECK)
	_ramp(dome, -22.1, -21.33, GLASS_DECK, height_at(Vector2(-7, -21.33)) + 0.04)
	var trays: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for z: float in [-34.9, -28.0]:
			if side > 0 and z == -34.9:
				continue
			var x := -7.0 + side * 3.72
			_box(dome, Vector3(x, GLASS_DECK + 0.29, z), Vector3(2.06, 0.58, 3.84), _steel, true)
			_box(dome, Vector3(x, GLASS_DECK + 0.59, z), Vector3(1.94, 0.07, 3.73), _tread)
			for delta: float in [-1.12, 0, 1.12]:
				trays.append(Vector3(x - 0.45, GLASS_DECK + 0.63, z + delta))
				trays.append(Vector3(x + 0.45, GLASS_DECK + 0.63, z + delta + 0.32))
	FOREST.new().planters(dome, trays)
	_fit(dome, CANOPY, Vector3(-7, GLASS_DECK + 3.12, -20.97), Vector3(6.25, 0.64, 2.35))
	_fit(dome, CUPBOARD, Vector3(-11.84, GLASS_DECK, -36.8), Vector3(1.65, 2.02, 0.56))
	_sign("LUCERNA  /  ESTUFA EXPERIMENTAL", Vector3(-7, GLASS_DECK + 3.6, -21.75), AQUA)
	_terminal(&"lucerna_power", "Restabelecer a energia da estufa", "CONTROLE DE CULTIVO",
		Vector3(-3.03, GLASS_DECK, -32.2), -PI * 0.5, DESK)


func _field_stations() -> void:
	var sample := Vector2(-21.8, -23.9)
	var intake := _surface(sample, 0.02)
	_fit(_structures, COLUMN, intake + Vector3(1.69, 0, -0.37), Vector3(0.42, 3.3, 0.49))
	_fit(_structures, CUPBOARD, intake + Vector3(-1.41, 0, -0.37), Vector3(1.5, 1.82, 0.53))
	_fit(_structures, CANOPY, intake + Vector3(0, 2.48, -0.04), Vector3(4.08, 0.55, 1.80))
	_terminal(&"lucerna_sampler", "Recolher a leitura da água", "AFLUENTE  /  AMOSTRAS", intake, 0.0, ARCHIVE)
	var hut := _surface(OUTPOST)
	_box(_structures, hut + Vector3(0, 0.06, 0.0), Vector3(8.8, 0.13, 6.88), _tread, true)
	for side: float in [-1.0, 1.0]:
		for z: float in [-2.75, 2.75]:
			_fit(_structures, COLUMN, hut + Vector3(side * 3.96, 0.12, z), Vector3(0.43, 3.18, 0.43))
			_box(_structures, hut + Vector3(side * 3.96, 1.7, z), Vector3(0.4, 3.18, 0.39), _glass, true)
		_box(_structures, hut + Vector3(side * 4.16, 1.58, 0.0), Vector3(0.21, 2.90, 5.60), _glass, true)
	_box(_structures, hut + Vector3(0, 3.58, 0), Vector3(8.6, 0.42, 6.95), _steel)
	_fit(_structures, CANOPY, hut + Vector3(0, 3.15, 3.02), Vector3(6.76, 0.57, 2.75))
	_fit(_structures, CART, hut + Vector3(2.51, 0.12, -1.9), Vector3(1.36, 0.78, 1.37), 0.15)
	_terminal(&"lucerna_extract", "Enviar as leituras à Estação Limiar", "ABRIGO  /  ENLACE",
		hut + Vector3(0, 0.125, -0.64), 0, DESK)
	var uplink := _surface(Vector2(-3.85, -42.9))
	_fit(_structures, COLUMN, uplink, Vector3(0.52, 3.83, 0.55))
	_box(_structures, uplink + Vector3(0, 3.82, 0), Vector3(1.27, 0.21, 0.49), _guide)
	_sign("ENLACE DE TELEMETRIA", uplink + Vector3(0, 3.21, 0.42), GOLD, 0.0, 0.0051)


func _terminal(id: StringName, prompt: String, tag: String, position: Vector3, yaw: float, model: PackedScene) -> void:
	var device := Interactable.new()
	device.name = id
	device.kind = Interactable.KIND_TERMINAL
	device.interaction_id = id
	device.prompt_text = prompt
	device.enabled = false
	device.position = position + Vector3.UP * 1.04
	device.rotation.y = yaw
	_devices.add_child(device)
	_shape(device, Vector3.ZERO, Vector3(1.8, 1.45, 1.33))
	_fit(device, model, Vector3(0, -1.04, 0), Vector3(1.48, 1.34, 0.81))
	var status := _box(device, Vector3(0, 0.10, 0.30), Vector3(0.73, 0.049, 0.057), _steel)
	_sign(tag, position + Vector3.UP * 1.88, AQUA, yaw, 0.0056)
	_beacon(id, position + Vector3.UP * 0.03)
	device.availability_changed.connect(func(active: bool) -> void:
		status.material_override = _guide if active else _steel)
	device.interaction_performed.connect(func(_by: Node) -> void: device.enabled = false)


func _spawn(id: StringName, at: Vector2, default: bool = false, forced_y: float = INF) -> void:
	var spawn := SpawnPoint.new()
	spawn.name = id
	spawn.spawn_id = id
	spawn.is_default = default
	spawn.position = _surface(at, 0.06) if is_inf(forced_y) else Vector3(at.x, forced_y + 0.06, at.y)
	add_child(spawn)


func _trigger(id: StringName, at: Vector3, extent: Vector3) -> void:
	var zone := MissionTrigger.new()
	zone.name = id
	zone.area_id = id
	zone.position = at
	_devices.add_child(zone)
	_shape(zone, Vector3.ZERO, extent)


func _beacon(id: StringName, at: Vector3) -> void:
	var beacon := ObjectiveBeacon.new()
	beacon.beacon_id = id
	beacon.position = at
	beacon.beam_color = AQUA
	_devices.add_child(beacon)


func _install_mission() -> void:
	encounter = EncounterSpawner.new()
	encounter.name = &"Encounters"
	encounter.min_player_distance = 3.25
	add_child(encounter)
	for row: Array in [
		[&"lucerna_scout", Vector2(-14.4, -42.7)], [&"lucerna_drones", Vector2(2.4, -44.15)],
		[&"lucerna_heavy", Vector2(-7.7, -48.5)],
	]:
		var marker := EncounterMarker.new()
		marker.group_id = row[0]
		marker.position = _surface(row[1], 0.12)
		encounter.add_child(marker)
	mission_runner = MissionRunner.new()
	mission_runner.name = &"MissionRunner"
	mission_runner.mission_id = ID
	mission_runner.scope_path = ^".."
	mission_runner.encounter_spawner_path = ^"../Encounters"
	mission_runner.start_delay_seconds = 0.50
	mission_runner.return_delay_seconds = 9.0
	add_child(mission_runner)
	MissionScore.mount(self, self, ID)


func _environment() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-41, -24, 0)
	light.light_energy = 1.2
	light.light_color = Color("#ffe7c4")
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 70.0
	add_child(light)
	var holder := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	_panorama = PanoramaSkyMaterial.new()
	_apply_sky_quality()
	GameSettings.setting_changed.connect(_on_sky_setting)
	sky.sky_material = _panorama
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#98b3a8")
	env.ambient_light_energy = 0.87
	env.fog_enabled = true
	env.fog_density = 0.007
	env.fog_light_color = Color("#b5c5af")
	holder.environment = env
	holder.name = &"LuzDoVale"
	add_child(holder)


func _on_sky_setting(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_ULTRA_TEXTURES:
		_apply_sky_quality()


func _apply_sky_quality() -> void:
	var path := DAY_HDR if GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES) else DAY_LDR
	var selected := load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null
	_panorama.panorama = selected if selected != null else DAY_RESERVE


func _fit(parent: Node3D, pack: PackedScene, foot: Vector3, dims: Vector3, angle: float = 0.0) -> void:
	var fixture := Node3D.new()
	fixture.position = foot
	fixture.rotation.y = angle
	parent.add_child(fixture)
	var model := pack.instantiate() as Node3D
	fixture.add_child(model)
	if not _fit_bounds.has(pack.resource_path):
		var inv := model.global_transform.affine_inverse()
		var aabb := AABB()
		var merged := false
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var volume := (inv * mesh.global_transform) * mesh.get_aabb()
			aabb = aabb.merge(volume) if merged else volume
			merged = true
		if model is MeshInstance3D:
			aabb = (model as MeshInstance3D).get_aabb()
		_fit_bounds[pack.resource_path] = aabb
	var bounds: AABB = _fit_bounds[pack.resource_path]
	model.scale = dims / bounds.size.max(Vector3.ONE * 0.001)
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * model.scale


func _make_paint(tint: Color, gloss: float, glow: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.72
	mat.metallic = gloss
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = glow
	return mat


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, solid: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	instance.mesh = box
	instance.material_override = mat
	instance.position = at
	if mat == _glass:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = PhysicsLayers.WORLD
		body.collision_mask = 0
		instance.add_child(body)
		_shape(body, Vector3.ZERO, size)
	return instance


func _shape(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	hit.position = at
	parent.add_child(hit)


func _sign(text: String, at: Vector3, glow: Color, yaw: float = 0.0, px: float = 0.0062) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.rotation.y = yaw
	label.font_size = 44
	label.outline_size = 9
	label.pixel_size = px
	label.modulate = glow
	_structures.add_child(label)
