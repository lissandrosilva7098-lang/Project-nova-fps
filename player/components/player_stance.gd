extends RefCounted
## Changes the feet-anchored capsule only when there is room to stand.
const CROUCH_HEIGHT_RATIO := 0.64
const HEADROOM_EPSILON := 0.015
const CROUCH_SPEED_FACTOR := 0.55

var crouched: bool = false
var requested: bool = false
var _body: CharacterBody3D
var _collider: CollisionShape3D
var _standing_shape: CapsuleShape3D
var _capsule: CapsuleShape3D
var _center: Vector3
var _standing_height: float
var _crouch_height: float
var _clearance: PhysicsShapeQueryParameters3D


func bind(body: CharacterBody3D, collider: CollisionShape3D) -> void:
	_body = body
	_collider = collider
	_standing_shape = (collider.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	_capsule = _standing_shape.duplicate() as CapsuleShape3D
	_collider.shape = _capsule
	_center = _collider.position
	_standing_height = _capsule.height
	_crouch_height = maxf(_capsule.radius * 2.0, _standing_height * CROUCH_HEIGHT_RATIO)
	_clearance = PhysicsShapeQueryParameters3D.new()
	_clearance.shape = _standing_shape
	_clearance.exclude = [body.get_rid()]
	_clearance.collide_with_areas = false


func toggle() -> void:
	requested = not requested


func update() -> void:
	if requested == crouched:
		return
	if not requested:
		# Start the test just above the floor so floor contact is not mistaken
		# for a ceiling. The probe includes at least this much headroom.
		_clearance.transform = _body.global_transform * Transform3D(Basis.IDENTITY,
			_center + Vector3.UP * HEADROOM_EPSILON)
		_clearance.collision_mask = _body.collision_mask
		if not _body.get_world_3d().direct_space_state.intersect_shape(_clearance, 1).is_empty():
			return
	_set_crouched(requested)


func reset_request() -> void:
	# Do not expand the capsule before the first clearance test at spawn.
	requested = false


func eye_offset() -> float:
	return _crouch_height - _standing_height if crouched else 0.0


func _set_crouched(value: bool) -> void:
	crouched = value
	var height := _crouch_height if crouched else _standing_height
	_capsule.height = height
	_collider.position = _center + Vector3.UP * ((height - _standing_height) * 0.5)
