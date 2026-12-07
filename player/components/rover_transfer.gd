extends RefCounted
## Local, first-person boarding/dismount motion. Both directions follow a
## tested path over the open sill, rather than flying through the bodywork.
const ENTER_SECONDS := 0.68
const EXIT_SECONDS := 0.60
const SILL_PROGRESS := 0.45
const EYE_CLEARANCE := 0.09
const VIEWMODEL_MASK := 1 << 2
const SeatedBody := preload("res://player/components/rover_seated_body.gd")
const BODY_MASK := SeatedBody.DRIVER_MASK | SeatedBody.COCKPIT_BODY_MASK

enum Mode { NONE, ENTER, EXIT }
var mode: Mode = Mode.NONE
var progress := 0.0
var _source: Camera3D
var _camera: Camera3D
var _lane: Dictionary = {}
var _chase_length := 0.0
var _chase_query := PhysicsShapeQueryParameters3D.new()


func active() -> bool:
	return mode != Mode.NONE


static func find_lane(player: CharacterBody3D, rover: Node3D, outside: Transform3D,
		inside: Transform3D, side_hint: float = 0.0) -> Dictionary:
	var near_side := signf(side_hint)
	if is_zero_approx(near_side):
		near_side = signf(rover.to_local(outside.origin).x)
	if is_zero_approx(near_side):
		near_side = 1.0
	for side: float in [near_side, -near_side]:
		var outside_local := rover.to_local(outside.origin)
		var inside_local := rover.to_local(inside.origin)
		# Keep the same side of the cabin and leave clearance above the panels
		# even if the parked vehicle is pitched on a slope.
		var sill := rover.to_global(Vector3(1.18 * side,
			maxf(1.68, maxf(outside_local.y + 0.025, inside_local.y + 0.13)), 0.50))
		var path := {"outside": outside, "inside": inside, "sill": sill, "side": side,
			"ignore": [player.get_rid(), (rover as CollisionObject3D).get_rid()]}
		if _lane_is_clear(player, rover, path):
			return path
	return {}


static func _lane_is_clear(player: CharacterBody3D, rover: Node3D, lane: Dictionary) -> bool:
	var capsule := SphereShape3D.new()
	capsule.radius = EYE_CLEARANCE
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.exclude = [player.get_rid(), (rover as CollisionObject3D).get_rid()]
	query.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.CAMERA_BLOCKERS
	var space := player.get_world_3d().direct_space_state
	var last := _at(lane, 0.0).origin
	for i: int in range(8):
		var next := _at(lane, float(i + 1) / 8.0).origin
		query.transform.origin = last
		query.motion = next - last
		if not space.intersect_shape(query, 1).is_empty():
			return false
		var safe := space.cast_motion(query)
		if safe.size() >= 1 and safe[0] < 0.995:
			return false
		last = next
	query.transform.origin = last
	query.motion = Vector3.ZERO
	return space.intersect_shape(query, 1).is_empty()


static func _at(lane: Dictionary, t: float) -> Transform3D:
	var from: Transform3D = lane["outside"]
	var to: Transform3D = lane["inside"]
	var sill: Vector3 = lane["sill"]
	# Raised control points give one lift over the sill followed by a settle
	# into the bucket, and reverse as one fluid rise out of the bucket.
	var u := smoothstep(0.0, 1.0, t)
	var span := from.origin.distance_to(to.origin)
	var lift := sill.y - lerpf(from.origin.y, to.origin.y, SILL_PROGRESS)
	var bend := (sill - from.origin.lerp(to.origin, SILL_PROGRESS))
	var bump := sin(PI * u)
	bend.y = maxf(lift, 0.17)
	# Offsets are capped by the immediate distance to the seat: face/side
	# entry never gets a wide orbit around the parked vehicle.
	bend = bend.limit_length(maxf(span * 0.81, 0.48))
	var origin := from.origin.lerp(to.origin, u) + bend * bump
	var view := from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), u)
	var nod := -0.105 * sin(PI * u)
	return Transform3D(Basis(view) * Basis(Vector3.RIGHT, nod), origin)


func start(source: Camera3D, lane: Dictionary, direction: Mode, third_person: bool,
		chase_length: float) -> void:
	_source = source
	_chase_length = chase_length if third_person else 0.0
	if _chase_length > 0.0:
		var shape := SphereShape3D.new()
		shape.radius = EYE_CLEARANCE
		_chase_query.shape = shape
		_chase_query.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.CAMERA_BLOCKERS
		var ignored: Array[RID] = []
		ignored.assign(lane["ignore"])
		_chase_query.exclude = ignored
	_lane = lane
	mode = direction
	progress = 0.0
	_camera = Camera3D.new()
	_camera.name = &"SabiaTransferCamera"
	_camera.top_level = true
	_source.add_child(_camera)
	_camera.projection = source.projection
	_camera.keep_aspect = source.keep_aspect
	_camera.fov = source.fov
	_camera.size = source.size
	_camera.near = source.near
	_camera.far = source.far
	_camera.h_offset = source.h_offset
	_camera.v_offset = source.v_offset
	_camera.frustum_offset = source.frustum_offset
	_camera.cull_mask = source.cull_mask & ~(VIEWMODEL_MASK | BODY_MASK)
	if third_person:
		_camera.cull_mask |= BODY_MASK
	_camera.environment = source.environment
	_camera.attributes = source.attributes
	_camera.global_transform = _render_pose()
	_camera.reset_physics_interpolation()
	_camera.make_current()


func advance(delta: float) -> bool:
	if not active():
		return true
	var duration := ENTER_SECONDS if mode == Mode.ENTER else EXIT_SECONDS
	progress = minf(progress + delta / duration, 1.0)
	if is_instance_valid(_camera):
		_camera.global_transform = _render_pose()
		if is_instance_valid(_source):
			_camera.fov = lerpf(_camera.fov, _source.fov, minf(delta * 9.0, 1.0))
	return progress >= 1.0


func seat_progress() -> float:
	return progress if mode == Mode.ENTER else 1.0 - progress


func eye_position() -> Vector3:
	return _at(_lane, seat_progress()).origin


func step_height() -> float:
	return sin(PI * seat_progress()) * 0.22


func _render_pose() -> Transform3D:
	var pose := _at(_lane, seat_progress())
	if _chase_length > 0.0 and is_instance_valid(_source):
		# Keep the third-person view outside walls with the same purpose
		# as CameraRig's spring arm. Never ray-march the cockpit or player.
		var motion := pose.basis * Vector3(0.46, 0.10, _chase_length)
		_chase_query.transform.origin = pose.origin
		_chase_query.motion = motion
		var safe := _source.get_world_3d().direct_space_state.cast_motion(_chase_query)
		pose.origin += motion * (safe[0] if not safe.is_empty() else 1.0)
	return pose


func return_to_seat() -> void:
	if mode == Mode.EXIT:
		progress = 1.0 - progress
		mode = Mode.ENTER


func finish() -> void:
	if is_instance_valid(_camera):
		var owns_view := _camera.current
		if owns_view and is_instance_valid(_source):
			_source.make_current()
		_camera.queue_free()
	_camera = null
	_source = null
	_lane.clear()
	mode = Mode.NONE
	progress = 0.0
