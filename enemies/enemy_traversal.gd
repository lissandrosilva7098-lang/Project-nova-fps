extends RefCounted
## Navegação local para terreno procedural, sem navmesh por criatura:
## valida chão à frente e só sobe um degrau se corpo e destino couberem.
const STEP_HEIGHT := 0.62
const STEP_FORWARD := 0.57
const GROUND_AHEAD := 0.56
const SAFE_DROP := 0.9
const CHASE_DROP_LIMIT := 2.10
const CHASE_DROP_FORWARD := 1.26
const MIN_CHASE_DROP := 0.55
const FLOOR_UP_DOT := 0.72
const SURFACE_PAD := 0.03
const STEER_INTERVAL := 0.18
const MANTLE_HEIGHT := 1.24
const MANTLE_FORWARD := 1.28
const MANTLE_SPEED := 5.6
const MANTLE_COOLDOWN := 0.22

var _ground_query := PhysicsRayQueryParameters3D.new()
var _wall_query := PhysicsRayQueryParameters3D.new()
var _step_result := KinematicCollision3D.new()
var _direction := Vector3.ZERO
var _detour_side := 1.0
var _delay := 0.0
var _mantle_delay := 0.0
var _traversal_points: Array[Vector3] = []
var _drop_collision := KinematicCollision3D.new()
var _mantle_collision := KinematicCollision3D.new()


func configure(world_mask: int) -> void:
	_ground_query.collision_mask = world_mask
	_wall_query.collision_mask = world_mask


func interrupt() -> void:
	_traversal_points.clear()
	_delay = 0.0
	_direction = Vector3.ZERO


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


## Sobe uma plataforma média sem teleporte. Só aceita um percurso completo
## validado com a mesma cápsula, incluindo folga acima e piso dos dois lados.
func try_begin_mantle(body: CharacterBody3D, destination: Vector3, delta: float) -> bool:
	_mantle_delay -= delta
	if _mantle_delay > 0.0 or not body.is_on_floor():
		return false
	var change := destination - body.global_position
	if change.y <= STEP_HEIGHT + SURFACE_PAD:
		return false
	var heading := Vector3(change.x, 0.0, change.z).normalized()
	if heading.is_zero_approx():
		return false
	_mantle_delay = MANTLE_COOLDOWN
	var space := body.get_world_3d().direct_space_state
	_wall_query.from = body.global_position + Vector3.UP * (STEP_HEIGHT + 0.06)
	_wall_query.to = _wall_query.from + heading * 0.76
	var rise_hit := space.intersect_ray(_wall_query)
	if rise_hit.is_empty() or (rise_hit["normal"] as Vector3).dot(heading) > -0.38:
		return false
	var start := body.global_transform
	var lift := Vector3.UP * (MANTLE_HEIGHT + SURFACE_PAD)
	if body.test_move(start, lift):
		return false
	var high := start.translated(lift)
	var across := heading * MANTLE_FORWARD
	if body.test_move(high, across):
		return false
	var beyond := high.translated(across)
	if not body.test_move(beyond, Vector3.DOWN * (MANTLE_HEIGHT + 0.1), _mantle_collision):
		return false
	if _mantle_collision.get_normal().dot(Vector3.UP) < FLOOR_UP_DOT:
		return false
	var landing := beyond.origin + _mantle_collision.get_travel()
	var height := landing.y - start.origin.y
	if height <= STEP_HEIGHT + SURFACE_PAD or height > MANTLE_HEIGHT:
		return false
	var side := heading.cross(Vector3.UP) * 0.26
	for sample: Vector3 in [Vector3.ZERO, side, -side, heading * 0.24]:
		_ground_query.from = landing + sample + Vector3.UP * 0.11
		_ground_query.to = landing + sample - Vector3.UP * 0.18
		var floor_hit := space.intersect_ray(_ground_query)
		if floor_hit.is_empty() or (floor_hit["normal"] as Vector3).dot(Vector3.UP) < FLOOR_UP_DOT:
			return false
	_traversal_points.assign([high.origin, beyond.origin, landing + Vector3.UP * 0.015])
	return true


## Só persegue para baixo quando a cápsula inteira tem um caminho livre até
## um piso mais baixo. Patrulhas e alvos no mesmo nível mantêm o desvio normal.
func try_begin_descent(body: CharacterBody3D, destination: Vector3) -> bool:
	if not body.is_on_floor():
		return false
	var start := body.global_transform
	var toward := destination - start.origin
	if toward.y > -MIN_CHASE_DROP:
		return false
	var heading := Vector3(toward.x, 0.0, toward.z).normalized()
	if heading.is_zero_approx():
		return false
	var space := body.get_world_3d().direct_space_state
	# Só ao chegar à borda: evita transformar a travessia de piso plano num
	# salto sempre que o jogador esteja em outro nível.
	_ground_query.from = start.origin + heading * GROUND_AHEAD + Vector3.UP * 0.17
	_ground_query.to = _ground_query.from - Vector3.UP * (MIN_CHASE_DROP + 0.17)
	if not space.intersect_ray(_ground_query).is_empty():
		return false
	var across := heading * CHASE_DROP_FORWARD
	if body.test_move(start, across):
		return false
	var beyond := start.translated(across)
	# Não usa ray apenas: a cápsula também precisa caber na queda e na chegada.
	if not body.test_move(beyond, Vector3.DOWN * (CHASE_DROP_LIMIT + SURFACE_PAD), _drop_collision):
		return false
	if _drop_collision.get_normal().dot(Vector3.UP) < FLOOR_UP_DOT:
		return false
	var landing := beyond.origin + _drop_collision.get_travel()
	var drop := start.origin.y - landing.y
	if drop < MIN_CHASE_DROP or drop > CHASE_DROP_LIMIT:
		return false
	var side := heading.cross(Vector3.UP) * 0.30
	for sample: Vector3 in [Vector3.ZERO, side, -side, heading * 0.27, -heading * 0.27]:
		_ground_query.from = landing + sample + Vector3.UP * 0.11
		_ground_query.to = landing + sample - Vector3.UP * 0.22
		var floor_hit := space.intersect_ray(_ground_query)
		if floor_hit.is_empty() or (floor_hit["normal"] as Vector3).dot(Vector3.UP) < FLOOR_UP_DOT:
			return false
	_delay = 0.0
	_traversal_points.assign([beyond.origin, landing + Vector3.UP * 0.015])
	return true


func advance_traversal(body: CharacterBody3D, delta: float) -> bool:
	if _traversal_points.is_empty():
		return false
	body.velocity = Vector3.ZERO
	var to_point := _traversal_points[0] - body.global_position
	var motion := to_point.limit_length(MANTLE_SPEED * delta)
	if body.move_and_collide(motion) != null:
		_traversal_points.clear()
	elif to_point.length_squared() <= motion.length_squared() + 0.000001:
		_traversal_points.pop_front()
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
