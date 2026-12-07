extends RefCounted
## Compact NOVA field camps: reinforced entrance, exposed conduits and a
## distinct silhouette for a listening post, refinery or garrison.
## Supports follow the terrain. The open face never occupies the rally sockets.

const KIT_PROPS: Array[String] = [
	"res://assets/thirdparty/quaternius_megakit/Props/Prop_AccessPoint.gltf",
	"res://assets/thirdparty/quaternius_megakit/Props/Prop_Crate4.gltf",
	"res://assets/thirdparty/quaternius_megakit/Props/Prop_Vent_Big.gltf",
]

static func build(host: Node3D, center: Vector2, surface: Callable, mars: bool, design: int, turn: int) -> void:
	var art := Node3D.new()
	art.name = &"Instalacao"
	host.add_child(art)
	art.rotation.y = turn * PI * 0.5
	var build_offset := Vector3(0.0, 0.0, 3.8).rotated(Vector3.UP, art.rotation.y)
	art.global_position = host.get_parent().to_global(surface.call(
		center + Vector2(build_offset.x, build_offset.z), 0.0))
	var accent: Color = ([Color("#de8848"), Color("#79beae"), Color("#b479cf")] if mars
		else [Color("#72a49d"), Color("#e2b266"), Color("#93afcf")])[design]
	var metal := _mat(Color("#544e50") if mars else Color("#424d48"), 0.69, 0.49)
	var ribs := _mat(Color("#9b6548") if mars else Color("#62716b"), 0.43, 0.61)
	var trim := _mat(accent.darkened(0.42), 0.55, 0.47)
	var lamp := _mat(accent, 0.12, 0.32, true)
	var shadow := _mat(Color("#24262a"), 0.31, 0.7)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 2.16, 0.88, 0.0)
		_box(art, Vector3(0.36, 3.44, 1.8), at, ribs, true)
		_box(art, Vector3(0.14, 0.86, 0.11), at + Vector3(side * -0.21, 0.49, -0.91), lamp)
		_box(art, Vector3(0.55, 0.28, 2.13), at + Vector3(0, 1.34, 0), trim)
		_box(art, Vector3(0.53, 0.52, 2.02), at - Vector3(0, 1.3, 0), metal)
	_box(art, Vector3(4.84, 0.26, 3.3), Vector3(0, 2.53, 0.38), metal, true)
	_box(art, Vector3(4.68, 0.12, 0.21), Vector3(0, 2.44, -1.31), trim)
	_box(art, Vector3(1.46, 0.08, 0.17), Vector3(0, 2.37, -1.18), lamp)
	_box(art, Vector3(4.15, 3.27, 0.28), Vector3(0, 0.93, 1.43), shadow, true)
	for i in 5:
		_box(art, Vector3(0.52, 1.86, 0.07), Vector3((i - 2) * 0.75, 1.1, 1.25), metal)
	match design:
		0: # Listening post with galley and antenna mast.
			_cylinder(art, 0.12, 0.14, 4.0, Vector3(-1.4, 4.53, 0.78), ribs)
			_box(art, Vector3(2.42, 0.10, 0.10), Vector3(-1.4, 5.73, 0.78), metal)
			_cylinder(art, 0.22, 0.23, 0.36, Vector3(-1.4, 6.58, 0.78), lamp)
			_box(art, Vector3(1.14, 0.69, 0.85), Vector3(1.35, 2.99, 0.95), trim)
		1: # Reclaimed propellant bunker: paired tanks and an exhaust header.
			for x: float in [-1.0, 1.0]:
				_cylinder(art, 0.62, 0.62, 1.65, Vector3(x, 3.5, 0.63), ribs)
				_cylinder(art, 0.29, 0.65, 0.38, Vector3(x, 4.5, 0.63), trim)
				_cylinder(art, 0.64, 0.64, 0.12, Vector3(x, 3.78, 0.63), metal)
			_box(art, Vector3(2.46, 0.16, 0.28), Vector3(0, 3.0, -0.03), lamp)
		_: # Watch station: chamfered command block and directional scanner.
			_cylinder(art, 0.93, 1.24, 1.16, Vector3(0.4, 3.21, 0.75), trim, 8)
			_cylinder(art, 0.91, 0.91, 0.16, Vector3(0.4, 3.87, 0.75), lamp, 8)
			var sensor := _cylinder(art, 1.02, 0.49, 0.29, Vector3(0.4, 4.25, 0.74), metal, 12)
			sensor.rotation.x = -PI * 0.29
	_merge_camp_art(art)
	# Original CC0 kit meshes with atlas materials, normalized to the field
	# shelter. They sit to the sides/back, outside its ingress and rally area.
	var world_point := art.to_global(Vector3(-1.37, 0, 0.65))
	var local: Vector3 = host.get_parent().to_local(world_point)
	var ground: Vector3 = host.get_parent().to_global(surface.call(Vector2(local.x, local.z), 0.0))
	var asset_floor := art.to_local(ground).y
	match design:
		0:
			_asset(art, 0, Vector3(-1.37, asset_floor, 0.65), 1.45, true)
		1:
			_asset(art, 1, Vector3(-1.37, asset_floor, 0.65), 0.89, true)
		_:
			_asset(art, 2, Vector3(-1.18, 2.66, 0.42), 0.60)
	var plaque := Label3D.new()
	plaque.text = String(host.get_meta(&"outpost_title")).to_upper()
	plaque.font_size = 28
	plaque.pixel_size = 0.013
	plaque.outline_size = 2
	plaque.modulate = accent.lightened(0.36)
	plaque.rotation.y = PI
	plaque.position = Vector3(0.0, 2.12, -1.08)
	plaque.no_depth_test = false
	plaque.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	art.add_child(plaque)


static func _merge_camp_art(host: Node3D) -> void:
	var buffers: Dictionary[Material, SurfaceTool] = {}
	for instance: MeshInstance3D in host.find_children("*", "MeshInstance3D", false, false):
		var material := instance.material_override
		if not buffers.has(material):
			var buffer := SurfaceTool.new()
			buffer.begin(Mesh.PRIMITIVE_TRIANGLES)
			buffers[material] = buffer
		buffers[material].append_from(instance.mesh, 0, instance.transform)
		instance.queue_free()
	for material: Material in buffers:
		var mesh := buffers[material].commit()
		_mesh(host, mesh, Vector3.ZERO, material)


static func _asset(host: Node3D, asset: int, at: Vector3, height: float, solid: bool = false) -> void:
	var source := load(KIT_PROPS[asset]) as PackedScene
	if source == null:
		return
	var model := source.instantiate() as Node3D
	model.name = &"ModuloMegaKit"
	host.add_child(model)
	var bounds := AABB()
	var found := false
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var relative := model.global_transform.affine_inverse() * mesh.global_transform
		var piece := relative * mesh.get_aabb()
		bounds = bounds.merge(piece) if found else piece
		found = true
		mesh.visibility_range_end = 84.0
	if not found or bounds.size.y <= 0.05:
		model.queue_free()
		return
	var factor := height / bounds.size.y
	if maxf(bounds.size.x, bounds.size.z) * factor > 1.38:
		factor = 1.38 / maxf(bounds.size.x, bounds.size.z)
	model.scale = Vector3.ONE * factor
	var base := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	model.position = at - base * factor
	if solid:
		var size := bounds.size * factor * 0.89
		_collision_box(host, size, at + Vector3.UP * (size.y * 0.5))


static func _mat(color: Color, metallic: float, roughness: float, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emissive:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.7
	return m


static func _box(host: Node3D, size: Vector3, at: Vector3, m: Material, solid: bool = false) -> void:
	var box := BoxMesh.new()
	box.size = size
	_mesh(host, box, at, m)
	if solid:
		_collision_box(host, size, at)


static func _collision_box(host: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	host.add_child(body)


static func _cylinder(host: Node3D, top: float, bottom: float, height: float, at: Vector3,
		m: Material, sides: int = 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return _mesh(host, mesh, at, m)


static func _mesh(host: Node3D, part: Mesh, at: Vector3, m: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = part
	mesh.position = at
	mesh.material_override = m
	mesh.visibility_range_end = 153.0
	host.add_child(mesh)
	return mesh
