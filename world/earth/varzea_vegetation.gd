extends RefCounted
## Herbário recuperado e sub-bosque úmido da Várzea. Sem colisão e sem mexer
## na distribuição antiga; os lotes têm limites locais para culling real.
const COVER := preload("res://world/earth/varzea_leaves.gdshader")
const KEPT_CLEAR: Array[Rect2] = [
	Rect2(104.0, 24.0, 14.0, 5.6), Rect2(117.2, 37.0, 7.0, 14.0),
	Rect2(109.2, 11.0, 15.0, 6.0), Rect2(119.0, 8.5, 5.0, 5.0)]
const BEDS: Array[Vector4] = [
	Vector4(105.2, 32.0, 2.1, 1.2), Vector4(112.5, 34.2, 2.7, 1.25),
	Vector4(115.7, 22.2, 1.6, 0.9), Vector4(96.0, 25.4, 3.0, 1.55),
	Vector4(91.6, 17.3, 2.7, 1.40), Vector4(83.0, 22.2, 3.1, 2.3),
	Vector4(101.2, 17.8, 2.8, 1.85), Vector4(118.0, 19.7, 1.75, 1.32),
	Vector4(125.9, 33.5, 2.25, 2.50)]
const SAFE_TRAIL: Array[Vector2] = [Vector2(65, 0), Vector2(77, 13), Vector2(88, 22),
	Vector2(108, 26), Vector2(121, 43)]
const SAFE_REFUGE: Array[Vector2] = [Vector2(108, 26), Vector2(112, 15), Vector2(121, 11)]


func install(parent: Node3D, ground_point: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "JardinsDaVarzea"
	parent.add_child(root)
	var fern := _fern(8, 9)
	var distant := _fern(5, 5)
	var reeds := _reeds()
	var rng := RandomNumberGenerator.new()
	rng.seed = 613927
	for bed_index: int in BEDS.size():
		var bed := BEDS[bed_index]
		var origin: Vector3 = ground_point.call(Vector2(bed.x, bed.y))
		var cluster := Node3D.new()
		cluster.name = "Leito_%02d" % bed_index
		cluster.position = origin
		root.add_child(cluster)
		var specimens: Array[Transform3D] = []
		var positions := PackedVector3Array()
		var rushes: Array[Transform3D] = []
		for i: int in 28:
			var rad := sqrt(rng.randf())
			var theta := rng.randf_range(0.0, TAU)
			var p := Vector2(bed.x + cos(theta) * rad * bed.z, bed.y + sin(theta) * rad * bed.w)
			if not can_plant(p):
				continue
			var base: Vector3 = ground_point.call(p)
			positions.append(base)
			var height := rng.randf_range(0.66, 1.35)
			var ratio := rng.randf_range(0.85, 1.15)
			var orientation := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
			var at := Transform3D(orientation.scaled(Vector3(height * ratio, height, height * ratio)), base - origin)
			if i % 4 == 0:
				rushes.append(at)
			else:
				specimens.append(at)
		cluster.set_meta(&"sample_positions", positions)
		_batch(cluster, "Samambaias", fern, specimens, 0.0, 38.0)
		_batch(cluster, "Silhuetas", distant, specimens, 38.0, 92.0)
		_batch(cluster, "Juncos", reeds, rushes, 0.0, 67.0)
	return root


static func can_plant(p: Vector2) -> bool:
	for footprint: Rect2 in KEPT_CLEAR:
		if footprint.has_point(p):
			return false
	for route: Array[Vector2] in [SAFE_TRAIL, SAFE_REFUGE]:
		for i: int in range(route.size() - 1):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, route[i], route[i + 1])) < 2.1:
				return false
	return true


func _mesh_tool() -> SurfaceTool:
	var mat := ShaderMaterial.new()
	mat.shader = COVER
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(mat)
	return tool


func _fern(fronds: int, pairs: int) -> Mesh:
	var tool := _mesh_tool()
	for i: int in fronds:
		var heading := float(i) * 2.399963
		var radial := Vector3(cos(heading), 0, sin(heading))
		var tangent := Vector3(-radial.z, 0, radial.x)
		var length := 0.50 + float(i % 4) * 0.105
		var height := 0.29 + float((i + 1) % 4) * 0.063
		for j: int in pairs:
			var t := float(j + 1) / float(pairs + 1)
			var h := sin(t * 2.1) * height + 0.025 * t
			var vein := radial * (t * length) + Vector3.UP * h
			var pinna := (0.055 + sin(PI * t) * 0.125) * (1.0 - t * 0.72)
			for side: int in [-1, 1]:
				var axis := (tangent * side * 0.77 + radial * 0.64).normalized()
				_leaf(tool, vein, axis, pinna, pinna * 0.22, h, i % 3)
		# Continuous raised rachis; the leaflets visibly branch from it.
		var prev := Vector3.ZERO
		for j: int in range(1, pairs + 2):
			var t := float(j) / float(pairs + 1)
			var next := radial * (length * t) + Vector3.UP * (sin(t * 2.1) * height + 0.025 * t)
			var thick := lerpf(0.008, 0.002, t)
			_quad(tool, prev - tangent * thick, prev + tangent * thick,
				next + tangent * thick, next - tangent * thick, Color(0.34, 0.48, 0.18), t)
			prev = next
	tool.generate_normals()
	return tool.commit()


func _reeds() -> Mesh:
	var tool := _mesh_tool()
	for i: int in 9:
		var heading := float(i) * 2.399963
		var radial := Vector3(cos(heading), 0.0, sin(heading))
		var tangent := Vector3(-radial.z, 0, radial.x)
		var tint := Color(0.31 + 0.027 * float(i % 4), 0.48, 0.22)
		var h := 0.41 + float(i % 5) * 0.088
		var base := radial * (0.018 + float(i % 3) * 0.018)
		var mid := base + radial * 0.095 + Vector3.UP * h * 0.67
		var tip := base + radial * 0.25 + Vector3.UP * h
		_quad(tool, base - tangent * 0.009, base + tangent * 0.009,
			mid + tangent * 0.020, mid - tangent * 0.020, tint, 0.66)
		_triangle(tool, [mid - tangent * 0.020, mid + tangent * 0.020, tip], tint, 1.0)
	tool.generate_normals()
	return tool.commit()


func _leaf(tool: SurfaceTool, origin: Vector3, axis: Vector3, length: float, w: float,
		h: float, variant: int) -> void:
	var edge := Vector3(-axis.z, 0, axis.x)
	var tip := origin + axis * length + Vector3.DOWN * length * 0.12
	var mid := origin + axis * length * 0.43
	var ridge := mid + Vector3.UP * w * 0.48
	var left := mid - edge * w
	var right := mid + edge * w
	var tint := Color(0.21 + 0.037 * variant, 0.40 + 0.035 * variant, 0.18 + h * 0.07)
	for face: Array in [[origin, left, ridge], [origin, ridge, right], [left, tip, ridge], [ridge, tip, right]]:
		_triangle(tool, face, tint, clampf(h * 1.5 + 0.28, 0.0, 1.0))


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		tint: Color, wind: float) -> void:
	_triangle(tool, [a, b, c], tint, wind)
	_triangle(tool, [a, c, d], tint, wind)


func _triangle(tool: SurfaceTool, face: Array, tint: Color, wind: float) -> void:
	for i: int in 3:
		tool.set_color(tint)
		tool.set_uv(Vector2(Vector3(face[i]).length() * 0.77, wind))
		tool.add_vertex(face[i])


func _batch(parent: Node3D, label: String, mesh: Mesh, transforms: Array[Transform3D],
		start: float, limit: float) -> void:
	if transforms.is_empty():
		return
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i: int in transforms.size():
		instances.set_instance_transform(i, transforms[i])
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	batch.multimesh = instances
	batch.visibility_range_begin = start
	batch.visibility_range_end = limit
	batch.visibility_range_begin_margin = 1.5 if start > 0.0 else 0.0
	batch.visibility_range_end_margin = 1.5
	batch.extra_cull_margin = 0.18
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)
