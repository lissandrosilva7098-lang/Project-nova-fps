extends RefCounted
## Finish for existing Argyre installations. No terrain, collider or spawn changes.
const WALKWAY := preload("res://assets/thirdparty/mars_industry/walkway.tres")
const HATCH := preload("res://assets/thirdparty/mars_industry/hatch.tres")
const RAMP_ANGLE := 13.0
const NATIVE := "res://assets/thirdparty/scifiprops_native/"
const DRESSING: Array[String] = [NATIVE + "generator.glb", NATIVE + "bench.glb", NATIVE + "barrel.glb"]

static func model_paths() -> PackedStringArray:
	return PackedStringArray(DRESSING)

static func mount(zones: Node3D) -> void:
	var scope := _detail_root(zones, ^"ObservatorioHesperia")
	var hab := _detail_root(zones, ^"HabitatFosso")
	var relay := _detail_root(zones, ^"EstacaoRepetidora")
	var shelter := _detail_root(zones, ^"AbrigoSeco")

	var ramp_basis := Basis(Vector3.RIGHT, deg_to_rad(RAMP_ANGLE))
	var ramp_core := Vector3(0, 0.54, -0.10)
	for n in 2:
		var ramp_point := ramp_core + ramp_basis * Vector3(0, 0.133, -1.23 + n*2.46)
		var ramp_tread := _tread(scope, &"RampTread", ramp_point, Vector2(3.63, 2.46))
		ramp_tread.rotation_degrees.x = RAMP_ANGLE

	for side in [-1, 1]:
		var threshold := _tread(hab, &"HabitatThreshold", Vector3(0, 0.138, side*4.63), Vector2(2.88, 1.94))
		if side < 0:
			threshold.rotation_degrees.y = 180.0

	_hatch(relay, &"RelayMaintenanceHatch", Vector3(-0.5, 0.82, -2.484), Vector2(1.43, 0.95))
	_hatch(shelter, &"ShelterPressureHatch", Vector3(0, 1.13, -2.884), Vector2(1.38, 1.75))
	_hatch(scope, &"ObservatoryEquipmentHatch", Vector3(2.6, 2.17, -10.865), Vector2(1.57, 1.24))

	# Native models from the same pack used in the support-deck mission;
	# preserve authored PBR textures; keep distinct placement and function.
	_relay_utility_foot(relay.get_parent() as Node3D)
	_fit_prop(relay.get_parent() as Node3D, DRESSING[0], &"GeradorTermicoDoRele", Vector3(-4.0, 0.095, 0.55), 1.26, -0.24)
	_fit_prop(hab.get_parent() as Node3D, DRESSING[1], &"BancoDeDescontaminacao", Vector3(-2.37, 0.13, -2.48), 0.63, PI * 0.5)
	_fit_prop(shelter.get_parent() as Node3D, DRESSING[2], &"CilindroDeReserva", Vector3(-1.12, 0.125, 1.57), 0.89, 0.40)
	_instrument_hesperia(scope.get_parent() as Node3D)

static func _detail_root(zones: Node3D, path: NodePath) -> Node3D:
	var subject := zones.get_node(path) as Node3D
	var face_group := Node3D.new()
	face_group.name = &"JulioVIIIndustry"
	subject.add_child(face_group)
	return face_group

static func _tread(parent: Node3D, label: StringName, at: Vector3, size: Vector2) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	return _finish_face(parent, label, at, plane, WALKWAY)

static func _hatch(parent: Node3D, label: StringName, at: Vector3, size: Vector2) -> void:
	var face := QuadMesh.new()
	face.size = size
	_finish_face(parent, label, at, face, HATCH)

static func _finish_face(parent: Node3D, label: StringName, at: Vector3, mesh: Mesh, material: Material) -> MeshInstance3D:
	var face := MeshInstance3D.new()
	face.name = label
	face.position = at
	face.mesh = mesh
	face.material_override = material
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Seven close-up faces only. Keep materials local to each installation
	# and alpha-free; all the supporting geometry remains batched separately.
	face.add_to_group(&"no_batch")
	parent.add_child(face, true)
	return face


static func _fit_prop(root: Node3D, path: String, label: StringName, at: Vector3,
		height: float, heading: float) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var holder := Node3D.new()
	holder.name = label
	holder.position = at
	holder.rotation.y = heading
	root.add_child(holder)
	var model := packed.instantiate() as Node3D
	if model == null:
		holder.queue_free()
		return
	holder.add_child(model)
	var inverse := holder.global_transform.affine_inverse()
	var box := AABB()
	var found := false
	for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if instance.mesh == null:
			continue
		var bounds := (inverse * instance.global_transform) * instance.get_aabb()
		box = box.merge(bounds) if found else bounds
		found = true
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.add_to_group(&"no_batch")
	if not found or box.size.y < 0.001:
		holder.queue_free()
		return
	var factor := height / box.size.y
	model.scale *= factor
	var floor_center := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	model.position -= floor_center * factor
	var body := StaticBody3D.new()
	body.name = &"Collision"
	body.collision_mask = 0
	holder.add_child(body)
	var outline := BoxShape3D.new()
	outline.size = Vector3(box.size.x * factor * 0.91, height, box.size.z * factor * 0.91)
	var collider := CollisionShape3D.new()
	collider.shape = outline
	collider.position.y = height * 0.5
	body.add_child(collider)


static func _instrument_hesperia(scope: Node3D) -> void:
	# External instrument frame rests on the existing telescope deck (y=1.25)
	# behind its east rail, leaving the centerline and stairs unchanged.
	var titanium := StandardMaterial3D.new()
	titanium.albedo_color = Color("#696365")
	titanium.metallic = 0.52
	titanium.roughness = 0.59
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color("#91553a")
	enamel.metallic = 0.33
	enamel.roughness = 0.76
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var z := -6.02 - 1.21 * i
			var shell := BoxMesh.new()
			shell.size = Vector3(0.32, 0.83, 0.58)
			_finish_face(scope, &"CobreDoEspectrometro", Vector3(side * 5.74, 1.69, z), shell, enamel).remove_from_group(&"no_batch")
			var plate := BoxMesh.new()
			plate.size = Vector3(0.12, 0.36, 0.54)
			_finish_face(scope, &"SuporteDoEspectrometro", Vector3(side * 5.94, 1.71, z), plate, titanium).remove_from_group(&"no_batch")


static func _relay_utility_foot(relay: Node3D) -> void:
	# Foundation uses the raised western equipment shoulder, entirely outside
	# the approach and exit of the graded player/vehicle route.
	var plate := BoxMesh.new()
	plate.size = Vector3(1.96, 0.24, 1.55)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#6b5042")
	metal.metallic = 0.40
	metal.roughness = 0.86
	var mount := _finish_face(relay, &"BaseDoGerador", Vector3(-4.0, -0.025, 0.55), plate, metal)
	mount.rotation.y = -0.24
