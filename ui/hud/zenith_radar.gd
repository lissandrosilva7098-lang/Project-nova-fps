extends Control

const RANGE := 58.0
var elapsed := 0.0
var player: Player
var contacts := PackedVector2Array()
var beacons := PackedVector2Array()
var outlines_world := PackedVector3Array()
var outlines := PackedVector2Array()
var cached_world_id := 0


func _read_map(world: Node) -> void:
	outlines_world.clear()
	cached_world_id = world.get_instance_id()
	for shape: CollisionShape3D in world.find_children("*", "CollisionShape3D", true, false):
		if not shape.get_parent() is StaticBody3D or not shape.shape is BoxShape3D:
			continue
		var half := (shape.shape as BoxShape3D).size * 0.5
		if minf(half.x,half.z) > 24.0 or maxf(half.x,half.z) < 1.0:
			continue
		var corners := [Vector3(-half.x,0,-half.z),Vector3(half.x,0,-half.z),Vector3(half.x,0,half.z),Vector3(-half.x,0,half.z)]
		for i in 4:
			outlines_world.append(shape.to_global(corners[i]))
			outlines_world.append(shape.to_global(corners[(i + 1) % 4]))


func _project_map() -> void:
	outlines.clear()
	for i in range(0,outlines_world.size(),2):
		var a := _project(outlines_world[i])
		var b := _project(outlines_world[i+1])
		var segment := b-a
		var squared := segment.length_squared()
		if squared < 0.00001:
			continue
		var middle := -a.dot(segment)/squared
		var gap := 0.94*0.94-(a+segment*middle).length_squared()
		if gap <= 0.0:
			continue
		var half := sqrt(gap/squared)
		var first := maxf(middle-half,0.0)
		var last := minf(middle+half,1.0)
		if first < last:
			outlines.append(a+segment*first)
			outlines.append(a+segment*last)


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
		var world := get_tree().current_scene
		if world != null and world.get_instance_id() != cached_world_id:
			_read_map(world)
		_project_map()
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
	if radius <= 0.0:
		return
	draw_circle(c,radius,Color(0.02,0.06,0.11,0.41))
	for i in range(0,outlines.size(),2):
		draw_line(c+outlines[i]*radius,c+outlines[i+1]*radius,Color(0.65,0.79,0.9,0.26),1,true)
	for ring: float in [0.50,0.78,1.0]:
		draw_arc(c,radius*ring,0,TAU,72,Color(0.68,0.82,1.0,0.20),1,true)
	for i in 8:
		var d := Vector2.RIGHT.rotated(i*TAU/8.0)
		draw_line(c+d*radius*0.85,c+d*radius,Color(0.67,0.83,1.0,0.35),1,true)
	for p: Vector2 in contacts:
		draw_circle(c+p*radius,3.1,Color(1,0.35,0.22))
	for p: Vector2 in beacons:
		var target := c+p*radius
		draw_polyline(PackedVector2Array([target+Vector2.UP*4,target+Vector2.RIGHT*4,target+Vector2.DOWN*4,target+Vector2.LEFT*4,target+Vector2.UP*4]),Color(1,0.79,0.28),2,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-6),c+Vector2(4,5),c+Vector2(0,3),c+Vector2(-4,5)]),Color(0.56,0.79,1.0))
