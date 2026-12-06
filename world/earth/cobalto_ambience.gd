extends RefCounted
## Original remains of the service road and uphill shield west of the Cobalt
## gate. Read-only use of the terrain sampler; construction doesn't grade the
## terrain, move traversal anchors or replace the playable path.
const CONCRETE := preload("res://assets/thirdparty/terra_library/concrete_outpost.tres")
const APPROACH: Array[Vector2] = [Vector2(97.5, 23.9), Vector2(108, 26), Vector2(113.0, 32.7)]
const WALLS: Array[Vector4] = [
	Vector4(104.25, 31.20, 2.65, 1.35),
	Vector4(104.25, 34.50, 2.10, 2.24),
	Vector4(102.95, 35.78, 1.35, 1.06),
]
const RIBBLE := [0.96, 0.77, 1.13, 0.91, 0.66, 0.83]
const ROAD_TINT := Color(0.65, 0.58, 0.43)
const WALL_TINT := Color(0.74, 0.71, 0.59)
const MOSS := Color(0.33, 0.42, 0.23)

var _sample: Callable


func install(parent: Node3D, surface_point: Callable) -> Node3D:
	_sample = surface_point
	var group := Node3D.new()
	group.name = "VestigiosDoTerrapleno"
	parent.add_child(group)

	var pavement := _surface(_concrete_material())
	var rng := RandomNumberGenerator.new()
	rng.seed = 972145
	for span: int in range(APPROACH.size() - 1):
		var edge := APPROACH[span + 1] - APPROACH[span]
		var fwd := edge.normalized()
		var right := Vector2(-fwd.y, fwd.x)
		var rows := floori(edge.length() / 0.36)
		for row: int in rows:
			var tail := mini(row, rows - row - 1)
			var coverage := clampf(float(tail) / 7.0 + 0.32, 0.32, 1.0)
			for lane: int in 5:
				var wear := 0.33 if lane in [0, 4] else 0.12
				if rng.randf() > coverage * (1.0 - wear):
					continue
				var at := APPROACH[span] + fwd * (0.20 + float(row) * 0.36)
				at += right * ((float(lane) - 2.0) * 0.30 + rng.randf_range(-0.031, 0.031))
				var tone := ROAD_TINT.lerp(MOSS, rng.randf_range(0.00, 0.37) if lane in [0, 4] else rng.randf_range(0.00, 0.13))
				tone = tone.lightened(rng.randf_range(0.0, 0.10)).darkened(rng.randf_range(0.0, 0.10))
				_paver(pavement, at, fwd, right, rng, tone)
	_mesh(group, "CalcadaQuebrada", pavement, false)

	var ruin := _surface(_concrete_material())
	var rust := StandardMaterial3D.new()
	rust.vertex_color_use_as_albedo = true
	rust.roughness = 0.92
	rust.metallic = 0.24
	var ironwork := _surface(rust)
	for idx: int in WALLS.size():
		var piece := WALLS[idx]
		var p := Vector2(piece.x, piece.y)
		var lo := _point(p, -0.26)
		var axis := Vector2.DOWN if idx != 2 else Vector2.RIGHT
		var along := Vector3(axis.x, 0, axis.y)
		var normal := along.cross(Vector3.UP)
		_wall(ruin, lo, along, normal, piece.z, piece.w, idx)
		var center := lo + Vector3.UP * (piece.w * 0.45)
		_add_collider(group, center, along, Vector3(0.62, piece.w * 0.90, piece.z - 0.10), idx)
		var seam := lo + along * (piece.z * 0.5 - 0.08)
		for offset: float in [0.29, 0.64]:
			var from := seam + Vector3.UP * piece.w * offset + normal * (0.08 if offset < 0.5 else -0.09)
			var to := from + along * (0.49 if idx != 1 else 0.31) + Vector3.UP * (-0.11 if idx != 1 else 0.18)
			_rebar(ironwork, from, to, 0.026)
	_mesh(group, "AnteparoFragmentado", ruin, true)
	_mesh(group, "FerragensExpostas", ironwork, false)
	return group


func _concrete_material() -> StandardMaterial3D:
	var material := CONCRETE.duplicate() as StandardMaterial3D
	material.vertex_color_use_as_albedo = true
	return material


func _surface(material: Material) -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	return tool


func _point(p: Vector2, lift: float = 0.0) -> Vector3:
	return _sample.call(p, lift)


func _paver(tool: SurfaceTool, center: Vector2, along: Vector2, side: Vector2,
		rng: RandomNumberGenerator, color: Color) -> void:
	var a := rng.randf_range(0.13, 0.172)
	var b := rng.randf_range(0.108, 0.143)
	var cut := rng.randf_range(0.019, 0.052)
	var thickness := rng.randf_range(0.083, 0.128)
	var points: Array[Vector2] = [
		Vector2(-a + cut, -b), Vector2(a - cut * 0.5, -b),
		Vector2(a, -b + cut), Vector2(a, b - cut * 0.4),
		Vector2(a - cut, b), Vector2(-a, b), Vector2(-a, -b + cut)
	]
	var ring: Array[Vector3] = []
	for p: Vector2 in points:
		ring.append(_point(center + along * p.x + side * p.y, thickness))
	var midpoint := _point(center, thickness)
	for i: int in ring.size():
		var one := ring[i]
		var two := ring[(i + 1) % ring.size()]
		_face(tool, midpoint, one, two, color)
		if i % 2 == 0:
			_quad(tool, two, one, one + Vector3.DOWN * 0.08,
				two + Vector3.DOWN * 0.08, color.darkened(0.12))


func _wall(tool: SurfaceTool, base: Vector3, along: Vector3, normal: Vector3,
		length: float, height: float, variant: int) -> void:
	var face_a: Array[Vector3] = []
	var face_b: Array[Vector3] = []
	var top_a: Array[Vector3] = []
	var top_b: Array[Vector3] = []
	for i: int in RIBBLE.size():
		var local := base + along * length * (float(i) / (RIBBLE.size() - 1) - 0.5)
		# Feet penetrate the slope; the fractured skyline remains local to the ruin.
		var foot := _point(Vector2(local.x, local.z), -0.18)
		face_a.append(foot + normal * 0.34)
		face_b.append(foot - normal * 0.34)
		var top := local + Vector3.UP * height * float(RIBBLE[(i + variant) % RIBBLE.size()])
		top_a.append(top + normal * (0.30 + float((i + variant) % 3) * 0.025))
		top_b.append(top - normal * (0.28 + float((i + 2) % 3) * 0.033))
	for i: int in range(RIBBLE.size() - 1):
		var tint := WALL_TINT.lightened(float((i + variant) % 3) * 0.027)
		var mix_a := face_a[i].lerp(top_a[i], 0.36)
		var mix_b := face_a[i + 1].lerp(top_a[i + 1], 0.26)
		_back_quad(tool, face_a[i], face_a[i + 1], mix_b, mix_a, MOSS.lightened(0.09))
		_back_quad(tool, mix_a, mix_b, top_a[i + 1], top_a[i], tint)
		_back_quad(tool, face_b[i + 1], face_b[i], top_b[i], top_b[i + 1], tint.darkened(0.04))
		_back_quad(tool, top_a[i], top_a[i + 1], top_b[i + 1], top_b[i], tint.lightened(0.09))
	for index: int in [0, RIBBLE.size() - 1]:
		if index == 0:
			_back_quad(tool, face_b[index], face_a[index], top_a[index], top_b[index], WALL_TINT.darkened(0.08))
		else:
			_back_quad(tool, face_a[index], face_b[index], top_b[index], top_a[index], WALL_TINT.darkened(0.08))


func _add_collider(parent: Node3D, center: Vector3, along: Vector3, size: Vector3, index: int) -> void:
	var wall := StaticBody3D.new()
	wall.name = "PedacoDeMuro%02d" % index
	wall.collision_layer = PhysicsLayers.WORLD
	wall.collision_mask = 0
	parent.add_child(wall)
	wall.position = center
	wall.rotation.y = atan2(along.x, along.z)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	wall.add_child(collision)


func _rebar(tool: SurfaceTool, start: Vector3, end: Vector3, radius: float) -> void:
	var axis := (end - start).normalized()
	var tangent := axis.cross(Vector3.UP).normalized() * radius
	var side := tangent.cross(axis).normalized() * radius
	var rim: Array[Vector3] = [tangent, side, -tangent, -side]
	for i: int in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		_quad(tool, start + a, end + a, end + b, start + b, Color(0.39, 0.22, 0.14))
		_face(tool, end, end + a, end + b, Color(0.26, 0.13, 0.08))


func _back_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		d: Vector3, color: Color) -> void:
	_quad(tool, d, c, b, a, color)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		d: Vector3, color: Color) -> void:
	_face(tool, a, b, c, color)
	_face(tool, a, c, d, color)


func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for p: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.set_color(color)
		tool.add_vertex(p)


func _mesh(parent: Node3D, label: String, tool: SurfaceTool, shadows: bool) -> void:
	var view := MeshInstance3D.new()
	view.name = label
	view.mesh = tool.commit()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end = 132.0 if shadows else 70.0
	view.visibility_range_end_margin = 4.0
	parent.add_child(view)
