extends Node3D
## Doca central com ramais habitáveis. A subida ao mirante muda a linha de visão
## e o combate, sem trocar de cena ou usar plataforma invisível.
const Kit := preload("res://world/missions/kenney_lookout/lookout_kit.gd")
const Furnishing := preload("res://world/missions/kenney_lookout/lookout_furnishing.gd")
const SPACE := preload("res://world/missions/orbital/orbital_stars.gdshader")
const ELEVATED := 1.75
const CYAN := Color("#83d8f2")
const AMBER := Color("#ffc58a")
const HULL := Color("#262c39")
const FIRE := Color("#db5d56")
const GLASS := Color(0.20, 0.40, 0.53, 0.15)

var kit := Kit.new()
var dock: Node3D
var sleep: Node3D
var cargo: Node3D
var command: Node3D
var flight: Node3D
var _mat: Dictionary = {}
var _physics: Dictionary = {}
var _lock: AnimatableBody3D
var _lamp_mask: MeshInstance3D


func build() -> void:
	_sky()
	dock = _group("Doca_Central")
	sleep = _group("Ala_Camarotes")
	cargo = _group("Hangar_de_Inspecao")
	command = _group("Ponte_de_Vigilia")
	flight = _group("Cabine_de_Extracao")
	_bay(dock, Rect2(-11, -9, 22, 18), 0.0, 6.5, 0, {
		&"back": [Vector2(-5.8, 5.8)], &"front": [],
		&"left": [Vector2(-3, 3)], &"right": [Vector2(-3, 3)],
	})
	_bay(sleep, Rect2(-25, -6, 14, 12), 0.0, 4.7, 1, {
		&"back": [], &"front": [], &"left": [],
	})
	_bay(cargo, Rect2(11, -7, 16, 14), 0.0, 5.1, 2, {
		&"back": [], &"front": [], &"right": [],
	})
	_bay(command, Rect2(-5.8, -22, 11.6, 13), ELEVATED, 6.5, 3, {
		&"back": [Vector2(-2.8, 2.8)], &"left": [], &"right": [],
	})
	_bay(flight, Rect2(-6.2, -32, 12.4, 10), ELEVATED, 5.9, 4, {
		&"back": [], &"left": [], &"right": [],
	})
	for side: float in [-1.0, 1.0]:
		project_box(flight, Vector3(side * 6.0, 3.9, -22), Vector3(0.4, 4.3, 0.35), "hull", true)
	_landing()
	_gate_bridge()
	_panel_hatch(command, -22.0, ELEVATED)
	_panel_branch(dock, -11.0, false)
	_panel_branch(dock, 11.0, true)
	Furnishing.mount(self)
	kit.flush()


func _group(label: String) -> Node3D:
	var h := Node3D.new()
	h.name = label
	add_child(h)
	return h


func _bay(room: Node3D, area: Rect2, deck: float, roof: float, style: int, boundaries: Dictionary) -> void:
	var c := Vector3(area.get_center().x, deck, area.get_center().y)
	project_box(room, c - Vector3.UP * 0.19, Vector3(area.size.x + 0.012, 0.38, area.size.y + 0.012), "hull", true, false)
	project_box(room, Vector3(c.x, roof + 0.12, c.z), Vector3(area.size.x, 0.26, area.size.y), "hull", true)
	var columns := ceili(area.size.x / 3.75)
	var rows := ceili(area.size.y / 3.65)
	var cell := area.size / Vector2(columns, rows)
	for j: int in rows:
		for i: int in columns:
			var part := _floor_model(i, j, columns, rows, style)
			var xz := area.position + (Vector2(i, j) + Vector2.ONE * 0.5) * cell
			kit.fit(room, part, Vector3(xz.x, deck - 0.32, xz.y), Vector3(cell.x + 0.003, 0.33, cell.y + 0.003))
			if (i + j * 2) % 5 == style:
				kit.fit(room, &"structure-panel", Vector3(xz.x, roof - 0.27, xz.y), Vector3(cell.x * 0.72, 0.28, cell.y * 0.68))
		if j % 2 == 0:
			project_box(room, Vector3(c.x, roof - 0.30, area.position.y + (j + 0.5) * cell.y),
				Vector3(area.size.x * 0.92, 0.22, 0.27), "hull")
	for edge: StringName in boundaries:
		var horizontal := edge in [&"back", &"front"]
		var a := area.position.x if horizontal else area.position.y
		var b := area.end.x if horizontal else area.end.y
		var fixed := area.position.y if edge == &"back" else area.end.y
		if not horizontal:
			fixed = area.position.x if edge == &"left" else area.end.x
		for gap: Vector2 in boundaries[edge]:
			_panels(room, a, gap.x, fixed, deck, roof, edge, style)
			var head_y := ELEVATED + 3.5 if style == 0 and edge == &"back" else deck + 3.55
			if head_y < roof:
				var head := _where(edge, 0.5 * (gap.x + gap.y), fixed, 0.5 * (head_y + roof))
				project_box(room, head, _wall_dimensions(edge, gap.y - gap.x, roof - head_y, 0.46), "hull", true)
			a = gap.y
		_panels(room, a, b, fixed, deck, roof, edge, style)
	var tone := AMBER if style in [2, 4] else CYAN
	for along: float in [0.28, 0.71]:
		var p := Vector3(c.x, roof - 0.64, lerpf(area.position.y, area.end.y, along))
		_lamp(room, p, tone, maxf(11.0, area.size.x * 0.53 + 3.0), 2.65)
		project_box(room, p + Vector3.UP * 0.39, Vector3(area.size.x * 0.58, 0.054, 0.077),
			"amber" if style in [2, 4] else "blue")


static func _floor_model(i: int, j: int, cols: int, rows: int, style: int) -> StringName:
	var edge_i := i == 0 or i == cols - 1
	var edge_j := j == 0 or j == rows - 1
	if edge_i and edge_j:
		return &"floor-panel-corner" if style > 1 else &"floor-corner"
	if edge_j:
		return &"floor-panel-end"
	if edge_i:
		return &"floor-panel-straight"
	return [&"floor", &"floor-detail", &"floor-panel", &"floor-detail", &"floor-panel"][style]


func _panels(room: Node3D, a: float, b: float, fixed: float, from: float, top: float, edge: StringName, style: int) -> void:
	if b - a < 0.04:
		return
	var h := top - from
	var qty := ceili((b - a) / 3.65)
	var cell := (b - a) / qty
	for i: int in qty:
		var model := &"wall"
		var window := false
		if style in [3, 4] and edge != &"back" and i % 2 == 0:
			window = true
			model = &"wall-window-banner" if style == 4 else &"wall-window"
		elif i % 3 == 1:
			model = &"wall-pillar-banner" if style == 1 else &"wall-pillar"
		elif i == 0 and style != 0:
			model = &"wall-banner"
		var at := _where(edge, a + (i + 0.5) * cell, fixed, from)
		var yaw := _yaw(edge)
		kit.fit(room, model, at, Vector3(cell, h, 0.61 if window else 0.48), yaw)
		if window:
			var inward := Vector3.FORWARD.rotated(Vector3.UP, yaw) * -0.09
			var gap_at := at + inward + Vector3.UP * h * 0.56
			kit.fit(room, &"wall-window-frame", gap_at - Vector3.UP * h * 0.25, Vector3(cell * 0.69, h * 0.54, 0.32), yaw)
			project_box(room, gap_at, _wall_dimensions(edge, cell * 0.73, h * 0.46, 0.08), "glass", false)
			if style == 4 and i == 0:
				kit.fit(room, &"wall-window-shutters", gap_at - Vector3.UP * h * 0.24,
					Vector3(cell * 0.64, h * 0.38, 0.23), yaw)
		project_box(room, at + Vector3.UP * h * 0.5, _wall_dimensions(edge, cell, h, 0.36), "hull", true, false)


func _landing() -> void:
	# The two stair approaches and the wide center ramp lead onto one continuous
	# armored platform. Side guards leave the connecting front completely open.
	project_box(dock, Vector3(0, ELEVATED * 0.5, -6.2), Vector3(13.2, ELEVATED, 5.60), "hull", true)
	var y := ELEVATED - 0.19
	for i: int in 6:
		var x := -5.5 + i * 2.2
		kit.fit(dock, &"balcony-floor-center", Vector3(x, y, -7.6), Vector3(2.2, 0.20, 2.80))
		var deck_model := &"balcony-floor-corner" if i == 0 or i == 5 else &"balcony-floor"
		kit.fit(dock, deck_model, Vector3(x, y, -4.80), Vector3(2.2, 0.20, 2.80), PI if i == 5 else 0.0)
	_slope(Vector3(0, 0, -1.28), 3.6, 4.24, &"stairs-ramp")
	_slope(Vector3(-4.36, 0, -1.47), 2.28, 3.86, &"stairs")
	_slope(Vector3(4.36, 0, -1.47), 2.28, 3.86, &"stairs")
	kit.fit(dock, &"stairs-handrail", Vector3(-4.36, 0, -1.47), Vector3(2.72, 2.45, 3.76), _stairs_angle())
	for x: float in [3.17, 5.58]:
		kit.fit(dock, &"stairs-handrail-single", Vector3(x, 0, -1.47), Vector3(0.20, 2.45, 3.76), _stairs_angle())
	for edge_x: float in [-5.64, -3.08, 3.17, 5.58]:
		var handrail := _box_collider(dock, Vector3(edge_x, 1.31, -1.10), Vector3(0.14, 0.76, 3.20))
		handrail.rotation.x = atan2(ELEVATED, 2.895)
	for side: float in [-1.0, 1.0]:
		var x := side * 6.48
		kit.fit(dock, &"balcony-rail", Vector3(x, ELEVATED, -5.8), Vector3(4.64, 0.86, 0.33), PI * 0.5)
		kit.fit(dock, &"balcony-rail-corner", Vector3(x, ELEVATED, -3.64), Vector3(0.57, 0.88, 0.57), PI if side > 0 else 0.0)
		kit.fit(dock, &"stairs-corner-inner" if side < 0 else &"stairs-corner",
			Vector3(side * 5.88, 0, -2.90), Vector3(0.96, 1.65, 0.80), PI if side > 0 else 0.0)
		project_box(dock, Vector3(x, ELEVATED + 0.43, -6.23), Vector3(0.22, 0.88, 5.42), "hull", true, false)
		var rail_x := side * 2.62
		kit.fit(dock, &"balcony-rail-center", Vector3(rail_x, ELEVATED, -3.50), Vector3(1.25, 0.84, 0.27))
		project_box(dock, Vector3(rail_x, ELEVATED + 0.42, -3.50), Vector3(1.25, 0.85, 0.22), "hull", true, false)
	_label(dock, "02  /  PONTE DE VIGÍLIA", Vector3(0, 5.65, -8.64), CYAN, 0.007)


func _slope(at: Vector3, width: float, length: float, id: StringName) -> void:
	kit.fit(dock, id, at, Vector3(width, ELEVATED, length), _stairs_angle())
	var inclined := length * 0.75
	var angle := atan2(ELEVATED, inclined)
	var shape := _box_collider(dock, at + Vector3(0, ELEVATED * 0.5 - 0.075, length * 0.125),
		Vector3(width, 0.16, sqrt(ELEVATED * ELEVATED + inclined * inclined)))
	shape.rotation.x = angle
	_box_collider(dock, at + Vector3(0, ELEVATED - 0.11, -length * 0.375),
		Vector3(width, 0.22, length * 0.25 + 0.016))


static func _stairs_angle() -> float:
	return 0.0


func _gate_bridge() -> void:
	var n := Node3D.new()
	n.name = "PórticoElevado"
	dock.add_child(n)
	kit.fit(n, &"wall-door-wide-banner", Vector3(0, ELEVATED, -8.99), Vector3(11.6, 4.62, 0.55))
	for side: float in [-1.0, 1.0]:
		project_box(n, Vector3(side * 4.44, ELEVATED + 1.82, -9.0), Vector3(2.75, 3.66, 0.38), "hull", true)
	_lock = AnimatableBody3D.new()
	_lock.name = &"BloqueioElevado"
	_lock.position = Vector3(0, ELEVATED, -8.90)
	_lock.collision_layer = PhysicsLayers.WORLD
	_lock.collision_mask = 0
	n.add_child(_lock)
	_add_shape(_lock, Vector3.UP * 1.80, Vector3(6.2, 3.60, 0.33))
	kit.fit(_lock, &"door-double-closed", Vector3.ZERO, Vector3(6.2, 3.60, 0.47))
	_lamp_mask = project_box(n, Vector3(0, ELEVATED + 3.76, -8.61), Vector3(2.42, 0.058, 0.055), "fire")


func open_bridge() -> void:
	if _lock.has_meta(&"open"):
		return
	_lock.set_meta(&"open", true)
	_lamp_mask.material_override = paint("blue")
	var slide := _lock.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	slide.tween_property(_lock, "position:y", ELEVATED + 3.45, 0.55).set_trans(Tween.TRANS_CUBIC)
	slide.tween_callback(func() -> void: _lock.get_child(0).set_deferred(&"disabled", true))


func _panel_branch(room: Node3D, x: float, is_cargo: bool) -> void:
	var yaw := PI * 0.5 if x < 0 else -PI * 0.5
	var part := &"wall-door-wide" if is_cargo else &"wall-door-banner"
	kit.fit(room, part, Vector3(x, 0, 0), Vector3(7.8, 4.89, 0.62), yaw)
	kit.fit(room, &"door-double" if is_cargo else &"door-single", Vector3(x, 0, 0),
		Vector3(5.2, 3.40, 0.35), yaw)
	_label(room, "A02  /  TRIAGEM" if is_cargo else "A01  /  ALOJAMENTO",
		Vector3(x - signf(x) * 0.38, 4.49, 0), AMBER if is_cargo else CYAN, 0.0068, yaw)


func _panel_hatch(room: Node3D, z: float, y: float) -> void:
	kit.fit(room, &"wall-door", Vector3(0, y, z), Vector3(7.7, 3.92, 0.60))
	kit.fit(room, &"door-double", Vector3(0, y, z),
		Vector3(5.3, 3.06, 0.35))
	_label(room, "C01  /  EXTRAÇÃO", Vector3(0, y + 3.69, z + 0.30), CYAN, 0.006)


func navigation_ring(room: Node3D, at: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 3.05
	mesh.outer_radius = 3.09
	mesh.rings = 40
	mesh.ring_segments = 5
	ring.mesh = mesh
	ring.position = at
	ring.material_override = paint("blue")
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(ring)


func project_box(room: Node3D, at: Vector3, extent: Vector3, finish: String, physical: bool = false,
		visible: bool = true) -> MeshInstance3D:
	var visual: MeshInstance3D = null
	if visible:
		visual = MeshInstance3D.new()
		var form := BoxMesh.new()
		form.size = extent
		visual.mesh = form
		visual.position = at
		visual.material_override = paint(finish)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(visual)
	if physical:
		_box_collider(room, at, extent)
	return visual


func _box_collider(room: Node3D, at: Vector3, extent: Vector3) -> CollisionShape3D:
	if not _physics.has(room):
		var body := StaticBody3D.new()
		body.name = "ColisaoDaEnvoltoria"
		body.collision_layer = PhysicsLayers.WORLD
		body.collision_mask = 0
		room.add_child(body)
		_physics[room] = body
	return _add_shape(_physics[room], at, extent)


static func _add_shape(parent: Node3D, at: Vector3, extent: Vector3) -> CollisionShape3D:
	var profile := CollisionShape3D.new()
	var shell := BoxShape3D.new()
	shell.size = extent
	profile.shape = shell
	profile.position = at
	parent.add_child(profile)
	return profile


func paint(kind: String) -> StandardMaterial3D:
	if not _mat.has(kind):
		var tone: Color = {"hull": HULL, "glass": GLASS, "blue": CYAN, "amber": AMBER, "fire": FIRE}.get(kind, HULL)
		var out := StandardMaterial3D.new()
		out.albedo_color = tone
		out.metallic = 0.59
		out.roughness = 0.69
		if kind == "glass":
			out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			out.roughness = 0.18
		if kind in ["blue", "amber", "fire"]:
			out.emission_enabled = true
			out.emission = tone
			out.emission_energy_multiplier = 0.95
		_mat[kind] = out
	return _mat[kind] as StandardMaterial3D


func _sky() -> void:
	var star_texture := ShaderMaterial.new()
	star_texture.shader = SPACE
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.sky_material = star_texture
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c6d7ef")
	env.ambient_light_energy = 0.68
	var volume := WorldEnvironment.new()
	volume.environment = env
	add_child(volume)


static func _where(edge: StringName, along: float, fixed: float, y: float) -> Vector3:
	return Vector3(along, y, fixed) if edge in [&"back", &"front"] else Vector3(fixed, y, along)


static func _wall_dimensions(edge: StringName, long: float, height: float, short: float) -> Vector3:
	return Vector3(long, height, short) if edge in [&"back", &"front"] else Vector3(short, height, long)


static func _yaw(edge: StringName) -> float:
	match edge:
		&"front": return PI
		&"left": return PI * 0.5
		&"right": return -PI * 0.5
		_: return 0.0


static func _lamp(room: Node3D, at: Vector3, tint: Color, radius: float, brightness: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = brightness
	light.omni_range = radius
	light.omni_attenuation = 1.29
	light.shadow_enabled = false
	room.add_child(light)


static func _label(room: Node3D, text: String, at: Vector3, tint: Color, pixels: float, yaw: float = 0.0) -> void:
	var mark := Label3D.new()
	mark.text = text
	mark.position = at
	mark.rotation.y = yaw
	mark.font_size = 52
	mark.pixel_size = pixels
	mark.modulate = tint
	mark.outline_size = 4
	mark.visibility_range_end = 24.0
	room.add_child(mark)
