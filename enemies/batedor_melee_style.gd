class_name BatedorMeleeStyle
extends RefCounted
## Ataque comprometido do Batedor: segue o alvo no início da preparação,
## trava a direção antes do soco e recupera com um passo lateral alternado.
## Decide apenas direção/pose; o Enemy continua responsável por alcance,
## linha de visão, colisão, dano e duração do golpe.

const COMMIT_FRACTION := 0.54
const ANIMATION_STRIKE_FRACTION := 0.53 # Ponto de extensão do soco no GLB.
const HALF_ARC_RADIANS := PI / 5.0 # 36° de cada lado.
const MAX_RECOVERY_SPEED := 1.45
const MAX_RECOVERY_LEAN := 0.14
const EPSILON := 0.00001

var _facing := Vector3.FORWARD
var _committed := false
var _side := -1.0


func begin(facing: Vector3) -> void:
	_facing = _planar_direction(facing, Vector3.FORWARD)
	_committed = false
	_side *= -1.0


## Deve ser chamado antes de girar o corpo neste quadro. Passado o limiar
## mantém a orientação já exibida, não o último ponto lido do alvo.
func can_track(progress: float, current_facing: Vector3) -> bool:
	if _committed:
		return false
	_facing = _planar_direction(current_facing, _facing)
	if progress >= COMMIT_FRACTION:
		_committed = true
		return false
	return true


func can_strike(target_offset: Vector3) -> bool:
	var heading := _planar_direction(target_offset, _facing)
	return _facing.dot(heading) >= cos(HALF_ARC_RADIANS)


## A saída está em coordenadas globais. É uma velocidade solicitada, não
## teleporte: deve passar pelo movimento e pela colisão normais do inimigo.
func recovery_velocity(elapsed_after_strike: float, cooldown: float) -> Vector3:
	var weight := _recovery_weight(elapsed_after_strike, cooldown)
	var side := _facing.cross(Vector3.UP) * _side
	return (side - _facing * 0.25) * MAX_RECOVERY_SPEED * weight


func recovery_lean(elapsed_after_strike: float, cooldown: float) -> float:
	return _side * MAX_RECOVERY_LEAN * _recovery_weight(elapsed_after_strike, cooldown)


func _recovery_weight(elapsed: float, cooldown: float) -> float:
	# Primeiro recolhe o braço; depois desloca o peso, desacelerando antes
	# de voltar à perseguição. Zero nos extremos, inclusive saltos de frame.
	var p := elapsed / maxf(cooldown, EPSILON)
	if p <= 0.24 or p >= 0.86:
		return 0.0
	return sin(PI * inverse_lerp(0.24, 0.86, p))


static func _planar_direction(vector: Vector3, fallback: Vector3) -> Vector3:
	var planar := Vector3(vector.x, 0.0, vector.z)
	return planar.normalized() if planar.length_squared() > EPSILON else fallback
