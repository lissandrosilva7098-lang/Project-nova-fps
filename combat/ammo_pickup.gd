extends Area3D

var lifetime := 45.0

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	rotate_y(delta)
	for body: Node3D in get_overlapping_bodies():
		if body is Player and not body.is_dead() and body.get_weapon().collect_magazine():
			queue_free()
			return
