extends RefCounted
## Finish for existing Argyre installations. No terrain, collider or spawn changes.
const WALKWAY := preload("res://assets/thirdparty/mars_industry/walkway.tres")
const HATCH := preload("res://assets/thirdparty/mars_industry/hatch.tres")
const RAMP_ANGLE := 13.0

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
