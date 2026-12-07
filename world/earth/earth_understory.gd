extends RefCounted
## Cobertura rasteira determinística em células de 24 m, sem corpos físicos.
## Grama fina, touceiras altas e plantas largas usam uma única chamada por lote.
const TILE := 24.0
const DEFAULT_BOUNDS := Rect2(-144.0, -144.0, 288.0, 288.0)
const HEIGHT_STEP := 4.0
const NEAR_LIMIT := 56.0
const MIDDLE_LIMIT := 99.0
const FAR_LIMIT := 148.0
const POCKETS_PER_CELL := 102
const OUTER_POCKETS := 64
const OUTER_LOD_BEGIN := 48.0
const COVER_SHADER := preload("res://world/earth/earth_understory.gdshader")
const COLORS: Array[Color] = [
	Color(0.37, 0.57, 0.21), Color(0.50, 0.62, 0.26),
	Color(0.27, 0.51, 0.23), Color(0.34, 0.55, 0.33), Color(0.57, 0.54, 0.30),
	Color(0.36, 0.47, 0.20), Color(0.48, 0.59, 0.32),
]

var _map: Dictionary = {}
var _bounds := DEFAULT_BOUNDS
var _near_mesh: ArrayMesh
var _middle_mesh: ArrayMesh
var _far_mesh: ArrayMesh
var _plant_mesh: ArrayMesh


func install(parent: Node3D, height: Callable, permits_cover: Callable,
		shelter: PackedVector2Array, frame_budget_usec: int = 0, bounds := DEFAULT_BOUNDS) -> void:
	_bounds = bounds.grow(-1.0)
	var root := Node3D.new()
	root.name = "CoberturaRasteira"
	parent.add_child(root)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = COVER_SHADER
	_near_mesh = _make_mesh(shader_material, 13, false)
	_middle_mesh = _make_mesh(shader_material, 7, false)
	_far_mesh = _make_mesh(shader_material, 4, false)
	_plant_mesh = _make_mesh(shader_material, 12, true)
	var rng := RandomNumberGenerator.new()
	var field := FastNoiseLite.new()
	field.seed = 8162
	field.frequency = 0.075
	field.fractal_octaves = 2
	var shelters: Dictionary = {}
	for p: Vector2 in shelter:
		var key := Vector2i(floori(p.x / TILE), floori(p.y / TILE))
		if not shelters.has(key):
			shelters[key] = PackedVector2Array()
		shelters[key].append(p)
	var slice_started := Time.get_ticks_usec()
	for z: int in range(floori(bounds.position.y / TILE), ceili(bounds.end.y / TILE)):
		for x: int in range(floori(bounds.position.x / TILE), ceili(bounds.end.x / TILE)):
			# The landing curtain remains animated while large grass buffers
			# are generated and uploaded a few independent cells at a time.
			if frame_budget_usec > 0 and Time.get_ticks_usec() - slice_started >= frame_budget_usec:
				await parent.get_tree().process_frame
				slice_started = Time.get_ticks_usec()
			var tile := Vector2i(x, z)
			var corner := Vector2(x, z) * TILE
			var center := corner + Vector2.ONE * TILE * 0.5
			var anchor := _ground(center, height)
			var grasses: Array[Transform3D] = []
			var grass_colors := PackedColorArray()
			var plants: Array[Transform3D] = []
			var plant_colors := PackedColorArray()
			rng.seed = 911793 + (x + 6) * 8429 + (z + 6) * 59651
			var outer := not DEFAULT_BOUNDS.has_point(center)
			for pocket: int in (OUTER_POCKETS if outer else POCKETS_PER_CELL):
				var p := corner + Vector2(rng.randf_range(0.8, 23.2), rng.randf_range(0.8, 23.2))
				var moisture := field.get_noise_2dv(p)
				if moisture < -0.27 and rng.randf() < 0.62:
					continue
				_seed_pocket(p, anchor, moisture, 10 if moisture > 0.11 else 5,
					rng, height, permits_cover, grasses, grass_colors, plants, plant_colors)
			for p: Vector2 in shelters.get(tile, PackedVector2Array()):
				var turn := rng.randf_range(0.0, TAU)
				var edge := p + Vector2.from_angle(turn) * rng.randf_range(1.0, 2.1)
				_seed_pocket(edge, anchor, 0.58, 12, rng, height, permits_cover,
					grasses, grass_colors, plants, plant_colors)
			if grasses.is_empty() and plants.is_empty():
				continue
			var cell := Node3D.new()
			cell.name = "Solo_%d_%d" % [x, z]
			cell.position = anchor
			root.add_child(cell)
			var detail_limit := OUTER_LOD_BEGIN if outer else NEAR_LIMIT
			_batch(cell, "GramaDetalhe", _near_mesh, pack_instances(grasses, grass_colors), 0.0, detail_limit)
			_batch(cell, "GramaMedia", _middle_mesh, pack_instances(grasses, grass_colors, 2), detail_limit, MIDDLE_LIMIT)
			_batch(cell, "GramaDistante", _far_mesh, pack_instances(grasses, grass_colors, 4), MIDDLE_LIMIT, FAR_LIMIT)
			_batch(cell, "Samambaias", _plant_mesh, pack_instances(plants, plant_colors), 0.0, 64.0)
	_map.clear()


func _seed_pocket(p: Vector2, anchor: Vector3, moisture: float, count: int,
		rng: RandomNumberGenerator, height: Callable, permits_cover: Callable,
		grasses: Array[Transform3D], colors: PackedColorArray, plants: Array[Transform3D],
		plant_colors: PackedColorArray) -> void:
	for j: int in count:
		var q := p + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.025, 1.98)
		if not _bounds.has_point(q) or not permits_cover.call(q):
			continue
		var at := _ground(q, height)
		var slope := at.y - _ground(q + Vector2(0.7, -0.7), height).y
		if absf(slope) > 0.95:
			continue
		var grass_height := rng.randf_range(0.11, 0.37) * (1.0 + moisture * 0.42)
		if moisture > 0.24 and j % 6 == 2:
			grass_height *= 1.36
		var width := rng.randf_range(0.68, 1.63)
		var palette := rng.randi_range(0, COLORS.size() - 1)
		var grass_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(width, grass_height, width))
		grasses.append(Transform3D(grass_basis, at - anchor - Vector3.UP * 0.035))
		colors.append(COLORS[palette])
		if j == 0 and moisture > 0.09 and rng.randf() < 0.51:
			var size := rng.randf_range(0.41, 1.13)
			var plant_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(size, size * 0.74, size))
			plants.append(Transform3D(plant_basis, at - anchor))
			var understory_tint := COLORS[2 if rng.randf() > 0.47 else 3]
			if moisture > 0.45:
				understory_tint = understory_tint.lerp(Color(0.29, 0.48, 0.34), 0.40)
			plant_colors.append(understory_tint)


func _height_at(grid: Vector2i, height: Callable) -> float:
	if not _map.has(grid):
		_map[grid] = height.call(Vector2(grid) * HEIGHT_STEP)
	return _map[grid]


func _ground(p: Vector2, height: Callable) -> Vector3:
	# Mesma diagonal e os mesmos vértices da malha física, sem nova consulta por folha.
	var grid := p / HEIGHT_STEP
	var cell := Vector2i(floori(grid.x), floori(grid.y))
	var uv := grid - Vector2(cell)
	var y := _height_at(cell + Vector2i.RIGHT, height) * uv.x
	y += _height_at(cell + Vector2i.DOWN, height) * uv.y
	if uv.x + uv.y < 1.0:
		y += _height_at(cell, height) * (1.0 - uv.x - uv.y)
	else:
		y = _height_at(cell + Vector2i.ONE, height) * (uv.x + uv.y - 1.0)
		y += _height_at(cell + Vector2i.RIGHT, height) * (1.0 - uv.y)
		y += _height_at(cell + Vector2i.DOWN, height) * (1.0 - uv.x)
	return Vector3(p.x, y, p.y)


## ABI do MultiMesh 3D colorido: 3 linhas de transformação, seguidas de RGBA.
## Preencher uma vez preserva o mesmo posicionamento e reduz chamadas ao servidor.
static func pack_instances(transforms: Array[Transform3D], colors: PackedColorArray,
		stride: int = 1) -> PackedFloat32Array:
	stride = maxi(1, stride)
	var result := PackedFloat32Array()
	result.resize(ceili(float(transforms.size()) / stride) * 16)
	var offset := 0
	for i: int in range(0, transforms.size(), stride):
		var t := transforms[i]
		result[offset] = t.basis.x.x
		result[offset + 1] = t.basis.y.x
		result[offset + 2] = t.basis.z.x
		result[offset + 3] = t.origin.x
		result[offset + 4] = t.basis.x.y
		result[offset + 5] = t.basis.y.y
		result[offset + 6] = t.basis.z.y
		result[offset + 7] = t.origin.y
		result[offset + 8] = t.basis.x.z
		result[offset + 9] = t.basis.y.z
		result[offset + 10] = t.basis.z.z
		result[offset + 11] = t.origin.z
		var tint := colors[i]
		result[offset + 12] = tint.r
		result[offset + 13] = tint.g
		result[offset + 14] = tint.b
		result[offset + 15] = tint.a
		offset += 16
	return result


func _batch(cell: Node3D, label: String, mesh: ArrayMesh, buffer: PackedFloat32Array,
		begin: float, end: float) -> void:
	if buffer.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = buffer.size() >> 4
	batch.buffer = buffer
	var view := MultiMeshInstance3D.new()
	view.name = label
	view.multimesh = batch
	view.visibility_range_begin = begin
	view.visibility_range_end = end
	# Troca a célula inteira; preserve o recorte opaco no renderizador móvel.
	view.visibility_range_begin_margin = 1.5 if begin > 0.0 else 0.0
	view.visibility_range_end_margin = 1.5
	view.extra_cull_margin = 0.3
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cell.add_child(view)


func _make_mesh(material: ShaderMaterial, blades: int, wide: bool) -> ArrayMesh:
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh_builder.set_material(material)
	for i: int in blades:
		var angle := i * 2.39996323
		var forward := Vector3(cos(angle), 0.0, sin(angle))
		var edge := Vector3(-forward.z, 0.0, forward.x)
		var origin := forward * (0.05 + float(i % 4) * 0.047)
		var width := (0.112 if wide else 0.023) * (0.86 + float(i % 3) * 0.11)
		var tip_h := (0.58 + float(i % 5) * 0.092) if not wide else (0.20 + float(i % 4) * 0.12)
		var bend := (0.43 if wide else 0.27) * (0.65 + float(i % 3) * 0.18)
		var mid := origin + forward * bend * 0.31 + Vector3.UP * tip_h * 0.53
		var high := origin + forward * bend * 0.65 + Vector3.UP * tip_h * 0.80
		var tip := origin + forward * bend + Vector3.UP * tip_h
		var row: Array[Vector3] = [origin - edge * width * 0.56, origin + edge * width * 0.56,
			mid - edge * width, mid + edge * width, tip,
			high - edge * width * 0.69, high + edge * width * 0.52]
		var levels := [0.0, 0.0, 0.53, 0.53, 1.0, 0.80, 0.80]
		var widths := [0.0, 1.0, 0.0, 1.0, 0.5, 0.0, 1.0]
		var faces := [0, 1, 4]
		if blades > 10:
			faces = [0, 1, 2, 1, 3, 2, 2, 3, 5, 3, 6, 5, 5, 6, 4]
		elif blades > 4:
			faces = [0, 1, 2, 1, 3, 2, 2, 3, 4]
		for index: int in faces:
			mesh_builder.set_uv(Vector2(widths[index], levels[index]))
			mesh_builder.set_normal(Vector3(forward.x * 0.35, 0.93, forward.z * 0.35))
			mesh_builder.add_vertex(row[index])
	return mesh_builder.commit()

