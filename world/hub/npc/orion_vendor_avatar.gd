class_name OrionVendorAvatar
extends Node3D
## Original NOVA vendor silhouettes. Meshes are baked once per profile and shared.
## Local forward is -Z. Rigid plates, joints and fabric share a single skinned mesh.

@export_enum("Iara Vex", "Brann-7", "Oren Sael") var profile: int = 0

const FABRIC_NORMAL := preload("res://assets/thirdparty/nova_people/fabric036_normal_256.webp")
const FABRIC_ROUGHNESS := preload("res://assets/thirdparty/nova_people/fabric036_roughness_256.webp")
const PLATE_NORMAL := preload("res://assets/thirdparty/orion/polyhaven/metal_plate_02_nor_gl_1k.jpg")
const FABRIC := 0
const PLATE := 1
const DARK := 2
const TRIM := 3
const OPTIC := 4
const ENERGY := 5

static var _cached_meshes: Dictionary[int, ArrayMesh] = {}

var _root_joint: Node3D
var _spine: Node3D
var _gaze: Node3D
var _head: Node3D
var _left: Node3D
var _right: Node3D
var _left_elbow: Node3D
var _right_elbow: Node3D
var _legs: Array[Node3D] = []
var _player: AnimationPlayer
var _rig: Skeleton3D
var _joints: Array[Node3D] = []
var _rig_indices: Dictionary = {}
var _materials: Array[StandardMaterial3D] = []
var _buffers: Dictionary = {}


func _ready() -> void:
	_root_joint = _joint(self, "RootJoint", Vector3(0, 0.91, 0))
	_spine = _joint(_root_joint, "Spine", Vector3.ZERO)
	_gaze = _joint(_spine, "Gaze", Vector3(0, 0.66, -0.014))
	_head = _joint(_gaze, "Head", Vector3.ZERO)
	var shoulder := 0.315 if profile == 1 else (0.235 if profile == 0 else 0.246)
	_left = _joint(_spine, "LeftArm", Vector3(-shoulder, 0.515, 0))
	_right = _joint(_spine, "RightArm", Vector3(shoulder, 0.515, 0))
	_left_elbow = _joint(_left, "Forearm", Vector3(0, -0.274, -0.02))
	_right_elbow = _joint(_right, "Forearm", Vector3(0, -0.274, -0.02))
	for pivot: Node3D in [_left, _right]:
		pivot.rotation.z = (-1.0 if pivot == _left else 1.0) * 0.16
	for side: float in [-1.0, 1.0]:
		var pos := side * (0.154 if profile == 1 else 0.121)
		_legs.append(_joint(self, "LeftLeg" if side < 0.0 else "RightLeg", Vector3(pos, 0, 0)))
	_left_elbow.rotation.x = 0.16
	_right_elbow.rotation.x = 0.22
	_setup_rig()
	if not _cached_meshes.has(profile):
		_materials = _make_materials()
		_build_body()
		_build_head()
		_build_arm(_left, _left_elbow, -1.0)
		_build_arm(_right, _right_elbow, 1.0)
		if profile == 0:
			_build_transmission()
		_cached_meshes[profile] = _bake_body_mesh()
		_buffers.clear()
		_materials.clear()
	_attach(_cached_meshes[profile])
	_create_clips()
	_sync_joints()


func _process(_delta: float) -> void:
	_sync_joints()


func _setup_rig() -> void:
	_rig = Skeleton3D.new()
	_rig.name = "Skeleton"
	add_child(_rig)
	_joints.assign([self, _root_joint, _spine, _gaze, _head, _left, _left_elbow,
		_right, _right_elbow, _legs[0], _legs[1]])
	for joint: Node3D in _joints:
		var label := str(get_path_to(joint)).replace("/", "_").replace(".", "Stage")
		var index := _rig.add_bone(label)
		_rig_indices[joint] = index
		if joint != self:
			_rig.set_bone_parent(index, int(_rig_indices[joint.get_parent()]))
			_rig.set_bone_rest(index, joint.transform)
	_rig.reset_bone_poses()
	process_priority = 3


func _sync_joints() -> void:
	for index in range(1, _joints.size()):
		var joint := _joints[index]
		_rig.set_bone_pose_position(index, joint.position)
		_rig.set_bone_pose_rotation(index, joint.quaternion)


func _bake_body_mesh() -> ArrayMesh:
	var baked := ArrayMesh.new()
	for role in _materials.size():
		var output := SurfaceTool.new()
		output.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
		output.begin(Mesh.PRIMITIVE_TRIANGLES)
		output.set_material(_materials[role])
		var vertex_count := 0
		for joint: Node3D in _buffers:
			var roles: Dictionary = _buffers[joint]
			if not roles.has(role):
				continue
			var joint_id: int = _rig_indices[joint]
			var rest := _rig.get_bone_global_rest(joint_id)
			var source: SurfaceTool = roles[role]
			var data := source.commit_to_arrays()
			var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
			var tans: PackedFloat32Array = data[Mesh.ARRAY_TANGENT]
			var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
			var source_indices = data[Mesh.ARRAY_INDEX]
			var bones := PackedInt32Array([joint_id, 0, 0, 0])
			var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
			for point in verts.size():
				var t := point * 4
				var tangent := rest.basis * Vector3(tans[t], tans[t + 1], tans[t + 2])
				output.set_normal(rest.basis * norms[point])
				output.set_tangent(Plane(tangent, tans[t + 3]))
				output.set_uv(uv[point])
				output.set_bones(bones)
				output.set_weights(weights)
				output.add_vertex(rest * verts[point])
			if source_indices != null and not source_indices.is_empty():
				for index: int in source_indices:
					output.add_index(vertex_count + index)
			else:
				for index in verts.size():
					output.add_index(vertex_count + index)
			vertex_count += verts.size()
		if vertex_count > 0:
			output.commit(baked)
	return baked


func get_animator() -> AnimationPlayer:
	return _player


func set_player_gaze(local_target: Vector3, delta: float) -> void:
	var direction := local_target - to_local(_gaze.global_position)
	var desired_yaw := 0.0
	var desired_pitch := 0.0
	if direction.length_squared() > 0.05 and direction.dot(Vector3.FORWARD) > 0.05:
		desired_yaw = clampf(atan2(-direction.x, -direction.z), -0.51, 0.51)
		desired_pitch = clampf(atan2(direction.y, Vector2(direction.x, direction.z).length()), -0.17, 0.22)
	var response := 1.0 - exp(-6.0 * delta)
	_gaze.rotation.y = lerp_angle(_gaze.rotation.y, desired_yaw, response)
	_gaze.rotation.x = lerp_angle(_gaze.rotation.x, desired_pitch, response)


func _joint(parent: Node3D, label: String, origin: Vector3) -> Node3D:
	var part := Node3D.new()
	part.name = label
	part.position = origin
	parent.add_child(part)
	return part


func _attach(mesh: ArrayMesh) -> void:
	var instance := MeshInstance3D.new()
	instance.name = "ArmatureShell"
	instance.mesh = mesh
	instance.skin = _rig.create_skin_from_rest_transforms()
	instance.skeleton = ^"../Skeleton"
	instance.visibility_range_end = 45.0
	instance.visibility_range_end_margin = 3.0
	add_child(instance)


func _make_materials() -> Array[StandardMaterial3D]:
	var plate: Array[Color] = [Color("#b5b9b6"), Color("#465153"), Color("#424556")]
	var trim: Array[Color] = [Color("#325b78"), Color("#ae7336"), Color("#9e8891")]
	var cloth: Array[Color] = [Color("#202c3b"), Color("#22272b"), Color("#322b48")]
	var light: Array[Color] = [Color("#6de6f6"), Color("#ffab51"), Color("#c9aaff")]
	var base := _pbr(cloth[profile], 0.84, 0.0)
	base.normal_enabled = true
	base.normal_texture = FABRIC_NORMAL
	base.normal_scale = 0.34
	base.roughness_texture = FABRIC_ROUGHNESS
	base.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	base.uv1_scale = Vector3(2.0, 2.0, 1.0)
	var shell := _pbr(plate[profile], 0.53, 0.43)
	shell.normal_texture = PLATE_NORMAL
	shell.normal_scale = 0.13
	shell.normal_enabled = true
	shell.uv1_scale = Vector3(0.8, 0.8, 1.0)
	var accent := _pbr(trim[profile], 0.49, 0.48)
	var lens := _pbr(Color("#111923"), 0.23, 0.40)
	var lamp := _pbr(light[profile], 0.35, 0.13)
	lamp.emission_enabled = true
	lamp.emission = light[profile]
	lamp.emission_energy_multiplier = 0.68 if profile == 0 else 1.05
	return [base, shell, _pbr(Color("#202833"), 0.57, 0.78), accent, lens, lamp]


func _pbr(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	material.roughness = roughness
	material.metallic = metallic
	return material


func _part(joint: Node3D, mesh: PrimitiveMesh, at: Vector3, role: int, angles := Vector3.ZERO) -> void:
	if not _buffers.has(joint):
		_buffers[joint] = {}
	var tools_by_material: Dictionary = _buffers[joint]
	if not tools_by_material.has(role):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(_materials[role])
		tools_by_material[role] = tool
	var tool: SurfaceTool = tools_by_material[role]
	tool.append_from(mesh, 0, Transform3D(Basis.from_euler(angles), at))


func _shell(joint: Node3D, at: Vector3, size: Vector3, role: int,
		angles := Vector3.ZERO, taper := 1.0) -> void:
	# Para a chapa chanfrada, Prisma horizontal de 8 lados, não um cubo.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector2] = [
		Vector2(-0.38, -0.5), Vector2(0.38, -0.5), Vector2(0.5, -0.28),
		Vector2(0.5, 0.28), Vector2(0.38, 0.5), Vector2(-0.38, 0.5),
		Vector2(-0.5, 0.28), Vector2(-0.5, -0.28),
	]
	var rows: Array[Vector2] = [Vector2(-0.5, taper * 0.86), Vector2(-0.38, taper),
		Vector2(0.38, 1.0), Vector2(0.5, 0.88)]
	for layer in 3:
		for edge in 8:
			var next := (edge + 1) % 8
			var a := _shell_point(ring[edge], rows[layer], size)
			var b := _shell_point(ring[next], rows[layer], size)
			var c := _shell_point(ring[next], rows[layer + 1], size)
			var d := _shell_point(ring[edge], rows[layer + 1], size)
			_quad(tool, a, d, c, b)
	for edge in 8:
		var next := (edge + 1) % 8
		_triangle(tool, Vector3.UP * size.y * 0.5,
			_shell_point(ring[next], rows[3], size), _shell_point(ring[edge], rows[3], size),
			Vector2(0.5, 0.5), ring[next] + Vector2(0.5, 0.5), ring[edge] + Vector2(0.5, 0.5))
		_triangle(tool, Vector3.DOWN * size.y * 0.5,
			_shell_point(ring[edge], rows[0], size), _shell_point(ring[next], rows[0], size),
			Vector2(0.5, 0.5), ring[edge] + Vector2(0.5, 0.5), ring[next] + Vector2(0.5, 0.5))
	tool.generate_normals()
	tool.generate_tangents()
	tool.index()
	if not _buffers.has(joint):
		_buffers[joint] = {}
	var tools_by_material: Dictionary = _buffers[joint]
	if not tools_by_material.has(role):
		var buffer := SurfaceTool.new()
		buffer.begin(Mesh.PRIMITIVE_TRIANGLES)
		buffer.set_material(_materials[role])
		tools_by_material[role] = buffer
	var destination: SurfaceTool = tools_by_material[role]
	destination.append_from(tool.commit(), 0, Transform3D(Basis.from_euler(angles), at))


func _shell_point(edge: Vector2, row: Vector2, size: Vector3) -> Vector3:
	return Vector3(edge.x * row.y * size.x, row.x * size.y, edge.y * row.y * size.z)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(tool, a, b, c, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0))
	_triangle(tool, a, c, d, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0))


func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	# Godot's front faces are clockwise; profiles above are ordered outside CCW.
	tool.set_uv(ua)
	tool.add_vertex(a)
	tool.set_uv(uc)
	tool.add_vertex(c)
	tool.set_uv(ub)
	tool.add_vertex(b)


func _tube(joint: Node3D, a: Vector3, b: Vector3, radius: float, role: int,
		top_radius := -1.0, sides := 10) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = sides
	mesh.rings = 1
	var direction := (b - a).normalized()
	var x_axis := Vector3.FORWARD.cross(direction).normalized()
	if x_axis.is_zero_approx():
		x_axis = Vector3.RIGHT
	var orientation := Basis(x_axis, direction, x_axis.cross(direction)).orthonormalized()
	_part(joint, mesh, (a + b) * 0.5, role, orientation.get_euler())


func _ball(joint: Node3D, at: Vector3, size: Vector3, role: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	# For genuinely ellipsoid shapes, scale the assembled part surface.
	mesh.radius = 0.5
	mesh.height = 1.0
	if not _buffers.has(joint):
		_buffers[joint] = {}
	var tools_by_material: Dictionary = _buffers[joint]
	if not tools_by_material.has(role):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(_materials[role])
		tools_by_material[role] = tool
	var destination: SurfaceTool = tools_by_material[role]
	destination.append_from(mesh, 0, Transform3D(Basis.from_scale(size), at))


func _build_body() -> void:
	var robot := profile == 1
	var torso_width := 0.57 if robot else (0.41 if profile == 0 else 0.45)
	for side: float in [-1.0, 1.0]:
		var upper := 0.14 if robot else 0.106
		var leg := _legs[0] if side < 0.0 else _legs[1]
		_shell(leg, Vector3(0, 0.68, 0.015), Vector3(upper * 1.5, 0.40, upper * 1.62),
			DARK if robot else FABRIC, Vector3(0, 0, side * 0.026), 0.8)
		_ball(leg, Vector3(0, 0.429, -0.016), Vector3(upper * 1.45, 0.17, 0.17), DARK)
		_shell(leg, Vector3(0, 0.45, -0.084), Vector3(upper * 1.45, 0.16, 0.078), PLATE, Vector3(-0.16, 0, 0), 0.76)
		_shell(leg, Vector3(0, 0.24, -0.01), Vector3(upper * 1.55, 0.36, upper * 1.5), PLATE, Vector3(0.06, 0, side * 0.025), 0.77)
		_shell(leg, Vector3(0, 0.24, -0.108), Vector3(upper * 0.63, 0.235, 0.027), TRIM, Vector3(0.06, 0, 0), 0.76)
		_shell(leg, Vector3(0, 0.069, -0.062), Vector3(upper * 1.62, 0.14, 0.3), DARK)
		_shell(leg, Vector3(0, 0.080, -0.175), Vector3(upper * 1.26, 0.097, 0.108), PLATE)
		_shell(leg, Vector3(0, 0.036, -0.097), Vector3(upper * 1.48, 0.047, 0.273),
			DARK, Vector3.ZERO, 1.02)
		_tube(leg, Vector3(side * upper * 0.65, 0.428, -0.01),
			Vector3(side * upper * 0.83, 0.428, -0.01), 0.042 if robot else 0.031, TRIM, 0.029, 8)
		if robot:
			_tube(leg, Vector3(side * 0.093, 0.085, 0.008), Vector3(side * 0.111, 0.408, 0.021), 0.023, TRIM, 0.028, 8)
			_tube(leg, Vector3(side * 0.10, 0.496, 0.02), Vector3(side * 0.12, 0.815, 0), 0.025, PLATE, 0.034, 8)
	_shell(_root_joint, Vector3(0, 0.02, 0.008), Vector3(torso_width * 0.77, 0.19, 0.239),
		DARK if robot else FABRIC, Vector3.ZERO, 0.88)
	_shell(_root_joint, Vector3(0, 0.10, -0.009), Vector3(torso_width * 0.92, 0.083, 0.264), DARK)
	_shell(_root_joint, Vector3(0, 0.10, -0.142), Vector3(0.117, 0.087, 0.044), TRIM)
	_shell(_spine, Vector3(0, 0.32, 0.0), Vector3(torso_width, 0.47, 0.27),
		DARK if robot else FABRIC, Vector3.ZERO, 0.72)
	_tube(_spine, Vector3(0, 0.49, 0.001), Vector3(0, 0.687, 0.001), 0.112 if robot else 0.086, DARK)
	_shell(_spine, Vector3(0, 0.37, -0.139), Vector3(torso_width * 0.89, 0.31, 0.118), PLATE,
		Vector3(-0.13, 0, 0), 0.63)
	if profile == 0:
		# Layered panelling and staggered rank marks read as a command uniform.
		for side: float in [-1.0, 1.0]:
			_shell(_spine, Vector3(side * 0.094, 0.416, -0.170), Vector3(0.157, 0.168, 0.077),
				PLATE, Vector3(-0.19, side * 0.23, side * 0.22), 0.69)
			_shell(_spine, Vector3(side * 0.087, 0.287, -0.177), Vector3(0.113, 0.072, 0.041),
				DARK, Vector3(-0.08, side * 0.25, side * 0.19), 0.74)
		_shell(_spine, Vector3(-0.098, 0.342, -0.209), Vector3(0.047, 0.294, 0.019),
			TRIM, Vector3(0.10, 0, -0.42), 0.72)
		for bar in 3:
			_shell(_spine, Vector3(0.075 + bar * 0.025, 0.432, -0.212 + bar * 0.006),
				Vector3(0.009, 0.030 + bar * 0.004, 0.013), ENERGY, Vector3(-0.19, 0.16, -0.32))
		for rib in 3:
			_shell(_spine, Vector3(0, 0.174 + rib * 0.041, -0.127 - rib * 0.008),
				Vector3(0.166 + rib * 0.035, 0.028, 0.03), FABRIC, Vector3(-0.16, 0, 0), 0.86)
		_shell(_spine, Vector3(0, 0.28, 0.147), Vector3(0.24, 0.25, 0.11), TRIM)
		_tube(_spine, Vector3(0.14, 0.31, 0.165), Vector3(0.14, 0.71, 0.166), 0.012, DARK, 0.008, 8)
		_ball(_spine, Vector3(0.14, 0.71, 0.166), Vector3(0.026, 0.024, 0.026), ENERGY)
	elif robot:
		var cell := Vector3(0, 0.363, -0.209)
		_tube(_spine, cell + Vector3(0, 0, 0.018), cell - Vector3(0, 0, 0.016), 0.09, TRIM, 0.073, 10)
		_tube(_spine, cell - Vector3(0, 0, 0.016), cell - Vector3(0, 0, 0.028), 0.059, OPTIC, 0.05)
		_shell(_spine, cell - Vector3(0, 0, 0.032), Vector3(0.064, 0.012, 0.012), ENERGY)
		for side: float in [-1.0, 1.0]:
			_shell(_spine, Vector3(side * 0.18, 0.424, -0.155), Vector3(0.14, 0.18, 0.085),
				PLATE, Vector3(-0.18, side * 0.22, side * 0.31), 0.72)
			for slot in 3:
				_shell(_spine, Vector3(side * (0.12 + slot * 0.016), 0.306 + slot * 0.020, -0.194),
					Vector3(0.042, 0.013, 0.016), DARK, Vector3(0, side * 0.19, side * 0.32), 0.73)
			_tube(_spine, Vector3(side * 0.151, 0.16, -0.031), Vector3(side * 0.258, 0.46, -0.017), 0.023, TRIM, 0.021)
			_shell(_spine, Vector3(side * 0.124, 0.30, 0.184), Vector3(0.164, 0.33, 0.159), DARK)
	else:
		_shell(_spine, Vector3(0.0, 0.533, -0.017), Vector3(0.331, 0.12, 0.243), TRIM, Vector3(0, 0, -0.09), 1.0)
		_shell(_spine, Vector3(0.105, 0.32, -0.20), Vector3(0.125, 0.35, 0.05), FABRIC, Vector3(0.18, 0, 0.28), 1.0)
		_shell(_spine, Vector3(-0.07, 0.32, -0.217), Vector3(0.08, 0.11, 0.018), DARK, Vector3(0, 0, 0.22))
		_shell(_spine, Vector3(-0.07, 0.329, -0.229), Vector3(0.043, 0.047, 0.01), ENERGY, Vector3(0, 0, 0.22))
		for side: float in [-1.0, 1.0]:
			_shell(_root_joint, Vector3(side * 0.171, -0.19, 0.064),
				Vector3(0.112, 0.48 if side < 0.0 else 0.39, 0.24), FABRIC, Vector3(-0.12, 0, side * 0.15), 0.75)
			_shell(_root_joint, Vector3(side * 0.198, -0.19, -0.050),
				Vector3(0.025, 0.39 if side < 0.0 else 0.31, 0.027), TRIM, Vector3(-0.12, 0, side * 0.15), 0.79)
		_shell(_root_joint, Vector3(0.0, -0.29, 0.146), Vector3(0.37, 0.62, 0.058), FABRIC,
			Vector3(-0.14, 0, 0), 1.16)
		_shell(_root_joint, Vector3(-0.092, -0.224, -0.118), Vector3(0.146, 0.45, 0.039), FABRIC,
			Vector3(-0.07, -0.31, 0.15), 0.88)
		_shell(_root_joint, Vector3(0.113, -0.15, -0.111), Vector3(0.122, 0.30, 0.047), FABRIC,
			Vector3(0.06, 0.36, -0.23), 1.02)
		_shell(_spine, Vector3(0.127, 0.355, -0.207), Vector3(0.029, 0.279, 0.010), TRIM,
			Vector3(0.19, 0, 0.29), 0.73)
		_tube(_spine, Vector3(-0.125, 0.484, -0.145), Vector3(-0.186, 0.199, -0.125), 0.014, TRIM, 0.010, 7)


func _build_head() -> void:
	if profile == 0:
		_ball(_head, Vector3(0, 0.125, 0.014), Vector3(0.276, 0.31, 0.272), PLATE)
		_shell(_head, Vector3(0, 0.103, -0.088), Vector3(0.232, 0.204, 0.166), TRIM, Vector3(-0.105, 0, 0), 0.66)
		_shell(_head, Vector3(0, 0.16, -0.129), Vector3(0.227, 0.088, 0.11), OPTIC, Vector3(-0.13, 0, 0), 0.93)
		_shell(_head, Vector3(0, 0.147, -0.186), Vector3(0.162, 0.011, 0.012), ENERGY)
		_shell(_head, Vector3(0, 0.186, -0.166), Vector3(0.207, 0.035, 0.059), PLATE,
			Vector3(-0.075, 0, 0), 0.88)
		_shell(_head, Vector3(0, 0.056, -0.138), Vector3(0.101, 0.058, 0.084), PLATE, Vector3(0.2, 0, 0), 0.66)
		for side: float in [-1.0, 1.0]:
			_shell(_head, Vector3(side * 0.077, 0.073, -0.148), Vector3(0.057, 0.042, 0.039),
				DARK, Vector3(0.20, side * 0.32, side * 0.45), 0.75)
			_tube(_head, Vector3(side * 0.125, 0.113, 0.018), Vector3(side * 0.148, 0.113, 0.018), 0.052, DARK, 0.045)
	elif profile == 1:
		_shell(_head, Vector3(0, 0.123, 0.008), Vector3(0.31, 0.233, 0.265), PLATE, Vector3.ZERO, 0.96)
		_shell(_head, Vector3(0, 0.141, -0.127), Vector3(0.251, 0.122, 0.066), OPTIC)
		# Unidade óptica principal e telêmetro lateral; sem olhos humanos pareados.
		_tube(_head, Vector3(-0.041, 0.148, -0.149), Vector3(-0.041, 0.148, -0.181), 0.055, DARK, 0.044, 12)
		_tube(_head, Vector3(-0.041, 0.148, -0.175), Vector3(-0.041, 0.148, -0.186), 0.038, TRIM, 0.035, 12)
		_tube(_head, Vector3(-0.041, 0.148, -0.182), Vector3(-0.041, 0.148, -0.189), 0.025, ENERGY, 0.022, 12)
		_shell(_head, Vector3(0.060, 0.149, -0.164), Vector3(0.063, 0.046, 0.038), DARK)
		for aperture in 2:
			_shell(_head, Vector3(0.060, 0.137 + aperture * 0.022, -0.187), Vector3(0.046, 0.009, 0.011),
				ENERGY, Vector3(0, 0, -0.17))
		for side: float in [-1.0, 1.0]:
			_shell(_head, Vector3(side * 0.149, 0.126, 0.014), Vector3(0.073, 0.173, 0.179), DARK)
			_shell(_head, Vector3(side * 0.164, 0.19, -0.024), Vector3(0.071, 0.052, 0.095), TRIM)
		_shell(_head, Vector3(0, 0.052, -0.101), Vector3(0.188, 0.066, 0.107), PLATE)
		for slot in 5:
			_shell(_head, Vector3(-0.051 + slot * 0.026, 0.053, -0.156), Vector3(0.009, 0.034, 0.011), DARK)
		_tube(_head, Vector3(0.124, 0.218, 0.083), Vector3(0.152, 0.304, 0.103), 0.01, DARK, 0.008)
	else:
		_ball(_head, Vector3(0, 0.124, 0.029), Vector3(0.293, 0.31, 0.251), FABRIC)
		_shell(_head, Vector3(0, 0.12, -0.092), Vector3(0.211, 0.205, 0.163), PLATE, Vector3(-0.16, 0, 0), 0.54)
		_shell(_head, Vector3(0, 0.152, -0.151), Vector3(0.167, 0.083, 0.061), OPTIC, Vector3(-0.22, 0, 0), 0.85)
		_shell(_head, Vector3(-0.046, 0.145, -0.186), Vector3(0.046, 0.010, 0.015), ENERGY, Vector3(0, 0, -0.13))
		_shell(_head, Vector3(0.046, 0.145, -0.186), Vector3(0.046, 0.010, 0.015), ENERGY, Vector3(0, 0, 0.13))
		_shell(_head, Vector3(0, 0.086, -0.169), Vector3(0.096, 0.071, 0.049), TRIM, Vector3(0.2, 0, 0), 0.40)
		_shell(_head, Vector3(0, 0.213, -0.083), Vector3(0.242, 0.061, 0.18), FABRIC, Vector3(-0.29, 0, 0), 0.96)
		for side: float in [-1.0, 1.0]:
			_tube(_head, Vector3(side * 0.035, 0.067, -0.186), Vector3(side * 0.083, 0.036, -0.117), 0.011, DARK, 0.015, 8)
			_shell(_head, Vector3(side * 0.118, 0.114, 0.024), Vector3(0.079, 0.218, 0.193), FABRIC,
				Vector3(0.13, 0, side * 0.22), 0.65)


func _build_arm(arm: Node3D, forearm: Node3D, side: float) -> void:
	var robot := profile == 1
	var bulk := 0.154 if robot else 0.103
	_ball(arm, Vector3(0, -0.011, 0.0), Vector3.ONE * (bulk * 1.35), DARK)
	_shell(arm, Vector3(0, -0.125, 0.0), Vector3(bulk * 1.1, 0.256, bulk * 1.10),
		DARK if robot else FABRIC, Vector3.ZERO, 0.83)
	var shoulder := 0.234 if robot else (0.189 if side < 0.0 and profile == 0 else 0.150)
	_shell(arm, Vector3(side * 0.04, -0.044, 0.0), Vector3(shoulder, 0.152, shoulder),
		PLATE if profile != 2 else FABRIC, Vector3(0.09, 0, side * 0.24), 0.78)
	_shell(arm, Vector3(side * shoulder * 0.58, -0.052, 0.0), Vector3(0.032, 0.086, shoulder * 0.79),
		TRIM, Vector3(0.09, 0, side * 0.26), 0.83)
	if profile == 0 and side < 0.0:
		_shell(arm, Vector3(-0.039, 0.017, -0.02), Vector3(0.186, 0.041, 0.158), PLATE, Vector3(0.24, 0, -0.34), 0.73)
		_shell(arm, Vector3(-0.071, -0.033, -0.093), Vector3(0.092, 0.023, 0.012), ENERGY,
			Vector3(0.13, -0.28, -0.43))
	if robot:
		_tube(arm, Vector3(side * 0.11, -0.061, -0.033), Vector3(side * 0.142, -0.061, -0.033),
			0.037, DARK, 0.033, 8)
	_ball(forearm, Vector3.ZERO, Vector3.ONE * (bulk * 1.12), DARK)
	_shell(forearm, Vector3(0, -0.113, -0.014), Vector3(bulk * 1.35, 0.192, bulk * 1.27), PLATE, Vector3.ZERO, 0.71)
	_shell(forearm, Vector3(0, -0.12, -0.014 - bulk * 0.65), Vector3(bulk * 0.77, 0.119, 0.027), TRIM)
	_shell(forearm, Vector3(0, -0.207, -0.016), Vector3(bulk * 1.04, 0.063, bulk * 1.06), DARK)
	_shell(forearm, Vector3(0, -0.266, -0.024), Vector3(bulk * 0.88, 0.105, bulk * 0.89),
		DARK if robot else FABRIC, Vector3(-0.12, 0, 0), 0.84)
	for finger in 4:
		var x := (finger - 1.5) * bulk * 0.19
		_shell(forearm, Vector3(x, -0.314 + 0.005 * absf(finger - 1.5), -0.045),
			Vector3(bulk * 0.175, 0.061, 0.027), PLATE, Vector3(0.26, 0, 0), 0.73)
	_shell(forearm, Vector3(-side * bulk * 0.40, -0.254, -0.058), Vector3(0.034, 0.071, 0.037),
		TRIM, Vector3(-0.22, 0, -side * 0.35), 0.80)
	if profile == 2 and side < 0.0:
		_shell(forearm, Vector3(0, -0.094, -0.102), Vector3(0.122, 0.166, 0.032), DARK, Vector3(0.13, 0, 0))
		_shell(forearm, Vector3(0, -0.096, -0.12), Vector3(0.086, 0.118, 0.015), OPTIC, Vector3(0.13, 0, 0))
		for row in 3:
			_shell(forearm, Vector3(0, -0.060 - row * 0.022, -0.133), Vector3(0.064 - row * 0.009, 0.009, 0.013), ENERGY)
	if robot:
		_tube(arm, Vector3(side * bulk * 0.60, -0.243, 0.033), Vector3(side * bulk * 0.57, -0.066, 0.040),
			0.019, TRIM, 0.021, 8)
		_tube(forearm, Vector3(side * bulk * 0.55, -0.18, 0.032), Vector3(side * bulk * 0.7, -0.02, 0.022),
			0.017, DARK, 0.025, 8)


func _build_transmission() -> void:
	# Iara remains a remote projection. Projector surrounds the holographic
	# avatar rather than tinting away the helmet and command uniform.
	for segment in 12:
		var phase := TAU * segment / 12.0
		_shell(self, Vector3(sin(phase) * 0.30, 0.018, cos(phase) * 0.30),
			Vector3(0.101, 0.013, 0.023), ENERGY, Vector3(0, phase, 0))


func _create_clips() -> void:
	_player = AnimationPlayer.new()
	_player.name = "Motion"
	add_child(_player)
	var lib := AnimationLibrary.new()
	var idle := Animation.new()
	idle.length = 4.7 if profile == 0 else (5.9 if profile == 1 else 5.3)
	idle.loop_mode = Animation.LOOP_LINEAR
	var greet := Animation.new()
	greet.length = 1.13 if profile == 0 else (0.91 if profile == 1 else 1.29)
	var end := idle.length
	var quarter := end * 0.25
	var t: Array[float] = [0.0, quarter, quarter * 2.0, quarter * 3.0, end]
	var origin := _root_joint.position
	var breath := 0.006 if profile == 1 else 0.015
	_positions(idle, _root_joint, t, [origin, origin + Vector3.UP * breath, origin,
		origin - Vector3.UP * breath * 0.20, origin])
	_angles(idle, _spine, t, [Vector3.ZERO, Vector3(-0.021, 0.027, 0.012),
		Vector3(0.01, 0, 0), Vector3(0.015, -0.021, -0.016), Vector3.ZERO])
	_angles(idle, _head, t, [Vector3.ZERO, Vector3(0.018, 0.04, 0),
		Vector3(-0.032, 0, 0.014), Vector3(0.024, -0.02, 0), Vector3.ZERO])
	var arm := _right if profile != 2 else _left
	var elbow := _right_elbow if profile != 2 else _left_elbow
	var sign_side := 1.0 if profile != 2 else -1.0
	var rest_arm := arm.rotation
	var rest_elbow := elbow.rotation
	var idle_elbow := 0.035 if profile == 1 else 0.085
	_angles(idle, elbow, t, [rest_elbow, rest_elbow + Vector3(idle_elbow, 0.05 * sign_side, 0), rest_elbow,
		rest_elbow - Vector3(idle_elbow * 0.35, 0, 0), rest_elbow])
	var pose := Vector3(0.56, -0.17 * sign_side, 0.24 * sign_side)
	var bend := Vector3(0.82, 0.13 * sign_side, 0)
	if profile == 1:
		pose = Vector3(0.30, -0.24, 0.17)
		bend = Vector3(0.95, 0.21, 0)
	elif profile == 2:
		pose = Vector3(0.43, 0.36, -0.095)
		bend = Vector3(0.91, -0.29, 0.07)
	var gt: Array[float] = [0.0, greet.length * 0.25, greet.length * 0.57, greet.length,]
	_positions(greet, _root_joint, gt, [origin, origin, origin, origin])
	_angles(greet, _spine, gt, [Vector3.ZERO, Vector3(0.018, -0.11 * sign_side, 0),
		Vector3(0.04, -0.08 * sign_side, 0), Vector3.ZERO])
	_angles(greet, _head, gt, [Vector3.ZERO, Vector3(-0.065, 0, 0),
		Vector3(0.10 if profile != 2 else 0.19, 0, 0), Vector3.ZERO])
	_angles(greet, arm, gt, [rest_arm, rest_arm + pose, rest_arm + pose * 0.73, rest_arm])
	_angles(greet, elbow, gt, [rest_elbow, rest_elbow + bend, rest_elbow + bend * 0.89, rest_elbow])
	_angles(idle, arm, t, [rest_arm, rest_arm + Vector3(0.024, 0, 0.018 * sign_side), rest_arm,
		rest_arm - Vector3(0.011, 0, 0), rest_arm])
	lib.add_animation(&"idle", idle)
	lib.add_animation(&"greet", greet)
	_player.add_animation_library(&"", lib)


func _angles(clip: Animation, node: Node3D, times: Array[float], angles: Array[Vector3]) -> void:
	var track := clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(track, get_path_to(node))
	clip.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
	for key in times.size():
		clip.rotation_track_insert_key(track, times[key], Quaternion.from_euler(angles[key]))


func _positions(clip: Animation, node: Node3D, times: Array[float], points: Array[Vector3]) -> void:
	var track := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(track, get_path_to(node))
	clip.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
	for key in times.size():
		clip.position_track_insert_key(track, times[key], points[key])
