class_name PlayerLocomotion
extends Node
## Estado de locomoção do personagem e inclinação procedural do corpo.
##
## Não há animações esqueléticas nesta fase. Este componente classifica o
## movimento (parado, andando, correndo, pulo, queda, aterrissagem) e emite
## `state_changed`; uma `AnimationTree` futura só precisa escutar o sinal.
## Enquanto isso, a inclinação em `lean_degrees` dá ao corpo provisório uma
## reação visível ao movimento.

signal state_changed(new_state: State, previous_state: State)

enum State { IDLE, WALK, SPRINT, JUMP, FALL, LAND }

## Velocidade horizontal (m/s) a partir da qual o personagem "anda".
const MOVING_SPEED_THRESHOLD := 0.35
## Velocidade horizontal a partir da qual o personagem "corre".
const SPRINT_SPEED_THRESHOLD := 6.5
const LAND_DURATION_SECONDS := 0.12
const MAX_LEAN_DEGREES := 6.0
const LEAN_RESPONSIVENESS := 10.0
## Velocidade que produz a inclinação máxima.
const LEAN_REFERENCE_SPEED := 8.0

var state: State = State.IDLE
## x = inclinação para frente/trás, y = inclinação lateral (graus).
var lean_degrees: Vector2 = Vector2.ZERO

var _land_timer: float = 0.0
var _was_on_floor: bool = true


## Atualiza o estado a partir do corpo. Chame uma vez por tick de física.
func update(body: CharacterBody3D, delta: float) -> void:
	var horizontal := Vector3(body.velocity.x, 0.0, body.velocity.z)
	var speed := horizontal.length()
	var on_floor := body.is_on_floor()
	var next_state := state
	if not on_floor:
		_land_timer = 0.0
		next_state = State.JUMP if body.velocity.y > 0.0 else State.FALL
	else:
		if not _was_on_floor:
			_land_timer = LAND_DURATION_SECONDS
		if _land_timer > 0.0:
			_land_timer -= delta
			next_state = State.LAND
		elif speed >= SPRINT_SPEED_THRESHOLD:
			next_state = State.SPRINT
		elif speed >= MOVING_SPEED_THRESHOLD:
			next_state = State.WALK
		else:
			next_state = State.IDLE
	_was_on_floor = on_floor
	_set_state(next_state)
	_update_lean(body, horizontal, delta)


func is_airborne() -> bool:
	return state == State.JUMP or state == State.FALL


func _set_state(next_state: State) -> void:
	if next_state == state:
		return
	var previous_state := state
	state = next_state
	state_changed.emit(state, previous_state)


func _update_lean(body: CharacterBody3D, horizontal: Vector3, delta: float) -> void:
	var local_velocity := body.global_basis.inverse() * horizontal
	var target := Vector2(
		clampf(local_velocity.z / LEAN_REFERENCE_SPEED, -1.0, 1.0),
		clampf(-local_velocity.x / LEAN_REFERENCE_SPEED, -1.0, 1.0)) * MAX_LEAN_DEGREES
	var weight := 1.0 - exp(-LEAN_RESPONSIVENESS * delta)
	lean_degrees = lean_degrees.lerp(target, weight)
