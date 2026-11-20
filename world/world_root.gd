class_name WorldRoot
extends Node3D
## Raiz de toda cena de mundo jogável.
##
## Responsabilidades:
## - criar o jogador no `SpawnPoint` pedido pela troca de cena (parâmetro
##   `spawn_id`), ou no ponto padrão;
## - anunciar `player_spawned` / `player_despawned` no `EventBus`, para que
##   HUD, inimigos e missões reajam sem se conhecerem.
##
## Não contém regras de gameplay. Mundos novos herdam desta classe ou a usam
## diretamente como script da cena raiz.

const _TAG := "WorldRoot"

## Cena do personagem criada ao entrar no mundo.
@export var player_scene: PackedScene
## Local onde o jogador é adicionado (padrão: esta raiz).
@export var player_parent: NodePath = ^"."

var player: Player = null


func _ready() -> void:
	_spawn_player()


func _exit_tree() -> void:
	if player != null:
		player = null
		EventBus.player_despawned.emit()


func _spawn_player() -> void:
	if player_scene == null:
		Log.error(_TAG, "player_scene não definido em %s." % name)
		return
	var spawn := _find_spawn_point(SceneManager.get_scene_param(&"spawn_id", &""))
	var instance := player_scene.instantiate() as Player
	if instance == null:
		Log.error(_TAG, "player_scene não é um Player.")
		return
	var parent := get_node(player_parent)
	parent.add_child(instance)
	if spawn != null:
		instance.place_at_spawn(spawn.global_transform)
	else:
		Log.warn(_TAG, "Mundo sem SpawnPoint; jogador criado na origem.")
	player = instance
	EventBus.player_spawned.emit(player)


func _find_spawn_point(requested_id: StringName) -> SpawnPoint:
	var fallback: SpawnPoint = null
	for node: Node in get_tree().get_nodes_in_group(&"spawn_points"):
		var candidate := node as SpawnPoint
		if candidate == null or not is_ancestor_of(candidate):
			continue
		if requested_id != &"" and candidate.spawn_id == requested_id:
			return candidate
		if fallback == null or candidate.is_default:
			fallback = candidate
	return fallback
