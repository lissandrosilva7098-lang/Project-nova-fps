extends Control

const RANGE := 58.0
var elapsed := 0.0
var player: Player
var contacts := PackedVector2Array()
var beacons := PackedVector2Array()

func _process(delta: float) -> void:
	elapsed -= delta
	if elapsed > 0.0:
		return
	elapsed = 0.1
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group(&"player") as Player
	contacts.clear()
	beacons.clear()
	if player != null:
		for enemy: Enemy in get_tree().get_nodes_in_group(&"radar_hostiles"):
			if not enemy.is_dead():
				var point := _project(enemy.global_position)
				if point.length() < 1.0:
					contacts.append(point)
		for beacon: ObjectiveBeacon in get_tree().get_nodes_in_group(ObjectiveBeacon.GROUP):
			if beacon.get_state() == ObjectiveBeacon.State.ACTIVE:
				beacons.append(_project(beacon.global_position).limit_length(0.92))
	queue_redraw()

func _project(world_position: Vector3) -> Vector2:
	var offset := player.global_basis.inverse() * (world_position - player.global_position)
	return Vector2(offset.x, offset.z) / RANGE

func _draw() -> void:
	var c := size * 0.5
	var radius := minf(c.x, c.y) - 3
	draw_circle(c,radius,Color(0.06,0.09,0.12,0.70))
	for ring: float in [0.5,0.95,1.0]:
		draw_arc(c,radius*ring,0,TAU,72,Color(1,1,1,0.32),1,true)
	for i in 8:
		var d := Vector2.RIGHT.rotated(i*TAU/8.0)
		draw_line(c+d*radius*0.85,c+d*radius,Color(1,1,1,0.49),1,true)
	for p: Vector2 in contacts:
		draw_circle(c+p*radius,3.1,Color(1,0.35,0.22))
	for p: Vector2 in beacons:
		var target := c+p*radius
		draw_polyline(PackedVector2Array([target+Vector2.UP*4,target+Vector2.RIGHT*4,target+Vector2.DOWN*4,target+Vector2.LEFT*4,target+Vector2.UP*4]),Color(1,0.79,0.28),2,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-6),c+Vector2(4,5),c+Vector2(0,3),c+Vector2(-4,5)]),Color(0.52,1,0.61))
