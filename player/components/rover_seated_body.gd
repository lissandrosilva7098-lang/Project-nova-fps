extends RefCounted
## Runtime seated pose on the protagonist's existing skeleton. No duplicate
## avatar, no weapon model: the local camera sees its own articulated hands,
## while the driver's full body is rendered in an external camera/shadow.
const DRIVER_LAYER_NUMBER := 8
const DRIVER_MASK := 1 << (DRIVER_LAYER_NUMBER - 1)
const COCKPIT_BODY_LAYER := 9
const COCKPIT_BODY_MASK := 1 << (COCKPIT_BODY_LAYER - 1)
# Show the real articulated lap in the cabin; head, torso and external arm
# skin stay outside this camera so they cannot clip through the eye or
# duplicate the fitted steering gloves.
const COCKPIT_VISIBLE_PARTS: Array[StringName] = [&"Belt", &"Legs"]
# The contact marker is the cushion centre, not its compressed driving
# position. Settle the exterior pelvis into the lumbar pad; never move the
# first-person origin/eye with this correction.
const CUSHION_SETTLE := Vector3(0.0, 0.0, 0.034)
const GRIP_RISE_RADIANS := 0.44
const WRIST_FROM_PALM := Vector3(0.0, 0.050, -0.025)
const HIDDEN_SEATED_PARTS: Array[StringName] = [&"Cape"]
const _CHAINS: Array[Array] = [
	[&"thigh.L", &"shin.L", &"foot.L"], [&"thigh.R", &"shin.R", &"foot.R"],
	[&"upper_arm.L", &"forearm.L", &"hand.L"], [&"upper_arm.R", &"forearm.R", &"hand.R"],
]

var _body: CharacterVisual
var _camera: Camera3D
var _skeleton: Skeleton3D
var _animation: AnimationTree
var _cape: SkeletonModifier3D
var _animation_active := false
var _cape_active := false
var _old_camera_mask := 0
var _body_home := Transform3D.IDENTITY
var _old_meshes: Array[Dictionary] = []
var _bones: Dictionary = {}
var _rest: Dictionary = {}


func is_active() -> bool:
	return is_instance_valid(_body)


func begin(body: CharacterVisual, camera: Camera3D) -> void:
	if is_instance_valid(_body) or not is_instance_valid(body):
		return
	var skeleton := body.get_skeleton()
	if skeleton == null:
		return
	_body = body
	_camera = camera
	_skeleton = skeleton
	_body_home = _body.transform
	_animation = body.get_animation_tree()
	if _animation != null:
		_animation_active = _animation.active
		_animation.active = false
	_cape = skeleton.get_node_or_null(^"CapeSprings") as SkeletonModifier3D
	if _cape != null:
		_cape_active = _cape.active
		_cape.active = false
	if _camera != null:
		_old_camera_mask = _camera.cull_mask
		_camera.set_cull_mask_value(DRIVER_LAYER_NUMBER, false)
		_camera.set_cull_mask_value(COCKPIT_BODY_LAYER, true)
	for child: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		_old_meshes.append({"mesh": mesh, "layers": mesh.layers, "visible": mesh.visible})
		mesh.layers = DRIVER_MASK | (COCKPIT_BODY_MASK if mesh.name in COCKPIT_VISIBLE_PARTS else 0)
		if mesh.name in HIDDEN_SEATED_PARTS:
			mesh.hide()
	for chain in _CHAINS:
		for bone: StringName in chain:
			_remember_bone(bone)
	for descriptor: StringName in [&"hips", &"spine", &"chest", &"neck", &"head", &"shoulder.L", &"shoulder.R"]:
		_remember_bone(descriptor)


func _remember_bone(bone: StringName) -> void:
	var i := _skeleton.find_bone(bone)
	if i >= 0:
		_bones[bone] = i
		_rest[i] = _skeleton.get_bone_global_rest(i).basis.orthonormalized()


func advance(seat: Node3D, grips: Array[Node3D], pedals: Array[Node3D], head_yaw: float) -> void:
	if not is_instance_valid(_body) or not is_instance_valid(seat):
		return
	if not _bones.has(&"hips"):
		return
	_skeleton.reset_bone_poses()
	_body.global_transform = Transform3D(seat.global_basis.orthonormalized(), seat.global_position)
	var hip: int = _bones[&"hips"]
	# Move the visual skeleton's pelvis onto the cushion, not its old feet.
	_body.global_position += seat.to_global(CUSHION_SETTLE) \
		- _skeleton.to_global(_skeleton.get_bone_global_pose(hip).origin)
	var total_rake := _settle_against_backrest(seat)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var pedal: Node3D = pedals[i] if pedals.size() > i else null
		var foot_goal := pedal.global_position if is_instance_valid(pedal) 			else seat.to_global(Vector3(side * 0.148, -0.36, -0.66))
		_solve(_CHAINS[i], _skeleton.to_local(foot_goal), Vector3(side * 0.22, 0.52, -1.0))
		var feet_tilt := Basis(Vector3.RIGHT, -0.16)
		_aim_end(_CHAINS[i], feet_tilt)
		var grip: Node3D = grips[i] if grips.size() > i else null
		var palm_frame := steering_contact(grip, side)
		# The exterior sleeve/glove are rebaked on this skeleton, so the
		# fitted contact is different from the articulated FPS viewmodel.
		var skin_fit := Vector3(-side * 0.001, 0.0008, -0.0009)
		var wrist_goal := palm_frame * -(WRIST_FROM_PALM - skin_fit) \
			if is_instance_valid(grip) else seat.to_global(Vector3(side * 0.20, 0.40, -0.49))
		var wrist_local := _skeleton.to_local(wrist_goal)
		_reach_with_shoulder(i, wrist_local)
		_solve(_CHAINS[i + 2], wrist_local, Vector3(side * 0.12, -0.86, 0.12))
		if is_instance_valid(grip) and _bones.has(_CHAINS[i + 2][2]):
			var hand: int = _bones[_CHAINS[i + 2][2]]
			var palm := _skeleton.global_basis.inverse() * palm_frame.basis.orthonormalized()
			var fit := Basis(Vector3.BACK, deg_to_rad(-side * 11.0)) \
				* Basis(Vector3.UP, deg_to_rad(-side * 10.0)) * Basis(Vector3.RIGHT, deg_to_rad(-26.0))
			_turn(hand, palm.orthonormalized() * fit)
	# Counter only at the neck/head, keeping the eyes on the road without
	# pulling the supported thorax off the seat when the camera looks around.
	_lean(&"neck", Vector3.RIGHT, -total_rake * 0.59)
	_lean(&"head", Vector3.RIGHT, -total_rake * 0.41)
	_lean(&"head", Vector3.UP, clampf(head_yaw * 0.56, -0.67, 0.67))
	_skeleton.force_update_all_bone_transforms()


## Same higher station around the circular rim as the detailed FPS mitt,
## but retain the corrective hand axes fitted for this particular skin.
static func steering_contact(marker: Node3D, side: float) -> Transform3D:
	if not is_instance_valid(marker):
		return Transform3D.IDENTITY
	var wheel := marker.get_parent_node_3d()
	if wheel == null:
		return marker.global_transform
	# When the rising side reaches the top in a turn, the full-body
	# shoulder has less reach than the FPS rig. Slide that palm down
	# the rubber instead of pulling the wrist away or stretching a bone.
	var raised_turn := wheel.rotation.z * side
	var rise := GRIP_RISE_RADIANS * (1.0 - smoothstep(0.20, 0.54, raised_turn))
	rise -= 0.22 * smoothstep(0.66, 0.97, raised_turn)
	return wheel.global_transform * Transform3D(Basis(Vector3.BACK, side * rise),
		Vector3.ZERO) * marker.transform


## Preview the same skinned protagonist between standing and the solved
## bucket pose. The early lift clears the sill; rotations blend locally,
## preserving every bone length and the live wheel contact at the end.
func blend_transfer_pose(outside: Transform3D, seat_progress: float) -> void:
	if not is_instance_valid(_body) or not is_instance_valid(_skeleton):
		return
	var t := clampf(seat_progress, 0.0, 1.0)
	var weight := smoothstep(0.23, 1.0, t)
	_body.global_transform = (outside * _body_home).interpolate_with(_body.global_transform, weight)
	var step := sin(t * TAU) * sin(t * PI) * (1.0 - weight)
	for name: StringName in _bones:
		var idx: int = _bones[name]
		var rest := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		var ending := _skeleton.get_bone_pose_rotation(idx)
		if name == &"thigh.L" or name == &"thigh.R":
			rest *= Quaternion(Vector3.RIGHT, step * (-0.48 if name == &"thigh.L" else 0.40))
		elif name == &"shin.L" or name == &"shin.R":
			rest *= Quaternion(Vector3.RIGHT, absf(step) * -0.32)
		_skeleton.set_bone_pose_rotation(idx, rest.slerp(ending, weight))
	_skeleton.force_update_all_bone_transforms()


## Fit the body to the actual recline of the bucket. In this coordinate
## system positive X pitch sends an upright axis toward +Z, into the seat.
## The old negative pitches drove the abdomen forward above the cushion.
func _settle_against_backrest(seat: Node3D) -> float:
	var seat_rake := 0.56
	var shell := seat.get_parent()
	if shell != null:
		var lower := shell.get_node_or_null(^"SeatBackLower") as Node3D
		var upper := shell.get_node_or_null(^"SeatBackUpper") as Node3D
		if lower != null and upper != null:
			var measured := seat.to_local(upper.global_position) - seat.to_local(lower.global_position)
			if measured.y > 0.04:
				seat_rake = clampf(atan2(measured.z, measured.y), 0.35, 0.73)
	var pelvis := seat_rake * 0.45
	var lumbar := seat_rake * 0.33
	var thorax := -seat_rake * 0.095
	_lean(&"hips", Vector3.RIGHT, pelvis)
	_lean(&"spine", Vector3.RIGHT, lumbar)
	_lean(&"chest", Vector3.RIGHT, thorax)
	return pelvis + lumbar + thorax


## The existing clavicles articulate naturally when the lowered wheel is
## far through its turn. The back stays seated instead of leaning forward
## to gain reach or scaling the arm bones.
func _reach_with_shoulder(side: int, target: Vector3) -> void:
	var arm := _CHAINS[side + 2]
	if not _bones.has(arm[0]) or not _bones.has(arm[1]) or not _bones.has(arm[2]):
		return
	var upper: int = _bones[arm[0]]
	var lower: int = _bones[arm[1]]
	var wrist: int = _bones[arm[2]]
	var span := target.distance_to(_skeleton.get_bone_global_pose(upper).origin)
	var length := _skeleton.get_bone_rest(lower).origin.length() + _skeleton.get_bone_rest(wrist).origin.length()
	var amount := 0.13 + 0.45 * smoothstep(length * 0.76, length * 1.02, span)
	_lean(&"shoulder.L" if side == 0 else &"shoulder.R", Vector3.UP, -amount if side == 0 else amount)


func _lean(name: StringName, axis: Vector3, radians: float) -> void:
	if _bones.has(name):
		var i: int = _bones[name]
		var basis := _skeleton.get_bone_global_pose(i).basis.orthonormalized()
		_turn(i, Basis(axis, radians) * basis)


func _aim_end(chain: Array, tilt: Basis) -> void:
	if _bones.has(chain[2]):
		var i: int = _bones[chain[2]]
		_turn(i, tilt * (_rest[i] as Basis))


## Analytical two-bone solver. Feet aim to a real pedal, knees bend forward;
## each hand follows the actual rotating wheel with the elbow below the palm.
func _solve(chain: Array, target: Vector3, pole: Vector3) -> void:
	if not _bones.has(chain[0]) or not _bones.has(chain[1]) or not _bones.has(chain[2]):
		return
	var a: int = _bones[chain[0]]
	var b: int = _bones[chain[1]]
	var c: int = _bones[chain[2]]
	var origin := _skeleton.get_bone_global_pose(a).origin
	var span := target - origin
	if span.length_squared() < 0.000001:
		return
	var ab := _skeleton.get_bone_rest(b).origin.length()
	var bc := _skeleton.get_bone_rest(c).origin.length()
	if ab < 0.001 or bc < 0.001:
		return
	var dir := span.normalized()
	var distance := clampf(span.length(), absf(ab - bc) + 0.001, ab + bc - 0.003)
	var mid_dist := (ab * ab + distance * distance - bc * bc) / (2.0 * distance)
	var bend := pole - dir * pole.dot(dir)
	if bend.length_squared() < 0.001:
		bend = Vector3.RIGHT - dir * dir.x
	var mid := origin + dir * mid_dist + bend.normalized() * sqrt(maxf(0.0, ab * ab - mid_dist * mid_dist))
	var end := origin + dir * distance
	var rest_a: Basis = _rest[a]
	_turn(a, Basis(Quaternion(rest_a.y, (mid - origin).normalized())) * rest_a)
	var current_b := _skeleton.get_bone_global_pose(b).basis.orthonormalized()
	var current_mid := _skeleton.get_bone_global_pose(b).origin
	_turn(b, Basis(Quaternion(current_b.y, (end - current_mid).normalized())) * current_b)


func _turn(bone: int, skeleton_basis: Basis) -> void:
	var parent := _skeleton.get_bone_parent(bone)
	var parent_basis := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	_skeleton.set_bone_pose_rotation(bone, (parent_basis.inverse() * skeleton_basis).orthonormalized().get_rotation_quaternion())


func end() -> void:
	if is_instance_valid(_camera):
		_camera.cull_mask = _old_camera_mask
	for saved in _old_meshes:
		var mesh: MeshInstance3D = saved["mesh"]
		if is_instance_valid(mesh):
			mesh.layers = saved["layers"]
			mesh.visible = saved["visible"]
	_old_meshes.clear()
	if is_instance_valid(_body):
		_body.transform = _body_home
	if is_instance_valid(_skeleton):
		_skeleton.reset_bone_poses()
	if is_instance_valid(_animation):
		_animation.active = _animation_active
	if is_instance_valid(_cape):
		_cape.active = _cape_active
	_body = null
	_camera = null
	_animation = null
	_skeleton = null
	_cape = null
	_bones.clear()
	_rest.clear()
