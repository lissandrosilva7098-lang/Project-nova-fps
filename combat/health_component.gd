class_name HealthComponent
extends Node
## Vida de qualquer entidade (jogador, inimigos, alvos).
##
## Componente filho: o dono é o nó pai. Ao entrar na árvore ele se registra
## no pai por meta, e quem causa dano encontra a vida com
## `HealthComponent.find_on(no)` sem conhecer o tipo do alvo.

## Emitido sempre que a vida muda (dano, cura, reinício).
signal health_changed(current: float, maximum: float)
## Emitido quando o dano é aplicado. `applied` é o quanto de fato foi tirado.
signal damaged(info: DamageInfo, applied: float)
## Emitido uma única vez quando a vida chega a zero.
signal died(info: DamageInfo)

const META_KEY := &"health_component"

@export_range(1.0, 10000.0, 1.0) var max_health: float = 100.0
## Enquanto verdadeiro, o dano é ignorado (ex.: instantes após reaparecer).
@export var invulnerable: bool = false

var damage_multiplier := 1.0
var current_health: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	current_health = max_health
	var owner_node := get_parent()
	if owner_node != null:
		owner_node.set_meta(META_KEY, self)


func _exit_tree() -> void:
	var owner_node := get_parent()
	if owner_node != null and owner_node.has_meta(META_KEY):
		owner_node.remove_meta(META_KEY)


## Devolve o componente de vida do nó, ou `null` se ele não tiver um.
static func find_on(node: Node) -> HealthComponent:
	if node == null or not is_instance_valid(node) or not node.has_meta(META_KEY):
		return null
	return node.get_meta(META_KEY) as HealthComponent


## Define a vida máxima e enche a vida (usado ao aplicar uma definição).
func setup(new_max_health: float) -> void:
	max_health = new_max_health
	revive()


## Aplica o dano e devolve o valor realmente retirado.
func apply_damage(info: DamageInfo) -> float:
	if is_dead or invulnerable or info == null or info.amount <= 0.0:
		return 0.0
	var applied := minf(info.amount * damage_multiplier, current_health)
	current_health -= applied
	damaged.emit(info, applied)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		is_dead = true
		died.emit(info)
	return applied


## Recupera vida (nunca acima do máximo). Não revive quem já morreu.
func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current_health = minf(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


## Volta à vida cheia e cancela o estado de morte.
func revive() -> void:
	is_dead = false
	current_health = max_health
	health_changed.emit(current_health, max_health)


## Fração da vida restante, de 0 a 1.
func get_fraction() -> float:
	if max_health <= 0.0:
		return 0.0
	return clampf(current_health / max_health, 0.0, 1.0)
