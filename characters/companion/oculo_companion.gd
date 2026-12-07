extends Node3D
## Recruited Óculo: a presentation-only companion. No body, hitbox, enemy
## groups, AI damage, or loot. Its animation is the original GLB's idle clip.

const MODEL := preload("res://assets/models/enemies/terra_oculo/oculo_explorador.glb")
const RADIUS := 0.29
const FOLLOW_RATE := 7.5
const TURN_RATE := 5.0
const RESET_DISTANCE := 9.0
const HOVER_HEIGHT := 1.57
# Normally peeks into the left edge of the camera. Narrow passages can put it
# on the opposite side or behind, but never on the center aim line.
const LEFT := Vector2(-1.44, -1.70)
const RIGHT := Vector2(1.44, -1.70)
const TRAIL := Vector2(-0.62, 1.23)

var _pilot: Player
var _model: Node3D
var _probe := PhysicsShapeQueryParameters3D.new()
var _phase := 0.0
var _placed := false
var _side := LEFT
var _blocked_time := 0.0
var _last_position := Vector3.ZERO
var _reposition := true


func _ready() -> void:
	_pilot = get_parent() as Player
	if _pilot == null:
		set_physics_process(false)
		return
	top_level = true
	process_physics_priority = _pilot.process_physics_priority + 1
	hide()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	_probe.shape = sphere
	_probe.collision_mask = PhysicsLayers.WORLD
	_probe.collide_with_areas = false
	_probe.margin = 0.025
	_model = MODEL.instantiate() as Node3D
	_model.scale = Vector3.ONE * 0.50
	_model.rotation.y = PI
	add_child(_model)
	# Small silhouette only; don't increase the mobile directional shadow load.
	for piece: Node in _model.find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clips := _model.find_children("*", "AnimationPlayer", true, false)
	if not clips.is_empty():
		var animator := clips[0] as AnimationPlayer
		if animator.has_animation(&"idle"):
			animator.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
			animator.play(&"idle")
	_pilot.visibility_changed.connect(_on_pilot_visibility_changed)


func _on_pilot_visibility_changed() -> void:
	if not _pilot.is_visible_in_tree():
		hide()
		_reposition = true


func _physics_process(delta: float) -> void:
	if not _pilot.is_visible_in_tree() or _pilot.is_dead():
		hide()
		_reposition = true
		return
	var pilot_position := _pilot.global_position
	if pilot_position.distance_squared_to(_last_position) > 4.0:
		_reposition = true
	_last_position = pilot_position

	_phase = fposmod(_phase + delta * 1.95, TAU)
	var anchor := pilot_position + Vector3.UP * (HOVER_HEIGHT - (0.43 if _pilot.is_crouched() else 0.0))
	var space := get_world_3d().direct_space_state
	var local_yaw := _pilot.global_basis.orthonormalized()
	var destination := _get_formation_point(space, anchor, local_yaw)
	if not destination.is_finite():
		hide()
		_reposition = true
		return

	if not _placed or _reposition or global_position.distance_squared_to(anchor) > RESET_DISTANCE * RESET_DISTANCE:
		_snap_to(destination)
		return

	var desired_motion := (destination - global_position) * (1.0 - exp(-FOLLOW_RATE * delta))
	var fraction := _safe_fraction(space, global_position, desired_motion)
	if not _is_clear(space, global_position):
		fraction = 0.0
	if fraction >= 0.99 or desired_motion.length_squared() < 0.003:
		_blocked_time = 0.0
	else:
		_blocked_time += delta
	# If the player rounded a terrain corner and the straight path remained
	# blocked, recall to the clear formation pocket, not inside the obstacle.
	if _blocked_time > 0.74:
		hide()
		_reposition = true
		return
	global_position += desired_motion * fraction
	var bearing := pilot_position - global_position
	var view_yaw := atan2(-bearing.x, -bearing.z)
	global_rotation.y = lerp_angle(global_rotation.y, view_yaw, 1.0 - exp(-TURN_RATE * delta))
	var camera_relative := local_yaw.transposed() * (global_position - anchor)
	# A sudden turn changes the relative angle before the follower catches up.
	# Hide only while it would pass over the reticle, not during normal bob.
	visible = (camera_relative.z > -0.25 or absf(camera_relative.x) > 0.47) \
			and _is_clear(space, global_position)


func _snap_to(destination: Vector3) -> void:
	global_position = destination
	var bearing := _pilot.global_position - destination
	global_rotation.y = atan2(-bearing.x, -bearing.z)
	reset_physics_interpolation()
	_blocked_time = 0.0
	_reposition = false
	_placed = true
	show()


func _get_formation_point(space: PhysicsDirectSpaceState3D, anchor: Vector3, heading: Basis) -> Vector3:
	if not _is_clear(space, anchor):
		return Vector3.INF
	# Prefer the currently safe side so it doesn't flicker between positions.
	var preferred := RIGHT if _side == RIGHT else LEFT
	var alternate := LEFT if preferred == RIGHT else RIGHT
	for side: Vector2 in [preferred, alternate, TRAIL]:
		var offset := heading * Vector3(side.x, 0.042 * sin(_phase), side.y)
		var candidate := anchor + offset
		if _safe_fraction(space, anchor, offset) >= 0.99 and _is_clear(space, candidate):
			_side = side
			return candidate
	return Vector3.INF


func _safe_fraction(space: PhysicsDirectSpaceState3D, origin: Vector3, motion: Vector3) -> float:
	if motion.is_zero_approx():
		return 1.0
	_probe.transform = Transform3D(Basis.IDENTITY, origin)
	_probe.motion = motion
	var trip := space.cast_motion(_probe)
	return trip[0] if not trip.is_empty() else 0.0


func _is_clear(space: PhysicsDirectSpaceState3D, position_to_check: Vector3) -> bool:
	_probe.transform = Transform3D(Basis.IDENTITY, position_to_check)
	_probe.motion = Vector3.ZERO
	return space.intersect_shape(_probe, 1).is_empty()
