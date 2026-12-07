extends Control
## Direção verdadeira do objetivo em relação à câmera (inclusive no veículo).
## Usa a mesma resolução de waypoint que o mapa; nunca bloqueia o toque.

const NAV := preload("res://missions/mission_navigation.gd")
const INK := Color("#0b0c0d")
const PAPER := Color("#f3f0eb")
const PALETTE := preload("res://ui/common/menu_palette.gd")
const UPDATE_SECONDS := 0.075

var _player: Player
var _time := 0.0
var _angle := 0.0
var _readout := ""
var _tracked: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	EventBus.player_spawned.connect(_bind_player)
	EventBus.player_despawned.connect(func() -> void: _bind_player(null))
	EventBus.mission_failed.connect(func(_id: StringName, _reason: String) -> void: _refresh_now())
	EventBus.mission_completed.connect(func(_id: StringName, _rewards: Dictionary) -> void: _refresh_now())
	EventBus.mission_objective_updated.connect(func(_id: StringName, _index: int, _text: String,
			_progress: int, _goal: int) -> void: _refresh_now())
	EventBus.game_state_changed.connect(func(_before: int, _after: int) -> void: _refresh_now())
	_bind_player(get_tree().get_first_node_in_group(&"player") as Node3D)


func _bind_player(node: Node3D) -> void:
	_player = node as Player
	_tracked = {}
	_refresh_now()


func _refresh_now() -> void:
	_time = 0.0
	set_process(true)
	_update()


func _process(delta: float) -> void:
	_time -= delta
	if _time <= 0.0:
		_time = UPDATE_SECONDS
		_update()


func _update() -> void:
	if not is_instance_valid(_player) or _player.is_dead() or GameManager.state != GameState.Id.GAMEPLAY:
		_tracked = {}
		set_process(false)
		hide()
		return
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		hide()
		return
	_tracked = NAV.current(_player)
	if _tracked.is_empty():
		set_process(false)
		hide()
		return
	var position: Vector3 = _tracked["position"]
	var offset := position - _player.global_position
	var facing := -camera.global_basis.z
	if absf(facing.y) > 0.99:
		facing = -_player.global_basis.z
	_angle = angle_to_waypoint(facing, offset)
	var meter := "%d m" % roundi(offset.length())
	if absf(offset.y) >= 3.0:
		meter += "  %s%d" % ["↑" if offset.y > 0.0 else "↓", roundi(absf(offset.y))]
	_readout = meter + "  ·  " + String(_tracked["action"]).to_upper()
	show()
	queue_redraw()


static func angle_to_waypoint(heading: Vector3, toward: Vector3) -> float:
	var front := Vector2(heading.x, heading.z).normalized()
	var goal := Vector2(toward.x, toward.z).normalized()
	if front.is_zero_approx() or goal.is_zero_approx():
		return 0.0
	return atan2(front.cross(goal), front.dot(goal))


func get_tracked_position() -> Vector3:
	return _tracked.get("position", Vector3.INF)


func get_distance_readout() -> String:
	return _readout if visible else ""


func _draw() -> void:
	if _readout.is_empty():
		return
	var font := get_theme_default_font()
	var text_width := font.get_string_size(_readout, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var edge := maxf(16.0, (size.x - text_width - 38.0) * 0.5)
	var origin := Vector2(edge + 10.0, 18.0)
	var end := Vector2(edge + text_width + 33.0, 30.0)
	var plate := PackedVector2Array([Vector2(edge - 3.0, 6.0), Vector2(end.x - 7.0, 6.0),
		Vector2(end.x, 13.0), Vector2(end.x, 29.0), Vector2(edge + 4.0, 29.0), Vector2(edge - 3.0, 22.0)])
	draw_colored_polygon(plate, Color(INK, 0.81))
	draw_polyline(PackedVector2Array([Vector2(edge - 3.0, 22.0), Vector2(edge - 3.0, 6.0),
		Vector2(edge + 12.0, 6.0)]), Color(PALETTE.accent(), 0.78), 1.3, true)
	var chevron := PackedVector2Array()
	for vertex: Vector2 in [Vector2(-5.3, 3.2), Vector2(0, -5.2), Vector2(5.3, 3.2)]:
		chevron.append(origin + vertex.rotated(_angle))
	draw_polyline(chevron, PALETTE.accent(), 2.1, true)
	draw_string(font, Vector2(edge + 24.0, 23.0), _readout, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER)
