extends RefCounted
## Camadas de arte de Argyre. Nenhum desses objetos altera piso, rota,
## spawn ou cobertura do combate. Todos derivam de uma semente fixa.

const SCORIA_GRID := 4
const SCORIA_CELL := 44.0
const SCORIA_TRIALS := 57
const SCORIA_RANGE := 69.0

static func mount(terrain: Node3D, structures: Node3D, surface: Callable, road_distance: Callable) -> void:
	var scree := Node3D.new()
	scree.name = &"CascalhoDeEscoria"
	terrain.add_child(scree)
	_scree(scree, surface, road_distance)
	_landmark_trim(structures)


static func _scree(root: Node3D, surface: Callable, road_distance: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90137
	var rock := _make_scree_mesh(rng)
	var paint := StandardMaterial3D.new()
	paint.roughness = 0.82
	paint.vertex_color_use_as_albedo = true
	for gz in SCORIA_GRID:
		for gx in SCORIA_GRID:
			var center := Vector2(-88.0, -137.0) + Vector2(gx, gz) * SCORIA_CELL
			var transforms: Array[Transform3D] = []
			var shades: Array[Color] = []
			for i in SCORIA_TRIALS:
				var position := center + Vector2(rng.randf(), rng.randf()) * SCORIA_CELL
				var distance := float(road_distance.call(position))
				if distance < 2.42 or (distance > 12.0 and i % 3 == 0):
					continue
				if not _clear_of_landmark(position):
					continue
				var s := rng.randf_range(0.12,0.34)
				if i % 11 == 0:
					s *= 1.35
				var axes := Vector3(s, s * rng.randf_range(0.37,0.93), s * rng.randf_range(0.66,1.3))
				var spin := Basis.from_euler(Vector3(rng.randf_range(-0.2,0.2),rng.randf_range(0.0,TAU),rng.randf_range(-0.25,0.25)))
				var spot: Vector3 = surface.call(position, -0.055)
				transforms.append(Transform3D(spin.scaled(axes),spot))
				shades.append(Color("#906453").lerp(Color("#493238"),rng.randf_range(0.10,0.93)))
			if transforms.is_empty():
				continue
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			batch.mesh = rock
			batch.instance_count = transforms.size()
			for i in transforms.size():
				batch.set_instance_transform(i, transforms[i])
				batch.set_instance_color(i, shades[i])
			var view := MultiMeshInstance3D.new()
			view.name = "Escoria_%d_%d" % [gx,gz]
			view.multimesh = batch
			view.material_override = paint
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			view.visibility_range_end = SCORIA_RANGE
			view.visibility_range_end_margin = 11.0
			root.add_child(view)


static func _clear_of_landmark(p: Vector2) -> bool:
	for site: Vector3 in [Vector3(0,0,18),Vector3(-45,-77,10),Vector3(34,-68,15),
			Vector3(18,-111,17),Vector3(49,-91,11)]:
		if p.distance_squared_to(Vector2(site.x,site.y)) < site.z * site.z:
			return false
	return true


static func _make_scree_mesh(rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var waist := PackedVector3Array()
	var crown := PackedVector3Array()
	const ANGLES := 6
	for i in ANGLES:
		var a := TAU * float(i) / ANGLES
		var d := Vector3(cos(a),0,sin(a))
		waist.append(d * rng.randf_range(.71,1.06) + Vector3.UP*rng.randf_range(.14,.36))
		crown.append(d * rng.randf_range(.36,.67) + Vector3(.13,rng.randf_range(.52,.88),-.17))
	for i in ANGLES:
		var j := (i + 1) % ANGLES
		var a := waist[i]
		var b := waist[j]
		var c := crown[i]
		var d := crown[j]
		for point: Vector3 in [a,b,c,b,d,c,c,d,Vector3(.12,.82,-.12)]:
			st.set_color(Color.WHITE)
			st.add_vertex(point)
	st.generate_normals()
	return st.commit()


static func _landmark_trim(structures: Node3D) -> void:
	var relay := _finish(structures, ^"EstacaoRepetidora", &"CoolingWorks")
	var habitat := _finish(structures, ^"HabitatFosso", &"RadiatorBanks")
	var telescope := _finish(structures, ^"ObservatorioHesperia", &"InstrumentShroud")
	var burnt := _metal(Color("#272326"), 0.65, 0.61)
	var silver := _metal(Color("#938278"), 0.48, 0.56)
	var warm := _metal(Color("#b67449"), 0.36, 0.49)
	for i in 7:
		_panel(relay, Vector3(-.93 + i*.144, .59, -2.486), Vector3(.085,.48,.032), silver)
	for side in [-1.0,1.0]:
		# Set into existing service crates, not into the habitable tunnel.
		_panel(habitat, Vector3(side * 5.8, .75, 3.286), Vector3(1.15,.81,.045), burnt)
		for i in 5:
			_panel(habitat, Vector3(side * 5.8, .49+i*.122, 3.317), Vector3(.94,.061,.085), silver)
		for i in 5:
			_panel(telescope, Vector3(side*5.926, 1.45, -3.86-i*1.61), Vector3(.067,.54,.075), warm,
				Vector3(0,0,deg_to_rad(12.0)*side))
		_panel(telescope, Vector3(side*5.928, 1.43, -6.7), Vector3(.055,.085,8.9), burnt)


static func _finish(parent: Node3D, path: NodePath, tag: StringName) -> Node3D:
	var node := Node3D.new()
	node.name = tag
	parent.get_node(path).add_child(node)
	return node


static func _panel(parent: Node3D, position: Vector3, size: Vector3, mat: Material, angle := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = position
	node.rotation = angle
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)


static func _metal(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat
