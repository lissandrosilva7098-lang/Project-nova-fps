class_name FramePacing
extends RefCounted
## Cálculos do teto de quadros por segundo.
##
## O FPS que o jogador vê é o MENOR entre: o limite escolhido nas opções, a
## taxa de atualização da tela (com sincronização vertical ligada) e o que o
## aparelho aguenta. Este módulo explica as duas primeiras partes; a terceira
## é medida pelo painel de desempenho.
##
## Em monitor externo ligado a um celular, a taxa de atualização costuma ser a
## do monitor (muitas vezes 60 Hz), não a da tela do aparelho.

## Valor que significa "sem limite" em `GRAPHICS_FPS_LIMIT`.
const UNLIMITED := 0


## Taxa de atualização da tela atual, em Hz. 0 quando o sistema não informa.
static func get_display_refresh_rate() -> float:
	var screen := DisplayServer.window_get_current_screen()
	var rate := DisplayServer.screen_get_refresh_rate(screen)
	return maxf(rate, 0.0)


## Teto efetivo em quadros por segundo; 0 significa "sem teto conhecido".
static func get_effective_cap(limit: int, refresh_rate: float, vsync: bool) -> float:
	var cap := 0.0
	if limit > UNLIMITED:
		cap = float(limit)
	if vsync and refresh_rate > 0.0:
		cap = refresh_rate if cap <= 0.0 else minf(cap, refresh_rate)
	return cap


## Verdadeiro se um limite pode ser alcançado nesta tela (com a sincronização
## vertical ligada, limites acima da taxa da tela não adicionam nada).
static func is_limit_reachable(limit: int, refresh_rate: float, vsync: bool) -> bool:
	if limit <= UNLIMITED or not vsync or refresh_rate <= 0.0:
		return true
	return float(limit) <= refresh_rate + 1.0


## Texto curto do limite configurado: "60", "120" ou "livre".
static func describe_limit(limit: int) -> String:
	return "livre" if limit <= UNLIMITED else str(limit)


## Frase explicando o que está limitando os quadros, para o painel de desempenho.
static func explain(limit: int, refresh_rate: float, vsync: bool) -> String:
	var cap := get_effective_cap(limit, refresh_rate, vsync)
	if cap <= 0.0:
		return "sem teto (só o aparelho limita)"
	if vsync and refresh_rate > 0.0 and (limit <= UNLIMITED or float(limit) > refresh_rate + 1.0):
		return "teto %d pela tela (%d Hz)" % [roundi(cap), roundi(refresh_rate)]
	return "teto %d pelo limite das opções" % roundi(cap)
