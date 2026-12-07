extends RefCounted
## Três pontos de referência originais para ler a fronteira sem abrir o mapa.
## Postos e cabos vêm de geometria opaca; montanhas atrás conservam paralaxe.
const BATCH := preload("res://world/static_mesh_batcher.gd")
const BASALT := preload("res://assets/earth/terrain/rock_face_03_diff_1k.webp")

static func mount(_terrain: Node3D, structures: Node3D, surface: Callable,
		bounds_min := Vector2(-144.0, -144.0), bounds_max := Vector2(144.0, 144.0)) -> void:
	var vocabulary := Node3D.new()
	vocabulary.name = &"InfraestruturaDaFronteira"
	structures.add_child(vocabulary)
	var zinc := _metal(Color("#6b7a7a"), 0.55, 0.53)
	var armor := _metal(Color("#36434a"), 0.64, 0.57)
	var hazard := _metal(Color("#b48e5c"), 0.33, 0.58)
	var slate := _metal(Color("#5b6060"), 0.02, 0.94)
	slate.albedo_texture = BASALT
	slate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var signal_glass := _metal(Color("#88beb0"), 0.23, 0.42)
	signal_glass.emission_enabled = true
	signal_glass.emission = Color("#3f9481")
	signal_glass.emission_energy_multiplier = 0.32

	# Non-enterable infrastructure with simple solid foundations. The tall
	# shapes identify two edges from a distance but don't cross travel lanes.
	var bounds := Rect2(bounds_min, bounds_max - bounds_min)
	if bounds.has_point(Vector2(-263.0, -125.0)):
		_pylon(vocabulary, &"ElevadorDoPeregrino", Vector2(-263.0, -125.0), surface, -0.36,
			zinc, armor, hazard, slate, signal_glass)
	if bounds.has_point(Vector2(57.0, -205.0)):
		_pylon(vocabulary, &"TorreDeDerivacao", Vector2(57.0, -205.0), surface, 0.66,
			zinc, armor, hazard, slate, signal_glass)
	if bounds.has_point(Vector2(-154.0, 103.0)):
		_condensers(vocabulary, Vector2(-154.0, 103.0), surface, zinc, armor, hazard, slate, signal_glass)
	for landmark: Node in vocabulary.get_children():
		# Batch per landmark, not across the map: offscreen landmarks cull.
		var batcher := BATCH.new()
		batcher.source_roots = [NodePath("..")]
		landmark.add_child(batcher)


static func _pylon(parent: Node3D, label: StringName, location: Vector2, surface: Callable, heading: float,
		zinc: Material, armor: Material, hazard: Material, slate: Material, signal_glass: Material) -> void:
	var base: Vector3 = surface.call(location, -0.18)
	var rig := Node3D.new()
	rig.name = label
	rig.position = base
	rig.rotation.y = heading
	parent.add_child(rig)
	_block(rig, Vector3(0, 0.20, 0), Vector3(7.6, 2.20, 6.5), slate, true)
	_block(rig, Vector3(0, 2.13, 0), Vector3(5.8, 2.2, 4.15), armor, true)
	_block(rig, Vector3(0, 6.5, 0), Vector3(3.75, 7.2, 3.0), zinc, true)
	_block(rig, Vector3(0, 16.0, 0), Vector3(2.80, 12.0, 2.10), armor)
	_block(rig, Vector3(0, 22.5, 0), Vector3(5.95, 1.2, 4.28), zinc)
	for side: float in [-1.0, 1.0]:
		_beam(rig, Vector3(side * 3.24, 1.1, 2.5), Vector3(side * 1.62, 12.5, 1.3), 0.45, armor)
		_beam(rig, Vector3(side * 3.24, 1.1, -2.5), Vector3(side * 1.62, 12.5, -1.3), 0.45, armor)
		_block(rig, Vector3(side * 1.91, 5.28, 0.0), Vector3(0.06, 1.84, 2.24), armor)
		for row: int in 4:
			_block(rig, Vector3(side * 1.98, 4.69 + row * 0.29, 0.0), Vector3(0.11, 0.064, 1.95), zinc)
		_block(rig, Vector3(side * 0.8, 18.48, 1.067), Vector3(0.18, 3.70, 0.10), hazard)
		_beam(rig, Vector3(side * 2.55, 23.10, 0.0), Vector3(side * 4.5, 27.3, -1.6), 0.21, armor)
		_block(rig, Vector3(side * 4.52, 27.45, -1.6), Vector3(0.42, 0.35, 0.44), signal_glass)
		# Three dark photovoltaic segments on each side read as equipment.
		for i: int in 3:
			var panel := _block(rig, Vector3(side * (2.6 + i * 0.74), 25.18, 0.17 - i * 0.61),
				Vector3(0.67, 2.50, 0.11), armor)
			panel.rotation.z = -side * deg_to_rad(13.0)
	_block(rig, Vector3(0, 24.15, 0.0), Vector3(2.6, 2.14, 2.34), armor)
	_block(rig, Vector3(0, 24.38, 1.18), Vector3(1.92, 0.25, 0.045), signal_glass)


static func _condensers(parent: Node3D, location: Vector2, surface: Callable, zinc: Material,
		armor: Material, hazard: Material, slate: Material, signal_glass: Material) -> void:
	var rig := Node3D.new()
	rig.name = &"EstacaoDeCondensacao"
	rig.position = surface.call(location, -0.19)
	parent.add_child(rig)
	_block(rig, Vector3(0, 0.15, 0), Vector3(9.8, 1.80, 6.60), slate, true)
	for index: int in 3:
		var x := -3.1 + index * 3.08
		var tank := CylinderMesh.new()
		tank.top_radius = 0.94
		tank.bottom_radius = 1.19
		tank.height = 3.25 + float(index % 2) * 0.64
		tank.radial_segments = 12
		tank.rings = 0
		var tower := MeshInstance3D.new()
		tower.mesh = tank
		tower.position = Vector3(x, 2.52, -0.55)
		tower.material_override = zinc
		tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(tower, true)
		_block(rig, Vector3(x, 1.90, -0.68), Vector3(2.22, 1.84, 2.4), armor, true)
		_block(rig, Vector3(x, 2.53, 0.57), Vector3(0.63, 0.31, 0.09), hazard)
		_block(rig, Vector3(x, 2.71, 0.545), Vector3(0.39, 0.07, 0.12), signal_glass)
	_beam(rig, Vector3(-4.12, 3.50, -1.37), Vector3(4.32, 3.50, -1.37), 0.34, armor)
	_beam(rig, Vector3(4.32, 0.5, -1.37), Vector3(4.32, 3.50, -1.37), 0.34, armor)


static func _block(parent: Node3D, at: Vector3, size: Vector3, material: Material,
		solid: bool = false) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var view := MeshInstance3D.new()
	view.mesh = box
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.position = at
	parent.add_child(view, true)
	if solid:
		# Keep simplified boxes separate: static mesh batching may replace view.
		var body := StaticBody3D.new()
		body.position = at
		body.collision_mask = 0
		parent.add_child(body, true)
		var cube := BoxShape3D.new()
		cube.size = size
		var shape := CollisionShape3D.new()
		shape.shape = cube
		body.add_child(shape)
	return view


static func _beam(parent: Node3D, a: Vector3, b: Vector3, width: float, material: Material) -> void:
	var girder := _block(parent, (a + b) * 0.5, Vector3(width, width, a.distance_to(b)), material)
	girder.basis = Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)


static func _metal(tint: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = metallic
	mat.roughness = roughness
	return mat
