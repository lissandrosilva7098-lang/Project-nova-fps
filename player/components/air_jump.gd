extends RefCounted
## Uma segunda pressão, não um pulo sustentado. Uma queda sem pulo inicial
## não concede a carga e cada aterrissagem física libera um novo ciclo.
enum Impulse { NONE, TAKEOFF, REBOOST }

var has_charge := false


func reset() -> void:
	has_charge = false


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
		return Impulse.REBOOST
	return Impulse.NONE
