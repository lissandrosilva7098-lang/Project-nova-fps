class_name PlanetTravel
extends Node3D
## Installed at each flight pad. Travel always uses the same SceneManager
## as the rest of the game; no parallel player, profile or save system.

const PARAM_FLIGHT := &"planet_flight"
const INTERACTION_ID := &"ship_navigation"
const SHIP_MESH = preload("res://assets/models/hub/hub_ship.obj")
const SHIP_HULL = preload("res://world/hub/materials/hub_ship_hull.tres")
const SHIP_GLOW = preload("res://assets/models/hub/hub_ship_glow.obj")

const ORBITAL_AMBIENT := preload("res://assets/audio/music/orbital_kerr/space_ambient_excerpt.ogg")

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
var _warm_id: StringName
var _covered_viewport: Viewport
var _space_ship: Node3D
var _parked_body: StaticBody3D
var _hidden_hud: Array[CanvasLayer] = []
var _owns_cinematic := false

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
	_restore_world_rendering()
	_discard_warmup()
	GameManager.remove_back_handler(_cancel_panel)
	GameManager.remove_back_handler(_ignore_back)
	_end_flight_lock()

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
		_parked_body = StaticBody3D.new()
		_parked_body.name = "ParkedShipCollision"
		_parked_body.collision_layer = PhysicsLayers.WORLD
		_parked_body.collision_mask = 0
		# Keep the parked hull fixed while only the cinematic mesh moves.
		add_child(_parked_body)
		ParkedShipCollision.attach(_parked_body)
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
	var destinations := available_ports(_origin)
	_panel.configure(_origin, destinations)
	_panel.canceled.connect(_cancel_panel)
	_panel.confirmed.connect(_confirm_departure)
	_begin_flight_lock()
	GameManager.push_back_handler(_cancel_panel)
	add_child(_panel)

func _cancel_panel() -> void:
	_close_panel()
	if not _in_flight:
		_end_flight_lock()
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
	var launch := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	launch.tween_method(_launch_shot, 0.0, 0.38, 0.88)
	launch.tween_method(_launch_shot, 0.38, 1.0, 1.32)
	await launch.finished
	await _cross_space(port)
	if not is_inside_tree():
		return
	# O SceneManager consome a solicitação durante a transferência da cortina.
	_warm_id = &""
	SceneManager.flight_change_aborted.connect(_on_flight_aborted, CONNECT_ONE_SHOT)
	SceneManager.change_scene_in_flight(port.scene_id, {
		&"spawn_id": port.spawn_id,
		&"skip_arrival": true,
		PARAM_FLIGHT: port.id,
	}, _overlay)

func _on_flight_aborted() -> void:
	_restore_controls()
	_console.prompt_text = "Rota indisponível • tentar novamente"

func _launch_shot(t: float) -> void:
	var lift := smoothstep(0.0, 0.4, t)
	var surge := smoothstep(0.24, 1.0, t)
	var bank := sin(PI * surge) * 0.3
	var pose := _ship_home
	pose.origin = _ship_home * Vector3(7.0 * surge * surge, 4.0 * lift + 15.0 * surge, -32.0 * surge)
	pose.basis = _ship_home.basis * Basis.from_euler(Vector3(0.22 * surge, -0.28 * surge, -bank))
	_ship.global_transform = pose
	var angle := lerpf(0.72, 1.83, t)
	var from := _ship_home * Vector3(cos(angle) * 9.0, 3.6 + 4.5 * t, sin(angle) * 9.0)
	_camera.global_transform = _shot(from, pose.origin + Vector3.UP * 0.7)
	_camera.fov = lerpf(64.0, 78.0, surge)

func _cross_space(port: TravelPortDefinition) -> void:
	# Limited to the orbital shot. The existing music player and world music
	# stay untouched; deleting the flight pad also stops this local player.
	var orbital_audio := AudioStreamPlayer.new()
	orbital_audio.name = "OrbitalAmbient"
	orbital_audio.bus = AudioManager.BUS_MUSIC
	orbital_audio.stream = ORBITAL_AMBIENT
	orbital_audio.volume_db = -10.0
	add_child(orbital_audio)
	orbital_audio.play()
	var space := NovaStarmapView.new()
	space.cinematic = true
	space.active = port
	space.origin = _origin
	space.flight = 0.0
	space.use_mesh = DisplayServer.get_name() != "headless"
	_overlay.add_child(space)
	_overlay.move_child(space, 0)
	space.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hull_window: SubViewportContainer
	if space.use_mesh:
		hull_window = _make_space_ship()
		_overlay.move_child(hull_window, 1)
	space.modulate.a = 0.0
	if is_instance_valid(hull_window):
		hull_window.modulate.a = 0.0
	_set_caption("03   /   TRÂNSITO ORBITAL", "Trajetória para " + port.display_name)
	var tween := create_tween()
	var approach := [false]
	tween.tween_method(func(value: float) -> void:
		space.set_flight_progress(value)
		space.modulate.a = smoothstep(0.0, 0.12, value)
		if value >= 0.12 and _warm_id == &"":
			_cover_world_during_orbit(port.scene_id)
		if is_instance_valid(hull_window):
			# Passa perto da lente, inclina para a nova órbita e some junto
			# ao limbo antes do corte para a aproximação no solo.
			var bend := sin(PI * value)
			var path := Vector2(0.17 + value * 0.32, 0.76 - 0.28 * value - bend * 0.079)
			hull_window.position = space.size * path - hull_window.size * 0.5
			hull_window.modulate.a = smoothstep(0.02, 0.14, value) * (1.0 - smoothstep(0.88, 1.0, value))
			_space_ship.rotation = Vector3(-0.22 - value * 0.17, -0.98 + bend * 0.36, -0.40 * bend)
			_space_ship.scale = Vector3.ONE * lerpf(1.18, 0.29, smoothstep(0.06, 0.96, value))
		if value > 0.65 and not approach[0]:
			approach[0] = true
			_set_caption("04   /   APROXIMAÇÃO", port.region),
		0.0, 1.0, 3.65)
	await tween.finished
	if is_instance_valid(hull_window):
		# Do not render the now-invisible orbital ship subviewport during
		# heavier ground preparation and first-frame material setup.
		hull_window.queue_free()
		_space_ship = null
	space.begin_approach_hold()
	orbital_audio.queue_free()

func _make_space_ship() -> SubViewportContainer:
	var container := SubViewportContainer.new()
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.custom_minimum_size = Vector2(384, 224)
	container.size = container.custom_minimum_size
	container.stretch = true
	container.stretch_shrink = 2
	_overlay.add_child(container)
	var view := SubViewport.new()
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(view)
	_space_ship = Node3D.new()
	view.add_child(_space_ship)
	var hull := MeshInstance3D.new()
	hull.mesh = SHIP_MESH
	hull.material_override = SHIP_HULL
	_space_ship.add_child(hull)
	var glow := MeshInstance3D.new()
	glow.mesh = SHIP_GLOW
	glow.material_override = _metal(Color("#8bebff"), true)
	_space_ship.add_child(glow)
	# A distant orbital relay shares the isolated shot, never the playable world.
	var relay := preload("res://assets/thirdparty/viktor_space_stations/orbital_relay.glb").instantiate() as Node3D
	relay.name = "OrbitalRelayBackdrop"
	relay.position = Vector3(5.6, 1.25, -10.0)
	relay.rotation_degrees = Vector3(8.0, -33.0, 14.0)
	view.add_child(relay)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.position = Vector3(0.0, 6.8, 22.0)
	camera.fov = 37.0
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	var key := DirectionalLight3D.new()
	view.add_child(key)
	key.rotation_degrees = Vector3(-32.0, -37.0, 0.0)
	key.light_energy = 2.05
	var rim := DirectionalLight3D.new()
	view.add_child(rim)
	rim.rotation_degrees = Vector3(20.0, 132.0, 0.0)
	rim.light_color = Color("#85c8f4")
	rim.light_energy = 1.30
	return container

func _cover_world_during_orbit(scene_id: StringName) -> void:
	# O mapa já cobre o quadro inteiro. Só o viewport do mundo é suspenso;
	# o viewport próprio da nave orbital continua desenhando seu modelo.
	var viewport := get_viewport()
	if not viewport.disable_3d:
		_covered_viewport = viewport
		viewport.disable_3d = true
	_warm_id = scene_id
	SceneManager.warm_flight_scene(scene_id)


func _restore_world_rendering() -> void:
	if is_instance_valid(_covered_viewport):
		_covered_viewport.disable_3d = false
	_covered_viewport = null


func _discard_warmup() -> void:
	if _warm_id != &"":
		SceneManager.discard_flight_warmup(_warm_id)
		_warm_id = &""

func _on_scene_ready(scene_id: StringName) -> void:
	if scene_id != _origin.scene_id or SceneManager.get_scene_param(PARAM_FLIGHT, &"") != _origin.id:
		return
	_play_arrival()

func _play_arrival() -> void:
	if not is_inside_tree() or _in_flight or not is_instance_valid(_world.player):
		return
	_in_flight = true
	_begin_flight_lock()
	GameManager.push_back_handler(_ignore_back)
	_set_player_hidden(true)
	_show_ship_copy()
	var high := _ship_home
	high.origin = _ship_home * Vector3(-16.0, 16.0, -32.0)
	_ship.global_transform = high
	_setup_caption("05   /   POUSO", _origin.display_name + " • " + _origin.region)
	var view_from := _ship_home * Vector3(12.5, 7.3, 12.5)
	_set_camera(_shot(view_from, high.origin))
	var landing := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	landing.tween_method(_landing_shot, 0.0, 1.0, 2.35)
	await landing.finished
	_set_caption("06   /   DESEMBARQUE", "Controles liberados")
	var player_camera := _world.player.get_camera_rig().get_camera()
	var handoff := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	handoff.tween_property(_camera, ^"global_transform", player_camera.global_transform, 0.48)
	await handoff.finished
	_restore_controls()

func _landing_shot(t: float) -> void:
	var turn := (1.0 - t) * (1.0 - t)
	var pose := _ship_home
	pose.origin = _ship_home * Vector3(-16.0 * turn, 16.0 * turn, -32.0 * (1.0 - t))
	pose.basis = _ship_home.basis * Basis.from_euler(Vector3(-0.12 * turn, -0.38 * turn, 0.23 * sin(PI * t)))
	_ship.global_transform = pose
	var from := _ship_home * Vector3(12.5 + 2.0 * sin(PI * t), 4.2 + 3.1 * turn, 12.5 - 6.0 * t)
	_camera.global_transform = _shot(from, pose.origin + Vector3.UP)
	_camera.fov = lerpf(65.0, 58.0, smoothstep(0.08, 0.95, t))

func _restore_controls() -> void:
	_restore_world_rendering()
	_world.player.get_camera_rig().get_camera().make_current()
	if is_instance_valid(_camera):
		_camera.queue_free()
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_ship.global_transform = _ship_home
	_set_player_hidden(false)
	_show_parked_ship()
	_in_flight = false
	GameManager.remove_back_handler(_ignore_back)
	_end_flight_lock()
	InputService.clear_look_delta()

func _begin_flight_lock() -> void:
	_owns_cinematic = GameManager.begin_cinematic()
	for layer in get_tree().get_nodes_in_group(&"capture_ui"):
		if layer is CanvasLayer and _world.is_ancestor_of(layer) and layer.visible:
			_hidden_hud.append(layer)
			layer.hide()


func _end_flight_lock() -> void:
	for layer: CanvasLayer in _hidden_hud:
		if is_instance_valid(layer):
			layer.show()
	_hidden_hud.clear()
	if _owns_cinematic:
		_owns_cinematic = false
		GameManager.end_cinematic()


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
	_overlay.name = "OrbitalFlightCurtain"
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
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
