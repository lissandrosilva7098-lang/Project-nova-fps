extends RefCounted
## Um único gesto por pressão de Y. Tempo de simulação medido em segundos, não em quadros.

enum Result { NONE, TAP, HOLD }
const HOLD_SECONDS := 0.33

var _pressed := false
var _held := false
var _elapsed := 0.0


func press() -> void:
	if not _pressed:
		_pressed = true
		_held = false
		_elapsed = 0.0


func advance(delta: float) -> Result:
	if not _pressed or _held:
		return Result.NONE
	_elapsed += maxf(delta, 0.0)
	if _elapsed + 0.00001 < HOLD_SECONDS:
		return Result.NONE
	_held = true
	return Result.HOLD


func release() -> Result:
	var result := Result.TAP if _pressed and not _held else Result.NONE
	reset()
	return result


func reset() -> void:
	_pressed = false
	_held = false
	_elapsed = 0.0
