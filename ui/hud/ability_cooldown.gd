class_name AbilityCooldown
extends RefCounted
## Estado de exibição de um espaço de habilidade (HUD e botões de toque).
##
## Véu e gravidade projetam diretamente os respectivos relógios do jogador.
## Para outros espaços, mantém o contrato genérico de sinais e definições.
##
## Espaço sem habilidade (nenhuma definição com aquele `slot` e nenhum sinal
## recebido) = "vazio": desenhado desabilitado.

const VeilTimeline = preload("res://player/components/veil_timeline.gd")
const CATEGORY := &"ability"
## Nomes das propriedades lidas na definição.
const PROP_COOLDOWN := &"cooldown_seconds"
const PROP_SLOT := &"slot"
const PROP_ICON := &"icon_path"

var slot: int = 1
var ability_id: StringName = &""
var icon: Texture2D = null
## Duração total da recarga atual (0 = desconhecida até o `ability_ready`).
var total_seconds: float = 0.0:
	get:
		return _timeline.phase_total if _reads_timeline() else total_seconds
var remaining_seconds: float = 0.0:
	get:
		return _timeline.seconds_left if _reads_timeline() else remaining_seconds
var cooling_down: bool = false:
	get:
		return _timeline.phase == VeilTimeline.Phase.RECHARGING if _reads_timeline() else cooling_down
var _timeline: VeilTimeline = null
var _timeline_id: StringName = &""


func bind_veil(timeline: VeilTimeline) -> void:
	if slot == 1:
		_bind_authoritative(timeline, &"veil")


func bind_gravity(timeline: VeilTimeline) -> void:
	if slot == 2:
		_bind_authoritative(timeline, &"gravity_well")


func _bind_authoritative(timeline: VeilTimeline, id: StringName) -> void:
	var was_bound := _timeline != null
	_timeline = timeline
	_timeline_id = id
	if _timeline != null:
		_adopt(DataRegistry.get_definition(CATEGORY, id))
		ability_id = id
	elif was_bound:
		on_ready(id)


func _reads_timeline() -> bool:
	return _timeline != null and ability_id == _timeline_id


func is_active() -> bool:
	return _reads_timeline() and _timeline.phase == VeilTimeline.Phase.ACTIVE


func is_timing() -> bool:
	return is_active() or cooling_down


func _init(p_slot: int = 1) -> void:
	slot = p_slot
	_adopt(definition_for_slot(slot))


## Habilidade definida para o espaço (ou `null`).
func is_empty() -> bool:
	return ability_id == &""


## Recebe `ability_used`: atualiza somente o estado genérico sem fonte própria.
func on_used(used_id: StringName) -> void:
	if _timeline != null and used_id == _timeline_id:
		_adopt(DataRegistry.get_definition(CATEGORY, used_id))
		ability_id = used_id
		return
	if used_id != ability_id:
		_adopt(DataRegistry.get_definition(CATEGORY, used_id))
		ability_id = used_id
	var definition := DataRegistry.get_definition(CATEGORY, used_id)
	var duration: Variant = definition.get(PROP_COOLDOWN) if definition != null else null
	total_seconds = float(duration) if duration is float or duration is int else 0.0
	remaining_seconds = total_seconds
	cooling_down = true


## Começa uma recarga de duração conhecida (usado por quem já sabe o tempo).
func start(seconds: float) -> void:
	total_seconds = maxf(seconds, 0.0)
	remaining_seconds = total_seconds
	cooling_down = true


## Recebe `ability_ready`: pronta de novo.
func on_ready(ready_id: StringName) -> void:
	if ability_id == &"":
		ability_id = ready_id
		_adopt(DataRegistry.get_definition(CATEGORY, ready_id))
	cooling_down = false
	remaining_seconds = 0.0
	if _timeline != null and ready_id != _timeline_id and ready_id == ability_id:
		_adopt(DataRegistry.get_definition(CATEGORY, _timeline_id))
		ability_id = _timeline_id


func advance(delta: float) -> void:
	if not _reads_timeline() and cooling_down and total_seconds > 0.0:
		remaining_seconds = maxf(remaining_seconds - delta, 0.0)


## Fração que ainda falta da recarga (1 = acabou de usar, 0 = pronta). Com duração
## desconhecida fica em 1 até o `ability_ready`.
func get_remaining_fraction() -> float:
	if not is_timing():
		return 0.0
	if total_seconds <= 0.0:
		return 1.0
	return clampf(remaining_seconds / total_seconds, 0.0, 1.0)


## Texto da contagem (segundos inteiros que faltam) ou vazio.
func get_countdown_text() -> String:
	if not is_timing() or total_seconds <= 0.0 or remaining_seconds <= 0.0:
		return ""
	return "%d" % ceili(remaining_seconds)


func _adopt(definition: Resource) -> void:
	if definition == null:
		return
	var id_value: Variant = definition.get(&"id")
	if id_value != null:
		ability_id = StringName(str(id_value))
	var path: Variant = definition.get(PROP_ICON)
	if path is String and not (path as String).is_empty() and ResourceLoader.exists(path):
		icon = load(path) as Texture2D


## Primeira definição de habilidade com `slot` igual ao pedido (ou `null`).
static func definition_for_slot(wanted_slot: int) -> Resource:
	for definition: GameDefinition in DataRegistry.get_all(CATEGORY):
		var value: Variant = definition.get(PROP_SLOT)
		if value is int and int(value) == wanted_slot:
			return definition
	return null
