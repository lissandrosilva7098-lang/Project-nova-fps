extends WorldRoot
## Bacia de Argyre: três rotas orbitam uma ravina e convergem no observatório.
## Geração determinística; marcos, geometria e terreno não têm loading interno.

const SIZE := 192.0
const GRID := 96
const GRID_START := Vector2(-SIZE * 0.5 + 0.035, -149.0 + 0.031)
const CANYON_EGRESS := [-57.0, -78.0]
const BANK_WIDTH := 13.5
const PATH_MAIN: Array[Vector2] = [Vector2(0, 0), Vector2(-3, -17), Vector2(-24, -38), Vector2(-28, -52), Vector2(-45, -76), Vector2(-26, -89), Vector2(-8, -101), Vector2(8, -101), Vector2(18, -103), Vector2(18, -108)]
const PATH_HAB: Array[Vector2] = [Vector2(0, 0), Vector2(9, -18), Vector2(16, -38), Vector2(34, -58), Vector2(34, -68), Vector2(34, -76), Vector2(26, -87), Vector2(22, -98), Vector2(18, -103), Vector2(18, -108)]
const PATH_SHELTER: Array[Vector2] = [Vector2(34, -68), Vector2(34, -76), Vector2(44, -78), Vector2(49, -80), Vector2(53, -83), Vector2(49, -87), Vector2(49, -91)]
const SITES := {
	&"landing": Vector2(0, 0), &"return_ship": Vector2(-8, 2),
	&"ridge": Vector2(-25, -40), &"relay": Vector2(-45, -77),
	&"habitat": Vector2(34, -68), &"observatory": Vector2(18, -108),
	&"shelter": Vector2(49, -91), &"canyon": Vector2(-4, -61),
}
const STRUCTURE_CLEARANCE := [Vector3(0, 0, 17), Vector3(-45, -77, 11), Vector3(34, -68, 13), Vector3(18, -108, 15), Vector3(49, -91, 9)]
const REGOLITH := preload("res://world/mars/mars_regolith.gdshader")
const INDUSTRY := preload("res://world/mars/mars_industry.gd")
const ENCOUNTERS := preload("res://world/mars/mars_enemies.gd")
const SURFACE_ART := preload("res://world/mars/mars_surface_art.gd")
const ROCK_COLOR := preload("res://assets/earth/terrain/rock_face_03_diff_1k.webp")
const ROCK_NORMAL := preload("res://assets/earth/terrain/rock_face_03_nor_gl_1k.webp")
const PHYSICAL_LAYER := 1
const FLIGHT_FRAME_BUDGET_USEC := 4200

var _noise := FastNoiseLite.new()
var _grit := FastNoiseLite.new()
var _terrain: Node3D
var _structures: Node3D
var _anchors: Node3D
var _material: ShaderMaterial
var _alloy: StandardMaterial3D
var _hull: StandardMaterial3D
var _inner: StandardMaterial3D
var _glass: StandardMaterial3D
var _light: StandardMaterial3D
var _cyan: StandardMaterial3D
var _flight_setup_pending := false
var _flight_slice_started := 0


func is_flight_setup_pending() -> bool:
	return _flight_setup_pending


func _flight_checkpoint(force: bool = false) -> void:
	if _flight_setup_pending and (force or Time.get_ticks_usec() - _flight_slice_started >= FLIGHT_FRAME_BUDGET_USEC):
		await get_tree().process_frame
		_flight_slice_started = Time.get_ticks_usec()


func _ready() -> void:
	_flight_setup_pending = bool(SceneManager.get_scene_param(SceneManager.FLIGHT_STAGE_PARAM, false))
	var saved_process_mode := process_mode
	if _flight_setup_pending:
		hide()
		process_mode = Node.PROCESS_MODE_DISABLED
	await _flight_checkpoint(true)
	var resources: Array[Resource] = []
	if _flight_setup_pending:
		resources = await SceneManager.prepare_resources(ENCOUNTERS.model_paths(), "PackedScene")
		await _flight_checkpoint(true)
	_noise.seed = 1312
	_noise.frequency = 0.027
	_noise.fractal_octaves = 3
	_grit.seed = 405
	_grit.frequency = 0.14
	_terrain = _container(&"ArgyreTerrain")
	_structures = _container(&"ArgyreStructures")
	_anchors = _container(&"ArgyreAnchors")
	_make_palette()
	_make_atmosphere()
	await _make_ground()
	await _flight_checkpoint()
	_make_horizon()
	await _flight_checkpoint()
	_scatter_basalt()
	await _flight_checkpoint()
	_make_zones()
	await _flight_checkpoint()
	INDUSTRY.mount(_structures)
	await _flight_checkpoint()
	SURFACE_ART.mount(_terrain, _structures, _surface_mesh_point, _road_distance)
	await _flight_checkpoint()
	_optimize_structures()
	await _flight_checkpoint()
	for id: StringName in SITES:
		var marker := Marker3D.new()
		marker.name = String(id)
		marker.position = surface_point(SITES[id], 0.035)
		_anchors.add_child(marker)
	await _flight_checkpoint(true)
	super._ready()
	var ship := get_anchor(&"return_ship")
	if ship != null:
		PlanetTravel.install(self, ship.global_transform, &"mars_cinder")
	await _flight_checkpoint()
	if _flight_setup_pending:
		await ENCOUNTERS.mount_during_flight(self, _flight_checkpoint)
		resources.clear()
		process_mode = saved_process_mode
		show()
		_flight_setup_pending = false
	else:
		ENCOUNTERS.mount(self)

func _container(label: StringName) -> Node3D:
	var node := Node3D.new()
	node.name = label
	add_child(node)
	return node

func get_anchor(id: StringName) -> Marker3D:
	return _anchors.get_node_or_null(NodePath(String(id))) as Marker3D if is_instance_valid(_anchors) else null

func surface_point(xz: Vector2, offset: float = 0.0) -> Vector3:
	return Vector3(xz.x, surface_height(xz.x, xz.y) + offset, xz.y)

## Acomode a escória na mesma interpolação triangular da malha física.
## A altura suavizada do mapa diverge ligeiramente entre os vértices.
func _surface_mesh_point(xz: Vector2, offset: float = 0.0) -> Vector3:
	var interval := SIZE / float(GRID)
	var grid := (xz - GRID_START) / interval
	var cell := grid.floor()
	var frac := grid - cell
	var p := GRID_START + cell * interval
	var b := surface_height(p.x + interval, p.y)
	var c := surface_height(p.x, p.y + interval)
	var height: float
	if frac.x + frac.y <= 1.0:
		var a := surface_height(p.x, p.y)
		height = a + (b-a)*frac.x + (c-a)*frac.y
	else:
		var d := surface_height(p.x + interval, p.y + interval)
		height = d + (c-d)*(1.0-frac.x) + (b-d)*(1.0-frac.y)
	return Vector3(xz.x, height + offset, xz.y)

func surface_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var land := minf(p.length() / 38.0, 1.0)
	var basin := sin(x * 0.027 - z * 0.012) * 1.5 + _noise.get_noise_2d(x,z) * 8.0 + _grit.get_noise_2d(x,z) * 0.65
	var ravine_x := canyon_axis(z)
	var bank := absf(x - ravine_x)
	var cut_distance := _egress_distance(z)
	var escape := 1.0 - smoothstep(4.0, 13.0, cut_distance)
	# Duas saídas de erosão, em vez de paredes contínuas na vala. O
	# fundo e as bordas das rotas principais continuam nas mesmas zonas.
	var ease := escape * (1.0 - smoothstep(10.0, 22.0, bank))
	basin = lerpf(basin, _grade(p) - 0.30, ease * 0.84)
	var width := lerpf(10.8, BANK_WIDTH, escape)
	var gorge := exp(-pow(bank / width, 2.0)) * smoothstep(-29.0,-53.0,z) * smoothstep(-99.0,-82.0,z)
	var ridge := exp(-pow((x+66.0)/20.0,2.0)) * smoothstep(-14.0,-57.0,z) * 13.0
	ridge += exp(-pow((x-67.0)/14.0,2.0)) * smoothstep(-32.0,-76.0,z) * 11.0
	var road := _road_mask(p)
	var h := (basin + ridge - lerpf(8.2, 5.7, escape) * gorge) * land
	h = lerpf(h, _grade(p), road * 0.95)
	for site: Vector3 in STRUCTURE_CLEARANCE:
		var center := Vector2(site.x,site.y)
		h = lerpf(h, _grade(center), 1.0-smoothstep(site.z*0.63,site.z,p.distance_to(center)))
	h += 14.0*smoothstep(62.0, 95.0, absf(x)) + 13.0*smoothstep(-124.0,-149.0,z) + 9.0*smoothstep(21.0,46.0,z)
	return h

static func canyon_axis(z: float) -> float:
	return -9.0 + sin(z * 0.078) * 6.0

static func _egress_distance(z: float) -> float:
	return minf(absf(z - CANYON_EGRESS[0]), absf(z - CANYON_EGRESS[1]))

func _grade(p: Vector2) -> float:
	return clampf(-p.y*0.044,0.0,5.0) + sin(p.x*0.035)*smoothstep(11.0,28.0,p.length())*0.7

func _line_distance(p: Vector2, route: Array[Vector2]) -> float:
	var d := INF
	for i in route.size()-1:
		var a := route[i]
		var b := route[i+1]
		var v := b-a
		d = minf(d, p.distance_squared_to(a+v*clampf((p-a).dot(v)/v.length_squared(),0.0,1.0)))
	return sqrt(d)

func _road_distance(p: Vector2) -> float:
	return minf(minf(_line_distance(p, PATH_MAIN), _line_distance(p, PATH_HAB)),
		_line_distance(p, PATH_SHELTER) * 1.23)

func _road_mask(p: Vector2) -> float:
	return 1.0-smoothstep(2.2,6.5,_road_distance(p))

func _make_palette() -> void:
	_material = ShaderMaterial.new()
	_material.shader = REGOLITH
	_material.set_shader_parameter(&"rock_color", ROCK_COLOR)
	_material.set_shader_parameter(&"rock_normal", ROCK_NORMAL)
	_alloy = _paint(Color("#14212b"), 0.57, 0.65)
	_hull = _paint(Color("#aaa598"), 0.22, 0.67)
	_inner = _paint(Color("#422e27"), 0.35, 0.78)
	_glass = _paint(Color("#23454c"), 0.65, 0.30)
	_light = _paint(Color("#ff9a42"), 0.1, 0.4, 2.1)
	_cyan = _paint(Color("#42bcd4"), 0.1, 0.35, 1.7)

func _paint(c: Color, metal: float, rough: float, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m

func _make_atmosphere() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#282b3c")
	sky_mat.sky_horizon_color = Color("#d59a6f")
	sky_mat.sky_curve = 0.11
	sky_mat.ground_bottom_color = Color("#604139")
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.sun_angle_max = 7.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#b5bac6")
	e.ambient_light_energy = 0.61
	e.fog_enabled = true
	e.fog_light_color = Color("#b58267")
	e.fog_density = 0.0044
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var environment := WorldEnvironment.new()
	environment.environment = e
	_terrain.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-22,-43,0)
	sun.light_color = Color("#ffdbaf")
	sun.light_energy = 1.22
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 92.0
	_terrain.add_child(sun)

func _make_ground() -> void:
	for cz in 4:
		for cx in 4:
			await _make_chunk(cx, cz)
			await _flight_checkpoint()
	for i in 4:
		var wall_size := Vector3(1, 38, SIZE) if i < 2 else Vector3(SIZE, 38, 1)
		var p := Vector3(-95 + 190*i, 13, -53) if i < 2 else Vector3(0, 13, -148 + 190*(i-2))
		_collision_box(_terrain, p, wall_size)

func _make_chunk(cx: int, cz: int) -> void:
	const STEPS := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in STEPS+1:
		await _flight_checkpoint()
		for i in STEPS+1:
			var x := GRID_START.x + float(cx*STEPS+i)*SIZE/float(GRID)
			var z := GRID_START.y + float(cz*STEPS+j)*SIZE/float(GRID)
			var h := surface_height(x,z)
			var norm := Vector3(surface_height(x-0.30,z)-surface_height(x+0.30,z),0.60,surface_height(x,z-0.30)-surface_height(x,z+0.30)).normalized()
			st.set_normal(norm)
			var road_distance := _road_distance(Vector2(x,z))
			var worn := 1.0 - smoothstep(0.32, 1.12, absf(road_distance - 1.72))
			st.set_color(Color(1.0 - smoothstep(2.2, 6.5, road_distance), 0.0, worn))
			st.add_vertex(Vector3(x,h,z))
	for j in STEPS:
		for i in STEPS:
			var a := j*(STEPS+1)+i
			for idx: int in [a,a+1,a+STEPS+1,a+1,a+STEPS+2,a+STEPS+1]:
				st.add_index(idx)
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = _material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_terrain.add_child(instance)
	instance.create_trimesh_collision()

func _make_horizon() -> void:
	# A lightweight backdrop with original stratified silhouettes, outside the walkable basin.
	var sky_mesh := SurfaceTool.new()
	sky_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 3:
		for cell in 37:
			var a := -210.0 + cell*12.0
			var b := a + 12.0
			for step in 5:
				var near := 0.0 + float(step)*38.0
				var far := near + 38.0
				var a0 := _horizon_vertex(side,a,near)
				var b0 := _horizon_vertex(side,b,near)
				var a1 := _horizon_vertex(side,a,far)
				var b1 := _horizon_vertex(side,b,far)
				var triangles := [a0,b0,a1,b0,b1,a1] if side == 1 else [a0,a1,b0,b0,a1,b1]
				for p: Vector3 in triangles:
					sky_mesh.set_color(Color(0.0,0.60,0.0))
					sky_mesh.add_vertex(p)
	sky_mesh.generate_normals()
	var silhouette := MeshInstance3D.new()
	silhouette.mesh = sky_mesh.commit()
	silhouette.material_override = _material
	silhouette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_terrain.add_child(silhouette)

func _horizon_vertex(side: int, coordinate: float, depth: float) -> Vector3:
	var w := smoothstep(0.0,57.0,depth)
	var summit := 15.0*sin(coordinate*.051 + side*1.33) + 11.0*sin(coordinate*.088+side) + 12.0*sin(depth*.055+side*2.0)
	var height := 4.0 + (33.0 + summit + 15.0*_noise.get_noise_2d(coordinate,depth))*w
	if side == 0:
		return Vector3(coordinate,height,-144.0-depth)
	return Vector3((100.0+depth)*(-1.0 if side == 1 else 1.0),height,coordinate-39.0)


func _scatter_basalt() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1084
	for variant in 4:
		var bl := SurfaceTool.new()
		bl.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings: Array[PackedVector3Array] = []
		for y in 4:
			var ring := PackedVector3Array()
			for i in 7:
				var arc := TAU*float(i)/7.0 + y*0.17
				var radius: float = [0.68,1.0,0.79,0.37][y]*rng.randf_range(0.76,1.13)
				ring.append(Vector3(cos(arc)*radius+float(y)*0.05, float(y)*0.42+rng.randf_range(-0.12,0.12), sin(arc)*radius))
			rings.append(ring)
		for y in 3:
			for i in 7:
				var j := (i+1)% 7
				for p: Vector3 in [rings[y][i],rings[y][j],rings[y+1][j],rings[y][i],rings[y+1][j],rings[y+1][i]]:
					bl.set_color(Color(0.0,0.95,0.0))
					bl.add_vertex(p)
		for i in 7:
			for p: Vector3 in [rings[3][i],rings[3][(i+1)% 7],Vector3(0.18,1.40,0)]:
				bl.set_color(Color(0.0,0.95,0.0))
				bl.add_vertex(p)
		bl.generate_normals()
		var mesh := bl.commit()
		var transforms: Array[Transform3D] = []
		for trial in 86:
			var p := Vector2(rng.randf_range(-84,84),rng.randf_range(-136,32))
			var close := false
			for site: Vector3 in STRUCTURE_CLEARANCE:
				if p.distance_to(Vector2(site.x,site.y)) < site.z+1.8:
					close = true
			if close or _road_mask(p) > 0.09:
				continue
			var size := rng.randf_range(0.30,1.6)
			var tall := rng.randf_range(0.40,1.80)
			if trial % 7 == 0:
				size *= 1.65
				tall *= 2.3
			var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(size,tall,size))
			var origin := surface_point(p,-0.15)
			transforms.append(Transform3D(basis,origin))
			if size > 1.0:
				var collider := StaticBody3D.new()
				collider.position = origin + Vector3.UP * tall*0.67
				var shape := CollisionShape3D.new()
				var cylinder := CylinderShape3D.new()
				cylinder.radius = size*0.65
				cylinder.height = tall*1.14
				shape.shape = cylinder
				collider.add_child(shape)
				_terrain.add_child(collider)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i,transforms[i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = _material
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_terrain.add_child(inst)

func _collision_box(parent_node: Node3D, at: Vector3, size: Vector3, angles := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation_degrees = angles
	body.collision_layer = PHYSICAL_LAYER
	var c := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	c.shape = shape
	body.add_child(c)
	parent_node.add_child(body)

func _box(parent_node: Node3D, at: Vector3, size: Vector3, material: Material, solid := false, angles := Vector3.ZERO) -> void:
	var model := BoxMesh.new()
	model.size = size
	_mesh(parent_node,at,model,material,angles)
	if solid:
		_collision_box(parent_node,at,size,angles)

func _cylinder(parent_node: Node3D, at: Vector3, radius: float, height: float, paint: Material, angles := Vector3.ZERO, top := -1.0) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = radius if top < 0.0 else top
	m.height = height
	m.radial_segments = 12
	m.rings = 0
	_mesh(parent_node,at,m,paint,angles)

func _mesh(parent_node: Node3D, at: Vector3, mesh: Mesh, material: Material, angles := Vector3.ZERO) -> void:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = material
	inst.position = at
	inst.rotation_degrees = angles
	parent_node.add_child(inst)

func _optimize_structures() -> void:
	# Batch locally per landmark, preserving independently culled rooms.
	for parent_node: Node in _structures.get_children():
		if parent_node is Node3D and not parent_node is MeshInstance3D and parent_node.get_child_count() > 6:
			var b := StaticMeshBatcher.new()
			b.source_roots = [^".."]
			parent_node.add_child(b)


func _zone(name_tag: StringName, id: StringName) -> Node3D:
	var n := Node3D.new()
	n.name = name_tag
	n.position = surface_point(SITES[id])
	_structures.add_child(n)
	return n

func _sign(root: Node3D, msg: String, at: Vector3, color: Color) -> void:
	var lb := Label3D.new()
	lb.text = msg
	lb.position = at
	lb.font_size = 48
	lb.pixel_size = 0.012
	lb.modulate = color
	lb.outline_modulate = Color("#132029")
	lb.outline_size = 9
	lb.shaded = false
	root.add_child(lb)

func _path_post(xz: Vector2, yaw: float, cyan := false) -> void:
	var p := surface_point(xz, 0.45)
	var r := Vector3(0,yaw,0)
	_box(_structures,p,Vector3(.26,.91,.24),_alloy,false,r)
	_box(_structures,p+Vector3.UP*.31,Vector3(.33,.13,.31),_cyan if cyan else _light,false,r)

func _mark_routes() -> void:
	for route in [PATH_MAIN, PATH_HAB, PATH_SHELTER]:
		var trail: Array[Vector2] = route
		for i in trail.size()-1:
			var a := trail[i]
			var b := trail[i+1]
			var d := (b-a).normalized()
			var side := Vector2(-d.y,d.x)
			var pts := int(a.distance_to(b)/9.0)
			for j in range(1, pts+1):
				var p := a.lerp(b,(j-.28)/float(pts+0.5))
				_path_post(p+side*3.0,d.angle(),trail == PATH_HAB)
				if j % 2 == 0:
					_path_post(p-side*3.0,d.angle(),trail == PATH_HAB)

func _make_zones() -> void:
	_mark_routes()
	var pad := _zone(&"PlataformaArgyre",&"landing")
	_box(pad,Vector3(-5,-0.12,1.5),Vector3(22,.25,13),_alloy,true)
	for i in 11:
		_box(pad,Vector3(-15+i*2,0.02,-4.1),Vector3(1.25,.025,.12),_hull)
		_box(pad,Vector3(-15+i*2,0.02,7.1),Vector3(1.25,.025,.12),_hull)
	for x in [-15.3,5.3]:
		for z in [-4.8,7.8]:
			_cylinder(pad,Vector3(x,.18,z),.40,.35,_alloy)
			_cylinder(pad,Vector3(x,.39,z),.27,.12,_cyan)
	_sign(pad,"ARGYRE  /  02",Vector3(-10,2.9,-6),Color("#a6e2e7"))
	_box(pad,Vector3(-10,2.90,-6.12),Vector3(5,.92,.19),_alloy)
	for x in [-12.3,-7.7]:
		_box(pad,Vector3(x,1.47,-6.12),Vector3(.25,2.90,.24),_alloy,true)

	var relay := _zone(&"EstacaoRepetidora",&"relay")
	_cylinder(relay,Vector3(-4,.51,-3),2.35,1.02,_alloy,Vector3.ZERO,1.62)
	_collision_box(relay,Vector3(-4,.6,-3),Vector3(3.2,1.2,3.2))
	_cylinder(relay,Vector3(-4,4.7,-3),.58,8,_hull,Vector3.ZERO,.31)
	_collision_box(relay,Vector3(-4,4.5,-3),Vector3(1,8,1))
	_cylinder(relay,Vector3(-4,8.7,-3),1.2,.62,_cyan)
	_cylinder(relay,Vector3(-4,10.1,-3),.13,2.5,_hull)
	for y in [2.5,4.0,5.5,7.0]:
		for x in [-1.0,1.0]:
			_box(relay,Vector3(-4+x,y,-3),Vector3(2.4,.12,.22),_alloy,false,Vector3(0,0,19*x))
	_cylinder(relay,Vector3(-4,6,-3),2.0,.68,_hull,Vector3(64,2,0),.4)
	_cylinder(relay,Vector3(-4,6.2,-2.59),1.58,.09,_glass,Vector3(64,2,0))
	_box(relay,Vector3(-0.5,1,-3),Vector3(1.7,1.8,1),_alloy,true)
	_box(relay,Vector3(-.5,1.48,-2.47),Vector3(1.18,.35,.035),_cyan)
	_sign(relay,"RELÉ 17",Vector3(-1,2.55,-2.7),Color("#ffd7a2"))

	var hab := _zone(&"HabitatFosso",&"habitat")
	_tube(hab, 11.5, 3.45, "HABITAT  /  ARGYRE", _cyan)
	preload("res://world/mars/mars_props.gd").mount(hab)
	for side in [-1,1]:
		_box(hab,Vector3(side*5.8,.68,2),Vector3(1.35,1.36,2.55),_inner,true)
		_box(hab,Vector3(side*5.8,1.37,2),Vector3(1.35,.09,2.55),_hull)
		for i in 3:
			_box(hab,Vector3(side*6.0,1.60,2.75-i*.5),Vector3(.54,.12,.16),_cyan)

	var shelter := _zone(&"AbrigoSeco",&"shelter")
	_tube(shelter, 6.0, 2.08, "ABRIGO 06", _light)
	for x in [-1.28,1.28]:
		_box(shelter,Vector3(x,.52,-1.72),Vector3(.53,1.0,1.64),_alloy,true)
		_box(shelter,Vector3(x,1.06,-1.72),Vector3(.53,.15,1.64),_hull)
	_box(shelter,Vector3(0,1.12,-3),Vector3(3.15,2.22,.2),_inner,true)

	var scope := _zone(&"ObservatorioHesperia",&"observatory")
	_box(scope,Vector3(0,1.06,-6.65),Vector3(12,.38,7.7),_alloy,true)
	var v := Vector3(0,0.54,-0.10)
	_box(scope,v,Vector3(4.0,.24,5.6),_alloy,true,Vector3(13,0,0))
	for x in [-5.8,5.8]:
		_box(scope,Vector3(x,1.91,-6.7),Vector3(.18,1.08,9.5),_hull,true)
		_box(scope,Vector3(x,2.46,-6.7),Vector3(.23,.09,9.5),_cyan)
	_box(scope,Vector3(0,2.16,-11.0),Vector3(11.3,1.42,.24),_hull,true)
	_cylinder(scope,Vector3(0,3.22,-8),1.05,4.16,_hull,Vector3.ZERO,.54)
	_collision_box(scope,Vector3(0,2.8,-8),Vector3(1.6,3.0,1.6))
	_cylinder(scope,Vector3(0,6.06,-8),3.5,1.34,_alloy,Vector3(47,18,0),1.08)
	_cylinder(scope,Vector3(-.1,6.43,-7.61),2.9,.24,_glass,Vector3(47,18,0))
	_cylinder(scope,Vector3(0,6.96,-7.34),.24,1.55,_cyan,Vector3(47,18,0))
	_sign(scope,"OBSERVATÓRIO HESPERIA",Vector3(0,2.75,-3.45),Color("#99e3ec"))

func _tube(root: Node3D, depth: float, radius: float, title: String, accent: Material) -> void:
	# The floor is above grade; both entrances keep full human clearance.
	_box(root,Vector3(0,0.045,0),Vector3(radius*1.48,.16,depth+1.85),_alloy,true)
	for side in [-1,1]:
		_box(root,Vector3(0,-.025,side*(depth*.5+1.6)),Vector3(radius*1.33,.14,1.5),_alloy,true,Vector3(side*6.1,0,0))
	for i in 9:
		var theta := PI * float(i) / 8.0
		var at := Vector3(cos(theta)*radius,0.17+sin(theta)*radius,0)
		var angles := Vector3(0,0,rad_to_deg(theta)+90.0)
		var stripe := (i == 2 or i == 6)
		_box(root,at,Vector3(radius*.46,.24,depth),_glass if stripe else _hull,true,angles)
		for z in [-depth/2.0, 0.0, depth/2.0]:
			_box(root,at+Vector3(0,0,z),Vector3(radius*.50,.415,.40),_alloy,false,angles)
		if i in [1,7]:
			_box(root,at*.93,Vector3(.09,.34,depth*.90),accent,false,angles)
	_sign(root,title,Vector3(0,radius+.59,depth*.5+.23),Color("#aff4ef"))
