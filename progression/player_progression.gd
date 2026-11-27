class_name PlayerProgression
extends RefCounted
## Experiência e nível do jogador (1 a 20).
##
## O jogador evolui jogando: xp vem de inimigos derrotados e de missões
## concluídas. Não há xp por login, energia ou limite diário.
##
## Curva (xp para ir do nível N ao N+1):
##   xp_to_next_level(N) = 150 + 60·(N−1) + 6·(N−1)²
## Ex.: 1→2 = 150 · 5→6 = 486 · 10→11 = 1.176 · 19→20 = 3.174.
## Total para o nível 20: 25.764 xp (tabela em docs/ESPECIFICACOES/progressao.md).
##
## O save guarda só `total_xp`; o nível é derivado dele, então nível e xp
## nunca ficam incoerentes. No nível máximo a xp continua somando (total de
## carreira), mas o nível não passa de `MAX_LEVEL`.

signal xp_gained(amount: int, total: int)
## Emitido uma vez por nível ganho, em ordem (ganhar 2 níveis = 2 sinais).
signal level_up(new_level: int)

const MIN_LEVEL := 1
const MAX_LEVEL := 20
const CURVE_BASE := 150
const CURVE_LINEAR := 60
const CURVE_QUADRATIC := 6
## Maior quantidade aceita numa única concessão (protege contra dados errados).
const MAX_XP_PER_GRANT := 1000000

var _total_xp: int = 0
var _level: int = MIN_LEVEL


## xp necessária para ir de `level` a `level + 1` (0 no nível máximo).
static func xp_to_next_level(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	var step := maxi(level, MIN_LEVEL) - 1
	return CURVE_BASE + CURVE_LINEAR * step + CURVE_QUADRATIC * step * step


## xp total acumulada para ALCANÇAR `level` (nível 1 = 0).
static func total_xp_for_level(level: int) -> int:
	var total := 0
	for current in range(MIN_LEVEL, clampi(level, MIN_LEVEL, MAX_LEVEL)):
		total += xp_to_next_level(current)
	return total


static func level_for_total_xp(total_xp: int) -> int:
	var level := MIN_LEVEL
	var remaining := maxi(total_xp, 0)
	while level < MAX_LEVEL:
		var needed := xp_to_next_level(level)
		if remaining < needed:
			break
		remaining -= needed
		level += 1
	return level


## Soma xp. Devolve quantos níveis foram ganhos.
func add_xp(amount: int) -> int:
	var granted := clampi(amount, 0, MAX_XP_PER_GRANT)
	if granted <= 0:
		return 0
	_total_xp += granted
	xp_gained.emit(granted, _total_xp)
	var new_level := level_for_total_xp(_total_xp)
	var gained := new_level - _level
	while _level < new_level:
		_level += 1
		level_up.emit(_level)
	return gained


func get_level() -> int:
	return _level


func get_total_xp() -> int:
	return _total_xp


func is_max_level() -> bool:
	return _level >= MAX_LEVEL


## xp acumulada dentro do nível atual (0 no nível máximo).
func get_xp_into_level() -> int:
	if is_max_level():
		return 0
	return _total_xp - total_xp_for_level(_level)


## xp que falta no total do nível atual (0 no nível máximo).
func get_xp_needed_for_next_level() -> int:
	return xp_to_next_level(_level)


## Progresso no nível atual, de 0 a 1 (1 no nível máximo).
func get_level_progress() -> float:
	var needed := get_xp_needed_for_next_level()
	if needed <= 0:
		return 1.0
	return clampf(float(get_xp_into_level()) / float(needed), 0.0, 1.0)


## Define a xp total sem emitir sinais (carregar save).
func set_total_xp(total_xp: int) -> void:
	_total_xp = maxi(total_xp, 0)
	_level = level_for_total_xp(_total_xp)


func reset() -> void:
	set_total_xp(0)
