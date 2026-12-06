extends RefCounted
## Single physics-driven gameplay clock. HUDs only read this state.
enum Phase { READY, ACTIVE, RECHARGING }

var phase: Phase = Phase.READY
var seconds_left: float = 0.0
var phase_total: float = 0.0
var _recharge_seconds: float = 0.0


func activate(duration: float, recharge: float) -> bool:
	if phase != Phase.READY or duration <= 0.0:
		return false
	_recharge_seconds = maxf(recharge, 0.0)
	_set_phase(Phase.ACTIVE, duration)
	return true


func end_effect() -> void:
	if phase == Phase.ACTIVE:
		_start_recharge()


func advance(delta: float) -> void:
	var budget := maxf(delta, 0.0)
	# Carry the remainder across the phase boundary. A large tick must not
	# lengthen either phase, and recharge never runs in parallel with the effect.
	while phase != Phase.READY and budget + 0.0000001 >= seconds_left:
		budget = maxf(budget - seconds_left, 0.0)
		if phase == Phase.ACTIVE:
			_start_recharge()
		else:
			_set_phase(Phase.READY, 0.0)
	if phase != Phase.READY:
		seconds_left = maxf(seconds_left - budget, 0.0)


func _start_recharge() -> void:
	if _recharge_seconds > 0.0:
		_set_phase(Phase.RECHARGING, _recharge_seconds)
	else:
		_set_phase(Phase.READY, 0.0)


func _set_phase(value: Phase, duration: float) -> void:
	phase = value
	seconds_left = duration
	phase_total = duration
