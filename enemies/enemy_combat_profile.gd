class_name EnemyCombatProfile
extends RefCounted
## Escala inimigos PvE na criação. Não altera recursos compartilhados, loot ou XP.
## Os golpes mantêm os avisos originais; um jogador pode esquivar ou bloquear.
const MAX_LEVEL := PlayerProgression.MAX_LEVEL


static func bounded_level(player_level: int) -> int:
	return clampi(player_level, 1, MAX_LEVEL)


static func health_factor(level: int) -> float:
	return 1.0 + 0.022 * float(bounded_level(level) - 1)


static func damage_factor(level: int) -> float:
	return 1.0 + 0.030 * float(bounded_level(level) - 1)


static func recovery_factor(level: int) -> float:
	return 1.0 - 0.012 * float(bounded_level(level) - 1)


static func experience(level: int) -> float:
	return float(bounded_level(level) - 1) / float(MAX_LEVEL - 1)


static func projectile_offset(distance: float, speed: float, velocity: Vector3, level: int) -> Vector3:
	var familiarity := experience(level)
	var flight := clampf(distance / maxf(speed, 0.1), 0.0, 0.52)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	return (horizontal * (flight + lerpf(0.12, 0.20, familiarity))).limit_length(lerpf(2.9, 4.0, familiarity))


static func field_offset(velocity: Vector3, level: int) -> Vector3:
	var familiarity := experience(level)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	# Um avanço curto, nunca suficiente para posicionar o campo debaixo de um alvo que muda de direção.
	return (horizontal * lerpf(0.0, 0.52, familiarity)).limit_length(2.6)
