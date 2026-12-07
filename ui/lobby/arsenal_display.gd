extends Control
## Three equipped weapon models in one small, isolated showroom viewport.
const MODEL_TOOLS := preload("res://ui/lobby/weapon_workbench_preview.gd")
# Palco sem caixas: arma selecionada em primeiro plano, as outras em meia-lua.
const FORMATION := [Vector3(-0.36, -0.02, 0.52), Vector3(1.09, 1.23, -0.30), Vector3(1.04, -1.24, -0.24)]
const FORMATION_SCALE := [1.62, 0.80, 0.79]
const FACE_ANGLES := [0.48, -0.14, 0.18]

var _view: SubViewport
var _camera: Camera3D
var _racks: Array[Node3D] = []
var _keys: Array[StringName] = [&"", &"", &""]
var _time := 0.0
var _active := 0
var _pending := {}
var _tints: Array[Color] = [Color("#6c92a7"), Color("#6c92a7"), Color("#6c92a7")]


func _ready() -> void:
	custom_minimum_size = Vector2(320, 410)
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
	_camera.position = Vector3(0.0, 0.0, 6.0)
	_camera.near = 0.05
	_camera.far = 12.0
	_view.add_child(_camera)
	_camera.make_current()
	_view.size_changed.connect(_fit_camera)
	var world := WorldEnvironment.new()
	var ambient := Environment.new()
	ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color = Color("#d7d9ea")
	ambient.ambient_light_energy = 0.71
	world.environment = ambient
	_view.add_child(world)
	_light(Vector3(-36, -28, 0), Color("#fff0d5"), 2.10)
	_light(Vector3(13, 154, 0), Color("#a4c6ff"), 1.55)
	_light(Vector3(28, 40, 0), Color("#f7ebff"), 0.70)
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
	_animate_models()
	queue_redraw()


func _fit_camera() -> void:
	var aspect := float(_view.size.x) / maxf(1.0, _view.size.y)
	_camera.size = maxf(3.83, 4.94 / maxf(0.01, aspect))
	_camera.position.y = 0.0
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
		var role := posmod(i - _active, _racks.size())
		var motion := _time * (0.75 + 0.1 * i)
		rack.position = FORMATION[role] + Vector3(0, sin(motion + i * 1.3) * 0.065, 0)
		rack.scale = Vector3.ONE * float(FORMATION_SCALE[role])
		# Volta lenta em torno do próprio centro de massa, mais flutuação vertical.
		rack.rotation = Vector3(-0.10 + cos(motion) * 0.05,
			-0.26 + _time * (0.19 + 0.025 * i) + sin(motion * 0.43 + i) * 0.10, float(FACE_ANGLES[role]) + sin(motion) * 0.035)


func _light(angles: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = tint
	light.light_energy = energy
	_view.add_child(light)


func _draw() -> void:
	var ink := Color(0.95, 0.91, 0.82, 0.22)
	var center := size * Vector2(0.48, 0.49)
	var radius := minf(size.x, size.y)
	# Medalhão NOVA original, fino e discreto; sem retícula sobre as armas.
	for f: float in [0.155, 0.271, 0.362, 0.435]:
		draw_arc(center, radius * f, 0, TAU, 100, Color(ink, ink.a * 0.62), 1.0, true)
	for index in 60:
		var angle := TAU * float(index) / 60.0
		var ray := Vector2.from_angle(angle)
		var r := radius * 0.435
		draw_line(center + ray * r, center + ray * (r - (8.0 if index % 5 == 0 else 3.0)), ink, 1.0, true)
	draw_arc(center, radius * 0.392, 0.28, 2.32, 55, Color(ink, 0.30), 1.0, true)
	draw_arc(center, radius * 0.392, 3.43, 5.46, 55, Color(ink, 0.30), 1.0, true)
	for i in 10:
		var t := float(i) / 9.0
		draw_circle(center + Vector2((t - 0.5) * radius * 1.16, radius * 0.46),
			1.2 if i % 3 == 0 else 0.75, Color(ink, 0.30), true, -1.0, true)
