extends RefCounted
## Uma segunda pressão, não um pulo sustentado. Uma queda sem pulo inicial
## não concede a carga e cada aterrissagem física libera um novo ciclo.
enum Impulse { NONE, TAKEOFF, REBOOST, MANTLE }

var has_charge := false
var _used_reboost := false


func reset() -> void:
	has_charge = false
	_used_reboost = false


func sample(grounded: bool, requested: bool, allowed: bool) -> Impulse:
	if grounded:
		reset()
	if not requested or not allowed:
		return Impulse.NONE
	if grounded:
		has_charge = true
		return Impulse.TAKEOFF
	if has_charge:
		has_charge = false
		_used_reboost = true
		return Impulse.REBOOST
	# Sem nova velocidade vertical: só a tentativa de escalar na borda.
	return Impulse.MANTLE if _used_reboost else Impulse.NONE
