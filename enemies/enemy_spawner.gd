class_name EnemySpawner
extends Marker3D
## Ponto que cria um inimigo e o recria depois que ele morre.
##
## Coloque como filho de um nó "Enemies" no mundo. O inimigo nasce na posição
## do marcador, como irmão dele. Serve para testes de combate repetíveis e,
## no futuro, para encontros com ondas e dificuldade variável.

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")

@export var enemy_id: StringName = &"crawler"
## Segundos entre a morte do inimigo e o novo surgimento (0 = não recria).
@export_range(0.0, 120.0, 0.5) var respawn_delay_seconds: float = 10.0
@export var spawn_on_ready: bool = true

var enemy: Enemy = null


func _ready() -> void:
	add_to_group(&"enemy_spawners")
	if spawn_on_ready:
		spawn.call_deferred()


## Cria o inimigo, se ainda não houver um vivo. Devolve o inimigo atual.
func spawn() -> Enemy:
	if enemy != null and is_instance_valid(enemy) and not enemy.is_dead():
		return enemy
	if not is_inside_tree():
		return null
	var instance := ENEMY_SCENE.instantiate() as Enemy
	instance.enemy_id = enemy_id
	instance.position = position
	get_parent().add_child(instance)
	instance.died.connect(_on_enemy_died)
	enemy = instance
	return instance


func _on_enemy_died(_dead_enemy: Enemy) -> void:
	if respawn_delay_seconds <= 0.0:
		return
	get_tree().create_timer(respawn_delay_seconds).timeout.connect(spawn)
