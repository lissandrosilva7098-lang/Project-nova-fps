class_name EquipmentStats
extends RefCounted
## Atributos do NOVA e o efeito de cada um (ver docs/ESPECIFICACOES/inventario.md).
##
## Cada peça de equipamento soma pontos; o `Loadout` totaliza os pontos do que
## está equipado e devolve um MULTIPLICADOR por atributo (1,0 = neutro) em
## `get_stat_modifier(stat)`. A gameplay multiplica o valor base correspondente:
##
## | Atributo     | id           | Multiplica                         | Por ponto | Teto (50 pts) |
## |--------------|--------------|------------------------------------|-----------|---------------|
## | Resistência  | `resilience` | dano recebido                      | −0,3%     | −15%          |
## | Mobilidade   | `mobility`   | velocidade de movimento            | +0,2%     | +10%          |
## | Recuperação  | `recovery`   | ritmo de regeneração de vida       | +1%       | +50%          |
## | Foco         | `focus`      | tempo de recarga das habilidades   | −0,4%     | −20%          |
## | Força        | `strength`   | dano corpo a corpo (glaive/golpe)  | +0,4%     | +20%          |
##
## Os efeitos são pequenos de propósito: equipamento melhora, mas não decide o
## combate. Pontos acima de `MAX_TOTAL_POINTS` não têm efeito.

const RESILIENCE := &"resilience"
const MOBILITY := &"mobility"
const RECOVERY := &"recovery"
const FOCUS := &"focus"
const STRENGTH := &"strength"

## Ordem de exibição.
const ALL: Array[StringName] = [RESILIENCE, MOBILITY, RECOVERY, FOCUS, STRENGTH]

## Teto de pontos de um atributo somando todo o loadout.
const MAX_TOTAL_POINTS := 50
## Teto de pontos de um atributo em uma única peça.
const MAX_POINTS_PER_ITEM := 20
## Variação do multiplicador por ponto.
const EFFECT_PER_POINT := {
	RESILIENCE: -0.003,
	MOBILITY: 0.002,
	RECOVERY: 0.01,
	FOCUS: -0.004,
	STRENGTH: 0.004,
}

const DISPLAY_NAMES := {
	RESILIENCE: "Resistência",
	MOBILITY: "Mobilidade",
	RECOVERY: "Recuperação",
	FOCUS: "Foco",
	STRENGTH: "Força",
}

## O que o multiplicador altera (texto curto para a interface).
const EFFECT_TARGETS := {
	RESILIENCE: "dano recebido",
	MOBILITY: "velocidade de movimento",
	RECOVERY: "regeneração de vida",
	FOCUS: "recarga das habilidades",
	STRENGTH: "dano corpo a corpo",
}


static func is_valid_stat(stat: StringName) -> bool:
	return ALL.has(stat)


static func get_display_name(stat: StringName) -> String:
	return str(DISPLAY_NAMES.get(stat, String(stat)))


## Multiplicador do atributo para `points` pontos (1,0 = neutro).
static func modifier_for_points(stat: StringName, points: int) -> float:
	var per_point := float(EFFECT_PER_POINT.get(stat, 0.0))
	return 1.0 + per_point * float(clampi(points, 0, MAX_TOTAL_POINTS))


## Texto do efeito, ex.: "−4,5% dano recebido".
static func describe_effect(stat: StringName, points: int) -> String:
	var percent := (modifier_for_points(stat, points) - 1.0) * 100.0
	var sign_text := "+" if percent >= 0.0 else "−"
	var number := ("%.1f" % absf(percent)).replace(".", ",")
	return "%s%s%% %s" % [sign_text, number, str(EFFECT_TARGETS.get(stat, ""))]
