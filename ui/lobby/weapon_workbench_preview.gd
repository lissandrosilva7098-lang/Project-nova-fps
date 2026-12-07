extends PanelContainer
## Uma única câmera de inspeção, isolada, renderizada apenas ao estabilizar uma nova seleção.

var _viewport: SubViewport
var _turntable: Node3D
var _camera: Camera3D
var _identified: StringName
var _shown_path := ""
var studio_mode := false
var studio_tint := Color.WHITE
var _status: Label
var _pending: WeaponDefinition
var _pending_item: ItemDefinition
var _scaled_bounds := AABB()
var _redraw_frames := 0


func _ready() -> void:
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if studio_mode:
		add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	else:
		add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(Color(0.34, 0.52, 0.65, 0.55), true, 8.0, 4.0))
	var layers := Control.new()
	layers.custom_minimum_size = Vector2(0, 290 if studio_mode else 164)
	layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layers)
	var backdrop: Control = StudioMark.new(studio_tint) if studio_mode else InspectionGrid.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layers.add_child(backdrop)
	var view := SubViewportContainer.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.stretch_shrink = 1 if studio_mode else 2
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layers.add_child(view)
	_viewport = SubViewport.new()
	_viewport.world_3d = World3D.new()
	if studio_mode:
		_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.add_child(_viewport)
	_turntable = Node3D.new()
	_turntable.name = "InspectionModelRoot"
	_viewport.add_child(_turntable)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.01
	_camera.far = 20.0
	_viewport.add_child(_camera)
	_camera.make_current()
	# Luz de catálogo equilibrada: a própria tinta identifica a arma.
	var studio := WorldEnvironment.new()
	var ambient := Environment.new()
	ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color = Color(0.73, 0.78, 0.83)
	ambient.ambient_light_energy = 0.63 if studio_mode else 0.43
	studio.environment = ambient
	_viewport.add_child(studio)
	_add_light(Vector3(-40, -35, 6), Color(1.0, 0.94, 0.88), 2.18 if studio_mode else 1.16)
	_add_light(Vector3(-16, 145, 0), Color(0.79, 0.88, 1.0), 1.50 if studio_mode else 0.92)
	_add_light(Vector3(55, 40, 0), Color(0.86, 0.92, 1.0), 0.33)
	_status = LobbyStyle.label("01 / MODELO DE INSPEÇÃO", 12, LobbyStyle.MUTED, LobbyStyle.FONT_MEDIUM)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.position = Vector2(7, 6)
	layers.add_child(_status)
	_status.visible = not studio_mode
	_viewport.size_changed.connect(_redraw)
	visibility_changed.connect(_redraw)
	show_weapon(_pending, _pending_item)


func show_weapon(weapon: WeaponDefinition, inspected_item: ItemDefinition = null) -> void:
	if not is_node_ready():
		_pending = weapon
		_pending_item = inspected_item
		return
	var id := weapon.id if weapon != null else (inspected_item.id if inspected_item != null else &"")
	var path := ""
	if studio_mode and weapon != null:
		path = weapon.model_scene_path
		if path.is_empty() and weapon.id == WeaponDefinition.CRIMSON_KATANA_ID:
			path = WeaponDefinition.CRIMSON_KATANA_MODEL
	if path.is_empty() and inspected_item != null:
		path = inspected_item.inspection_scene_path
	if path.is_empty() and weapon != null:
		path = weapon.model_scene_path
	if weapon != null and weapon.id == WeaponDefinition.CRIMSON_KATANA_ID and path.is_empty():
		path = WeaponDefinition.CRIMSON_KATANA_MODEL
	if id == _identified and path == _shown_path and _turntable.get_child_count() > 0:
		return
	_identified = id
	_shown_path = path
	_scaled_bounds = AABB()
	for prior: Node in _turntable.get_children():
		_turntable.remove_child(prior)
		prior.queue_free()
	if path.is_empty() or not ResourceLoader.exists(path, "PackedScene"):
		_status.show()
		_status.text = "MODELO INDISPONÍVEL" if id != &"" else "SEM ARMA SELECIONADA"
		_redraw()
		return
	var packed := load(path) as PackedScene
	if packed == null:
		_status.show()
		_status.text = "MODELO INDISPONÍVEL"
		_redraw()
		return
	var model_root := packed.instantiate()
	var model := model_root as Node3D
	if model == null:
		model_root.free()
		_status.show()
		_status.text = "MODELO INDISPONÍVEL"
		_redraw()
		return
	model.process_mode = Node.PROCESS_MODE_DISABLED
	_turntable.position = Vector3.ZERO
	_turntable.rotation = Vector3.ZERO
	_turntable.scale = Vector3.ONE
	_turntable.add_child(model)
	var bounds := _bounds(model)
	if bounds.size.length_squared() < 0.000001:
		_turntable.remove_child(model)
		model.queue_free()
		_status.show()
		_status.text = "MODELO INDISPONÍVEL"
		_redraw()
		return
	model.position -= bounds.get_center()
	var unit := 1.48 / maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	_turntable.scale = Vector3.ONE * unit
	_camera.look_at_from_position(Vector3(3.1, 0.72, 1.0) if studio_mode else Vector3(3.1, 0.95, 1.0), Vector3.ZERO)
	# Hastes longas ficam na diagonal dentro do painel horizontal; o ajuste
	# usa o AABB rotacionado completo, sem decepar a ponta da arma.
	if bounds.size.y > maxf(bounds.size.x, bounds.size.z) * 1.6:
		_turntable.rotation_degrees.x = -56.0
	_scaled_bounds = _turntable.transform * AABB(-bounds.size * 0.5, bounds.size)
	_status.text = "01 / MODELO DE INSPEÇÃO"
	_status.visible = not studio_mode
	_redraw()


func _redraw() -> void:
	if _viewport != null and is_visible_in_tree() and _viewport.size.x > 1:
		_fit_camera()
		# O servidor de render recebe enquadramento e malha em quadros
		# consecutivos na troca. Estabiliza a prévia antes de congelá-la.
		_redraw_frames = 4
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		set_process(true)


func _process(_delta: float) -> void:
	_redraw_frames -= 1
	if _redraw_frames <= 0 or not is_visible_in_tree():
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_process(false)


func _fit_camera() -> void:
	if _scaled_bounds.size.length_squared() < 0.000001:
		return
	var to_axes := _camera.global_basis.inverse()
	var extent := Vector2.ZERO
	for i in 8:
		var corner := to_axes * _scaled_bounds.get_endpoint(i)
		extent = Vector2(maxf(extent.x, absf(corner.x)), maxf(extent.y, absf(corner.y)))
	var aspect := float(_viewport.size.x) / maxf(float(_viewport.size.y), 1.0)
	_camera.size = maxf(0.6, (2.30 if studio_mode else 2.58) * maxf(extent.y, extent.x / aspect))


func _add_light(rotation_value: Vector3, tint: Color, energy: float) -> void:
	var direct := DirectionalLight3D.new()
	direct.rotation_degrees = rotation_value
	direct.light_color = tint
	direct.light_energy = energy
	_viewport.add_child(direct)


static func _bounds(model: Node3D) -> AABB:
	var found := false
	var aggregate := AABB()
	var nodes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		nodes.push_front(model)
	for node: Node in nodes:
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		# O render anterior pode usar uma camada exclusiva da câmera de gameplay.
		mesh.layers = 1
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var world_bounds := mesh.global_transform * mesh.get_aabb()
		aggregate = aggregate.merge(world_bounds) if found else world_bounds
		found = true
	return aggregate


class InspectionGrid extends Control:
	func _draw() -> void:
		var tint := Color(0.36, 0.62, 0.78, 0.14)
		var corner_tint := Color(0.46, 0.80, 0.95, 0.50)
		var inset := 7.0
		for column: int in range(22, roundi(size.x) - 12, 22):
			draw_line(Vector2(column, 14), Vector2(column, size.y - 8), tint)
		for row: int in range(22, roundi(size.y) - 7, 22):
			draw_line(Vector2(inset, row), Vector2(size.x - inset, row), tint)
		for flip_x in [-1.0, 1.0]:
			for flip_y in [-1.0, 1.0]:
				var point := Vector2(inset if flip_x > 0.0 else size.x - inset,
					inset if flip_y > 0.0 else size.y - inset)
				draw_line(point, point + Vector2(13.0 * flip_x, 0.0), corner_tint, 1.0)
				draw_line(point, point + Vector2(0.0, 8.0 * flip_y), corner_tint, 1.0)



class StudioMark extends Control:
	var tint := Color.WHITE

	func _init(accent: Color) -> void:
		tint = accent
		resized.connect(queue_redraw)

	func _draw() -> void:
		var center := size * Vector2(0.5, 0.52)
		var radius := minf(size.x, size.y)
		for scale_value: float in [0.27, 0.37, 0.46]:
			draw_arc(center, radius * scale_value, 0.0, TAU, 84, Color(tint, 0.18), 1.0, true)
		for i in 36:
			var ray := Vector2.from_angle(float(i) / 36.0 * TAU)
			var end := radius * 0.47 + (6.0 if i % 3 == 0 else 1.5)
			draw_line(center + ray * radius * 0.47, center + ray * end, Color(tint, 0.32), 1.0, true)
		draw_arc(center, radius * 0.48, 0.43, 1.05, 22, Color(tint, 0.70), 1.0, true)
		draw_arc(center, radius * 0.48, PI + 0.43, PI + 1.05, 22, Color(tint, 0.70), 1.0, true)
