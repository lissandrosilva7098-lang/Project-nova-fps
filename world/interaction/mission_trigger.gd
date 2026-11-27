class_name MissionTrigger
extends Area3D
## Gatilho de área de missão: quando o jogador entra, emite
## `EventBus.area_reached(area_id)` (contrato da Fase 3).
##
## Também sabe se o jogador continua dentro (`is_player_inside()`), o que o
## `MissionRunner` usa para a defesa ("fique na área por N segundos") e para
## concluir um `reach_area` quando o jogador já estava lá ao objetivo começar.
## A forma (caixa, cilindro) é um `CollisionShape3D` filho, definido na cena.

signal player_entered(player: Node3D)
signal player_exited(player: Node3D)

const GROUP := &"mission_triggers"

@export var area_id: StringName = &""
## Desligado = continua sabendo quem está dentro, mas não emite `area_reached`.
@export var enabled: bool = true
## Emite `area_reached` só na primeira entrada.
@export var one_shot: bool = false

var _player: Node3D = null
var _fired: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = PhysicsLayers.TRIGGERS
	collision_mask = PhysicsLayers.PLAYER
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func is_player_inside() -> bool:
	return _player != null and is_instance_valid(_player) and _player.is_inside_tree()


func get_player_inside() -> Node3D:
	return _player if is_player_inside() else null


func has_fired() -> bool:
	return _fired


## Permite que um gatilho `one_shot` dispare de novo (ex.: missão reiniciada).
func rearm() -> void:
	_fired = false


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group(&"player"):
		return
	_player = body
	player_entered.emit(body)
	if not enabled or (one_shot and _fired):
		return
	_fired = true
	EventBus.area_reached.emit(area_id)


func _on_body_exited(body: Node3D) -> void:
	if body != _player:
		return
	_player = null
	player_exited.emit(body)
