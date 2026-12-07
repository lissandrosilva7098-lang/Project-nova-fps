extends Control
## Three equipped weapon models in one small, isolated showroom viewport.
const MODEL_TOOLS := preload("res://ui/lobby/weapon_workbench_preview.gd")
# A coluna permanece em ordem Primária / Secundária / Pesada ao inspecionar.
const RACK_Y := [1.22, 0.0, -1.22]
const SLOT_TAGS := ["01   PRIMÁRIA", "02   SECUNDÁRIA", "03   PESADA"]

var _view: SubViewport
var _camera: Camera3D
var _racks: Array[Node3D] = []
var _keys: Array[StringName] = [&"", &"", &""]
var _paths := PackedStringArray(["", "", ""])
var _rarity_tints: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE]
var _time := 0.0
var _active := 0
var _pending := {}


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
	ambient.ambient_light_color = Color("#e5e2df")
	ambient.ambient_light_energy = 0.56
	# Luz refletida dos metais: um único estúdio procedural para as três armas.
	var studio := ProceduralSkyMaterial.new()
	studio.sky_top_color = Color("#a29c92")
	studio.sky_horizon_color = Color("#514f4c")
	studio.ground_horizon_color = Color("#4a4947")
	studio.ground_bottom_color = Color("#252424")
	studio.sun_angle_max = 18.0
	var dome := Sky.new()
	dome.sky_material = studio
	dome.radiance_size = Sky.RADIANCE_SIZE_64
	dome.process_mode = Sky.PROCESS_MODE_QUALITY
	ambient.sky = dome
	ambient.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment = ambient
	_view.add_child(world)
	_light(Vector3(-42, -32, 0), Color("#fff0d9"), 2.28)
	_light(Vector3(-12, 155, 0), Color("#d2dceb"), 1.65)
	_light(Vector3(34, 50, 0), Color("#eee9e2"), 0.72)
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
	var path := weapon.model_scene_path if weapon != null else ""
	if path.is_empty() and weapon != null and weapon.id == WeaponDefinition.CRIMSON_KATANA_ID:
		path = WeaponDefinition.CRIMSON_KATANA_MODEL
	if path.is_empty() and item != null:
		path = item.inspection_scene_path
	if _rarity_tints[index] != tint:
		_rarity_tints[index] = tint
		queue_redraw()
	# A mesma arma pode adotar outro modelo sem mudar id, raridade ou slot.
	if _keys[index] == key and _paths[index] == path:
		return
	_keys[index] = key
	_paths[index] = path
	var rack := _racks[index]
	rack.rotation = Vector3.ZERO
	rack.position = Vector3.ZERO
	for child: Node in rack.get_children():
		rack.remove_child(child)
		child.queue_free()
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
				holder.scale = Vector3.ONE * minf(3.16 / major, 0.95 / maxf(0.001, bounds.size.y))
				# Fusis apontam no eixo Z, lâminas verticais viram na diagonal.
				if bounds.size.y > maxf(bounds.size.x, bounds.size.z):
					holder.rotation_degrees.z = -72.0
					holder.scale = Vector3.ONE * (3.07 / major)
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
	_camera.size = maxf(3.91, 4.00 / maxf(0.01, aspect))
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
		var motion := _time * (0.68 + 0.1 * i)
		var highlight_scale := 1.09 if i == _active else 1.0
		rack.position = Vector3(0, RACK_Y[i] + sin(motion + i * 1.3) * 0.038, 0.23 if i == _active else 0.0)
		rack.scale = Vector3.ONE * highlight_scale
		rack.rotation = Vector3(-0.10 + cos(motion) * 0.035,
			-0.26 + _time * (0.13 + 0.025 * i) + sin(motion * 0.43 + i) * 0.08, 0.07 + sin(motion) * 0.025)


func _light(angles: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = tint
	light.light_energy = energy
	_view.add_child(light)


func _draw() -> void:
	var center := Vector2(size.x * 0.50, size.y * 0.50)
	var radius := minf(size.x, size.y)
	var rail := Color(0.87, 0.86, 0.82, 0.17)
	var bronze := Color("#e3c998")
	var matte := Color("#d2d0cc")
	var h := _camera.size if _camera != null else 3.91
	var face := LobbyStyle.FONT_MEDIUM
	# Gravura orbital única, atrás da coluna inteira. Não há caixas por arma.
	for f: float in [0.236, 0.357, 0.458]:
		draw_arc(center, radius * f, 0.0, TAU, 104, Color(rail, 0.29 if f == 0.458 else 0.15), 1.0, true)
	for i in 48:
		var ray := Vector2.from_angle(TAU * float(i) / 48.0)
		var tick := 8.0 if i % 4 == 0 else 2.7
		draw_line(center + ray * radius * 0.46, center + ray * (radius * 0.46 + tick), rail, 1.0, true)
	draw_arc(center, radius * 0.475, 0.18, 0.61, 32, Color(bronze, 0.46), 1.0, true)
	draw_arc(center, radius * 0.475, 3.30, 3.76, 32, Color(bronze, 0.37), 1.0, true)
	var left := maxf(6.0, size.x * 0.072)
	var right := size.x - left
	var leader := minf(78.0, size.x * 0.14)
	for i in RACK_Y.size():
		var y: float = size.y * (0.5 - float(RACK_Y[i]) / h)
		var active := i == _active
		var tint := bronze if active else matte
		var dot := _rarity_tints[i].lightened(0.35)
		draw_line(Vector2(left + 9, y), Vector2(left + leader, y), Color(tint, 0.50 if active else 0.26), 1.0, true)
		draw_circle(Vector2(left, y), 2.8 if active else 2.1, Color(dot, 0.88), true, -1.0, true)
		draw_string(face, Vector2(left, y - 12), SLOT_TAGS[i], HORIZONTAL_ALIGNMENT_LEFT,
			-1, 10, Color(tint, 0.94 if active else 0.73))
		draw_line(Vector2(right - 15, y), Vector2(right, y), Color(tint, 0.49 if active else 0.25), 1.0, true)
		draw_line(Vector2(right, y - 3), Vector2(right, y + 3), rail, 1.0, true)
		if _keys[i].is_empty():
			var empty := "SEM ARMA EQUIPADA"
			var text_size := face.get_string_size(empty, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			draw_string(face, Vector2(center.x - text_size.x * 0.5, y + 5), empty, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(matte, 0.85))
