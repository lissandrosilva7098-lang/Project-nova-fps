class_name DamageInfo
extends RefCounted
## Descrição de um golpe de dano.
##
## Criado por quem causa o dano (arma, inimigo, perigo do cenário) e entregue
## ao `HealthComponent` de quem o recebe. Fica separado da vida para que
## armas, habilidades e inimigos futuros acrescentem campos (tipo de dano,
## elemento, crítico) sem mudar quem apenas recebe dano.

## Quantidade de dano antes de qualquer redução.
var amount: float = 0.0
## Quem causou o dano (pode ser `null`, ex.: queda).
var source: Node = null
## Ponto do impacto, em coordenadas globais.
var hit_position: Vector3 = Vector3.ZERO
## Normal da superfície atingida.
var hit_normal: Vector3 = Vector3.UP


static func create(p_amount: float, p_source: Node = null, p_position: Vector3 = Vector3.ZERO) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = p_amount
	info.source = p_source
	info.hit_position = p_position
	return info
