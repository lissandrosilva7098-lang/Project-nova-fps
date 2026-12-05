class_name PlanetTravel
extends Node3D
## Installed at each flight pad. Travel always uses the same SceneManager
## as the rest of the game; no parallel player, profile or save system.

const PARAM_FLIGHT := &"planet_flight"
const INTERACTION_ID := &"ship_navigation"
const SHIP_MESH = preload("res://assets/models/hub/hub_ship.obj")
const SHIP_HULL = preload("res://world/hub/materials/hub_ship_hull.tres")
const SHIP_GLOW = preload("res://assets/models/hub/hub_ship_glow.obj")

var _world: WorldRoot
var _origin: TravelPortDefinition
var _console: Interactable
var _panel: NovaNavigationPanel
var _ship: Node3D
var _ship_home: Transform3D
var _original: MeshInstance3D
var _original_glow: MeshInstance3D
var _camera: Camera3D
var _overlay: CanvasLayer
var _label: Label
var _in_flight := false

static func install(world: WorldRoot, pad: Transform3D, port_id: StringName,
		parked: MeshInstance3D = null, glow: MeshInstance3D = null) -> PlanetTravel:
	var port := DataRegistry.get_definition(TravelPortDefinition.CATEGORY, port_id) as TravelPortDefinition
	if port == null:
		return null
	var travel := PlanetTravel.new()
	travel.name = "FlightPad"
	travel._world = world
	travel._origin = port
	travel._original = parked
	travel._original_glow = glow
	world.add_child(travel)
	travel.global_transform = pad
	travel._build_pad()
	return travel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.scene_change_finished.connect(_on_scene_ready)

func _exit_tree() -> void:
	GameManager.remove_back_handler(_cancel_panel)
	GameManager.remove_back_handler(_ignore_back)

func _build_pad() -> void:
	_ship = Node3D.new()
	_ship.name = "FlightShip"
	add_child(_ship)
	_ship_home = global_transform
	var hull := MeshInstance3D.new()
	hull.mesh = SHIP_MESH
	hull.material_override = _original.material_override if _original != null else SHIP_HULL
	_ship.add_child(hull)
	var glow := MeshInstance3D.new()
	glow.mesh = SHIP_GLOW
	glow.material_override = _original_glow.material_override if _original_glow != null else _metal(Color("#76d7ee"), true)
	_ship.add_child(glow)
	_ship.visible = _original == null
	if _original == null:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		_ship.add_child(body)
		body.position.y = 1.19
		var collision := CollisionShape3D.new()
		collision.shape = BoxShape3D.new()
		(collision.shape as BoxShape3D).size = Vector3(5.6, 2.4, 11.0)
		body.add_child(collision)
	_console = Interactable.new()
	_console.name = "NavigationConsole"
	_console.interaction_id = INTERACTION_ID
	_console.prompt_text = "Abrir navegação da nave"
	_console.kind = Interactable.KIND_TERMINAL
	_console.position = Vector3(4.15, 0.85, 0.0)
	add_child(_console)
	var area := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.8
	area.shape = shape
	_console.add_child(area)
	var stem := MeshInstance3D.new()
	var chassis := BoxMesh.new()
	chassis.size = Vector3(0.25, 1.05, 0.28)
	stem.mesh = chassis
	stem.position.y = -0.4
	stem.material_override = _metal(Color("#1d3141"), false)
	_console.add_child(stem)
	var display := MeshInstance3D.new()
	var surface := BoxMesh.new()
	surface.size = Vector3(0.65, 0.13, 0.51)
	display.mesh = surface
	display.rotation.z = -0.22
	display.material_override = _metal(_origin.tint, true)
	_console.add_child(display)
	var sign := Label3D.new()
	sign.text = "NAVEGAÇÃO"
	sign.font_size = 36
	sign.pixel_size = 0.006
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.no_depth_test = false
	sign.modulate = _origin.tint
	sign.position.y = 0.7
	_console.add_child(sign)
	_console.interaction_performed.connect(_open_navigation)

static func available_ports(origin: TravelPortDefinition) -> Array[TravelPortDefinition]:
	var destinations: Array[TravelPortDefinition] = []
	for definition: GameDefinition in DataRegistry.get_all(TravelPortDefinition.CATEGORY):
		var port := definition as TravelPortDefinition
		if port == null or port.scene_id == origin.scene_id:
			continue
		var scene := DataRegistry.get_definition(SceneDefinition.CATEGORY, port.scene_id) as SceneDefinition
		if scene != null and scene.kind == SceneDefinition.Kind.WORLD and ResourceLoader.exists(scene.scene_path):
			destinations.append(port)
	return destinations

func _open_navigation(by: Node) -> void:
	if by != _world.player or GameManager.state != GameState.Id.GAMEPLAY or _in_flight or _panel != null:
		return
	_panel = NovaNavigationPanel.new()
	_panel.configure(_origin, available_ports(_origin))
	_panel.canceled.connect(_cancel_panel)
	_panel.confirmed.connect(_confirm_departure)
	GameManager.set_paused(true)
	GameManager.push_back_handler(_cancel_panel)
	add_child(_panel)

func _cancel_panel() -> void:
	_close_panel()
	if not _in_flight and GameManager.state == GameState.Id.PAUSED:
		GameManager.set_paused(false)
	InputService.clear_look_delta()

func _close_panel() -> void:
	GameManager.remove_back_handler(_cancel_panel)
	if is_instance_valid(_panel):
		_panel.hide()
		_panel.queue_free()
	_panel = null

func _confirm_departure(port: TravelPortDefinition) -> void:
	if _in_flight or not available_ports(_origin).has(port) or SceneManager.is_changing_scene():
		return
	_in_flight = true
	_close_panel()
	GameManager.push_back_handler(_ignore_back)
	GameManager.save_progress()
	_set_player_hidden(true)
	_show_ship_copy()
	_setup_caption("01   /   EMBARQUE", "Acesso liberado • tripulação a bordo")
	var player_camera := _world.player.get_camera_rig().get_camera()
	var boarding_point := _ship_home * Vector3(5.6, 2.4, 5.0)
	var hatch := _ship_home * Vector3(0.0, 1.35, -2.0)
	_set_camera(player_camera.global_transform)
	var board := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	board.tween_property(_camera, ^"global_transform", _shot(boarding_point, hatch), 0.95)
	await board.finished
	_set_caption("02   /   DECOLAGEM", "Rota orbital confirmada")
	var launch := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var fly := _ship_home
	fly.origin += _ship_home.basis * Vector3(0.0, 14.0, -18.0)
	launch.tween_property(_ship, ^"global_transform", fly, 1.16)
	launch.tween_property(_camera, ^"global_transform", _shot(_ship_home * Vector3(8, 7, 13), fly.origin), 1.16)
	await launch.finished
	await _cross_space(port)
	if not is_inside_tree():
		return
	GameManager.remove_back_handler(_ignore_back)
	EventBus.scene_change_started.connect(_handoff_scene, CONNECT_ONE_SHOT)
	SceneManager.change_scene(port.scene_id, {
		&"spawn_id": port.spawn_id,
		&"skip_arrival": true,
		PARAM_FLIGHT: port.id,
	})

func _cross_space(port: TravelPortDefinition) -> void:
	var space := NovaStarmapView.new()
	space.cinematic = true
	space.active = port
	space.origin = _origin
	space.flight = 0.0
	_overlay.add_child(space)
	_overlay.move_child(space, 0)
	space.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_set_caption("03   /   TRÂNSITO ORBITAL", "Trajetória para " + port.display_name)
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void:
		space.flight = value
		space.queue_redraw(), 0.0, 1.0, 1.75)
	await tween.finished
	_set_caption("04   /   APROXIMAÇÃO", port.region)

func _handoff_scene(_scene_id: StringName) -> void:
	# The normal transition presenter now covers the screen.
	if is_instance_valid(_overlay):
		_overlay.layer = 2

func _on_scene_ready(scene_id: StringName) -> void:
	if scene_id != _origin.scene_id or SceneManager.get_scene_param(PARAM_FLIGHT, &"") != _origin.id:
		return
	_play_arrival.call_deferred()

func _play_arrival() -> void:
	if not is_inside_tree() or _in_flight or not is_instance_valid(_world.player):
		return
	_in_flight = true
	GameManager.set_paused(true)
	GameManager.push_back_handler(_ignore_back)
	_set_player_hidden(true)
	_show_ship_copy()
	var high := _ship_home
	high.origin += _ship_home.basis * Vector3(0.0, 14.0, -22.0)
	_ship.global_transform = high
	_setup_caption("05   /   POUSO", _origin.display_name + " • " + _origin.region)
	var view_from := _ship_home * Vector3(9.0, 5.0, 12.0)
	_set_camera(_shot(view_from, high.origin))
	var landing := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	landing.tween_property(_ship, ^"global_transform", _ship_home, 1.42)
	landing.tween_property(_camera, ^"global_transform", _shot(view_from, _ship_home.origin + Vector3.UP), 1.42)
	await landing.finished
	_set_caption("06   /   DESEMBARQUE", "Controles liberados")
	var player_camera := _world.player.get_camera_rig().get_camera()
	var handoff := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	handoff.tween_property(_camera, ^"global_transform", player_camera.global_transform, 0.48)
	await handoff.finished
	player_camera.make_current()
	_camera.queue_free()
	_overlay.queue_free()
	_set_player_hidden(false)
	_show_parked_ship()
	_in_flight = false
	GameManager.remove_back_handler(_ignore_back)
	if GameManager.state == GameState.Id.PAUSED:
		GameManager.set_paused(false)
	InputService.clear_look_delta()

func _input(event: InputEvent) -> void:
	if _in_flight and (event.is_pressed() or event is InputEventMouseMotion or event is InputEventScreenDrag):
		get_viewport().set_input_as_handled()
	if _panel != null and (event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(InputActions.OPTIONS)):
		get_viewport().set_input_as_handled()
		_cancel_panel()

func _ignore_back() -> void:
	# Deliberately consume Back without unpausing during the flight.
	return

func _set_player_hidden(hidden: bool) -> void:
	if is_instance_valid(_world.player):
		_world.player.visible = not hidden

func _show_ship_copy() -> void:
	_ship.visible = true
	if is_instance_valid(_original):
		_original.visible = false
	if is_instance_valid(_original_glow):
		_original_glow.visible = false

func _show_parked_ship() -> void:
	if is_instance_valid(_original):
		_ship.hide()
		_original.show()
	if is_instance_valid(_original_glow):
		_original_glow.show()

func _setup_caption(title: String, subtitle: String) -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 90
	add_child(_overlay)
	var margin := MarginContainer.new()
	_overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_top = -113.0
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_color", Color("#c9fbf3"))
	_label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.95))
	_label.add_theme_constant_override(&"shadow_offset_x", 2)
	_label.add_theme_constant_override(&"shadow_offset_y", 2)
	margin.add_child(_label)
	_set_caption(title, subtitle)

func _set_caption(title: String, subtitle: String) -> void:
	_label.text = "NOVA // " + title + "\n" + subtitle

func _set_camera(transform_value: Transform3D) -> void:
	_camera = Camera3D.new()
	_camera.fov = 67.0
	_camera.far = 850.0
	add_child(_camera)
	_camera.global_transform = transform_value
	_camera.make_current()

static func _shot(from: Vector3, target: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, from).looking_at(target, Vector3.UP)

static func _metal(color: Color, glowing: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.42
	material.roughness = 0.5
	material.emission_enabled = glowing
	material.emission = color
	return material
