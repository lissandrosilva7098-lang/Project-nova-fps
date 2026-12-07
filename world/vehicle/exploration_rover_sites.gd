extends RefCounted
## Physics probes shared by dispatch and dismount. Test terrain footprint,
## standing clearance and line of sight before any relocation.

const LIMIT_ANGLE := deg_to_rad(26.0)
const CHECK_HEIGHT := 2.0
const ENTRY_POSES: Array[Vector2] = [
	Vector2(0, -2.20), Vector2(1.35, -1.62), Vector2(-1.35, -1.62),
	Vector2(0, -2.65), Vector2(1.90, -0.90), Vector2(-1.90, -0.90),
]
const EXIT_POSES: Array[Vector2] = [
	Vector2(1.55, 0.52), Vector2(-1.55, 0.52),
	Vector2(1.63, -0.57), Vector2(-1.63, -0.57),
	Vector2(0.0, 1.93), Vector2(0.0, -1.93),
]


static func dispatch(body: CharacterBody3D, rover: ExplorationRover) -> Dictionary:
	var space := body.get_world_3d().direct_space_state
	var except: Array[RID] = [body.get_rid()]
	if is_instance_valid(rover):
		except.append(rover.get_rid())
	var heading := Basis(Vector3.UP, body.global_rotation.y)
	var clearance := BoxShape3D.new()
	clearance.size = ExplorationRover.CLEARANCE_SIZE
	for offset: Vector2 in ENTRY_POSES:
		var candidate := body.global_position + heading * Vector3(offset.x, 0.0, offset.y)
		var ground := _ground(space, candidate, except)
		if ground.is_empty():
			continue
		var floor_point: Vector3 = ground["position"]
		if absf(floor_point.y - body.global_position.y) > 0.90:
			continue
		var nose := _ground(space, floor_point + heading * Vector3(0.0, 0.0, -0.99), except)
		var tail := _ground(space, floor_point + heading * Vector3(0.0, 0.0, 0.99), except)
		if nose.is_empty() or tail.is_empty() or absf(_height(nose) - _height(tail)) > 0.56:
			continue
		var right := _ground(space, floor_point + heading * Vector3(0.78, 0.0, 0.0), except)
		var left := _ground(space, floor_point + heading * Vector3(-0.78, 0.0, 0.0), except)
		if right.is_empty() or left.is_empty() or absf(_height(right) - _height(left)) > 0.39:
			continue
		var line := PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 1.12,
			floor_point + Vector3.UP * 0.90, PhysicsLayers.WORLD, except)
		if not space.intersect_ray(line).is_empty():
			continue
		floor_point.y = maxf(floor_point.y, maxf(_height(nose), maxf(_height(tail), maxf(_height(right), _height(left))))) + 0.055
		var placement := Transform3D(heading, floor_point + ExplorationRover.CLEARANCE_CENTER)
		if _fits(space, clearance, placement, except):
			return {"ground": Transform3D(heading, floor_point)}
	return {}


static func can_reach(body: CharacterBody3D, rover: ExplorationRover) -> bool:
	var except: Array[RID] = [body.get_rid(), rover.get_rid()]
	var sight := PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 0.95,
		rover.seat_position() + Vector3.UP * 0.75, PhysicsLayers.WORLD, except)
	return body.get_world_3d().direct_space_state.intersect_ray(sight).is_empty()


static func dismount(body: CharacterBody3D, rover: ExplorationRover) -> Dictionary:
	var space := body.get_world_3d().direct_space_state
	var except: Array[RID] = [body.get_rid(), rover.get_rid()]
	var standing := CapsuleShape3D.new()
	var player_shape := body.get_node("CollisionShape") as CollisionShape3D
	var capsule := player_shape.shape as CapsuleShape3D
	standing.radius = capsule.radius
	# The avatar may have boarded after a crouch. Reserve a full standing volume.
	standing.height = maxf(1.80, capsule.height)
	for offset: Vector2 in EXIT_POSES:
		var candidate := rover.to_global(Vector3(offset.x, 0.0, offset.y))
		var ground := _ground(space, candidate, except)
		if ground.is_empty():
			continue
		var point: Vector3 = ground["position"]
		if absf(point.y - rover.global_position.y) > 0.82:
			continue
		var line := PhysicsRayQueryParameters3D.create(rover.seat_position() + Vector3.UP * 1.18,
			point + Vector3.UP * 1.18, PhysicsLayers.WORLD, except)
		if not space.intersect_ray(line).is_empty():
			continue
		point += Vector3.UP * 0.05
		if _fits(space, standing, Transform3D(Basis.IDENTITY, point + Vector3.UP * (standing.height * 0.5)), except):
			return {"point": point}
	return {}


static func _height(ground: Dictionary) -> float:
	var point: Vector3 = ground["position"]
	return point.y


static func _ground(space: PhysicsDirectSpaceState3D, center: Vector3, except: Array[RID]) -> Dictionary:
	var probe := PhysicsRayQueryParameters3D.create(center + Vector3.UP * CHECK_HEIGHT,
		center + Vector3.DOWN * 1.30, PhysicsLayers.WORLD, except)
	var hit := space.intersect_ray(probe)
	if hit.is_empty():
		return {}
	var normal: Vector3 = hit["normal"]
	return hit if normal.y >= cos(LIMIT_ANGLE) else {}


static func _fits(space: PhysicsDirectSpaceState3D, shape: Shape3D, placement: Transform3D, except: Array[RID]) -> bool:
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = shape
	probe.exclude = except
	probe.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMIES
	probe.transform = placement
	return space.intersect_shape(probe, 1).is_empty()
