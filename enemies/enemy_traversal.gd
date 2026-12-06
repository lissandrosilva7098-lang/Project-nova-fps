extends RefCounted
## Navegação local para terreno procedural, sem navmesh por criatura:
## valida chão à frente e só sobe um degrau se corpo e destino couberem.
const STEP_HEIGHT := 0.62
const STEP_FORWARD := 0.57
const GROUND_AHEAD := 0.56
const SAFE_DROP := 0.9
const FLOOR_UP_DOT := 0.72
const SURFACE_PAD := 0.03
const STEER_INTERVAL := 0.18

var _ground_query := PhysicsRayQueryParameters3D.new()
var _wall_query := PhysicsRayQueryParameters3D.new()
var _step_result := KinematicCollision3D.new()
var _direction := Vector3.ZERO
var _detour_side := 1.0
var _delay := 0.0


func configure(world_mask: int) -> void:
	_ground_query.collision_mask = world_mask
	_wall_query.collision_mask = world_mask


func steer(body: CharacterBody3D, heading: Vector3, delta: float) -> Vector3:
	if heading.is_zero_approx():
		return Vector3.ZERO
	if not body.is_on_floor():
		return heading
	_delay -= delta
	if _delay > 0.0 and (not _direction.is_zero_approx() and _direction.dot(heading) > -0.25):
		return _direction
	_delay = STEER_INTERVAL
	var space := body.get_world_3d().direct_space_state
	var foot := body.global_position
	if _safe_ground(space, foot + heading * GROUND_AHEAD, foot.y) and not _blocked(space, foot, heading):
		_direction = heading
		return _direction
	# Prefere a última lateral bem-sucedida para não oscilar diante de um canto.
	for angle: float in [PI / 4.0, PI * 0.46, PI * 0.62]:
		for side: float in [_detour_side, -_detour_side]:
			var tangent := heading.rotated(Vector3.UP, angle * side)
			if _safe_ground(space, foot + tangent * GROUND_AHEAD, foot.y) and not _blocked(space, foot, tangent):
				_detour_side = side
				_direction = tangent
				return _direction
	_direction = Vector3.ZERO
	return _direction


## Só roda depois de um contato de parede real. Examina o teto, percorre o
## espaço suspenso e confirma piso intransponível a partir do mesmo volume.
func try_step(body: CharacterBody3D, heading: Vector3) -> bool:
	if not body.is_on_floor() or not body.is_on_wall() or heading.is_zero_approx():
		return false
	if body.get_wall_normal().dot(heading) > -0.2:
		return false
	var start := body.global_transform
	var raise := Vector3.UP * (STEP_HEIGHT + SURFACE_PAD)
	if body.test_move(start, raise):
		return false
	var high := start.translated(raise)
	var forward := heading * STEP_FORWARD
	if body.test_move(high, forward):
		return false
	var beyond := high.translated(forward)
	var down := Vector3.DOWN * (STEP_HEIGHT + SURFACE_PAD * 2.0)
	if not body.test_move(beyond, down, _step_result):
		return false
	if _step_result.get_normal().dot(Vector3.UP) < FLOOR_UP_DOT:
		return false
	var landing := beyond.origin + _step_result.get_travel()
	var height := landing.y - start.origin.y
	if height < SURFACE_PAD or height > STEP_HEIGHT + SURFACE_PAD:
		return false
	var space := body.get_world_3d().direct_space_state
	if not _safe_ground(space, landing, landing.y):
		return false
	body.global_position = landing + Vector3.UP * 0.004
	body.velocity.y = 0.0
	return true


func _safe_ground(space: PhysicsDirectSpaceState3D, at: Vector3, start_y: float) -> bool:
	_ground_query.from = Vector3(at.x, start_y + STEP_HEIGHT + SURFACE_PAD, at.z)
	_ground_query.to = Vector3(at.x, start_y - SAFE_DROP, at.z)
	var hit := space.intersect_ray(_ground_query)
	return not hit.is_empty() and (hit["normal"] as Vector3).dot(Vector3.UP) >= FLOOR_UP_DOT


func _blocked(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3) -> bool:
	# Degraus e muretas menores deixam este raio livre; a cápsula pode subir
	# neles. Obstáculos maiores acionam o desvio.
	_wall_query.from = origin + Vector3.UP * (STEP_HEIGHT + 0.16)
	_wall_query.to = _wall_query.from + direction * 1.0
	return not space.intersect_ray(_wall_query).is_empty()
