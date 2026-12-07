extends RefCounted
## Caminhos da Arena Zênite. A malha é compartilhada; só a rota em uso é
## mantida por criatura. Outros mundos continuam usando o desvio procedural.

const WORLD_SCENE := "res://world/arena/nova_arena.tscn"
const NAVIGATION_MESH := preload("res://world/arena/zenith_enemy_navigation.tres")
const _REGION_META := &"_zenith_enemy_region"
const _REGION_LAYER := 1 << 4
const REPLAN_SECONDS := 0.39
const WAYPOINT_RADIUS := 0.24

var _region: NavigationRegion3D
var _points := PackedVector3Array()
var _step := 0
var _timer := 0.0
var _new_goal := Vector3.INF


static func locate(from: Node) -> Node3D:
	var ancestor := from
	while ancestor != null:
		if ancestor.scene_file_path == WORLD_SCENE:
			return ancestor as Node3D
		ancestor = ancestor.get_parent()
	return null


func bind(arena: Node3D) -> void:
	if arena == null:
		return
	if arena.has_meta(_REGION_META):
		_region = arena.get_meta(_REGION_META) as NavigationRegion3D
		return
	_region = NavigationRegion3D.new()
	_region.name = "ZenithEnemyNavigation"
	_region.navigation_mesh = NAVIGATION_MESH
	_region.navigation_layers = _REGION_LAYER
	_region.use_edge_connections = false
	arena.set_meta(_REGION_META, _region)
	arena.add_child.call_deferred(_region)


func heading(body: CharacterBody3D, goal: Vector3, delta: float) -> Vector3:
	# INFINITY distingue a ausência de malha de um ator que já chegou ao fim.
	if not is_instance_valid(_region) or not _region.is_inside_tree():
		return Vector3.INF
	var map := _region.get_navigation_map()
	if not map.is_valid() or NavigationServer3D.map_get_iteration_id(map) == 0:
		return Vector3.INF
	_timer -= delta
	if _timer <= 0.0 or _new_goal.distance_squared_to(goal) > 4.0:
		_new_goal = goal
		_timer = REPLAN_SECONDS
		_points = NavigationServer3D.map_get_path(map, body.global_position, goal, true, _REGION_LAYER)
		_step = 0
	if _points.is_empty():
		return Vector3.INF
	while _step < _points.size() - 1:
		if _planar_distance_squared(body.global_position, _points[_step]) > WAYPOINT_RADIUS * WAYPOINT_RADIUS:
			break
		_step += 1
	var offset := _points[_step] - body.global_position
	offset.y = 0.0
	return offset.normalized() if offset.length_squared() > 0.035 else Vector3.ZERO


static func _planar_distance_squared(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length_squared()
