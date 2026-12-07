extends RefCounted
## Negotiates a curb already blocking a grounded capsule. Never adds a jump
## impulse, skips collision, or alters the physics shape.

const MAX_HEIGHT := 0.36
const MIN_GAIN := 0.025
const MIN_TRAVEL_SQUARED := 0.00000025
## The rounded toe reaches the riser before its lower half can find
## a walkable surface. Allow this small, collision-swept foot placement.
const TOE_PLACEMENT := 0.12
const CLEARANCE := 0.016

var _landing := KinematicCollision3D.new()


func try_step(body: CharacterBody3D, remaining: Vector3, desired: Vector3) -> float:
	var up := body.up_direction
	if remaining.length_squared() < MIN_TRAVEL_SQUARED:
		return 0.0
	var direction := remaining.normalized()
	# Only step when the player is pushing into the wall, not while grazing it.
	if body.get_wall_normal().dot(direction) > -0.42:
		return 0.0
	var lift := up * (MAX_HEIGHT + CLEARANCE)
	var start := body.global_transform
	if body.test_move(start, lift):
		return 0.0
	var raised := start.translated(lift)
	var forward := direction * maxf(remaining.length(), TOE_PLACEMENT)
	if body.test_move(raised, forward):
		return 0.0
	var over_step := raised.translated(forward)
	var lower := -lift - up * CLEARANCE
	if not body.test_move(over_step, lower, _landing, body.safe_margin):
		return 0.0
	if up.dot(_landing.get_normal()) < cos(body.floor_max_angle):
		return 0.0
	var gain := lift.dot(up) + _landing.get_travel().dot(up)
	if gain < MIN_GAIN or gain > MAX_HEIGHT:
		return 0.0
	# Reuse the three swept segments. The initial slide already established a
	# floor; the validated landing becomes the floor on the next regular tick.
	body.move_and_collide(lift, false, body.safe_margin)
	body.move_and_collide(forward, false, body.safe_margin)
	body.move_and_collide(lower, false, body.safe_margin)
	body.velocity = desired.slide(up)
	return clampf((body.global_position - start.origin).dot(up), 0.0, MAX_HEIGHT)
