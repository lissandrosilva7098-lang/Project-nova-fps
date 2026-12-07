class_name NovaStarmapView
extends Control
## Original, scalable chart used for navigation and the space-flight sequence.

var ports: Array[TravelPortDefinition] = []
var active: TravelPortDefinition
var origin: TravelPortDefinition
var flight := -1.0
var cinematic := false
var use_mesh := false
const EARTH_ORBIT := preload("res://world/travel/earth_orbit.gdshader")
const MARS_ORBIT := preload("res://world/travel/mars_orbit.gdshader")
const MARS_CHART := preload("res://assets/textures/travel/mars_chart_wisedawn.webp")
const EARTH_MAP := preload("res://assets/textures/travel/earth_blue_marble.webp")

var _globe: ColorRect
var _surface: ShaderMaterial
var _approach_longitude := 0.412

func _ready() -> void:
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cinematic and active != null and active.id in [&"earth_frontier", &"mars_cinder"]:
		var is_mars := active.id == &"mars_cinder"
		_globe = ColorRect.new()
		_globe.name = "OrbitalMars" if is_mars else "OrbitalEarth"
		_globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_surface = ShaderMaterial.new()
		_surface.shader = MARS_ORBIT if is_mars else EARTH_ORBIT
		if not is_mars:
			_surface.set_shader_parameter(&"blue_marble", EARTH_MAP)
		_globe.material = _surface
		add_child(_globe)
		resized.connect(_place_globe)
		_place_globe()


func set_flight_progress(value: float) -> void:
	flight = clampf(value, 0.0, 1.0)
	_place_globe()
	queue_redraw()


## Keep a visible, light-weight motion cue during the actual terrain handoff.
func begin_approach_hold() -> void:
	if not cinematic or _surface == null:
		return
	_approach_longitude = 0.36 + 0.052 * flight
	set_process(true)


func _process(delta: float) -> void:
	_approach_longitude = fposmod(_approach_longitude + delta * 0.017, 1.0)
	_surface.set_shader_parameter(&"longitude", _approach_longitude)


func _place_globe() -> void:
	if not is_instance_valid(_globe):
		return
	var reveal := smoothstep(0.04, 0.40, flight)
	var approach := smoothstep(0.33, 1.0, flight)
	var radius := size.y * (0.011 + 0.16 * reveal + 0.30 * approach)
	var center := size * Vector2(0.77 - 0.12 * approach, 0.34 + 0.17 * approach)
	_globe.size = Vector2.ONE * (radius * 2.0 / 0.90)
	_globe.position = center - _globe.size * 0.5
	_globe.modulate.a = smoothstep(0.054, 0.20, flight)
	_surface.set_shader_parameter(&"longitude", 0.36 + 0.052 * flight)


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#020712") if cinematic else Color("#141311"))
	if not cinematic:
		var grid := Color(0.45, 0.72, 0.82, 0.095)
		var stride := maxf(23.0, size.x / 24.0)
		for i in range(1, ceili(size.x / stride)):
			var x := float(i) * stride
			draw_line(Vector2(x, 0), Vector2(x, size.y), grid)
		for i in range(1, ceili(size.y / stride)):
			var y := float(i) * stride
			draw_line(Vector2(0, y), Vector2(size.x, y), grid)
	var rng := RandomNumberGenerator.new()
	rng.seed = 350711
	for i in range(92):
		var point := Vector2(rng.randf(), rng.randf()) * size
		var brightness := rng.randf_range(0.22, 0.68)
		var radius := rng.randf_range(0.55, 1.6)
		if cinematic:
			point.x = fposmod(point.x - flight * size.x * (0.02 + brightness * 0.18), size.x)
			point.y = fposmod(point.y + flight * size.y * brightness * 0.038, size.y)
			var trace := smoothstep(0.03, 0.30, flight) * (1.0 - smoothstep(0.31, 0.68, flight))
			draw_line(point, point + Vector2(22.0, -3.0) * brightness * trace, Color(0.6, 0.85, 1.0, brightness * trace))
		draw_circle(point, radius, Color(0.64, 0.83, 0.91, brightness), true, -1.0, true)
	if cinematic:
		_draw_flight()
		return
	var center := size * Vector2(0.53, 0.53)
	for value: float in [0.18, 0.28, 0.4]:
		draw_arc(center, minf(size.x, size.y) * value, 0.0, TAU, 80, Color(0.34, 0.74, 0.81, 0.22), 1.0, true)
	if origin != null and active != null and origin != active:
		var from := origin.map_point * size
		var to := active.map_point * size
		var points := PackedVector2Array()
		for i: int in range(25):
			var t := float(i) / 24.0
			points.append(from.lerp(to, t) - Vector2(0, sin(PI * t) * size.y * 0.18))
		draw_polyline(points, Color(0.32, 0.8, 0.86, 0.7), 2.0, true)
	for port: TravelPortDefinition in ports:
		var point := port.map_point * size
		var selected := port == active
		if port.id == &"mars_cinder":
			var r := 21.0 if selected else 15.0
			draw_circle(point, r * 1.17, Color(port.tint, 0.20), true, -1.0, true)
			draw_texture_rect(MARS_CHART, Rect2(point - Vector2.ONE * r, Vector2.ONE * 2.0 * r), false)
		else:
			_draw_body(point, 16.0 if selected else 9.0, port.tint, port.surface_tint, port.id == &"earth_frontier")
		var color := port.tint if selected else Color(0.61, 0.73, 0.8)
		draw_string(ThemeDB.fallback_font, point + Vector2(-46.0, 41.0), port.display_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)
		if selected:
			draw_arc(point, 29.0, 0.25, 5.8, 44, port.tint, 2.0, true)

func _draw_flight() -> void:
	if active == null:
		return
	var end := size * Vector2(0.73, 0.45)
	var scale_factor := clampf(smoothstep(0.16, 0.9, flight), 0.0, 1.0)
	var planet_radius := minf(size.x, size.y) * lerpf(0.024, 0.32, scale_factor)
	if _globe == null:
		_draw_body(end, planet_radius, active.tint, active.surface_tint, active.id in [&"earth_frontier", &"mars_cinder"])
	if use_mesh:
		return
	var ship := size * Vector2(0.2 + 0.47 * flight, 0.63 - 0.18 * flight)
	var w := clampf(size.y * (0.052 - 0.023 * flight), 15.0, 48.0)
	draw_colored_polygon(PackedVector2Array([
		ship + Vector2(w, 0), ship + Vector2(-w * 0.4, -w * 0.22),
		ship + Vector2(-w, -w * 0.51), ship + Vector2(-w * 0.7, 0),
		ship + Vector2(-w, w * 0.51), ship + Vector2(-w * 0.4, w * 0.22),
	]), Color("#b9c8d8"))
	draw_line(ship - Vector2(w * 0.82, 0), ship - Vector2(w * 1.8, 0), Color(0.41, 0.87, 1, 0.85), 3.0, true)

func _draw_body(point: Vector2, r: float, bright: Color, surface: Color, spherical: bool) -> void:
	draw_circle(point, r * 1.18, Color(bright, 0.10), true, -1.0, true)
	draw_circle(point, r, surface.darkened(0.26), true, -1.0, true)
	if spherical:
		# Land masses are hand-placed arcs and patches, not a flat color token.
		for i: int in range(7):
			var turn := float(i) * 2.4
			var q := point + Vector2.from_angle(turn) * r * 0.56
			draw_circle(q, r * (0.19 + 0.05 * float(i % 3)), surface.lightened(0.19), true, -1.0, true)
		draw_arc(point, r * 0.78, -2.55, -0.55, 30, Color(bright, 0.49), maxf(1.0, r * 0.07), true)
	else:
		var d := r * 0.87
		draw_polyline(PackedVector2Array([point + Vector2(-d, 0), point + Vector2(0, -d), point + Vector2(d, 0), point + Vector2(0, d), point + Vector2(-d, 0)]), bright, 2.0, true)
	draw_arc(point, r, -3.1, 0.5, 65, Color(bright, 0.75), maxf(1.0, r * 0.04), true)
