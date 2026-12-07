extends RefCounted
## Malha vetorial de relevo derivada da altura real, sem rasterização de tiles.
## Amostras e linhas de nível são processadas em faixas com custo limitado.

const GRID := 97
const ROWS_PER_STEP := 9

var terrain: ArrayMesh
var minor := PackedVector2Array()
var major := PackedVector2Array()
var bounds := Rect2()
var _shadows: Color
var _lights: Color
var _height: Callable
var _interval := 3.0
var _heights := PackedFloat32Array()
var _vertices := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _sample_row := 0
var _mesh_row := 0
var _min_y := INF
var _max_y := -INF


func configure(area: Rect2, sample: Callable, shadows: Color, lights: Color, contour_step: float) -> void:
	bounds = area
	_height = sample
	_shadows = shadows
	_lights = lights
	_interval = maxf(1.0, contour_step)
	_heights.resize(GRID * GRID)
	_vertices.resize(GRID * GRID)
	_colors.resize(GRID * GRID)


func advance() -> bool:
	if terrain != null:
		return true
	if _sample_row < GRID:
		var cap := mini(_sample_row + ROWS_PER_STEP, GRID)
		for z in range(_sample_row, cap):
			for x in GRID:
				var uv := Vector2(x, z) / float(GRID - 1)
				var h := float(_height.call(bounds.position + uv * bounds.size))
				_heights[z * GRID + x] = h
				_min_y = minf(_min_y, h)
				_max_y = maxf(_max_y, h)
		_sample_row = cap
		return false
	var cap := mini(_mesh_row + ROWS_PER_STEP, GRID)
	for z in range(_mesh_row, cap):
		for x in GRID:
			var index := z * GRID + x
			var pos := Vector2(x, z) / float(GRID - 1)
			_vertices[index] = Vector3(pos.x, pos.y, 0.0)
			_colors[index] = _vertex_color(x, z)
			if x == GRID - 1 or z == GRID - 1:
				continue
			for corner: int in [index, index + 1, index + GRID, index + 1, index + GRID + 1, index + GRID]:
				_indices.append(corner)
			_contour_cell(x, z)
	_mesh_row = cap
	if _mesh_row < GRID:
		return false
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	terrain = ArrayMesh.new()
	terrain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_height = Callable()
	return true


func _vertex_color(x: int, z: int) -> Color:
	var h := _heights[z * GRID + x]
	var west := _heights[z * GRID + maxi(x - 1, 0)]
	var east := _heights[z * GRID + mini(x + 1, GRID - 1)]
	var north := _heights[maxi(z - 1, 0) * GRID + x]
	var south := _heights[mini(z + 1, GRID - 1) * GRID + x]
	var range_y := maxf(_max_y - _min_y, 1.0)
	var altitude := clampf((h - _min_y) / range_y, 0.0, 1.0)
	var relief := clampf(((west - east) * 0.65 + (north - south) * 0.35) * 0.055, -0.17, 0.17)
	return _shadows.lerp(_lights, clampf(0.10 + altitude * 0.84 + relief, 0.0, 1.0))


func _contour_cell(x: int, z: int) -> void:
	var first := z * GRID + x
	var a := _heights[first]
	var b := _heights[first + 1]
	var c := _heights[first + GRID]
	var d := _heights[first + GRID + 1]
	var low := floori(minf(minf(a, b), minf(c, d)) / _interval) + 1
	var high := floori(maxf(maxf(a, b), maxf(c, d)) / _interval)
	if low > high:
		return
	var scale := 1.0 / float(GRID - 1)
	var nw := Vector2(x, z) * scale
	var ne := nw + Vector2(scale, 0.0)
	var sw := nw + Vector2(0.0, scale)
	var se := nw + Vector2.ONE * scale
	for level in range(low, high + 1):
		var elevation := level * _interval
		var prominent := level % 3 == 0
		_triangle(nw, ne, sw, a, b, c, elevation, prominent)
		_triangle(ne, se, sw, b, d, c, elevation, prominent)


func _triangle(a: Vector2, b: Vector2, c: Vector2, ha: float, hb: float, hc: float,
		elevation: float, prominent: bool) -> void:
	var u := _crossing(a, b, ha, hb, elevation)
	var v := _crossing(b, c, hb, hc, elevation)
	var w := _crossing(c, a, hc, ha, elevation)
	if u == Vector2.INF:
		u = w
	elif v == Vector2.INF:
		v = w
	if u == Vector2.INF or v == Vector2.INF or u.distance_squared_to(v) <= 0.00000001:
		return
	if prominent:
		major.append(u)
		major.append(v)
	else:
		minor.append(u)
		minor.append(v)


static func _crossing(a: Vector2, b: Vector2, ha: float, hb: float, elevation: float) -> Vector2:
	if (ha < elevation) == (hb < elevation):
		return Vector2.INF
	return a.lerp(b, (elevation - ha) / (hb - ha))
