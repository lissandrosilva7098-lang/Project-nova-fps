class_name EnemySpawner
extends Marker3D
## Ponto que cria um inimigo e o recria depois que ele morre.
##
## Coloque como filho de um nó "Enemies" no mundo. O inimigo nasce na posição
## do marcador, como irmão dele. Serve para testes de combate repetíveis e,
## no futuro, para encontros com ondas e dificuldade variável.

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const ZenithRoutes := preload("res://world/arena/zenith_enemy_routes.gd")
# The arena's current enemies all use the shared radius 0.45 m capsule.
# Fill the actual 1.8 m body volume before admitting a spawn spot.
const ARENA_CLEARANCE_RADIUS := 0.47
const ARENA_CLEARANCE_HEIGHT := 1.83
const SPAWN_PROBES: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0),
	Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, -1),
	Vector2(1, -1), Vector2(-1, 1)]

@export var enemy_id: StringName = &"crawler"
## Segundos entre a morte do inimigo e o novo surgimento (0 = não recria).
@export_range(0.0, 120.0, 0.5) var respawn_delay_seconds: float = 10.0
@export var spawn_on_ready: bool = true

var enemy: Enemy = null
var _spawn_retry_queued := false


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
	var spawn_position := global_position
	if ZenithRoutes.locate(self) != null:
		spawn_position = _find_zenith_spawn()
		if spawn_position == Vector3.INF:
			# Another actor (or a new obstacle) may be occupying the marker.
			# Retry instead of birthing another enemy inside that volume.
			if not _spawn_retry_queued:
				_spawn_retry_queued = true
				get_tree().create_timer(0.6, false).timeout.connect(_retry_spawn)
			return null
	var instance := ENEMY_SCENE.instantiate() as Enemy
	instance.enemy_id = enemy_id
	instance.position = (get_parent() as Node3D).to_local(spawn_position)
	get_parent().add_child(instance)
	instance.died.connect(_on_enemy_died)
	enemy = instance
	return instance


func _retry_spawn() -> void:
	_spawn_retry_queued = false
	spawn()


func _find_zenith_spawn() -> Vector3:
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = ARENA_CLEARANCE_RADIUS
	capsule.height = ARENA_CLEARANCE_HEIGHT
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = capsule
	clearance.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER | PhysicsLayers.ENEMIES
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = PhysicsLayers.WORLD
	for offset: Vector2 in SPAWN_PROBES:
		var origin := global_position + Vector3(offset.x, 0.0, offset.y) * 1.15
		ray.from = origin + Vector3.UP * 0.68
		ray.to = origin - Vector3.UP * 1.45
		var support := space.intersect_ray(ray)
		if support.is_empty() or (support["normal"] as Vector3).y < 0.75:
			continue
		var feet: Vector3 = support["position"] + Vector3.UP * 0.04
		clearance.transform.origin = feet + Vector3.UP * (ARENA_CLEARANCE_HEIGHT * 0.5)
		if space.intersect_shape(clearance, 1).is_empty():
			return feet
	return Vector3.INF


func _on_enemy_died(_dead_enemy: Enemy) -> void:
	if respawn_delay_seconds <= 0.0:
		return
	get_tree().create_timer(respawn_delay_seconds).timeout.connect(spawn)
