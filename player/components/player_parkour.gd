extends RefCounted
## Mantém os estados e as sondas do deslizamento e da escalada fora do Player.
## Toda consulta e todo movimento pertencem ao tick de física.

const SLIDE_SECONDS := 0.56
const SLIDE_MIN_START_SPEED := 5.25
const SLIDE_ENTRY_GAIN := 1.20
const SLIDE_MAX_SPEED := 10.0
const SLIDE_EXIT_SPEED := 2.6
const HANG_SECONDS := 0.11
const RISE_SPEED := 4.2
const FORWARD_SPEED := 3.8
const PROBE_MASK := PhysicsLayers.WORLD
const FRONT_REACH := 0.77
const FRONT_PROBE_HEIGHT := 0.68
const MIN_LEDGE_ABOVE_FEET := 0.43
const MANUAL_MIN_LEDGE := 0.17
const MANUAL_MAX_LEDGE := 1.64
const MANTLE_BUFFER_SECONDS := 0.105
const MAX_LEDGE_ABOVE_FEET := 1.27
const LANDING_DEPTH := 0.52
const LANDING_SAFETY_HEIGHT := 0.055
const MIN_FLOOR_NORMAL := 0.76
const MIN_FRONT_DOT := 0.70
const MAX_DESCENT_GRAB_SPEED := -3.25
const SAFE_MARGIN := 0.002

enum Climb { NONE, HANG, RISE, FORWARD }

var _slide_time := -1.0
var _slide_direction := Vector3.ZERO
var _slide_speed := 0.0
var _climb := Climb.NONE
var _hang_time := 0.0
var _climb_origin := Vector3.ZERO
var _climb_high := Vector3.ZERO
var _climb_landing := Vector3.ZERO
var visual_contact := Vector3.ZERO
var visual_right := Vector3.RIGHT


func reset() -> void:
	finish_slide()
	stop_climb()


func begin_slide(body: CharacterBody3D, sprinting: bool) -> bool:
	if is_sliding() or not sprinting or not body.is_on_floor():
		return false
	var movement := body.get_real_velocity()
	movement.y = 0.0
	var speed := movement.length()
	if speed < SLIDE_MIN_START_SPEED:
		return false
	_slide_direction = movement / speed
	_slide_speed = minf(speed * SLIDE_ENTRY_GAIN, SLIDE_MAX_SPEED)
	_slide_time = 0.0
	return true


func is_sliding() -> bool:
	return _slide_time >= 0.0


func slide_progress() -> float:
	return clampf(_slide_time / SLIDE_SECONDS, 0.0, 1.0) if is_sliding() else -1.0


## True termina o deslize. O Player restaura a postura com validação de teto.
func advance_slide(body: CharacterBody3D, delta: float) -> bool:
	_slide_time += delta
	var speed := lerpf(_slide_speed, SLIDE_EXIT_SPEED, slide_progress())
	body.velocity.x = _slide_direction.x * speed
	body.velocity.z = _slide_direction.z * speed
	body.move_and_slide()
	var blocked := body.get_real_velocity().dot(_slide_direction) < 1.0
	return _slide_time >= SLIDE_SECONDS or blocked or not body.is_on_floor()


func finish_slide() -> void:
	_slide_time = -1.0


func is_climbing() -> bool:
	return _climb != Climb.NONE


func stop_climb() -> void:
	_climb = Climb.NONE


func climb_progress(body: CharacterBody3D) -> float:
	match _climb:
		Climb.HANG:
			return clampf(_hang_time / HANG_SECONDS, 0.0, 1.0) * 0.15
		Climb.RISE:
			return 0.15 + 0.45 * _ratio(Vector3.UP * (body.global_position.y - _climb_origin.y),
				_climb_high - _climb_origin)
		Climb.FORWARD:
			return 0.60 + 0.40 * _ratio(body.global_position - _climb_high, _climb_landing - _climb_high)
	return -1.0


func begin_climb(body: CharacterBody3D, forward: Vector3, radius: float, manual := false) -> bool:
	if body.is_on_floor() or body.velocity.y < MAX_DESCENT_GRAB_SPEED:
		return false
	var space := body.get_world_3d().direct_space_state
	var feet := body.global_position
	# Uma borda real pode estar na altura do peito ou perto dos joelhos,
	# principalmente no topo do segundo salto. Primeiro contato válido ganha.
	var heights: Array[float] = [FRONT_PROBE_HEIGHT]
	if manual:
		heights.append_array([0.30, 0.14, 1.11])
	var min_height := MANUAL_MIN_LEDGE if manual else MIN_LEDGE_ABOVE_FEET
	var max_height := MANUAL_MAX_LEDGE if manual else MAX_LEDGE_ABOVE_FEET
	for probe_height: float in heights:
		var chest := feet + Vector3.UP * probe_height
		var front := _ray(body, space, chest, chest + forward * FRONT_REACH)
		if not front.is_empty() and _climb_at(body, space, front, forward, feet,
				radius, min_height, max_height):
			return true
	return false


func _climb_at(body: CharacterBody3D, space: PhysicsDirectSpaceState3D, front: Dictionary,
		forward: Vector3, feet: Vector3, radius: float, min_height: float, max_height: float) -> bool:
	var normal: Vector3 = front.normal
	if absf(normal.y) > 0.3 or normal.dot(forward) > -MIN_FRONT_DOT:
		return false
	var into := Vector3(-normal.x, 0.0, -normal.z).normalized()
	var edge: Vector3 = front.position
	var sample := edge + into * LANDING_DEPTH
	var top := _down(body, space, sample, feet.y, min_height, max_height)
	if top.is_empty() or (top.normal as Vector3).y < MIN_FLOOR_NORMAL:
		return false
	var top_point: Vector3 = top.position
	var side := into.cross(Vector3.UP)
	# O apoio deve caber embaixo dos dois pés, não em cima de um corrimão.
	for offset: Vector3 in [side * radius * 0.75, -side * radius * 0.75, into * radius * 0.62,
			-into * radius * 0.50]:
		var adjacent := _down(body, space, sample + offset, feet.y, min_height, max_height)
		if adjacent.is_empty() or (adjacent.normal as Vector3).y < MIN_FLOOR_NORMAL:
			return false
		if absf((adjacent.position as Vector3).y - top_point.y) > 0.13:
			return false
	var height := top_point.y + LANDING_SAFETY_HEIGHT
	var high := Vector3(feet.x, height, feet.z)
	var landing := Vector3(top_point.x, height, top_point.z)
	# Testa a cápsula real nos dois segmentos: uma parede superior, um teto
	# ou saliência bloqueia a própria animação, não só o ponto final.
	var high_pose := body.global_transform
	high_pose.origin = high
	if body.test_move(body.global_transform, high - feet, null, SAFE_MARGIN):
		return false
	if body.test_move(high_pose, landing - high, null, SAFE_MARGIN):
		return false
	visual_contact = Vector3(edge.x, top_point.y, edge.z)
	visual_right = side
	_climb_origin = feet
	_climb_high = high
	_climb_landing = landing
	_hang_time = 0.0
	_climb = Climb.HANG
	body.velocity = Vector3.ZERO
	return true


func advance_climb(body: CharacterBody3D, delta: float) -> void:
	if _climb == Climb.HANG:
		_hang_time += delta
		if _hang_time >= HANG_SECONDS:
			_climb = Climb.RISE
		return
	var rising := _climb == Climb.RISE
	var destination := _climb_high if rising else _climb_landing
	var travel := destination - body.global_position
	var motion := travel.limit_length((RISE_SPEED if rising else FORWARD_SPEED) * delta)
	if not motion.is_zero_approx() and body.move_and_collide(motion, false, SAFE_MARGIN) != null:
		stop_climb()
		return
	if body.global_position.distance_to(destination) <= SAFE_MARGIN:
		_climb = Climb.FORWARD if rising else Climb.NONE


func _down(body: CharacterBody3D, space: PhysicsDirectSpaceState3D, at: Vector3,
		feet: float, min_height: float, max_height: float) -> Dictionary:
	return _ray(body, space, Vector3(at.x, feet + max_height, at.z),
		Vector3(at.x, feet + min_height, at.z))


func _ray(body: CharacterBody3D, space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, PROBE_MASK, [body.get_rid()])
	return space.intersect_ray(query)


func _ratio(travel: Vector3, total: Vector3) -> float:
	return clampf(travel.length() / maxf(total.length(), SAFE_MARGIN), 0.0, 1.0)
