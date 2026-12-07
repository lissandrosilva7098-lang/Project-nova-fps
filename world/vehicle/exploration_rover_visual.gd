extends Node3D
## Original light expedition rover: dropped nose armor, enclosed in-wheel hubs,
## recessed cockpit, luggage rack and warm field-survey safety markings.

const TIRE_RADIUS := 0.34
const STEER_ANGLE := 0.34
const _VEHICLE_PAINT_COLOR := preload("res://assets/materials/refinamento_aurora/paint_2k_color.webp")
const _VEHICLE_PAINT_NORMAL := preload("res://assets/materials/refinamento_aurora/paint_2k_normal.webp")
const _VEHICLE_PAINT_ROUGH := preload("res://assets/materials/refinamento_aurora/paint_2k_rough.webp")
const _VEHICLE_ALLOY_NORMAL := preload("res://assets/materials/refinamento_aurora/alloy_2k_normal.webp")
var _wheel_hubs: Array[Node3D] = []
var _wheel_spinners: Array[Node3D] = []
var _wheel_rotation := 0.0
var _steer := 0.0
var _shell: Node3D
var _finish: StandardMaterial3D
var _edge: StandardMaterial3D
var _sole: StandardMaterial3D
var _rubber: StandardMaterial3D
var _hazard: StandardMaterial3D
var _window: StandardMaterial3D
var _lamp: StandardMaterial3D
var _stop: StandardMaterial3D


func _ready() -> void:
	_finish = _material(Color("#7b7364"), 0.30, 0.47)
	_finish.albedo_texture = _VEHICLE_PAINT_COLOR
	_finish.roughness_texture = _VEHICLE_PAINT_ROUGH
	_surface(_finish, _VEHICLE_PAINT_NORMAL, 0.73, 0.38)
	_edge = _material(Color("#404d50"), 0.70, 0.39)
	_surface(_edge, _VEHICLE_ALLOY_NORMAL, 1.3, 0.45)
	_sole = _material(Color("#202a2c"), 0.54, 0.46)
	_rubber = _material(Color("#161b1c"), 0.03, 0.91)
	_hazard = _material(Color("#a95528"), 0.36, 0.50)
	_window = _material(Color("#29484e"), 0.46, 0.25)
	_lamp = _material(Color("#a3edf0"), 0.19, 0.25, Color("#64d8df"))
	_stop = _material(Color("#781f18"), 0.17, 0.32, Color("#e95329"))
	_shell = Node3D.new()
	_shell.name = "TerrainSuspension"
	add_child(_shell)
	# Each row is Z, half width, lower Y, upper Y. Octagonal cross sections
	# create proper angled edges instead of intersecting unchamfered boxes.
	_body([Vector4(-1.44, 0.36, 0.40, 0.51), Vector4(-1.37, 0.49, 0.37, 0.58),
		Vector4(-1.18, 0.68, 0.32, 0.72), Vector4(-0.91, 0.72, 0.29, 0.84),
		Vector4(-0.61, 0.69, 0.28, 0.91), Vector4(-0.22, 0.65, 0.26, 0.79),
		Vector4(0.20, 0.65, 0.25, 0.67), Vector4(0.83, 0.67, 0.31, 0.72),
		Vector4(1.24, 0.55, 0.37, 0.68), Vector4(1.30, 0.47, 0.41, 0.62)], _finish)
	_body([Vector4(-1.45, 0.25, 0.38, 0.51), Vector4(-1.30, 0.32, 0.37, 0.56),
		Vector4(-1.12, 0.26, 0.42, 0.66)], _sole)
	_body([Vector4(-1.39, 0.36, 0.25, 0.37), Vector4(-0.85, 0.58, 0.26, 0.37),
		Vector4(0.88, 0.58, 0.27, 0.40), Vector4(1.31, 0.45, 0.35, 0.47)], _sole)
	_body([Vector4(-0.88, 0.39, 0.70, 0.80), Vector4(-0.49, 0.49, 0.79, 1.02),
		Vector4(-0.25, 0.40, 0.74, 0.96)], _edge)
	_body([Vector4(-0.66, 0.19, 0.93, 0.94), Vector4(-0.48, 0.26, 0.98, 1.02),
		Vector4(-0.34, 0.24, 0.93, 0.99)], _window)
	_body([Vector4(-0.16, 0.29, 0.69, 0.75), Vector4(0.35, 0.35, 0.51, 0.57),
		Vector4(0.68, 0.34, 0.55, 0.86), Vector4(0.87, 0.34, 0.60, 1.18)], _rubber)
	_body([Vector4(0.72, 0.49, 0.67, 0.86), Vector4(0.98, 0.48, 0.67, 0.88),
		Vector4(1.28, 0.44, 0.66, 0.79)], _edge)
	_box(_shell, Vector3(0.0, 0.83, -0.38), Vector3(0.45, 0.020, 0.10), _lamp)
	_box(_shell, Vector3(0.0, 0.46, -1.454), Vector3(0.40, 0.067, 0.028), _edge)
	for slat: int in 3:
		_box(_shell, Vector3(0.0, 0.435 + slat * 0.021, -1.474), Vector3(0.35, 0.006, 0.008), _sole)
	# Illuminated controls low in the cockpit, leaving the road unobstructed.
	_rod(_shell, Vector3(-0.32, 0.94, -0.11), Vector3(0.32, 0.94, -0.11), 0.025, _edge)
	_rod(_shell, Vector3(0.0, 0.79, -0.24), Vector3(0.0, 0.94, -0.11), 0.030, _edge)
	_box(_shell, Vector3(0.0, 0.956, -0.11), Vector3(0.12, 0.025, 0.049), _window)
	for side: float in [-1.0, 1.0]:
		_rod(_shell, Vector3(side * 0.73, 0.53, -1.01), Vector3(side * 0.69, 0.49, 1.20), 0.049, _sole)
		_rod(_shell, Vector3(side * 0.40, 0.60, -1.407), Vector3(side * 0.59, 0.75, -1.19), 0.054, _sole)
		_rod(_shell, Vector3(side * 0.41, 0.62, -1.438), Vector3(side * 0.59, 0.767, -1.225), 0.022, _lamp)
		_rod(_shell, Vector3(side * 0.23, 0.945, -0.11), Vector3(side * 0.38, 0.945, -0.11), 0.036, _rubber)
		_box(_shell, Vector3(side * 0.674, 0.57, 0.04), Vector3(0.019, 0.10, 0.58), _edge)
		_box(_shell, Vector3(side * 0.688, 0.572, 0.10), Vector3(0.016, 0.049, 0.41), _hazard)
		_rod(_shell, Vector3(side * 0.14, 0.57, 1.31), Vector3(side * 0.43, 0.58, 1.30), 0.030, _stop)
		_rod(_shell, Vector3(side * 0.48, 0.82, 0.79), Vector3(side * 0.46, 0.80, 1.27), 0.024, _edge)
		for z: float in [-0.91, 0.89]:
			_wheel(Vector3(side * 0.76, TIRE_RADIUS + 0.015, z), side)
			_fender(z, side)
			_rod(_shell, Vector3(side * 0.52, 0.57, z), Vector3(side * 0.75, 0.38, z), 0.045, _hazard)
	_rod(_shell, Vector3(-0.37, 0.89, 1.00), Vector3(0.37, 0.89, 1.00), 0.022, _edge)
	_rod(_shell, Vector3(-0.37, 0.86, 1.16), Vector3(0.37, 0.86, 1.16), 0.022, _edge)
	_rod(_shell, Vector3(0.41, 0.76, 1.06), Vector3(0.51, 1.38, 1.17), 0.018, _edge)
	_rod(_shell, Vector3(0.51, 1.37, 1.17), Vector3(0.52, 1.46, 1.19), 0.022, _lamp)
	var stamp := Label3D.new()
	stamp.text = "NOVA   /   NVR-04"
	stamp.position = Vector3(0.0, 0.89, -0.80)
	stamp.rotation.x = -PI / 2.17
	stamp.font_size = 26
	stamp.pixel_size = 0.003
	stamp.outline_size = 0
	stamp.modulate = Color("#e7e6d7")
	_shell.add_child(stamp)


func update_drive(delta: float, speed: float, steering: float, floor_normal: Vector3) -> void:
	_wheel_rotation = fposmod(_wheel_rotation - speed * delta / TIRE_RADIUS, TAU)
	_steer = lerpf(_steer, -steering * STEER_ANGLE, 1.0 - exp(-10.0 * delta))
	for i: int in _wheel_hubs.size():
		_wheel_spinners[i].rotation.x = _wheel_rotation
		_wheel_hubs[i].rotation.y = _steer if _wheel_hubs[i].position.z < 0.0 else 0.0
	var local_floor := global_basis.inverse() * floor_normal
	var weight := 1.0 - exp(-7.0 * delta)
	_shell.rotation.x = lerpf(_shell.rotation.x, clampf(atan2(local_floor.z, local_floor.y), -0.34, 0.34), weight)
	_shell.rotation.z = lerpf(_shell.rotation.z, clampf(-atan2(local_floor.x, local_floor.y) - _steer * absf(speed) * 0.012, -0.31, 0.31), weight)


func _wheel(center: Vector3, side: float) -> void:
	var hub := Node3D.new()
	_shell.add_child(hub)
	hub.position = center
	_wheel_hubs.append(hub)
	var spinner := Node3D.new()
	hub.add_child(spinner)
	_wheel_spinners.append(spinner)
	_roller(spinner, Vector3.ZERO, 0.32, TIRE_RADIUS, 0.30, _rubber)
	_roller(spinner, Vector3(side * 0.162, 0, 0), 0.23, 0.24, 0.035, _edge)
	_roller(spinner, Vector3(side * 0.188, 0, 0), 0.14, 0.17, 0.024, _hazard)
	_roller(spinner, Vector3(side * 0.205, 0, 0), 0.073, 0.095, 0.020, _sole)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.204
	rim.outer_radius = 0.229
	rim.rings = 20
	rim.ring_segments = 6
	_instance(spinner, rim, Vector3(side * 0.184, 0, 0), _edge).rotation.z = PI * 0.5
	# Visible directional tread, merged into a single surface on each tire.
	var tread := SurfaceTool.new()
	tread.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tick: int in 13:
		for strip: int in 2:
			var a := float(tick) * TAU / 13.0 + float(strip) * 0.12
			var x := (-0.12 if strip == 0 else 0.024)
			var outer := TIRE_RADIUS + 0.010
			var v0 := Vector3(x, cos(a) * outer, sin(a) * outer)
			var v1 := Vector3(x + 0.10, cos(a + 0.10) * outer, sin(a + 0.10) * outer)
			var v2 := Vector3(x + 0.10, cos(a + 0.24) * outer, sin(a + 0.24) * outer)
			var v3 := Vector3(x, cos(a + 0.14) * outer, sin(a + 0.14) * outer)
			_quad(tread, v0, v1, v2, v3)
	tread.generate_normals()
	_instance(spinner, tread.commit(), Vector3.ZERO, _sole)


func _fender(z: float, side: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 8:
		var a := -0.1 + float(i) * 0.42
		var b := a + 0.42
		var r := 0.42
		var outer := 0.965 * side
		var inner := 0.59 * side
		var f := Vector3(outer, 0.355 + sin(a) * r, z + cos(a) * r)
		var g := Vector3(outer, 0.355 + sin(b) * r, z + cos(b) * r)
		var h := Vector3(inner, g.y + 0.01, g.z)
		var j := Vector3(inner, f.y + 0.01, f.z)
		if side > 0.0:
			_quad(tool, j, h, g, f)
			_quad(tool, g - Vector3.UP * 0.037, f - Vector3.UP * 0.037, f, g)
		else:
			_quad(tool, f, g, h, j)
			_quad(tool, g, f, f - Vector3.UP * 0.037, g - Vector3.UP * 0.037)
	tool.generate_normals()
	_instance(_shell, tool.commit(), Vector3.ZERO, _finish)


func _body(rings: Array[Vector4], mat: StandardMaterial3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := _ring(rings[0])
	var cap := previous[0]
	for i: int in range(1, previous.size() - 1):
		_triangle(tool, cap, previous[i + 1], previous[i])
	for i: int in range(1, rings.size()):
		var next := _ring(rings[i])
		for j: int in next.size():
			var k := (j + 1) % next.size()
			_quad(tool, previous[j], previous[k], next[k], next[j])
		previous = next
	cap = previous[0]
	for i: int in range(1, previous.size() - 1):
		_triangle(tool, cap, previous[i], previous[i + 1])
	tool.generate_normals()
	_instance(_shell, tool.commit(), Vector3.ZERO, mat)


func _ring(data: Vector4) -> PackedVector3Array:
	var edge := minf(0.12, data.y * 0.32)
	var bevel := minf(0.085, (data.w - data.z) * 0.31)
	return PackedVector3Array([
		Vector3(-data.y + edge, data.w, data.x), Vector3(data.y - edge, data.w, data.x),
		Vector3(data.y, data.w - bevel, data.x), Vector3(data.y, data.z + bevel, data.x),
		Vector3(data.y - edge, data.z, data.x), Vector3(-data.y + edge, data.z, data.x),
		Vector3(-data.y, data.z + bevel, data.x), Vector3(-data.y, data.w - bevel, data.x),
	])


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(tool, a, b, c)
	_triangle(tool, a, c, d)


func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Godot front faces are clockwise; keep independent planes at chamfers.
	tool.set_smooth_group(-1)
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)


func _roller(parent: Node3D, point: Vector3, left: float, right: float, width: float, mat: StandardMaterial3D) -> void:
	var roller := CylinderMesh.new()
	roller.top_radius = left
	roller.bottom_radius = right
	roller.height = width
	roller.radial_segments = 20
	roller.rings = 0
	_instance(parent, roller, point, mat).rotation.z = PI * 0.5


func _box(parent: Node3D, point: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_instance(parent, mesh, point, mat)


func _rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, mat: StandardMaterial3D) -> void:
	var mesh := CylinderMesh.new()
	mesh.height = from.distance_to(to)
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.rings = 0
	mesh.radial_segments = 12
	var part := _instance(parent, mesh, (from + to) * 0.5, mat)
	part.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


func _instance(parent: Node3D, mesh: Mesh, center: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = center
	parent.add_child(part)
	return part


func _surface(material: StandardMaterial3D, normal: Texture2D, scale: float, strength: float) -> void:
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	material.uv1_triplanar_sharpness = 5.0
	material.normal_enabled = true
	material.normal_texture = normal
	material.normal_scale = strength


func _material(color: Color, metallic: float, roughness: float, emission := Color.BLACK) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if emission != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = 0.93
	return mat
