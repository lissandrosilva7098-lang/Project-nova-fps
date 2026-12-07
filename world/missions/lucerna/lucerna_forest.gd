extends RefCounted
## Intervalos de visibilidade e instâncias por espécie/célula. Não há cópia
## da mata do mundo aberto; posições, manchas e claros pertencem a Lucerna.
const CONIFER := "res://assets/earth/conifer.glb"
const BROADLEAF := "res://assets/earth/deciduous.glb"
const YOUNG := "res://assets/earth/tree_small_02.glb"
const SHRUB := "res://assets/thirdparty/earth_bastille/coniferous_shrub.glb"
const ROCK := "res://assets/earth/boulder.glb"
const FERN := "res://assets/thirdparty/earth_ferns/ridge_fern.glb"
const NATIVE_FERNS := [
	"res://assets/thirdparty/polyhaven/fern_02_native/fern_02_a.gltf",
	"res://assets/thirdparty/polyhaven/fern_02_native/fern_02_b.gltf",
	"res://assets/thirdparty/polyhaven/fern_02_native/fern_02_c.gltf",
	"res://assets/thirdparty/polyhaven/fern_02_native/fern_02_d.gltf",
]

var _models: Dictionary = {}


func scatter(root: Node3D, height: Callable, reserved: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 774519
	var field := FastNoiseLite.new()
	field.seed = 4802
	field.frequency = 0.065
	var kinds: Dictionary = {}
	var trunks := StaticBody3D.new()
	trunks.name = &"TroncosFisicos"
	trunks.collision_layer = PhysicsLayers.WORLD
	trunks.collision_mask = 0
	root.add_child(trunks)
	var stones := StaticBody3D.new()
	stones.name = &"RochasFisicas"
	stones.collision_layer = PhysicsLayers.WORLD
	stones.collision_mask = 0
	root.add_child(stones)
	var plant_paths := _ferns()
	plant_paths.push_front(SHRUB)
	for column: int in range(15):
		for row: int in range(14):
			var p := Vector2(-37.5 + column * 5.3 + rng.randf_range(-1.85, 1.85),
				-54.8 + row * 5.9 + rng.randf_range(-1.92, 1.92))
			if bool(reserved.call(p, 2.05)):
				continue
			var density := field.get_noise_2dv(p)
			var species := CONIFER if p.x < -1.0 or p.y > -3.0 else BROADLEAF
			if rng.randf() < 0.27:
				species = YOUNG
			var is_tree := rng.randf() < 0.57 + maxf(0.0, density) * 0.26
			if is_tree:
				var h := rng.randf_range(5.8, 10.9) if species == CONIFER else rng.randf_range(4.1, 7.5)
				if species == YOUNG:
					h *= 0.76
				var point := Vector3(p.x, float(height.call(p)), p.y)
				_record(kinds, species, p, point, rng.randf_range(0, TAU), h)
				_trunk(trunks, point, clampf(h * 0.031, 0.12, 0.30), h * 0.54)
				continue
			if rng.randf() < 0.24:
				var stone := Vector3(p.x, float(height.call(p)) - 0.09, p.y)
				var yaw := rng.randf_range(0, TAU)
				var size := rng.randf_range(0.29, 0.95)
				_record(kinds, ROCK, p, stone, yaw, size)
				if size >= 0.63:
					_stone(stones, stone, size)
			for j: int in range(3):
				var q := p + Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.8, 1.8))
				if absf(q.x) > 40 or q.y > 23 or q.y < -58 or bool(reserved.call(q, 0.65)):
					continue
				var plant: String = plant_paths[(row * 3 + column + j) % plant_paths.size()]
				var ground := Vector3(q.x, float(height.call(q)) - 0.025, q.y)
				_record(kinds, plant, q, ground, rng.randf_range(0, TAU), rng.randf_range(0.46, 0.99))
	for path: String in kinds:
		for sector: Vector2i in kinds[path]:
			_batch(root, path, kinds[path][sector], sector)


func planters(root: Node3D, points: Array[Vector3]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 66503
	var trays: Dictionary = {}
	var cultivars := _ferns()
	for i in points.size():
		var point := points[i]
		var model := cultivars[i % cultivars.size()]
		_record(trays, model, Vector2.ZERO, point, rng.randf_range(0, TAU), rng.randf_range(0.48, 0.63))
	for path: String in trays:
		_batch(root, path, trays[path][Vector2i.ZERO], Vector2i.ZERO)


static func _ferns() -> Array[String]:
	var available: Array[String] = []
	for asset: String in NATIVE_FERNS:
		if ResourceLoader.exists(asset, "PackedScene"):
			available.append(asset)
	if available.is_empty():
		available.append(FERN)
	return available


func _record(sets: Dictionary, path: String, key_point: Vector2, at: Vector3, yaw: float, height: float) -> void:
	var key := Vector2i(floori(key_point.x / 23.0), floori(key_point.y / 28.0))
	if not sets.has(path):
		sets[path] = {}
	if not sets[path].has(key):
		sets[path][key] = []
	(sets[path][key] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height), at))


func _details(path: String) -> Dictionary:
	if _models.has(path):
		return _models[path]
	var pack := load(path) as PackedScene
	if pack == null:
		return {}
	var model := pack.instantiate() as Node3D
	var sources := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		sources.append(model)
	var parts: Array[Dictionary] = []
	var bounds := AABB()
	for source: Node in sources:
		var mesh := source as MeshInstance3D
		var relative := Transform3D.IDENTITY
		var current: Node = mesh
		while current != null and current != model:
			if current is Node3D:
				relative = (current as Node3D).transform * relative
			current = current.get_parent()
		if mesh.mesh == null:
			continue
		var box := relative * mesh.get_aabb()
		bounds = bounds.merge(box) if not parts.is_empty() else box
		parts.append({"mesh": mesh.mesh, "pose": relative})
	model.free()
	if parts.is_empty():
		return {}
	var n := 1.0 / maxf(0.002, bounds.size.y)
	var center := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * n), -center * n)
	_models[path] = {"parts": parts, "fit": fit}
	return _models[path]


func _batch(root: Node3D, path: String, poses: Array, cell: Vector2i) -> void:
	var info := _details(path)
	if info.is_empty():
		return
	var fit: Transform3D = info.fit
	for part: Dictionary in info.parts:
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = part.mesh
		instances.instance_count = poses.size()
		var basis: Transform3D = fit * part.pose
		for i in poses.size():
			instances.set_instance_transform(i, (poses[i] as Transform3D) * basis)
		var batch := MultiMeshInstance3D.new()
		batch.name = "%s_%d_%d" % [path.get_file().get_basename(), cell.x, cell.y]
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if path in [CONIFER, BROADLEAF, YOUNG] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end = 112.0 if path in [CONIFER, BROADLEAF, YOUNG] else 48.0
		batch.visibility_range_end_margin = 4.0
		batch.multimesh = instances
		root.add_child(batch, true)


func _trunk(body: StaticBody3D, at: Vector3, radius: float, length: float) -> void:
	var hit := CollisionShape3D.new()
	var bark := CylinderShape3D.new()
	bark.radius = radius
	bark.height = length
	hit.shape = bark
	hit.position = at + Vector3.UP * length * 0.5
	body.add_child(hit)



func _stone(body: StaticBody3D, at: Vector3, size: float) -> void:
	var hit := CollisionShape3D.new()
	var rock := SphereShape3D.new()
	rock.radius = size * 0.45
	hit.shape = rock
	hit.position = at + Vector3.UP * size * 0.41
	body.add_child(hit)
