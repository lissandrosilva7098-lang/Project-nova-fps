extends Control
## Three equipped weapon models in one small, isolated showroom viewport.
const MODEL_TOOLS := preload("res://ui/lobby/weapon_workbench_preview.gd")
const SLOT_Y := [0.93, 0.10, -0.73]
const SLOT_X := [0.18, -0.16, 0.18]
const MODEL_RATE := [0.20, 0.17, 0.23]

var _view: SubViewport
var _camera: Camera3D
var _racks: Array[Node3D] = []
var _keys: Array[StringName] = [&"", &"", &""]
var _time := 0.0
var _active := 0
var _pending := {}
var _tints: Array[Color] = [Color("#6c92a7"), Color("#6c92a7"), Color("#6c92a7")]


func _ready() -> void:
	custom_minimum_size = Vector2(280, 315)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var frame := SubViewportContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.stretch = true
	frame.stretch_shrink = 1
	add_child(frame)
	_view = SubViewport.new()
	_view.world_3d = World3D.new()
	_view.msaa_3d = Viewport.MSAA_2X
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	frame.add_child(_view)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.position = Vector3(0.0, 0.0, 5.0)
	_camera.near = 0.05
	_camera.far = 12.0
	_view.add_child(_camera)
	_camera.make_current()
	_view.size_changed.connect(_fit_camera)
	var world := WorldEnvironment.new()
	var ambient := Environment.new()
	ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color = Color("#b3c9ed")
	ambient.ambient_light_energy = 0.50
	world.environment = ambient
	_view.add_child(world)
	_light(Vector3(-38, -28, 0), Color("#fff4e4"), 1.60)
	_light(Vector3(23, 154, 0), Color("#92d8ff"), 1.05)
	_light(Vector3(23, 40, 0), Color("#dad9ff"), 0.65)
	for i in 3:
		var mount := Node3D.new()
		mount.name = "WeaponOrbit%d" % (i + 1)
		_view.add_child(mount)
		_racks.append(mount)
	resized.connect(queue_redraw)
	visibility_changed.connect(_update_visibility)
	_update_visibility()
	_fit_camera()
	for i: int in _pending:
		var parts: Array = _pending[i]
		set_equipped(i, parts[0], parts[1], parts[2])
	_pending.clear()


func set_equipped(index: int, weapon: WeaponDefinition, item: ItemDefinition, tint: Color) -> void:
	if _racks.is_empty():
		_pending[index] = [weapon, item, tint]
		return
	var key := item.id if item != null else &""
	if _keys[index] == key and _tints[index] == tint:
		return
	_keys[index] = key
	_tints[index] = tint
	var rack := _racks[index]
	rack.rotation = Vector3.ZERO
	rack.position = Vector3.ZERO
	for child: Node in rack.get_children():
		rack.remove_child(child)
		child.queue_free()
	var path := weapon.model_scene_path if weapon != null else ""
	if path.is_empty() and weapon != null and weapon.id == WeaponDefinition.CRIMSON_KATANA_ID:
		path = WeaponDefinition.CRIMSON_KATANA_MODEL
	if path.is_empty() and item != null:
		path = item.inspection_scene_path
	var scene := load(path) as PackedScene if not path.is_empty() and ResourceLoader.exists(path, "PackedScene") else null
	if scene != null:
		var model := scene.instantiate()
		if model is Node3D:
			model.process_mode = Node.PROCESS_MODE_DISABLED
			rack.add_child(model)
			var bounds := MODEL_TOOLS._bounds(model)
			if bounds.size.length_squared() > 0.000001:
				var holder := Node3D.new()
				rack.add_child(holder)
				model.reparent(holder, false)
				model.position -= bounds.get_center()
				var major := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
				holder.scale = Vector3.ONE * minf(2.30 / major, 0.67 / maxf(0.001, bounds.size.y))
				# Fusis apontam no eixo Z, lâminas verticais viram na diagonal.
				if bounds.size.y > maxf(bounds.size.x, bounds.size.z):
					holder.rotation_degrees.z = -72.0
					holder.scale = Vector3.ONE * (2.20 / major)
				elif bounds.size.z > bounds.size.x:
					holder.rotation_degrees.y = 84.0
			else:
				model.queue_free()
		else:
			model.free()
	_animate_models()
	queue_redraw()


func highlight(index: int) -> void:
	_active = index
	queue_redraw()


func _fit_camera() -> void:
	var aspect := float(_view.size.x) / maxf(1.0, _view.size.y)
	_camera.size = maxf(2.65, 2.68 / maxf(0.01, aspect))
	_camera.position.y = 0.10
	queue_redraw()


func _update_visibility() -> void:
	var visible_here := is_visible_in_tree()
	set_process(visible_here)
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if visible_here else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	_time += delta
	_animate_models()


func _animate_models() -> void:
	for i in _racks.size():
		var rack := _racks[i]
		rack.position = Vector3(SLOT_X[i], SLOT_Y[i] + sin(_time * 1.3 + i * 2.0) * 0.049, 0.0)
		rack.rotation = Vector3(-0.09, _time * MODEL_RATE[i] + 0.29 + 0.19 * (i - 1), 0.065 * (1 - i))


func _light(angles: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = tint
	light.light_energy = energy
	_view.add_child(light)


func _draw() -> void:
	var trim := Color("#487387")
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a121c"))
	var center := size * Vector2(0.50, 0.50)
	for i in 8:
		var band := 8 - i
		draw_circle(center, minf(size.x, size.y) * band * 0.073, Color(0.07, 0.17, 0.24, 0.25))
	for x in range(18, int(size.x), 22):
		draw_line(Vector2(x, 13), Vector2(x, size.y - 13), Color(trim, 0.13))
	for y in range(20, int(size.y), 22):
		draw_line(Vector2(12, y), Vector2(size.x - 12, y), Color(trim, 0.13))
	for i in 3:
		var y: float = size.y * (0.5 - ((SLOT_Y[i] - 0.1) / (_camera.size if _camera != null else 2.65)))
		var row_color := Color(_tints[i].lightened(0.15), 0.65 if i == _active else 0.23)
		var lx := 21.0 if i % 2 == 0 else 35.0
		draw_line(Vector2(lx, y), Vector2(size.x - lx, y), Color(row_color, 0.12))
		draw_line(Vector2(lx, y + 22), Vector2(lx + 10.0, y + 31), row_color, 1.4, true)
		draw_line(Vector2(lx + 10, y + 31), Vector2(lx + 54, y + 31), row_color, 1.4, true)
		draw_circle(Vector2(lx, y + 18), 2.0, row_color, true, -1.0, true)
		draw_circle(Vector2(size.x - lx, y), 2.0, row_color, true, -1.0, true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(trim, 0.65), false)
	draw_line(Vector2(0, 1), Vector2(28, 1), Color("#90d4e6"), 2.0)
	draw_line(Vector2(0, 1), Vector2(0, 14), Color("#90d4e6"), 2.0)
	draw_line(size - Vector2(0, 1), size - Vector2(28, 1), Color("#90d4e6"), 2.0)
