class_name Interactable
extends Area3D
## Base de todo objeto interativo do mundo (terminal, NPC, dispositivo, coletável).
##
## Contrato da Fase 3 (`docs/FASE3_PLANO.md` §4): `Area3D` no grupo `interactable`,
## com `interaction_id`, `prompt_text`, `kind`, `can_interact(by)` e `interact(by)`,
## que emite `EventBus.interacted(interaction_id, kind)`. Quem procura o objeto mais
## próximo, mostra o aviso "Interagir" e chama `interact()` pela ação `interact`
## é o jogador/HUD (gameplay); este nó não conhece a entrada.
##
## Ativação por proximidade (opcional, `proximity_activation_seconds > 0`): o objeto
## também se aciona sozinho quando o jogador fica perto por esse tempo. Funciona com
## qualquer controle (toque, teclado, controle) e é o que deixa os terminais do
## assalto jogáveis antes da integração do botão "Interagir".
##
## Subclasses mudam a aparência sobrescrevendo os ganchos `_on_*`.

## Depois de uma interação aceita (antes do sinal global).
signal interaction_performed(by: Node)
## `can_interact` mudou por habilitar/desabilitar ou por uso único.
signal availability_changed(available: bool)
## Progresso da ativação por proximidade (0..1; volta a 0 quando o jogador sai).
signal hold_progress_changed(ratio: float)

const GROUP := &"interactable"
const KIND_TERMINAL := &"terminal"
const KIND_NPC := &"npc"
const KIND_DEVICE := &"device"
const KIND_PICKUP := &"pickup"
## Velocidade com que o progresso por proximidade se esvazia fora da área (x tempo cheio).
const HOLD_DECAY_FACTOR := 2.0

## Id estável enviado no `EventBus.interacted` (missões escutam por ele).
@export var interaction_id: StringName = &""
## Texto do aviso no HUD (ex.: "Sobrecarregar terminal").
@export var prompt_text: String = "Interagir"
## `terminal`, `npc`, `device` ou `pickup`.
@export var kind: StringName = KIND_DEVICE
## Desabilitado = não aceita interação (ex.: terminal antes do objetivo dele).
@export var enabled: bool = true:
	set = set_enabled
## Só aceita uma interação.
@export var single_use: bool = false
## Segundos perto do objeto para acioná-lo sozinho (0 = só por `interact()`).
@export_range(0.0, 30.0, 0.1) var proximity_activation_seconds: float = 0.0

var _used: bool = false
var _nearby_player: Node3D = null
var _hold_elapsed: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = PhysicsLayers.INTERACTABLES
	collision_mask = PhysicsLayers.PLAYER
	monitorable = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_on_availability_changed(is_available())


func _physics_process(delta: float) -> void:
	if proximity_activation_seconds <= 0.0:
		return
	var player := _nearby_player
	if player != null and is_instance_valid(player) and _is_alive(player) and can_interact(player):
		_set_hold(_hold_elapsed + delta)
		if _hold_elapsed >= proximity_activation_seconds:
			interact(player)
	elif _hold_elapsed > 0.0:
		_set_hold(maxf(0.0, _hold_elapsed - delta * HOLD_DECAY_FACTOR))


## Verdadeiro quando `by` pode interagir agora.
func can_interact(_by: Node) -> bool:
	return is_available()


## Aceita a interação (se puder) e emite `EventBus.interacted`.
func interact(by: Node) -> void:
	if not can_interact(by):
		return
	if single_use:
		_used = true
	_set_hold(0.0)
	_on_interacted(by)
	interaction_performed.emit(by)
	EventBus.interacted.emit(interaction_id, kind)
	if single_use:
		_notify_availability()


func set_enabled(value: bool) -> void:
	if enabled == value:
		return
	enabled = value
	if not value:
		_hold_elapsed = 0.0
	if is_node_ready():
		_notify_availability()


## Habilitado e não gasto (uso único).
func is_available() -> bool:
	return enabled and not (single_use and _used)


func was_used() -> bool:
	return _used


func is_player_nearby() -> bool:
	return _nearby_player != null and is_instance_valid(_nearby_player)


## Progresso da ativação por proximidade (0..1; 0 quando não há ativação por proximidade).
func get_hold_ratio() -> float:
	if proximity_activation_seconds <= 0.0:
		return 0.0
	return clampf(_hold_elapsed / proximity_activation_seconds, 0.0, 1.0)


# --- Ganchos das subclasses ------------------------------------------------------

func _on_interacted(_by: Node) -> void:
	pass


func _on_availability_changed(_available: bool) -> void:
	pass


func _on_hold_progress(_ratio: float) -> void:
	pass


func _on_player_proximity(_is_near: bool) -> void:
	pass


# --- Interno -----------------------------------------------------------------------

func _set_hold(value: float) -> void:
	var previous := get_hold_ratio()
	_hold_elapsed = value
	var ratio := get_hold_ratio()
	if not is_equal_approx(previous, ratio):
		_on_hold_progress(ratio)
		hold_progress_changed.emit(ratio)


func _notify_availability() -> void:
	var available := is_available()
	_on_availability_changed(available)
	availability_changed.emit(available)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(&"player"):
		_nearby_player = body
		_on_player_proximity(true)


func _on_body_exited(body: Node3D) -> void:
	if body == _nearby_player:
		_nearby_player = null
		_on_player_proximity(false)


static func _is_alive(node: Node) -> bool:
	var health := HealthComponent.find_on(node)
	return health == null or not health.is_dead
