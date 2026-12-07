extends WorldRoot
## Fronteira terrestre original da NOVA. Setores contíguos, sem carregamento
## ao cruzar suas fronteiras. A geometria e as colisões são determinísticas.
const MIRANTE := preload("res://world/earth/mirante/mirante_s17.gd")
const CHUNK := 48.0
const GRID := 12
const MIN_CHUNK := Vector2i(-6, -5)
const MAX_CHUNK := Vector2i(3, 3)
const MAP_BOUNDS := Rect2(-288.0, -240.0, 432.0, 384.0)
const ATLAS_NAMES := {
	&"delta_oeste": "Pátio do Estuário",
	&"estufa_boreal": "Estufa Boreal",
	&"espinha_norte": "Espinha Norte",
}
const EXPANSION_PADS: Array[Vector2] = [
	Vector2(-237, 40), Vector2(-193, -135), Vector2(-45, -200),
]
const OUTPOST_CLEARINGS: Array[Vector2] = [
	Vector2(-43, 71), Vector2(-82, -34), Vector2(39, -106), Vector2(-9, 27),
	Vector2(59, -42), Vector2(114, 55), Vector2(-187, -22), Vector2(-108, -181),
]
const FRONTIER_ROAD: Array[Vector2] = [
	Vector2(-49, 12), Vector2(-87, 27), Vector2(-117, 43), Vector2(-147, 59),
	Vector2(-176, 66), Vector2(-212, 59), Vector2(-237, 40),
]
const FRONTIER_FOREST: Array[Vector2] = [
	Vector2(-237, 40), Vector2(-225, 15), Vector2(-204, -6), Vector2(-187, -22),
	Vector2(-170, -46), Vector2(-181, -81), Vector2(-208, -103), Vector2(-193, -135),
	Vector2(-156, -165), Vector2(-130, -178), Vector2(-108, -181), Vector2(-74, -184), Vector2(-45, -200),
]
const FRONTIER_PASS: Array[Vector2] = [
	Vector2(-45, -200), Vector2(-20, -184), Vector2(1, -158),
	Vector2(20, -139), Vector2(31, -117), Vector2(21, -87),
]
const EARTH_RANGE := {"low": 560.0, "medium": 680.0, "high": 850.0, "ultra": 1000.0}
const FOREST_GROUND := preload("res://assets/earth/terrain/forest_ground_04_diff_1k.webp")
const FOREST_NORMAL := preload("res://assets/earth/terrain/forest_ground_04_nor_gl_1k.webp")
const ROCK_SURFACE := preload("res://assets/earth/terrain/aerial_grass_rock_diff_1k.webp")
const CLIFF_SURFACE := preload("res://assets/earth/terrain/rock_face_03_diff_1k.webp")
const CLIFF_NORMAL := preload("res://assets/earth/terrain/rock_face_03_nor_gl_1k.webp")
const FOREST_RANGE := {"low": 212.0, "medium": 270.0, "high": 342.0, "ultra": 425.0}
const SPAWN_ID := &"earth_landfall"
const TREE := "res://assets/earth/tree_small_02.glb"
const CONIFER := "res://assets/earth/conifer.glb"
const DECIDUOUS := "res://assets/earth/deciduous.glb"
const ROCK := "res://assets/earth/boulder.glb"
const DARI_SHRUB := "res://assets/thirdparty/earth_bastille/coniferous_shrub.glb"
const RIDGE_FERN := "res://assets/thirdparty/earth_ferns/ridge_fern.glb"
const FRONTIER_MODELS := "res://assets/thirdparty/quaternius_megakit/"
const UNDERSTORY := preload("res://world/earth/earth_understory.gd")
const CITY_DISTRICT := preload("res://world/earth/earth_city_district.gd")
const CITY_CENTER := Vector2(51, 59)
const CITY_APPROACH: Array[Vector2] = [Vector2(38, 11), Vector2(40, 21), Vector2(41, 28), Vector2(48, 34), Vector2(51, 40), Vector2(51, 79)]
const COBALTO: Array[Vector2] = [Vector2(65, 0), Vector2(77, 13), Vector2(88, 22), Vector2(108, 26), Vector2(121, 43)]
const REFUGIO: Array[Vector2] = [Vector2(108, 26), Vector2(112, 15), Vector2(121, 11)]
const AURORA_GATE := preload("res://world/earth/megakit/aurora_passage.gd")
const AURORA_FRAME := "res://assets/thirdparty/quaternius_megakit/Platforms/Door_Frame_SquareTall.gltf"
const PATROL_ROSTER := preload("res://enemies/earth_patrol_roster.gd")
const AURORA_ACCESS := Vector2(103.0, -34.0)
const AURORA_TRAIL: Array[Vector2] = [Vector2(88.0, -29.0), Vector2(96.0, -26.1), Vector2(103.0, -28.0), AURORA_ACCESS]
const PROTECTED_SITES: Array[Rect2] = [Rect2(-13, 100, 26, 25), Rect2(-72, -88, 37, 32),
	Rect2(9, -100, 24, 24), Rect2(80, -81, 23, 49), Rect2(24, 35, 55, 48), Rect2(98, -40, 10, 15), MIRANTE.CLEARANCE]
# Cada plataforma usa a cota da sua aproximação, em vez da crista original.
const COBALTO_GRADES: Array[Vector4] = [
	Vector4(111, 31, 109.2, 28), Vector4(121, 11, 121, 11), Vector4(121, 44, 117.9, 37.75)]
const COBALTO_PROTECTED: Array[Rect2] = [Rect2(105, 22, 12, 13), Rect2(118, 8, 8, 8), Rect2(117, 38, 11, 12)]
const APOLLO := "res://assets/thirdparty/orion/apollo/"
const STATION := "res://assets/thirdparty/orion/station/1024/"
const ROAD: Array[Vector2] = [Vector2(0, 105), Vector2(-6, 81), Vector2(-23, 59),
	Vector2(-27, 34), Vector2(-49, 12), Vector2(-58, -13), Vector2(-66, -44),
	Vector2(-59, -70), Vector2(-46, -89)]
const TRAIL: Array[Vector2] = [Vector2(-32, 29), Vector2(-10, 15), Vector2(16, 9),
	Vector2(38, 11), Vector2(65, 0), Vector2(84, -18), Vector2(91, -40)]
const RIDGE_TRAIL: Array[Vector2] = [Vector2(37, 10), Vector2(44, -11), Vector2(46, -36),
	Vector2(30, -64), Vector2(21, -87)]
const SITES := {
	&"delta_oeste": EXPANSION_PADS[0],
	&"estufa_boreal": EXPANSION_PADS[1],
	&"espinha_norte": EXPANSION_PADS[2],
	&"mirante_s17": MIRANTE.CENTER,
	&"mirante_s17_cache": MIRANTE.CACHE,
	&"landing": Vector2(0, 109),
	&"cobalto": Vector2(108, 26),
	&"cobalto_refuge": Vector2(121, 11),
	&"cobalto_threshold": Vector2(121, 43),
	&"cobalto_mission_start": Vector2(106.5, 25.1),
	&"cobalto_sensor": Vector2(119.7, 40.8),
	&"cobalto_recorder": Vector2(120.6, 10.1),
	&"cobalto_uplink": Vector2(109.2, 27.2),
	&"forest_patrol": Vector2(-17, 52),
	&"outpost_patrol": Vector2(-66, -57),
	&"campaign_terminal": Vector2(-46, -86),
	&"relay": Vector2(21, -87),
	&"lab_surface": Vector2(91, -42),
	&"aurora_access": AURORA_ACCESS,
	&"lab_terminal": Vector2(91, -60),
	&"hidden_cache": Vector2(92, -69),
	&"signal_cache": Vector2(43, -46),
	&"return_ship": Vector2(4, 107),
	&"investigate_patrol": Vector2(86, -32),
	&"recovery_patrol": Vector2(-52, -21),
	&"defense_patrol": Vector2(17, -80),
	&"sabotage_patrol": Vector2(-62, -67),
	&"search_patrol": Vector2(61, 0),
	&"campaign": Vector2(-46, -86),
	&"eliminate": Vector2(-17, 52),
	&"investigate": Vector2(86, -32),
	&"recover": Vector2(-52, -21),
	&"defend": Vector2(17, -80),
	&"destroy": Vector2(-62, -67),
	&"find": Vector2(61, 0),
	&"objective_find": Vector2(92, -69),
	&"objective_recover": Vector2(-46, -36),
	&"campaign_combat": Vector2(-55, -69),
	&"defense_zone": Vector2(15, -83),
	&"relay_target": Vector2(-58, -69),
}
# Approach points stand outside walls/terminal props and face the operation.
const ACTIVITY_APPROACH := {
	&"campaign": Vector2(-46, -89),
	&"cobalto_mission_start": Vector2(105, 22),
	&"eliminate": Vector2(-20, 55),
	&"investigate": Vector2(84, -29),
	&"recover": Vector2(-55, -19),
	&"defend": Vector2(16, -77),
	&"destroy": Vector2(-62, -64),
	&"find": Vector2(64, 3),
}
const DIRT := Color(0.137, 0.116, 0.081)
const RUST := Color(0.38, 0.21, 0.15)
const BEACON := Color(0.23, 0.83, 0.92)

## Fast rejection for the many ground-cover samples away from any path.
## Bounds are derived from the authored routes; the exact exclusion remains.
class CoverRoute:
	var path: Array[Vector2]
	var bounds: Rect2
	var clearance: float

	func _init(route: Array[Vector2], radius: float) -> void:
		path = route
		clearance = radius
		bounds = Rect2(route[0], Vector2.ZERO)
		for point: Vector2 in route:
			bounds = bounds.expand(point)
		bounds = bounds.grow(radius)


var _cover_routes: Array[CoverRoute] = [
	CoverRoute.new(AURORA_TRAIL, 1.47), CoverRoute.new(ROAD, 4.1),
	CoverRoute.new(TRAIL, 1.44), CoverRoute.new(RIDGE_TRAIL, 1.28),
	CoverRoute.new(CITY_APPROACH, 2.7),
	CoverRoute.new(FRONTIER_ROAD, 3.15), CoverRoute.new(FRONTIER_FOREST, 2.0),
	CoverRoute.new(FRONTIER_PASS, 1.6),
]
var _frontier_grades: Array[CoverRoute] = [
	CoverRoute.new(FRONTIER_ROAD, 10.0), CoverRoute.new(FRONTIER_FOREST, 10.0),
	CoverRoute.new(FRONTIER_PASS, 10.0),
]
var _noise := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _anchors: Node3D
var _terrain: Node3D
var _built: Node3D
var _decor: Node3D
var _ground: ShaderMaterial
var _mountains: ShaderMaterial
var _road_mat: ShaderMaterial
var _deck: StandardMaterial3D
var _hull: StandardMaterial3D
var _wall: StandardMaterial3D
var _beacon: StandardMaterial3D
var _rust: StandardMaterial3D
var _rock: StandardMaterial3D
var _dirt: StandardMaterial3D
var _foliage: StandardMaterial3D
var _mesh_cache: Dictionary = {}
var _forest_shelter := PackedVector2Array()
var _masked_meshes: Dictionary = {}
var _tree_batches: Array[MultiMeshInstance3D] = []
var _leaves: Array[StandardMaterial3D] = []
var _terrain_height_cache: Dictionary[Vector2i, float] = {}
const FLIGHT_FRAME_BUDGET_USEC := 4200
var _flight_setup_pending := false
var _flight_slice_started := 0


func is_flight_setup_pending() -> bool:
	return _flight_setup_pending


func _flight_checkpoint(force: bool = false) -> void:
	if not _flight_setup_pending:
		return
	if force or Time.get_ticks_usec() - _flight_slice_started >= FLIGHT_FRAME_BUDGET_USEC:
		await get_tree().process_frame
		_flight_slice_started = Time.get_ticks_usec()


func _ready() -> void:
	_flight_setup_pending = bool(SceneManager.get_scene_param(SceneManager.FLIGHT_STAGE_PARAM, false))
	# Keep partial geometry out of the render passes while the orbit covers it.
	var saved_process_mode := process_mode
	if _flight_setup_pending:
		hide()
		process_mode = Node.PROCESS_MODE_DISABLED
	# Start generating after the orbital curtain has rendered the first frame.
	await _flight_checkpoint(true)
	var resources: Array[Resource] = []
	if _flight_setup_pending:
		var paths := PATROL_ROSTER.model_paths()
		for file: String in ["Columns/Column_MetalSupport_Curve.gltf", "Props/Prop_Fan_Small.gltf",
				"Props/Prop_Crate4.gltf", "Props/Prop_Computer.gltf", "Walls/ShortWall_DarkMetal2_Straight.gltf",
				"Props/Prop_Rail_Round_Big.gltf"]:
			paths.append(FRONTIER_MODELS + file)
		paths.append_array(PackedStringArray([AURORA_FRAME, TREE, CONIFER, DECIDUOUS, ROCK, DARI_SHRUB, RIDGE_FERN]))
		paths.append_array(PackedStringArray([
			"res://assets/thirdparty/quaternius_space/roof_radar.glb",
			"res://assets/thirdparty/terra_library/moss_rock_a.glb",
			"res://assets/thirdparty/terra_library/concrete_outpost.tres",
		]))
		for file in ["cargo_body.obj", "navigation_body.obj", "navigation_accent.obj",
			"cupola_body.obj", "cupola_accent.obj"]:
			paths.append(APOLLO + file)
		for surface in ["deck", "hull", "wall"]:
			for channel in ["color", "normal", "orm"]:
				paths.append(STATION + surface + "_" + channel + ".jpg")
		resources = await SceneManager.prepare_resources(paths, "")
		await _flight_checkpoint(true)
	_noise.seed = 6138
	_noise.frequency = 0.018
	_noise.fractal_octaves = 3
	_detail.seed = 1045
	_detail.frequency = 0.062
	_detail.fractal_octaves = 2
	_make_materials()
	_terrain = _container("Terrain")
	_decor = _container("Vegetacao")
	_built = _container("Instalacoes")
	_anchors = _container("Pontos")
	for key: StringName in SITES:
		var marker := Marker3D.new()
		marker.name = key
		marker.position = _terrain_point(SITES[key], 0.16)
		_anchors.add_child(marker)
	var spawn := SpawnPoint.new()
	spawn.name = "EarthLandfall"
	spawn.spawn_id = SPAWN_ID
	spawn.is_default = true
	spawn.position = surface_point(Vector2(-2, 111), 0.28)
	add_child(spawn)
	_add_activity_insertion()
	await _build_terrain()
	await _build_mountain_ring()
	await _flight_checkpoint()
	_build_roads()
	await _build_frontier_landmarks()
	await _build_sites()
	preload("res://world/earth/earth_landscape_art.gd").mount(_terrain, _built, surface_point,
		MAP_BOUNDS.position, MAP_BOUNDS.end)
	await _flight_checkpoint()
	_build_city_district()
	await _flight_checkpoint()
	_build_cobalto()
	await _flight_checkpoint()
	preload("res://world/earth/cobalto_ambience.gd").new().install(_built, surface_point)
	await _flight_checkpoint()
	_install_collector_route()
	await _flight_checkpoint()
	_install_aurora_route()
	await _flight_checkpoint()
	preload("res://world/earth/varzea_vegetation.gd").new().install(_decor, surface_point)
	await _flight_checkpoint()
	await _build_forest()
	await _flight_checkpoint()
	_build_ridge_ferns()
	await _flight_checkpoint()
	var grass_budget := FLIGHT_FRAME_BUDGET_USEC if _flight_setup_pending else 0
	await UNDERSTORY.new().install(_decor, ground_height, _can_place_understory, _forest_shelter, grass_budget, MAP_BOUNDS)
	_forest_shelter.clear()
	_build_boundaries()
	add_to_group(&"earth_frontier")
	await _flight_checkpoint(true)
	super()
	await _flight_checkpoint()
	# O adaptador compartilhado continua cuidando da qualidade das sombras e
	# glow. O alcance maior só vale para a câmera da Terra.
	GameSettings.setting_changed.connect(_on_earth_quality_changed)
	_apply_earth_quality()
	await PATROL_ROSTER.install(self, _terrain_point, resources, _flight_checkpoint)
	resources.clear()
	await _flight_checkpoint()
	var atlas_names: Dictionary = NovaEarthAtlas.LANDMARKS.duplicate()
	atlas_names.merge(ATLAS_NAMES)
	NovaEarthAtlas.install(self, [ROAD, TRAIL, RIDGE_TRAIL, COBALTO, AURORA_TRAIL, CITY_APPROACH,
		FRONTIER_ROAD, FRONTIER_FOREST, FRONTIER_PASS], {"bounds": MAP_BOUNDS, "landmarks": atlas_names})
	var ship_marker := get_anchor(&"return_ship")
	if ship_marker != null:
		PlanetTravel.install(self, ship_marker.global_transform, &"earth_frontier")
	const ACTIVITIES_PATH := "res://world/earth_activities/earth_activity_director.gd"
	if ResourceLoader.exists(ACTIVITIES_PATH, "Script"):
		var activities := Node3D.new()
		activities.name = "EarthActivities"
		activities.set_script(load(ACTIVITIES_PATH))
		add_child(activities)
	if _flight_setup_pending:
		process_mode = saved_process_mode
		show()
		_flight_setup_pending = false


func _add_activity_insertion() -> void:
	var selected := ActivityLaunch.selected_id()
	if selected == &"":
		return
	var activity := DataRegistry.get_definition(MissionDefinition.CATEGORY, selected) as EarthActivityDefinition
	if activity == null or activity.cache_pickup or not ActivityLaunch.block_reason(activity).is_empty():
		return
	var terminal := get_anchor(activity.terminal_anchor)
	if terminal == null:
		return
	var approach: Vector2 = ACTIVITY_APPROACH.get(activity.terminal_anchor,
		Vector2(terminal.position.x + 3.0, terminal.position.z + 2.0))
	var spawn := SpawnPoint.new()
	spawn.name = "ActivityInsertion"
	spawn.spawn_id = ActivityLaunch.INSERTION
	add_child(spawn)
	spawn.position = surface_point(approach, 0.24)
	var face := terminal.global_position
	face.y = spawn.global_position.y
	spawn.look_at(face)


static func camera_far_for(preset: String, configured_distance: float) -> float:
	return maxf(configured_distance, float(EARTH_RANGE.get(preset, EARTH_RANGE["high"])))


func _apply_earth_quality() -> void:
	var preset := GameSettings.get_string(SettingKeys.GRAPHICS_PRESET)
	if is_instance_valid(player):
		var camera := player.get_camera_rig().get_camera()
		if camera != null:
			camera.far = camera_far_for(preset, GameSettings.get_float(SettingKeys.GRAPHICS_DRAW_DISTANCE))
	var profile := preset if preset != "custom" else (
		"ultra" if GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES) else "medium")
	for batch: MultiMeshInstance3D in _tree_batches:
		batch.visibility_range_end = float(FOREST_RANGE.get(profile, FOREST_RANGE["high"]))
		# A cena usa os LODs importados das árvores: longe aparecem sem gambiarras
		# de transparência ou distância; Ultra preserva mais ramos.
		var scenic := String(batch.name).begins_with("ArvoresSopé")
		batch.lod_bias = 0.54 if scenic else (1.48 if profile == "ultra" else (1.20 if profile == "high" else 0.91))
	var msaa_active := get_viewport().msaa_3d != Viewport.MSAA_DISABLED
	for leaf: StandardMaterial3D in _leaves:
		leaf.alpha_antialiasing_mode = (
			BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE_AND_TO_ONE if msaa_active
			else BaseMaterial3D.ALPHA_ANTIALIASING_OFF)


func _on_earth_quality_changed(key: StringName, _value: Variant) -> void:
	if key in [SettingKeys.GRAPHICS_PRESET, SettingKeys.GRAPHICS_DRAW_DISTANCE,
			SettingKeys.GRAPHICS_MSAA, SettingKeys.GRAPHICS_ULTRA_TEXTURES]:
		_apply_earth_quality.call_deferred()


func _container(node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	add_child(node)
	return node


func get_anchor(id: StringName) -> Marker3D:
	return _anchors.get_node_or_null(NodePath(String(id))) as Marker3D


func get_anchors() -> Array[Node]:
	return _anchors.get_children()


func surface_point(p: Vector2, clearance: float = 0.0) -> Vector3:
	return _terrain_point(p, clearance)


func _nearest(points: Array[Vector2], p: Vector2) -> Vector2:
	var result: Vector2 = points[0]
	var best: float = INF
	for j: int in range(points.size() - 1):
		var candidate := Geometry2D.get_closest_point_to_segment(p, points[j], points[j + 1])
		var distance := p.distance_squared_to(candidate)
		if distance < best:
			best = distance
			result = candidate
	return result


func _base(p: Vector2) -> float:
	var r := Vector2((p.x - 17.0) / 116.0, (p.y + 17.0) / 136.0)
	var ridge := maxf(0.0, 1.0 - p.distance_to(Vector2(40, -98)) / 83.0)
	var original := 1.4 + _noise.get_noise_2dv(p) * 7.7 + _detail.get_noise_2dv(p) * 1.15 \
		+ 12.5 * pow(ridge, 1.25) + 14.0 * smoothstep(0.68, 1.40, r.length())
	# A topografia antiga permanece intacta perto das missões. A mata baixa a oeste
	# e as cristas ao norte são esculpidas sobre uma transição larga, sem degrau.
	var rim := smoothstep(99.0, 168.0, maxf(-p.x, -p.y))
	if rim <= 0.0:
		return original
	var west_basin := 8.0 * exp(-pow((p.x + 202.0) / 42.0, 2.0) - pow((p.y - 24.0) / 77.0, 2.0))
	var northern_ridge := smoothstep(106.0, 228.0, -p.y) * (12.0 + 7.0 * _noise.get_noise_2dv(p * 0.46))
	var cliff := smoothstep(242.0, 285.0, -p.x) * 12.0
	return lerpf(original, 11.0 + northern_ridge + cliff - west_basin
		+ _noise.get_noise_2dv(p * 0.76) * 10.0 + _detail.get_noise_2dv(p) * 1.8, rim)


func ground_height(p: Vector2) -> float:
	var base := _base(p)
	base = lerpf(base, _base(MIRANTE.CENTER), 1.0 - smoothstep(6.6, 10.5, p.distance_to(MIRANTE.CENTER)))
	var close := _nearest(ROAD, p)
	base = lerpf(base, _base(close), 1.0 - smoothstep(3.9, 10.0, p.distance_to(close)))
	for path: Array[Vector2] in [TRAIL, RIDGE_TRAIL, AURORA_TRAIL]:
		close = _nearest(path, p)
		base = lerpf(base, _base(close), 0.76 * (1.0 - smoothstep(1.7, 6.0, p.distance_to(close))))
	for pad: Vector2 in EXPANSION_PADS:
		if p.distance_squared_to(pad) < 400.0:
			base = lerpf(base, _base(pad), 1.0 - smoothstep(9.0, 20.0, p.distance_to(pad)))
	for pad: Vector2 in OUTPOST_CLEARINGS:
		if p.distance_squared_to(pad) < 144.0:
			base = lerpf(base, _base(pad), 0.82 * (1.0 - smoothstep(5.0, 12.0, p.distance_to(pad))))
	for route: CoverRoute in _frontier_grades:
		if not route.bounds.has_point(p):
			continue
		var distance := INF
		var elevation := base
		for i: int in route.path.size() - 1:
			var from := route.path[i]
			var dest := route.path[i + 1]
			var foot := Geometry2D.get_closest_point_to_segment(p, from, dest)
			var d := p.distance_squared_to(foot)
			if d < distance:
				distance = d
				# A lane runs on graded segments between surveyed elevations, not
				# the high-frequency erosion field of the ground underneath.
				var t := from.distance_to(foot) / from.distance_to(dest)
				elevation = lerpf(_base(from), _base(dest), t)
		base = lerpf(base, elevation, 1.0 - smoothstep(4.7, 10.0, sqrt(distance)))
	for site: Vector2 in [Vector2(0, 111), Vector2(-54, -72), Vector2(-48, -87), Vector2(21, -87)]:
		base = lerpf(base, _base(site), 1.0 - smoothstep(10.0, 22.0, p.distance_to(site)))
	base = lerpf(base, _base(AURORA_ACCESS), 1.0 - smoothstep(3.4, 8.0, p.distance_to(AURORA_ACCESS)))
	# Reaterra apenas as três instalações. As trilhas continuam com o relevo
	# original entre elas; o piso não corta a parede nem deixa uma base no ar.
	for grade: Vector4 in COBALTO_GRADES:
		var center := Vector2(grade.x, grade.y)
		var approach := Vector2(grade.z, grade.w)
		base = lerpf(base, _base(approach), 1.0 - smoothstep(4.2, 8.4, p.distance_to(center)))
	# Grade a praça retangular sem interromper a subida pela trilha de acesso.
	var city_edge := maxf(absf(p.x - CITY_CENTER.x) - 28.0, absf(p.y - CITY_CENTER.y) - 25.0)
	base = lerpf(base, _base(CITY_CENTER), 1.0 - smoothstep(0.0, 16.0, city_edge))
	# Corte aberto, depois coberto com a laje e rocha do laboratório subterrâneo.
	var shaft := smoothstep(-30.0, -37.0, p.y) * smoothstep(-80.0, -72.0, p.y) 		* (1.0 - smoothstep(5.5, 10.5, absf(p.x - 91.0)))
	var cellar := _base(Vector2(91, -30)) - 5.5 * smoothstep(-31.0, -57.0, p.y)
	return lerpf(base, cellar, shaft)


func _make_materials() -> void:
	_ground = ShaderMaterial.new()
	_ground.shader = preload("res://world/earth/earth_ground.gdshader")
	_ground.set_shader_parameter(&"forest_floor", FOREST_GROUND)
	_ground.set_shader_parameter(&"forest_normal", FOREST_NORMAL)
	_ground.set_shader_parameter(&"rock_surface", ROCK_SURFACE)
	_mountains = _ground.duplicate() as ShaderMaterial
	_mountains.set_shader_parameter(&"mountain", true)
	_mountains.set_shader_parameter(&"cliff_diffuse", CLIFF_SURFACE)
	_mountains.set_shader_parameter(&"cliff_normal", CLIFF_NORMAL)
	_road_mat = ShaderMaterial.new()
	_road_mat.shader = preload("res://world/earth/earth_road_finish.gdshader")
	_dirt = _material(DIRT, 0.0, 0.98)
	_rust = _material(RUST, 0.58, 0.82)
	_rock = _material(Color(0.27, 0.28, 0.25), 0.0, 0.97)
	_foliage = _material(Color(0.17, 0.28, 0.12), 0.0, 0.98)
	_beacon = _material(BEACON, 0.05, 0.48)
	_beacon.emission_enabled = true
	_beacon.emission = BEACON
	_beacon.emission_energy_multiplier = 1.25
	_deck = _station("deck", Color(0.53, 0.55, 0.54))
	_hull = _station("hull", Color(0.50, 0.55, 0.60))
	_wall = _station("wall", Color(0.52, 0.57, 0.59))


func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


func _station(name_key: String, color: Color) -> StandardMaterial3D:
	var m := _material(color, 0.43, 0.80)
	var color_path := STATION + name_key + "_color.jpg"
	var normal_path := STATION + name_key + "_normal.jpg"
	var orm_path := STATION + name_key + "_orm.jpg"
	if ResourceLoader.exists(color_path, "Texture2D"):
		m.albedo_texture = load(color_path) as Texture2D
	if ResourceLoader.exists(normal_path, "Texture2D"):
		m.normal_enabled = true
		m.normal_texture = load(normal_path) as Texture2D
		m.normal_scale = 0.66
	if ResourceLoader.exists(orm_path, "Texture2D"):
		var orm := load(orm_path) as Texture2D
		m.ao_enabled = true
		m.ao_texture = orm
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.35
	return m


func _normal(p: Vector2) -> Vector3:
	const STEP := 0.52
	var dx := ground_height(p + Vector2(STEP, 0)) - ground_height(p - Vector2(STEP, 0))
	var dz := ground_height(p + Vector2(0, STEP)) - ground_height(p - Vector2(0, STEP))
	return Vector3(-dx, STEP * 2.0, -dz).normalized()


func _build_terrain() -> void:
	for z: int in range(MIN_CHUNK.y, MAX_CHUNK.y):
		for x: int in range(MIN_CHUNK.x, MAX_CHUNK.x):
			var base := Vector2(x * CHUNK, z * CHUNK)
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surface.set_material(_ground)
			for row: int in range(GRID + 1):
				for col: int in range(GRID + 1):
					var p := base + Vector2(col, row) * CHUNK / float(GRID)
					surface.set_normal(_normal(p))
					surface.add_vertex(Vector3(p.x, _grid_height(Vector2i(x * GRID + col, z * GRID + row)), p.y))
			for row: int in GRID:
				for col: int in GRID:
					var i := row * (GRID + 1) + col
					for index: int in [i, i + 1, i + GRID + 1, i + 1, i + GRID + 2, i + GRID + 1]:
						surface.add_index(index)
			var mesh := surface.commit()
			var view := MeshInstance3D.new()
			view.name = "Terreno_%d_%d" % [x, z]
			view.mesh = mesh
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_terrain.add_child(view)
			view.create_trimesh_collision()
			await _flight_checkpoint()


func _build_mountain_ring() -> void:
	# Duas cadeias visualmente contínuas. A segunda é mais alpina e mais
	# alta; nenhuma altera o terreno pisável ou interfere nas patrulhas.
	await _mountain_layer("CordilheiraDistante", 0.0, 235.0, 104.0, 42)
	await _mountain_layer("CordilheiraExterior", 235.0, 265.0, 184.0, 36)


func _mountain_edge(ray: Vector2) -> Vector2:
	var half := MAP_BOUNDS.size * 0.5
	return MAP_BOUNDS.get_center() + ray * minf(half.x / maxf(0.001, absf(ray.x)),
		half.y / maxf(0.001, absf(ray.y)))


func _mountain_layer(label: String, start: float, span: float, height: float, rows: int) -> void:
	const SEGMENTS := 360
	var horizon := SurfaceTool.new()
	horizon.begin(Mesh.PRIMITIVE_TRIANGLES)
	horizon.set_material(_mountains)
	var continental := FastNoiseLite.new()
	continental.seed = 1417 if start == 0.0 else 8496
	continental.frequency = 0.008
	continental.fractal_octaves = 4
	var ridges := FastNoiseLite.new()
	ridges.seed = 3627 if start == 0.0 else 9091
	ridges.frequency = 0.024
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridges.fractal_octaves = 4
	var border_heights := PackedFloat32Array()
	border_heights.resize(SEGMENTS)
	var foothills: Dictionary[int, Array] = {}
	var trees := RandomNumberGenerator.new()
	trees.seed = 86139
	for col: int in SEGMENTS:
		var heading := float(col) * TAU / SEGMENTS
		var ray := Vector2.from_angle(heading)
		var edge := _mountain_edge(ray)
		border_heights[col] = _terrain_point(edge).y
	for row: int in range(rows + 1):
		for col: int in SEGMENTS:
			var a := float(col) * TAU / SEGMENTS
			var ray := Vector2.from_angle(a)
			var edge := _mountain_edge(ray)
			var t := float(row) / rows
			var distance := start + span * t
			# Mais abrupta junto da bacia, com contrafortes diferentes em cada direção.
			var ridge_mid := 0.48 + 0.15 * continental.get_noise_2dv(ray * 366.0)
			var profile: float
			if t <= ridge_mid:
				profile = smoothstep(0.0, ridge_mid, t)
			else:
				profile = 1.0 - smoothstep(ridge_mid, 1.0, t)
			var p := edge + ray * distance
			var spur := 0.60 + continental.get_noise_2dv(ray * 286.0 + p * 0.48) * 0.49
			var high_ridge := pow(profile, 0.65 + spur * 0.87)
			var erosion := (
				ridges.get_noise_2dv(Vector2(p.x * 1.28, p.y * 0.87)) * 0.22
				+ continental.get_noise_2dv(p * 2.05) * 0.23)
			var passes := smoothstep(-0.37, 0.56, continental.get_noise_2dv(ray * 505.0)) * 0.29
			var crest := height * high_ridge * maxf(0.14, spur + erosion + passes)
			var foot := border_heights[col] + minf(distance, 235.0) * 0.040
			var position := Vector3(p.x, foot + crest, p.y)
			horizon.add_vertex(position)
			# Coníferas do próprio pacote carregam a floresta para além do limite
			# jogável. Só no sopé próximo, sem sombras nem colisões extras.
			if start == 0.0 and row >= 2 and row <= 9 and (col + row * 5) % 16 == 0:
				if continental.get_noise_2dv(p * 0.67) > -0.05 and trees.randf() > 0.16:
					var cluster := floori(float(col) * 12.0 / SEGMENTS)
					var scale_xyz := Vector3.ONE * trees.randf_range(5.8, 11.8)
					var basis := Basis(Vector3.UP, trees.randf_range(0.0, TAU)).scaled(scale_xyz)
					if not foothills.has(cluster):
						foothills[cluster] = []
					foothills[cluster].append(Transform3D(basis, position - Vector3.UP * 0.27))
		await _flight_checkpoint()
	for row: int in rows:
		for col: int in SEGMENTS:
			var i := row * SEGMENTS + col
			var j := row * SEGMENTS + (col + 1) % SEGMENTS
			for index: int in [i, i + SEGMENTS, j, j, i + SEGMENTS, j + SEGMENTS]:
				horizon.add_index(index)
		await _flight_checkpoint()
	horizon.generate_normals()
	var view := MeshInstance3D.new()
	view.name = label
	view.mesh = horizon.commit()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_terrain.add_sibling(view)
	if not foothills.is_empty():
		var parts := _load_parts(CONIFER, true)
		for key: int in foothills:
			var placements: Array[Transform3D] = []
			placements.assign(foothills[key])
			_batch_parts(_decor, parts, placements, "ArvoresSopé%02d_" % key)


func _build_frontier_landmarks() -> void:
	var estuary := Node3D.new()
	estuary.name = "PatioDoEstuario"
	estuary.position = _terrain_point(EXPANSION_PADS[0] + Vector2(-3.5, -4.5))
	_built.add_child(estuary)
	# The reclaimed loading dock has a drive-through lane, with the old truss
	# and machinery visible on approach. Solid floor/cover, no invisible props.
	_box(estuary, Vector3(0, -0.12, 0), Vector3(15.5, 0.43, 11.0), _deck)
	for side: float in [-1.0, 1.0]:
		_box(estuary, Vector3(side * 5.8, 2.4, -2.0), Vector3(1.05, 5.0, 1.6), _wall)
		_box(estuary, Vector3(side * 5.8, 0.35, -2.0), Vector3(2.4, 0.7, 2.8), _hull)
		_box(estuary, Vector3(side * 3.85, 5.0, -2.0), Vector3(4.2, 0.47, 0.55), _rust, true, 0.29 * side)
		_frontier_model(estuary, "Columns/Column_MetalSupport_Curve.gltf", Vector3(side * 5.13, 0.12, -1.12), 4.1, -PI * side * 0.5)
	_box(estuary, Vector3(0, 4.85, -2.0), Vector3(11.0, 0.58, 1.04), _hull)
	_box(estuary, Vector3(-5.35, 1.15, 1.7), Vector3(3.7, 2.2, 2.4), _wall)
	_frontier_model(estuary, "Props/Prop_Fan_Small.gltf", Vector3(-5.35, 2.11, 2.93), 1.0, PI)
	_frontier_model(estuary, "Props/Prop_Crate4.gltf", Vector3(5.9, 0.10, 2.35), 1.46, 0.3)
	_site_label("PÁTIO DO ESTUÁRIO", "Passagem de carga", estuary.position + Vector3(0, 3.6, -1.4))
	await _flight_checkpoint()

	var greenhouse := Node3D.new()
	greenhouse.name = "EstufaBoreal"
	greenhouse.position = _terrain_point(EXPANSION_PADS[1] + Vector2(1.8, -4.4))
	_built.add_child(greenhouse)
	_box(greenhouse, Vector3(0, -0.12, 0), Vector3(12.0, 0.43, 8.25), _hull)
	for x: float in [-4.75, -2.35, 0.0, 2.35, 4.75]:
		for side: float in [-1.0, 1.0]:
			_box(greenhouse, Vector3(x, 1.5, side * 3.3), Vector3(0.32, 3.20, 0.32), _wall)
			var rib := _box(greenhouse, Vector3(x, 3.82, side * 1.64), Vector3(0.28, 0.26, 3.70), _wall, false)
			rib.rotation.x = side * 0.47
	# Broken glass left only in the highest bays; daylight hits floor plant beds.
	var glass := _material(Color(0.14, 0.32, 0.32, 0.45), 0.0, 0.36)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for x: float in [-3.55, 3.55]:
		var panel := _box(greenhouse, Vector3(x, 3.91, -1.66), Vector3(2.40, 0.025, 3.44), glass, false)
		panel.rotation.x = -0.47
	for side: float in [-1.0, 1.0]:
		_box(greenhouse, Vector3(0.55, 0.32, side * 2.25), Vector3(7.8, 0.55, 1.30), _wall)
		_box(greenhouse, Vector3(0.55, 0.60, side * 2.25), Vector3(7.50, 0.07, 1.08), _dirt, false)
		for i: int in 5:
			_box(greenhouse, Vector3(-2.2 + i * 1.24, 0.66, side * 2.28), Vector3(0.6, 0.18, 0.68), _foliage, false, i * 0.44)
	_frontier_model(greenhouse, "Props/Prop_Computer.gltf", Vector3(3.3, 0.11, -0.7), 1.75, 0.0)
	_frontier_model(greenhouse, "Walls/ShortWall_DarkMetal2_Straight.gltf", Vector3(-4.65, 0.12, -3.31), 2.4, 0.0)
	_site_label("ESTUFA BOREAL", "Corredor botânico", greenhouse.position + Vector3(-3.4, 2.9, 2.0))
	await _flight_checkpoint()

	var spine := Node3D.new()
	spine.name = "EspinhaNorte"
	spine.position = _terrain_point(EXPANSION_PADS[2] + Vector2(-4, 0))
	_built.add_child(spine)
	_box(spine, Vector3(0, -0.10, 0), Vector3(7.8, 0.45, 8.5), _deck)
	for x: float in [-2.4, 2.4]:
		for z: float in [-2.7, 1.5]:
			_box(spine, Vector3(x, 0.31, z), Vector3(1.62, 0.68, 1.62), _wall)
			_box(spine, Vector3(x * 0.82, 4.2, z), Vector3(0.51, 8.5, 0.56), _hull)
	_box(spine, Vector3(0, 8.0, -0.55), Vector3(5.4, 1.08, 4.8), _wall)
	_box(spine, Vector3(0, 9.4, -0.55), Vector3(0.45, 3.2, 0.45), _hull, false)
	_box(spine, Vector3(0, 10.98, -0.55), Vector3(0.65, 0.22, 0.65), _beacon, false)
	for y: float in [2.6, 4.4, 6.2]:
		var brace := _box(spine, Vector3(0, y, 1.5), Vector3(4.1, 0.24, 0.32), _rust, false)
		brace.rotation.z = 0.28 if y < 4.5 else -0.28
	_frontier_model(spine, "Props/Prop_Rail_Round_Big.gltf", Vector3(1.8, 0.15, 3.85), 2.2, 0.0)
	_site_label("ESPINHA NORTE", "Mastro de escuta", spine.position + Vector3(0, 2.8, 2.1))


func _frontier_model(parent: Node3D, filename: String, at: Vector3, width: float, yaw: float) -> void:
	var resource := load(FRONTIER_MODELS + filename) as PackedScene
	if resource == null:
		return
	var model := resource.instantiate() as Node3D
	if model == null:
		return
	var bounds := _frontier_model_bounds(model)
	if bounds.get_longest_axis_size() < 0.04:
		model.free()
		return
	var scale_factor := width / bounds.get_longest_axis_size()
	var pivot := Node3D.new()
	pivot.name = filename.get_file().get_basename()
	pivot.position = at
	pivot.rotation.y = yaw
	parent.add_child(pivot)
	model.scale = Vector3.ONE * scale_factor
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * scale_factor
	pivot.add_child(model)


func _frontier_model_bounds(node: Node3D, local: Transform3D = Transform3D.IDENTITY) -> AABB:
	var at := local * node.transform
	var aabb := AABB()
	if node is MeshInstance3D:
		aabb = at * (node as MeshInstance3D).get_aabb()
	for child: Node in node.get_children():
		if child is Node3D:
			var bounds := _frontier_model_bounds(child, at)
			if bounds.has_surface():
				aabb = aabb.merge(bounds) if aabb.has_surface() else bounds
	return aabb


func _build_roads() -> void:
	_road_strip(ROAD, 7.0, _road_mat, true)
	_road_strip(TRAIL, 2.8, _dirt, false)
	_road_strip(RIDGE_TRAIL, 2.45, _dirt, false)
	_road_strip(CITY_APPROACH, 4.2, _road_mat, true)
	_road_strip(AURORA_TRAIL, 2.65, _dirt, false)
	_road_strip(FRONTIER_ROAD, 5.2, _road_mat, true)
	_road_strip(FRONTIER_FOREST, 3.3, _dirt, false)
	_road_strip(FRONTIER_PASS, 2.7, _dirt, false)
	for p: Vector2 in [Vector2(-12, 85), Vector2(-28, 52), Vector2(-34, 32),
			Vector2(-52, 4), Vector2(-65, -38), Vector2(-66, -67),
			Vector2(-117, 46), Vector2(-147, 61), Vector2(-176, 69), Vector2(-213, 62),
			Vector2(-204, -9), Vector2(-180, -77), Vector2(-208, -100),
			Vector2(-156, -168), Vector2(-75, -187), Vector2(1, -161), Vector2(21, -141)]:
		_box(_built, surface_point(p, 0.7), Vector3(0.18, 1.4, 0.18), _hull, false)
		_box(_built, surface_point(p, 1.38), Vector3(0.28, 0.10, 0.28), _beacon, false)


func _road_strip(points: Array[Vector2], width: float, material: Material, broken: bool) -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	strip.set_material(material)
	var offset_m := 0.0
	var cross_steps := maxi(2, ceili(width / 0.70))
	for i: int in range(points.size() - 1):
		var edge := points[i + 1] - points[i]
		var left := edge.orthogonal().normalized()
		var from_left := left
		var to_left := left
		if i > 0:
			from_left = (left + (points[i] - points[i - 1]).orthogonal().normalized()).normalized()
		if i + 2 < points.size():
			to_left = (left + (points[i + 2] - points[i + 1]).orthogonal().normalized()).normalized()
		var length_m := edge.length()
		var steps := maxi(1, ceili(length_m / 0.68))
		for j: int in steps:
			var start_t := float(j) / steps
			var end_t := float(j + 1) / steps
			var start := points[i] + edge * start_t
			var end := points[i] + edge * end_t
			var start_width := width * (0.45 + 0.036 * _detail.get_noise_2dv(start))
			var end_width := width * (0.45 + 0.036 * _detail.get_noise_2dv(end))
			var start_left := from_left.lerp(to_left, start_t).normalized()
			var end_left := from_left.lerp(to_left, end_t).normalized()
			for lane: int in cross_steps:
				# Avarias nas bordas são irregulares, mas a estrada mantém direção.
				if broken and i in [1, 4, 6] and (j + lane * 3) % 39 in [12, 13, 14, 15] 						and (lane < 2 or lane > cross_steps - 3):
					continue
				var u0 := float(lane) / cross_steps
				var u1 := float(lane + 1) / cross_steps
				var corners: Array[Vector2] = [
					start + start_left * (1.0 - 2.0 * u0) * start_width,
					start + start_left * (1.0 - 2.0 * u1) * start_width,
					end + end_left * (1.0 - 2.0 * u0) * end_width,
					end + end_left * (1.0 - 2.0 * u1) * end_width,
				]
				for c: int in [0, 2, 1, 1, 2, 3]:
					var p := corners[c]
					var along := end_t if c > 1 else start_t
					strip.set_uv(Vector2(u0 if c % 2 == 0 else u1, offset_m + along * length_m))
					strip.set_normal(Vector3.UP)
					strip.add_vertex(_terrain_point(p, 0.065))
		offset_m += length_m
	var view := MeshInstance3D.new()
	view.mesh = strip.commit()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_built.add_child(view)
	if broken:
		# O asfalto principal é levantado para não piscar contra a terra.
		# Colida no mesmo piso que o jogador vê; só as trilhas de chão ficam
		# como decals. Isso evita pneus enterrados nas mudanças de inclinação.
		view.name = "EstradaPrincipal" if points == ROAD else "ViaDoEstuario"
		view.create_trimesh_collision()
		var road_body := view.get_child(0) as StaticBody3D
		if road_body != null:
			road_body.collision_layer = PhysicsLayers.WORLD
			road_body.collision_mask = 0


# Same triangles as the physical terrain, to keep thin decals and object feet flush.
func _terrain_point(p: Vector2, lift: float = 0.0) -> Vector3:
	const D := CHUNK / GRID
	var uv := p / D
	var cell := Vector2i(floori(uv.x), floori(uv.y))
	var f := uv - Vector2(cell)
	var y := _grid_height(cell + Vector2i.RIGHT) * f.x + _grid_height(cell + Vector2i.DOWN) * f.y
	if f.x + f.y <= 1.0:
		y += _grid_height(cell) * (1.0 - f.x - f.y)
	else:
		y = _grid_height(cell + Vector2i.ONE) * (f.x + f.y - 1.0)
		y += _grid_height(cell + Vector2i.RIGHT) * (1.0 - f.y)
		y += _grid_height(cell + Vector2i.DOWN) * (1.0 - f.x)
	return Vector3(p.x, y + lift, p.y)


func _grid_height(cell: Vector2i) -> float:
	if not _terrain_height_cache.has(cell):
		_terrain_height_cache[cell] = ground_height(Vector2(cell) * (CHUNK / GRID))
	return _terrain_height_cache[cell]


func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material,
		solid: bool = true, yaw: float = 0.0) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var key := str(size)
	if not _mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_mesh_cache[key] = mesh
	view.mesh = _mesh_cache[key]
	view.material_override = material
	view.position = pos
	view.rotation.y = yaw
	parent.add_child(view)
	if solid:
		var body := StaticBody3D.new()
		var hitbox := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		hitbox.shape = shape
		body.add_child(hitbox)
		view.add_child(body)
	return view


func _prop(path: String, pos: Vector3, max_size: float, material: Material) -> void:
	if not ResourceLoader.exists(path, "Mesh"):
		return
	var mesh := load(path) as Mesh
	var bounds := mesh.get_aabb()
	if bounds.get_longest_axis_size() < 0.01:
		return
	var ratio := max_size / bounds.get_longest_axis_size()
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.position = pos - Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * ratio
	view.scale = Vector3.ONE * ratio
	_built.add_child(view)


func _site_label(title: String, subtitle: String, pos: Vector3, pixel: float = 0.012) -> void:
	var label := Label3D.new()
	label.text = "%s\n%s" % [title, subtitle]
	label.outline_size = 6
	label.font_size = 36
	label.pixel_size = pixel
	label.position = pos
	label.modulate = Color(0.75, 0.91, 0.94)
	label.visibility_range_end = 34.0
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_built.add_child(label)


func _platform(center: Vector2, extent: Vector2, material: Material) -> float:
	var pos := surface_point(center, 0.12)
	_box(_built, pos - Vector3.UP * 0.10, Vector3(extent.x, 0.2, extent.y), material)
	return pos.y


func _build_city_district() -> void:
	var deck := _platform(CITY_CENTER, Vector2(54, 47), _deck) - 0.012
	CITY_DISTRICT.new().install(_built, deck)
	for z: float in [40.0, 52.0, 64.0, 76.0]:
		for x: float in [47.0, 55.0]:
			_box(_built, Vector3(x, deck + 0.37, z), Vector3(0.19, 0.74, 0.19), _hull, false)
			_box(_built, Vector3(x, deck + 0.76, z), Vector3(0.23, 0.08, 0.23), _beacon, false)
	_site_label("DISTRITO HÉLIX", "Terra  //  Núcleo cívico desativado", Vector3(55.2, deck + 2.7, 39))


func _build_sites() -> void:
	var pad_y := _platform(Vector2(0, 111), Vector2(19, 17), _deck)
	get_anchor(&"return_ship").position.y = pad_y
	get_anchor(&"landing").position.y = pad_y
	for x: float in [-8.6, 8.6]:
		_box(_built, Vector3(x, pad_y + 0.025, 111), Vector3(0.17, 0.058, 15.3), _beacon, false)
	for x: float in [-7.7, 7.7]:
		for z: float in [104.0, 118.0]:
			_box(_built, Vector3(x, pad_y + 0.38, z), Vector3(0.55, 0.76, 0.55), _hull, false)
			_box(_built, Vector3(x, pad_y + 0.75, z), Vector3(0.59, 0.12, 0.59), _beacon, false)
	_site_label("POSTO DE POUSO // TERRA", "Vale da Fronteira", Vector3(-8, pad_y + 2.9, 105))
	var mirante := MIRANTE.new()
	_built.add_child(mirante)
	mirante.install(surface_point)
	get_anchor(&"mirante_s17_cache").position.y = mirante.deck_height
	_build_outpost()
	await _flight_checkpoint()
	_build_east_ridge_rocks()
	_build_relay()
	await _flight_checkpoint()
	_build_vault()
	for pair: Array in [[Vector2(-48, 13), "MATA DO PEREGRINO", "Rota oeste › Bastilha"],
			[Vector2(52, 9), "TRILHA DA NEBLINA", "Rota leste › Arquivo abissal"]]:
		var post := _terrain_point(pair[0], 1.0)
		_box(_built, post, Vector3(0.17, 2.0, 0.16), _rust)
		_box(_built, post + Vector3.UP, Vector3(1.6, 0.48, 0.18), _hull, false)
		_site_label(pair[1], pair[2], post + Vector3.UP * 1.5)


func _build_outpost() -> void:
	var y := _platform(Vector2(-54, -72), Vector2(28, 22), _deck)
	for ix: int in range(7):
		if ix in [2, 3]:
			continue
		var x := -66.0 + ix * 4.0
		_box(_built, Vector3(x, y + 1.6, -62), Vector3(3.95, 3.2, 1.05), _wall)
		_box(_built, Vector3(x, y + 3.35, -62), Vector3(4.0, 0.30, 1.12), _rust)
	for side: float in [-67.8, -40.1]:
		for j: int in range(4):
			if side > -42.0 and j == 1:
				continue
			var z := -64.5 - j * 5.3
			_box(_built, Vector3(side, y + 1.28 + float(j % 2) * 0.28, z),
				Vector3(1.1, 2.56 + float(j % 2) * 0.56, 5.22), _wall)
	# Walkable forward command post; the collapsed open-roof west wing remains cover.
	_box(_built, Vector3(-49, y + 2, -81.8), Vector3(11, 4, 0.7), _wall)
	_box(_built, Vector3(-54.5, y + 2, -77), Vector3(0.7, 4, 9.4), _wall)
	_box(_built, Vector3(-44, y + 2, -78.6), Vector3(0.65, 4, 5.8), _wall)
	_box(_built, Vector3(-49.2, y + 4.2, -78.1), Vector3(11.5, 0.4, 7.8), _hull)
	_box(_built, Vector3(-48, y + 2.95, -74.22), Vector3(5.5, 0.11, 0.16), _beacon, false)
	_prop(APOLLO + "cargo_body.obj", Vector3(-62, y, -76), 4.4, _rust)
	_prop(APOLLO + "cargo_body.obj", Vector3(-58.5, y, -70), 3.5, _hull)
	_box(_built, Vector3(-62, y + 0.6, -76), Vector3(3.0, 1.2, 2.2), _hull, true).hide()
	_box(_built, Vector3(-58.5, y + 0.6, -70), Vector3(2.3, 1.2, 1.8), _hull, true).hide()
	# Salvaged service cabinet against the rear wall, clear of the access lane.
	var cabinet := preload("res://assets/thirdparty/earth_bastille/service_cupboard.glb").instantiate() as Node3D
	cabinet.name = "BastilleServiceCupboard"
	_built.add_child(cabinet)
	cabinet.position = Vector3(-50.8, y + 0.015, -80.98)
	cabinet.rotation.y = PI * 0.5
	var cabinet_body := StaticBody3D.new()
	cabinet_body.name = "CabinetCollision"
	cabinet_body.collision_layer = PhysicsLayers.WORLD
	var cabinet_hitbox := CollisionShape3D.new()
	var cabinet_shape := BoxShape3D.new()
	cabinet_shape.size = Vector3(0.56, 1.76, 1.46)
	cabinet_hitbox.position.y = 0.88
	cabinet_hitbox.shape = cabinet_shape
	cabinet_body.add_child(cabinet_hitbox)
	cabinet.add_child(cabinet_body)
	var mast := Vector3(-64, y, -82)
	for shift: float in [-0.7, 0.7]:
		_box(_built, mast + Vector3(shift, 4.8, 0), Vector3(0.3, 9.6, 0.5), _hull)
	_box(_built, mast + Vector3(0, 9.55, 0), Vector3(2.05, 0.3, 0.8), _rust, false)
	_box(_built, mast + Vector3(0, 10.15, 0), Vector3(0.25, 1.17, 0.34), _beacon, false)
	_site_label("BASTILHA // 17", "Instalação militar desativada", Vector3(-55, y + 4.4, -61.9))


func _build_east_ridge_rocks() -> void:
	# Natural landmark east of the ridge trail; both rocks follow physical ground.
	var stones := preload("res://assets/thirdparty/earth_stonepack/stones.glb").instantiate() as Node3D
	stones.name = "EastRidgeStoneLandmark"
	_decor.add_child(stones)
	stones.position = _terrain_point(Vector2(55, -31))
	stones.rotation.y = -0.32
	for child in stones.get_children():
		var stone := child as MeshInstance3D
		if stone == null:
			continue
		var p := stone.global_position
		stone.global_position.y = _terrain_point(Vector2(p.x, p.z), -0.12).y
		var bounds := stone.get_aabb()
		var shape := BoxShape3D.new()
		shape.size = bounds.size * Vector3(0.64, 0.84, 0.64)
		var hitbox := CollisionShape3D.new()
		hitbox.position = bounds.get_center()
		hitbox.shape = shape
		var body := StaticBody3D.new()
		body.collision_layer = PhysicsLayers.WORLD
		body.add_child(hitbox)
		stone.add_child(body)


func _build_relay() -> void:
	var center := Vector2(21, -87)
	var y := _platform(center, Vector2(18, 18), _deck)
	var mast := Vector3(center.x, y, center.y - 2)
	_box(_built, mast + Vector3.UP * 3.0, Vector3(3.1, 6.0, 3.1), _wall)
	for p: Vector2 in [Vector2(-2.0, -2.0), Vector2(2.0, -2.0), Vector2(-2.0, 2.0), Vector2(2.0, 2.0)]:
		_box(_built, mast + Vector3(p.x, 10.5, p.y), Vector3(0.38, 21, 0.38), _hull)
	for j: int in 5:
		_box(_built, mast + Vector3.UP * (4.0 + j * 3.75), Vector3(4.5, 0.36, 4.5), _rust)
	_prop(APOLLO + "navigation_body.obj", mast + Vector3.UP * 20.9, 8.2, _hull)
	_prop(APOLLO + "navigation_accent.obj", mast + Vector3.UP * 21.15, 8.2, _beacon)
	_box(_built, mast + Vector3(0, 18.85, 2.2), Vector3(0.35, 2.7, 0.29), _beacon, false)
	_box(_built, mast + Vector3(-2.9, 10.6, 0.3), Vector3(1.4, 13.6, 0.55), _hull, false, 0.2)
	_site_label("RELÉ TANGENTE", "Crista das antenas", Vector3(21, y + 2.4, -79))
	_add_tangente_auxiliary_radar(y)


func _add_tangente_auxiliary_radar(deck_height: float) -> void:
	const ROOF_RADAR := "res://assets/thirdparty/quaternius_space/roof_radar.glb"
	const PLINTH_HEIGHT := 0.36
	const RADAR_HEIGHT := 2.35
	var parts := _load_parts(ROOF_RADAR)
	if parts.is_empty():
		return
	# No canto leste da plataforma: longe da aproximação por sul,
	# dos pontos de objetivo e da faixa central abaixo do mastro.
	var station := Node3D.new()
	station.name = "ReceptorAuxiliarTangente"
	station.position = Vector3(27.25, deck_height, -86.2)
	station.rotation.y = deg_to_rad(24.0)
	_built.add_child(station)
	var pedestal := _box(station, Vector3.UP * (PLINTH_HEIGHT * 0.5), Vector3(1.5, PLINTH_HEIGHT, 1.5), _hull)
	pedestal.name = "Plinto"
	var id_strip := _box(station, Vector3(0.0, 0.25, 0.753), Vector3(0.45, 0.028, 0.007), _beacon, false)
	id_strip.name = "FaixaIdentificadora"
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * RADAR_HEIGHT), Vector3.UP * PLINTH_HEIGHT)
	for part: Dictionary in parts:
		var panel := MeshInstance3D.new()
		panel.name = "Radar"
		panel.mesh = part["mesh"] as Mesh
		panel.transform = fit * (part["transform"] as Transform3D)
		var source := panel.get_active_material(0) as StandardMaterial3D
		if source != null:
			var painted := source.duplicate() as StandardMaterial3D
			painted.albedo_color = Color(0.77, 0.83, 0.88, 1.0)
			painted.roughness = 0.80
			painted.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			panel.set_surface_override_material(0, painted)
		panel.visibility_range_end = 155.0
		station.add_child(panel)


func _build_vault() -> void:
	var roof_level := _base(Vector2(91, -31)) + 0.35
	for z: float in [-47.0, -54.0, -61.0, -68.0, -74.5]:
		_box(_built, Vector3(91, roof_level, z), Vector3(14.4, 0.50, 7.2), _wall)
		_box(_built, Vector3(84.25, roof_level - 3.0, z), Vector3(0.78, 6.0, 7.22), _wall)
		_box(_built, Vector3(97.75, roof_level - 3.0, z), Vector3(0.78, 6.0, 7.22), _wall)
		_box(_built, Vector3(91, roof_level - 0.31, z), Vector3(4.0, 0.10, 0.8), _beacon, false)
	for x: float in [85.2, 96.8]:
		_box(_built, Vector3(x, roof_level - 1.7, -43.8), Vector3(1.1, 4.7, 0.8), _hull)
		_box(_built, Vector3(x, roof_level - 1.3, -43.33), Vector3(0.13, 2.3, 0.13), _beacon, false)
	_box(_built, Vector3(91, roof_level - 2.8, -77.8), Vector3(13.5, 6.0, 0.8), _wall)
	_box(_built, _terrain_point(Vector2(93.8, -64), 1.35), Vector3(2.74, 2.7, 0.42), _hull)
	_box(_built, _terrain_point(Vector2(90.0, -69), 0.42), Vector3(1.12, 0.84, 0.7), _rust)
	_box(_built, _terrain_point(Vector2(90.0, -69.33), 0.54), Vector3(0.62, 0.07, 0.1), _beacon, false)
	_prop(APOLLO + "cupola_body.obj", Vector3(91, roof_level + 0.3, -62), 11.0, _wall)
	_prop(APOLLO + "cupola_accent.obj", Vector3(91, roof_level + 0.45, -62), 10.8, _beacon)
	_site_label("ARQUIVO ABISSAL", "Acesso de manutenção", Vector3(91, roof_level + 1.25, -42))


func _build_boundaries() -> void:
	var wall_body := StaticBody3D.new()
	wall_body.name = "LimitesDaReserva"
	add_child(wall_body)
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var hitbox := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		var center := MAP_BOUNDS.get_center()
		shape.size = Vector3(2.0, 82.0, MAP_BOUNDS.size.y) if side.x != 0.0 \
			else Vector3(MAP_BOUNDS.size.x, 82.0, 2.0)
		hitbox.shape = shape
		var at := center + side * (MAP_BOUNDS.size * 0.5 - Vector2(2.0, 2.0))
		hitbox.position = Vector3(at.x, 29.0, at.y)
		wall_body.add_child(hitbox)


func _build_forest() -> void:
	var young := _load_parts(TREE, true)
	var high := _load_parts(CONIFER, true)
	var deciduous := _load_parts(DECIDUOUS, true)
	if deciduous.is_empty():
		deciduous = young
	if high.is_empty():
		high = young
	if young.is_empty():
		young = high
	var rock_parts := _load_parts(ROCK)
	var fallback_rock := _angular_rock()
	var scrub := _scrub_mesh()
	var conifer_scrub := _load_parts(DARI_SHRUB, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 289711
	# Conserve a distribuição antiga; os chunks novos têm sementes próprias.
	var cells: Array[Vector2i] = []
	for z: int in range(-3, 3):
		for x: int in range(-3, 3):
			cells.append(Vector2i(x, z))
	for z: int in range(MIN_CHUNK.y, MAX_CHUNK.y):
		for x: int in range(MIN_CHUNK.x, MAX_CHUNK.x):
			if x < -3 or z < -3:
				cells.append(Vector2i(x, z))
	for cell: Vector2i in cells:
		var x := cell.x
		var z := cell.y
		var frontier := x < -3 or z < -3
		if frontier:
			rng.seed = (x + 7) * 71303 + (z + 7) * 12001 + 289711
		var region := Node3D.new()
		region.name = "Setor_%d_%d" % [x, z]
		_decor.add_child(region)
		var collision := StaticBody3D.new()
		region.add_child(collision)
		var short_trees: Array[Transform3D] = []
		var tall_trees: Array[Transform3D] = []
		var broadleaf: Array[Transform3D] = []
		var stones: Array[Transform3D] = []
		var shrubs: Array[Transform3D] = []
		var conifer_shrubs: Array[Transform3D] = []
		for row: int in 6:
			for col: int in 6:
				var p := Vector2(x * CHUNK + col * 8.0 + rng.randf_range(1.1, 7.5),
					z * CHUNK + row * 8.0 + rng.randf_range(1.1, 7.5))
				if not _can_place_decor(p):
					continue
				var clear := _clears_cobalto(p)
				var density := 0.52 + 0.35 * _noise.get_noise_2dv(p * 0.46)
				if frontier:
					# Bosques fechados entre as clareiras e vegetação menor em cristas.
					density = (0.47 + 0.40 * _noise.get_noise_2dv(p * 0.57)
						+ 0.16 * sin(p.x * 0.022 + p.y * 0.094)) * lerpf(0.65, 1.0, smoothstep(-231.0, -141.0, p.y))
				var north := smoothstep(-75.0, 72.0, p.y)
				var pos := _terrain_point(p, -0.22)
				var yaw := rng.randf_range(0.0, TAU)
				if rng.randf() < density + 0.22 * north and not young.is_empty():
					var is_young := rng.randf() < 0.47
					var height := rng.randf_range(3.4, 6.3) if is_young else rng.randf_range(7.5, 13.5)
					var stretch := rng.randf_range(0.83, 1.14)
					var basis := Basis(Vector3.UP, yaw).scaled(Vector3(height * stretch, height, height * stretch))
					var target := short_trees if is_young else tall_trees
					if p.x > 28.0 and not deciduous.is_empty() and rng.randf() < 0.54:
						target = broadleaf
					if clear:
						continue
					target.append(Transform3D(basis, pos))
					_tree_collision(collision, pos, height)
					_forest_shelter.append(p)
				elif rng.randf() < 0.5:
					var width := rng.randf_range(0.65, 2.3)
					var height := width * rng.randf_range(0.47, 0.85)
					var b := Basis(Vector3.UP, yaw).scaled(Vector3(width, height, width * 0.85))
					if clear:
						continue
					stones.append(Transform3D(b, pos))
					if width >= 1.4:
						_rock_collision(collision, pos, width, height)
						_forest_shelter.append(p)
				else:
					var size := rng.randf_range(0.38, 1.1)
					if clear:
						continue
					var group := conifer_shrubs if not conifer_scrub.is_empty() and p.x < 12.0 and row % 2 == 0 and conifer_shrubs.is_empty() else shrubs
					group.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), pos))
		_batch_parts(region, young, short_trees, "ArvoresBaixas")
		_batch_parts(region, high, tall_trees, "ArvoresAltas")
		_batch_parts(region, deciduous, broadleaf, "FolhasLargas")
		if rock_parts.is_empty():
			_batch(region, fallback_rock, stones, "Afloramentos")
		else:
			_batch_parts(region, rock_parts, stones, "Rochas")
		_batch(region, scrub, shrubs, "SubBosque")
		_batch_parts(region, conifer_scrub, conifer_shrubs, "SubBosqueConiferas")
		await _flight_checkpoint()


func _is_frontier_clearance(p: Vector2) -> bool:
	for pad: Vector2 in EXPANSION_PADS:
		if p.distance_squared_to(pad) < 145.0:
			return true
	for pad: Vector2 in OUTPOST_CLEARINGS:
		if p.distance_squared_to(pad) < 106.0:
			return true
	for i: int in range(5, _cover_routes.size()):
		var route := _cover_routes[i]
		if route.bounds.grow(1.2).has_point(p) and p.distance_to(_nearest(route.path, p)) < route.clearance + 1.2:
			return true
	return false


func _can_place_decor(p: Vector2) -> bool:
	if _is_frontier_clearance(p):
		return false
	if p.distance_to(_nearest(AURORA_TRAIL, p)) < 2.35 or p.distance_to(_nearest(CITY_APPROACH, p)) < 3.05:
		return false
	if p.distance_to(_nearest(ROAD, p)) < 5.7 			or p.distance_to(_nearest(TRAIL, p)) < 3.0 			or p.distance_to(_nearest(RIDGE_TRAIL, p)) < 2.7:
		return false
	
	for bounds: Rect2 in PROTECTED_SITES:
		if bounds.has_point(p):
			return false
	return _normal(p).y > 0.58


func _clears_cobalto(p: Vector2) -> bool:
	if p.x < 63.0 or p.y < -2.0 or p.y >= 54.0:
		return false
	if p.distance_to(_nearest(COBALTO, p)) < 2.15 or p.distance_to(_nearest(REFUGIO, p)) < 1.20:
		return true
	for footprint: Rect2 in COBALTO_PROTECTED:
		if footprint.has_point(p):
			return true
	return false


func _build_ridge_ferns() -> void:
	var parts := _load_parts(RIDGE_FERN, true)
	if parts.is_empty():
		return
	# Small north and south pockets, outside the gameplay corridors.
	var groups: Array[Array] = [
		[Vector2(44, 14), Vector2(49, 13), Vector2(52, 10), Vector2(55, 11),
			Vector2(58, 5), Vector2(62, 8), Vector2(66, 5), Vector2(68, 7)],
		[Vector2(39, -19), Vector2(34, -23), Vector2(38, -28), Vector2(39, -32),
			Vector2(37, -38), Vector2(39, -42), Vector2(32, -47), Vector2(34, -51)],
	]
	for i: int in groups.size():
		var placements: Array[Transform3D] = []
		for point: Vector2 in groups[i]:
			if not _can_place_understory(point):
				continue
			var k := placements.size() + i * 3
			var size := 0.58 + float(k % 5) * 0.11
			var pose := Basis(Vector3.UP, float(k) * 2.39996).scaled(Vector3.ONE * size)
			placements.append(Transform3D(pose, _terrain_point(point, -0.035)))
		_batch_parts(_decor, parts, placements, "SamambaiasEncosta%02d_" % i)
		for child in _decor.get_children():
			if child is MultiMeshInstance3D and String(child.name).begins_with("SamambaiasEncosta%02d_" % i):
				child.visibility_range_end = 92.0
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _can_place_understory(p: Vector2) -> bool:
	if _is_frontier_clearance(p):
		return false
	for route: CoverRoute in _cover_routes:
		if route.bounds.has_point(p) and p.distance_to(_nearest(route.path, p)) < route.clearance:
			return false
	for bounds: Rect2 in PROTECTED_SITES:
		if bounds.grow(0.30).has_point(p):
			return false
	return true


func _tree_collision(parent: StaticBody3D, pos: Vector3, height: float) -> void:
	var hitbox := CollisionShape3D.new()
	var trunk := CylinderShape3D.new()
	trunk.radius = clampf(height * 0.043, 0.16, 0.45)
	trunk.height = height * 0.65
	hitbox.shape = trunk
	hitbox.position = pos + Vector3.UP * trunk.height * 0.5
	parent.add_child(hitbox)


func _rock_collision(parent: StaticBody3D, pos: Vector3, width: float, height: float) -> void:
	var hitbox := CollisionShape3D.new()
	var rock := BoxShape3D.new()
	rock.size = Vector3(width, height * 0.75, width * 0.8)
	hitbox.shape = rock
	hitbox.position = pos + Vector3.UP * (height * 0.4)
	parent.add_child(hitbox)


func _load_parts(path: String, is_tree: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not ResourceLoader.exists(path, "PackedScene"):
		return result
	var root := (load(path) as PackedScene).instantiate() as Node3D
	if root == null:
		return result
	_collect_parts(root, Transform3D.IDENTITY, result, is_tree)
	root.free()
	if result.is_empty():
		return result
	var bounds: AABB = result[0].transform * result[0].mesh.get_aabb()
	for part: Dictionary in result:
		bounds = bounds.merge(part.transform * part.mesh.get_aabb())
	if bounds.size.y < 0.01:
		result.clear()
		return result
	var factor := 1.0 / bounds.size.y
	var offset := -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var normalize_transform := Transform3D(Basis.from_scale(Vector3.ONE * factor), offset * factor)
	for part: Dictionary in result:
		part.transform = normalize_transform * part.transform
	return result


func _collect_parts(node: Node3D, base: Transform3D, parts: Array[Dictionary], is_tree: bool) -> void:
	var at := base * node.transform
	if node is MeshInstance3D:
		var view := node as MeshInstance3D
		if view.mesh != null and view.visible:
			parts.append({"mesh": _masked_tree_mesh(view) if is_tree else view.mesh, "transform": at})
	for child: Node in node.get_children():
		if child is Node3D:
			_collect_parts(child as Node3D, at, parts, is_tree)


func _masked_tree_mesh(view: MeshInstance3D) -> Mesh:
	# Os GLBs anteriores entregavam folhas BLEND. A ordenação acontecia por
	# MultiMesh inteiro, não por folha: recorte opaco com profundidade resolve.
	var source := view.mesh as ArrayMesh
	if source == null:
		return view.mesh
	if _masked_meshes.has(source):
		return _masked_meshes[source]
	var mesh := source.duplicate() as ArrayMesh
	for surface: int in mesh.get_surface_count():
		var mat := view.get_active_material(surface) as StandardMaterial3D
		if mat == null:
			continue
		if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			var leaf := mat.duplicate() as StandardMaterial3D
			leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			leaf.alpha_scissor_threshold = 0.35
			leaf.alpha_antialiasing_edge = 0.24
			leaf.roughness = maxf(0.86, leaf.roughness)
			leaf.metallic_specular = minf(0.33, leaf.metallic_specular)
			_leaves.append(leaf)
			leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
			leaf.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			mesh.surface_set_material(surface, leaf)
		else:
			var bark := mat.duplicate() as StandardMaterial3D
			bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			mesh.surface_set_material(surface, bark)
	_masked_meshes[source] = mesh
	return mesh


func _batch_parts(parent: Node3D, parts: Array[Dictionary], instances: Array[Transform3D], label: String) -> void:
	if instances.is_empty():
		return
	for i: int in parts.size():
		var part: Dictionary = parts[i]
		var batch: Array[Transform3D] = []
		for at: Transform3D in instances:
			batch.append(at * part.transform)
		_batch(parent, part.mesh, batch, "%s%d" % [label, i])


func _batch(parent: Node3D, mesh: Mesh, instances: Array[Transform3D], label: String) -> void:
	if instances.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = instances.size()
	var center := Vector3.ZERO
	for at: Transform3D in instances:
		center += at.origin
	center /= float(instances.size())
	for i: int in instances.size():
		var at := instances[i]
		at.origin -= center
		multi.set_instance_transform(i, at)
	var view := MultiMeshInstance3D.new()
	view.position = center
	view.name = label
	view.multimesh = multi
	var is_tree := label.begins_with("Arvores") or label.begins_with("Folhas")
	if is_tree:
		_tree_batches.append(view)
	view.visibility_range_end = 64.0 if label.begins_with("SubBosqueConiferas") else (118.0 if label == "SubBosque" else (342.0 if is_tree else 228.0))
	view.lod_bias = 1.20 if is_tree else 0.96
	view.visibility_range_end_margin = 13.0
	view.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if label.begins_with("SubBosque") or label.begins_with("ArvoresSopé")
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	parent.add_child(view)


func _angular_rock() -> Mesh:
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh_builder.set_material(_rock)
	var lower: Array[Vector3] = []
	var upper: Array[Vector3] = []
	for i: int in 6:
		var a := float(i) * TAU / 6.0
		var r := 0.51 + sin(a * 5.0) * 0.072
		lower.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
		upper.append(Vector3(cos(a + 0.23) * r * 0.81 + 0.10,
			0.64 + sin(a * 3.4) * 0.22, sin(a + 0.23) * r * 0.71))
	for i: int in 6:
		var j := (i + 1) % 6
		for p: Vector3 in [lower[i], lower[j], upper[i], upper[i], lower[j], upper[j],
				upper[i], upper[j], Vector3(-0.03, 0.96, -0.06)]:
			mesh_builder.add_vertex(p)
	mesh_builder.generate_normals()
	return mesh_builder.commit()


func _scrub_mesh() -> Mesh:
	var material := _foliage.duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh_builder.set_material(material)
	for stem: int in 6:
		var a := float(stem) * TAU / 6.0
		var radial := Vector3(cos(a), 0, sin(a))
		var edge := Vector3(-radial.z, 0, radial.x)
		for pair: int in 4:
			var t := 0.12 + pair * 0.18
			var p := radial * t * 0.41 + Vector3.UP * t
			var size := 1.0 - t * 0.75
			for wind: float in [-1.0, 1.0]:
				var outer := p + edge * wind * 0.30 * size + radial * 0.19 + Vector3.UP * 0.04
				for v: Vector3 in [p, p + edge * wind * 0.11 * size + Vector3.UP * 0.10, outer,
						p, outer, p + edge * wind * 0.14 * size - Vector3.UP * 0.02]:
					mesh_builder.add_vertex(v)
	mesh_builder.generate_normals()
	return mesh_builder.commit()


func _build_cobalto() -> void:
	_road_strip(COBALTO, 2.65, _dirt, false)
	_road_strip(REFUGIO, 1.5, _dirt, false)
	var cobalt := _material(Color(0.105, 0.28, 0.35), 0.52, 0.73)
	var amber := _material(Color(0.96, 0.52, 0.15), 0.08, 0.6)
	amber.emission_enabled = true
	amber.emission = Color(0.96, 0.52, 0.15)
	amber.emission_energy_multiplier = 0.48
	var outpost := surface_point(Vector2(111, 31))
	_cobalto_arch("Pórtico da estação", outpost, 7.0, 3.85, cobalt, amber)
	# A sala do operador tem fundação e cobertura próprias. Não pendure
	# a cúpula do pacote Apollo na boca do pórtico: ela é só uma casca.
	var booth := surface_point(Vector2(116.7, 31.1))
	_cobalto_shelter("Central de monitoramento", booth, Vector2(2.8, 3.2), cobalt, _wall, amber)
	var antenna := surface_point(Vector2(117.2, 34.2))
	_cobalto_box("Base da antena", antenna + Vector3(0, 0.05, 0), Vector3(1.2, 0.60, 1.2), _deck)
	_cobalto_box("Mastro da Várzea", antenna + Vector3(0, 2.68, 0), Vector3(0.27, 4.9, 0.27), cobalt)
	_cobalto_box("Cabeça da antena", antenna + Vector3(0, 5.1, 0), Vector3(1.0, 0.28, 0.39), amber, false)
	_cobalto_box("Placa da estação", outpost + Vector3(0, 3.27, -0.54), Vector3(2.4, 0.48, 0.12), _deck, false)
	_site_label("VÁRZEA COBALTO", "Posto de monitoramento", outpost + Vector3(0, 3.31, -0.66), 0.005)

	var concrete: Material = _wall
	var concrete_path := "res://assets/thirdparty/terra_library/concrete_outpost.tres"
	if ResourceLoader.exists(concrete_path, "Material"):
		concrete = load(concrete_path) as Material
	var refuge := surface_point(Vector2(121, 11))
	_cobalto_shelter("Refúgio 04", refuge, Vector2(4.6, 4.7), cobalt, concrete, amber)
	_prop(APOLLO + "cargo_body.obj", refuge + Vector3(1.35, 0.07, -1.47), 1.15, _rust)
	_site_label("REFÚGIO 04", "Abrigo de manutenção", refuge + Vector3(-2.39, 2.47, 0), 0.005)
	var signpost := surface_point(Vector2(110.2, 22.5))
	_site_label("DERIVAÇÃO 04", "Desvio para o abrigo • trilha do coletor", signpost + Vector3.UP * 1.73)

	# Vestíbulo técnico sem entradas falsas: moldura ancorada em plinto,
	# painel PBR embutido de frente à trilha e colisor oculto atrás da chapa.
	var threshold := surface_point(Vector2(121, 44))
	_cobalto_box("Plinto do coletor", threshold + Vector3(0, -0.24, 0),
		Vector3(4.40, 0.53, 2.52), _deck)
	_cobalto_box("Entrada do coletor lacrado", threshold + Vector3(0, 1.54, 0.22),
		Vector3(3.55, 3.13, 0.70), cobalt)
	for side: float in [-1.0, 1.0]:
		_cobalto_box("Coluna do coletor", threshold + Vector3(side * 1.62, 1.36, -0.27),
			Vector3(0.42, 2.73, 0.41), _deck)
		_cobalto_box("Luz do coletor", threshold + Vector3(side * 1.63, 1.49, -0.51),
			Vector3(0.09, 1.56, 0.04), amber, false)
	_cobalto_box("Viseira do coletor", threshold + Vector3(0, 2.89, -0.39),
		Vector3(3.69, 0.35, 0.70), _hull, false)
	const SEAL := preload("res://world/earth/varzea/props/varzea_service_seal.glb")
	var seal := SEAL.instantiate() as Node3D
	seal.name = "VedacaoAcoCobalto"
	seal.position = threshold + Vector3(0, 0.037, -0.29)
	seal.rotation.y = PI
	_decor.add_child(seal)
	var rock_path := "res://assets/thirdparty/terra_library/moss_rock_a.glb"
	if ResourceLoader.exists(rock_path, "PackedScene"):
		var blocks := _load_parts(rock_path)
		var placements: Array[Transform3D] = []
		for pos: Vector2 in [Vector2(103, 31), Vector2(118, 16), Vector2(125.5, 12.8), Vector2(127, 44)]:
			var basis := Basis(Vector3.UP, pos.x * 0.97).scaled(Vector3(1.35, 1.42, 1.55))
			placements.append(Transform3D(basis, surface_point(pos, -0.18)))
		_batch_parts(_decor, blocks, placements, "RochasCobalto")
	_site_label("COLETOR INFERIOR", "Elevador • terminal lateral", threshold + Vector3(0, 2.92, -0.81), 0.005)


func _install_collector_route() -> void:
	var console := surface_point(Vector2(123.3, 42.65))
	var return_spot := surface_point(Vector2(121.0, 41.2), 0.34)
	CollectorGate.mark_surface_spawn(self, return_spot, return_spot + Vector3.FORWARD)
	CollectorGate.mount(self, Transform3D(Basis(Vector3.UP, PI), console), false)


## A eclusa fica a leste do Arquivo, com um ramal de terra livre de vegetação.
## O exterior é um abrigo de acesso; o interior é carregado só ao entrar.
func _install_aurora_route() -> void:
	var y := _platform(Vector2(AURORA_ACCESS.x, AURORA_ACCESS.y + 0.58), Vector2(6.7, 6.1), _deck)
	var door := Vector3(AURORA_ACCESS.x, y, AURORA_ACCESS.y)
	var frame := _container("EclusaAurora")
	# A soleira chega ao chão por uma rampa com colisão, sem degrau que
	# exija pulo ou atrapalhe a aproximação com o controle virtual.
	var near := Vector3(door.x, y + 0.025, door.z + 3.57)
	var far := surface_point(Vector2(door.x, near.z + 2.0), 0.015)
	var slope := atan2(near.y - far.y, far.z - near.z)
	var ramp := _box(frame, (near + far) * 0.5 - Vector3.UP * 0.095,
		Vector3(5.30, 0.19, near.distance_to(far) + 0.13), _deck)
	ramp.name = &"AuroraRamp"
	ramp.rotation.x = slope
	_box(frame, door + Vector3(0.0, 1.33, -0.49), Vector3(5.42, 2.66, 0.63), _wall)
	_box(frame, door + Vector3(0.0, 1.40, -0.145), Vector3(2.86, 2.43, 0.17), _hull, false)
	if ResourceLoader.exists(AURORA_FRAME, "PackedScene"):
		var shell := (load(AURORA_FRAME) as PackedScene).instantiate() as Node3D
		shell.name = &"AuroraFramework"
		frame.add_child(shell)
		shell.position = door + Vector3(0.0, 0.0, 0.03)
		shell.scale = Vector3.ONE * 0.57
	_box(frame, door + Vector3(0.0, 1.26, -0.04), Vector3(0.06, 2.08, 0.060), _rust, false)
	for side: float in [-1.0, 1.0]:
		_box(frame, door + Vector3(side * 2.87, 1.32, 0.42), Vector3(0.52, 2.64, 2.49), _wall)
		_box(frame, door + Vector3(side * 1.56, 1.48, -0.06), Vector3(0.15, 2.35, 0.31), _rust, false)
		_box(frame, door + Vector3(side * 1.56, 1.81, 0.108), Vector3(0.055, 0.95, 0.08), _beacon, false)
	_box(frame, door + Vector3(0.0, 2.76, 0.46), Vector3(6.27, 0.34, 3.27), _deck)
	_box(frame, door + Vector3(0.0, 2.67, 2.10), Vector3(3.35, 0.11, 0.16), _beacon, false)
	_box(frame, door + Vector3(0.0, 2.35, 2.13), Vector3(3.10, 0.42, 0.17), _hull, false)
	var emblem := Label3D.new()
	emblem.name = &"AuroraExteriorSign"
	emblem.text = "A–07  //  ESTAÇÃO AURORA"
	emblem.position = door + Vector3(0.0, 2.36, 2.228)
	emblem.pixel_size = 0.0041
	emblem.font_size = 38
	emblem.modulate = Color("#cbefed")
	emblem.outline_size = 5
	emblem.visibility_range_end = 36.0
	frame.add_child(emblem)
	var label_pos := surface_point(Vector2(96.0, -26.1), 1.95)
	_site_label("ACESSO A–07", "Estação Aurora ›", label_pos, 0.006)
	_box(frame, label_pos - Vector3.UP * 0.88, Vector3(0.14, 2.12, 0.15), _hull, false)
	get_anchor(&"aurora_access").position.y = y
	var outside := surface_point(Vector2(103.0, -29.0), 0.22)
	AURORA_GATE.register_surface_spawn(self, outside, door)
	AURORA_GATE.mount(self, Transform3D(Basis.IDENTITY, door + Vector3(1.96, 0.0, 0.61)), false)


func _cobalto_box(label: String, pos: Vector3, size: Vector3, material: Material,
		solid: bool = true) -> MeshInstance3D:
	var part := _box(_built, pos, size, material, solid)
	part.name = label
	return part


## Fachada aberta a oeste, fundação rasa, três lados e teto com viga frontal.
func _cobalto_shelter(label: String, center: Vector3, footprint: Vector2,
		frame: Material, walls: Material, lamp: Material) -> void:
	var half := footprint * 0.5
	_cobalto_box(label + " piso", center - Vector3.UP * 0.16,
		Vector3(footprint.x, 0.44, footprint.y), _deck)
	for side: float in [-1.0, 1.0]:
		_cobalto_box(label + " lateral", center + Vector3(0, 1.23, side * half.y),
			Vector3(footprint.x, 2.43, 0.29), walls)
		_cobalto_box(label + " pilar", center + Vector3(-half.x + 0.08, 1.33, side * half.y),
			Vector3(0.39, 2.70, 0.41), frame)
		_cobalto_box(label + " junta de teto", center + Vector3(0, 2.48, side * half.y),
			Vector3(footprint.x + 0.40, 0.26, 0.36), frame, false)
	_cobalto_box(label + " fundo", center + Vector3(half.x, 1.23, 0),
		Vector3(0.27, 2.43, footprint.y), walls)
	_cobalto_box(label + " cobertura", center + Vector3(0, 2.61, 0),
		Vector3(footprint.x + 0.46, 0.29, footprint.y + 0.48), _hull)
	_cobalto_box(label + " luz", center + Vector3(-half.x - 0.20, 2.54, 0),
		Vector3(0.08, 0.055, minf(footprint.y - 0.36, 2.1)), lamp, false)


func _cobalto_arch(label: String, center: Vector3, width: float, height: float,
		shell: Material, light: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(shell)
	const N := 16
	for segment: int in N:
		var quad: Array[Vector3] = []
		for row: int in 4:
			for end: int in 2:
				var a := PI * float(segment + end) / N
				var out := 1.0 if row % 2 == 0 else 0.82
				var depth := -0.48 if row < 2 else 0.48
				quad.append(Vector3(cos(a) * width * 0.5 * out, sin(a) * height * out - 0.15, depth))
		for index: int in [0,1,4,1,5,4,2,6,3,3,6,7,0,2,1,1,2,3,4,5,6,5,7,6]:
			surface.add_vertex(quad[index])
	surface.generate_normals()
	var view := MeshInstance3D.new()
	view.name = label
	view.position = center
	view.mesh = surface.commit()
	_built.add_child(view)
	view.create_trimesh_collision()
	for side: int in [-1, 1]:
		var foot := center + Vector3(side * width * 0.445, 0.0, 0.0)
		var ground := surface_point(Vector2(foot.x, foot.z))
		_cobalto_box(label + " fundação", Vector3(foot.x, (foot.y + ground.y) * 0.5 - 0.15, foot.z),
			Vector3(1.04, absf(foot.y - ground.y) + 0.49, 1.26), _deck)
		_box(_built, center + Vector3(side * width * 0.445, 0.45, -0.52),
			Vector3(0.10, 0.88, 0.05), light, false)
