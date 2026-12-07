class_name PlayerInteraction
extends Node
## Encontra o objeto interativo mais próximo à frente do jogador e o aciona.
##
## Contrato (docs/FASE3_PLANO.md §4): interativos são nós (normalmente `Area3D`)
## no grupo `interactable` com `interaction_id: StringName`, `prompt_text: String`,
## `kind: StringName`, `can_interact(by: Node) -> bool` e `interact(by: Node)`, que
## emite `EventBus.interacted`. A classe base `Interactable` fica em
## `world/interaction/` (mundo); aqui só se usa o grupo e os métodos (duck typing),
## então qualquer nó que siga o contrato funciona.
##
## A busca roda a cada `SCAN_INTERVAL_SECONDS` (não a cada quadro) e escolhe, entre
## os que estão a até `max_distance` e dentro do cone à frente, o mais próximo.
## `focus_changed` avisa o HUD e os controles de toque (aviso "Interagir" e botão).

## O alvo em foco mudou (`null` = nada por perto).
signal focus_changed(target: Node)
## O jogador acionou um interativo.
signal interacted(target: Node)

const GROUP := &"interactable"
const SCAN_INTERVAL_SECONDS := 0.1
## Altura do ponto de referência acima dos pés (peito do personagem).
const REFERENCE_HEIGHT := 1.0
## Abaixo desta distância o cone é ignorado (o objeto está "colado" no jogador).
const CLOSE_DISTANCE := 0.75
const DEFAULT_PROMPT := "Interagir"

## Alcance máximo, em metros.
@export var max_distance: float = 2.6
## Cosseno do meio-ângulo do cone à frente (0,4 ≈ 66°).
@export_range(-1.0, 1.0, 0.01) var min_facing_dot: float = 0.4

var _body: Node3D = null
var _focused: Node = null
var _focused_id: int = 0
var _scan_timer: float = 0.0
var _enabled: bool = true
var _exclusive_target: Node = null


## Seated travel should never interact with incidental terminals or loot.
func set_exclusive_target(target: Node) -> void:
	var previous_focus := _focused_id
	_exclusive_target = target
	refresh()
	# Boarding may keep the same node but changes “Pilotar” to “Desembarcar”.
	if _focused_id != 0 and _focused_id == previous_focus:
		focus_changed.emit(_focused)


## Liga ao corpo do jogador (posição e direção "à frente" = -Z do corpo).
func setup(body: Node3D) -> void:
	_body = body


func _physics_process(delta: float) -> void:
	_scan_timer -= delta
	if _scan_timer > 0.0:
		return
	_scan_timer = SCAN_INTERVAL_SECONDS
	refresh()


## Liga ou desliga a busca (morto, menus). Desligar tira o foco na hora.
func set_enabled(enabled: bool) -> void:
	_enabled = enabled
	if not enabled:
		_set_focus(null)


## Refaz a busca agora (também usado pelos testes).
func refresh() -> void:
	_set_focus(find_best_target() if _enabled else null)


## Interativo em foco (ou `null`).
func get_focused() -> Node:
	return _focused if is_instance_valid(_focused) else null


func has_focus() -> bool:
	return get_focused() != null


## Texto do aviso do alvo em foco (`prompt_text` do interativo, ou "Interagir").
func get_prompt_text() -> String:
	return prompt_text_of(get_focused())


static func prompt_text_of(target: Node) -> String:
	if target == null:
		return ""
	var text: Variant = target.get(&"prompt_text")
	if text is String and not (text as String).is_empty():
		return text
	return DEFAULT_PROMPT


## Aciona o alvo em foco. Devolve `false` se não houver nada (ou se ele recusar).
func interact() -> bool:
	refresh()
	var target := get_focused()
	if target == null or not _accepts(target):
		return false
	target.call(&"interact", _body)
	interacted.emit(target)
	# O objeto pode ter mudado de estado (ex.: terminal já usado): refaz o foco.
	refresh()
	return true


## O melhor alvo agora: o mais próximo dentro do alcance e do cone à frente.
func find_best_target() -> Node:
	if _body == null or not _body.is_inside_tree():
		return null
	if is_instance_valid(_exclusive_target):
		return _exclusive_target if _accepts(_exclusive_target) else null
	var origin := _body.global_position + Vector3.UP * REFERENCE_HEIGHT
	var forward := -_body.global_basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length_squared() > 0.0001 else Vector3.FORWARD
	var best: Node = null
	var best_distance := INF
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var spatial := node as Node3D
		if spatial == null or not spatial.is_visible_in_tree() or not _accepts(node):
			continue
		# Veículo próprio aceita embarque pelo lado ou por trás. Seu contrato
		# can_interact já exige distância, chão e visada física sem parede.
		var is_rover := node is ExplorationRover
		var to_target := spatial.global_position - (_body.global_position if is_rover else origin)
		var distance := to_target.length()
		if distance > max_distance or distance >= best_distance:
			continue
		if not is_rover and distance > CLOSE_DISTANCE:
			var flat := Vector3(to_target.x, 0.0, to_target.z)
			if flat.length_squared() > 0.0001 and forward.dot(flat.normalized()) < min_facing_dot:
				continue
		best = node
		best_distance = distance
	return best


func _accepts(target: Node) -> bool:
	if not target.has_method(&"interact"):
		return false
	if target.has_method(&"can_interact"):
		return bool(target.call(&"can_interact", _body))
	return true


func _set_focus(target: Node) -> void:
	# Compara por id de instância: um alvo liberado no meio do caminho também
	# conta como mudança (e o aviso some).
	var target_id := target.get_instance_id() if target != null else 0
	if target_id == _focused_id:
		return
	_focused = target
	_focused_id = target_id
	focus_changed.emit(target)
