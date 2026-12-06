extends PanelContainer
## Uma única câmera de inspeção, isolada e renderizada só quando a seleção muda.

var _viewport: SubViewport
var _turntable: Node3D
var _camera: Camera3D
var _identified: StringName
var _status: Label
var _pending: WeaponDefinition
var _pending_item: ItemDefinition
var _scaled_bounds := AABB()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(Color(0.34, 0.52, 0.65, 0.55), true, 8.0, 4.0))
	var layers := Control.new()
	layers.custom_minimum_size = Vector2(0, 164)
	layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layers)
	var backdrop := InspectionGrid.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layers.add_child(backdrop)
	var view := SubViewportContainer.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.stretch_shrink = 2
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layers.add_child(view)
	_viewport = SubViewport.new()
	_viewport.world_3d = World3D.new()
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
	ambient.ambient_light_energy = 0.43
	studio.environment = ambient
	_viewport.add_child(studio)
	_add_light(Vector3(-40, -35, 6), Color(1.0, 0.94, 0.88), 1.16)
	_add_light(Vector3(-16, 145, 0), Color(0.79, 0.88, 1.0), 0.92)
	_add_light(Vector3(55, 40, 0), Color(0.86, 0.92, 1.0), 0.33)
	_status = LobbyStyle.label("01 / MODELO DE INSPEÇÃO", 12, LobbyStyle.MUTED, LobbyStyle.FONT_MEDIUM)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.position = Vector2(7, 6)
	layers.add_child(_status)
	_viewport.size_changed.connect(_redraw)
	show_weapon(_pending, _pending_item)


func show_weapon(weapon: WeaponDefinition, inspected_item: ItemDefinition = null) -> void:
	if not is_node_ready():
		_pending = weapon
		_pending_item = inspected_item
		return
	var id := weapon.id if weapon != null else (inspected_item.id if inspected_item != null else &"")
	if id == _identified and _turntable.get_child_count() > 0:
		return
	_identified = id
	_scaled_bounds = AABB()
	for prior: Node in _turntable.get_children():
		_turntable.remove_child(prior)
		prior.queue_free()
	var path := inspected_item.inspection_scene_path if inspected_item != null else ""
	if path.is_empty() and weapon != null:
		path = weapon.model_scene_path
	if weapon != null and weapon.id == WeaponDefinition.CRIMSON_KATANA_ID and path.is_empty():
		path = WeaponDefinition.CRIMSON_KATANA_MODEL
	if path.is_empty() or not ResourceLoader.exists(path, "PackedScene"):
		_status.text = "MODELO INDISPONÍVEL" if id != &"" else "SEM ARMA SELECIONADA"
		_redraw()
		return
	var packed := load(path) as PackedScene
	if packed == null:
		_status.text = "MODELO INDISPONÍVEL"
		_redraw()
		return
	var model_root := packed.instantiate()
	var model := model_root as Node3D
	if model == null:
		model_root.free()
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
		_status.text = "MODELO INDISPONÍVEL"
		_redraw()
		return
	model.position -= bounds.get_center()
	var unit := 1.48 / maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	_turntable.scale = Vector3.ONE * unit
	_camera.look_at_from_position(Vector3(3.1, 0.95, 1.0), Vector3.ZERO)
	# Hastes longas ficam na diagonal dentro do painel horizontal; o ajuste
	# usa o AABB rotacionado completo, sem decepar a ponta da arma.
	if bounds.size.y > maxf(bounds.size.x, bounds.size.z) * 1.6:
		_turntable.rotation_degrees.x = -56.0
	_scaled_bounds = _turntable.transform * AABB(-bounds.size * 0.5, bounds.size)
	_status.text = "01 / MODELO DE INSPEÇÃO"
	_redraw()


func _redraw() -> void:
	if _viewport != null and is_visible_in_tree() and _viewport.size.x > 1:
		_fit_camera()
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _fit_camera() -> void:
	if _scaled_bounds.size.length_squared() < 0.000001:
		return
	var to_axes := _camera.global_basis.inverse()
	var extent := Vector2.ZERO
	for i in 8:
		var corner := to_axes * _scaled_bounds.get_endpoint(i)
		extent = Vector2(maxf(extent.x, absf(corner.x)), maxf(extent.y, absf(corner.y)))
	var aspect := float(_viewport.size.x) / maxf(float(_viewport.size.y), 1.0)
	_camera.size = maxf(0.6, 2.58 * maxf(extent.y, extent.x / aspect))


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

