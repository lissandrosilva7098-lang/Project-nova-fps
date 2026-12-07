class_name ParkedShipCollision
extends RefCounted
## Shared static collider made from the parked shuttle's actual hull geometry.
## Unlike the old fuselage box, the wings are solid and their empty surroundings
## remain navigable. The glow and airborne copies have no physical geometry.

const HULL: Mesh = preload("res://assets/models/hub/hub_ship.obj")
static var _hull_shape: ConcavePolygonShape3D


static func attach(body: StaticBody3D) -> CollisionShape3D:
	if _hull_shape == null:
		_hull_shape = HULL.create_trimesh_shape()
		_hull_shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.name = "HullShape"
	collider.shape = _hull_shape
	body.add_child(collider)
	return collider
