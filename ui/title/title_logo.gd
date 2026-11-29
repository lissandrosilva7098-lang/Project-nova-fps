class_name TitleLogo
extends Control
## Logotipo "NOVA" recriado (letras prateadas, estrela no "O", órbita e linha
## com losango), na mesma geometria da ref. 1.
##
## O nó trabalha em pixels da referência (1672x941): quem o usa define
## `position` e `scale` (ver `place()`). As propriedades `letters_reveal`,
## `shine`, `star_power`, `orbit_progress` e `line_progress` vão de 0 a 1 e são
## animadas pela tela de entrada; o menu usa tudo em 1.

const LETTERS := preload("res://assets/ui/title/title_logo.png")
const FLARE := preload("res://assets/ui/title/title_flare.png")
const SPIKE := preload("res://assets/ui/title/title_spike.png")
const LETTERS_SHADER := preload("res://ui/title/title_logo_letters.gdshader")

const ORBIT_SEGMENTS := 96
const ORBIT_WIDTH := 2.3
const ORBIT_GLOW_WIDTH := 9.0
const ORBIT_COLOR := Color(0.36, 0.6, 1.0)
const ORBIT_SPIN_SPEED := 0.32
const LINE_GOLD := Color(1.0, 0.72, 0.36)
const LINE_BLUE := Color(0.45, 0.68, 1.0)
const SPIKE_LENGTH := 250.0
const SPIKE_WIDTH := 44.0
const FLARE_SIZE := 170.0

@export_range(0.0, 1.0) var letters_reveal: float = 1.0:
	set(value):
		letters_reveal = value
		_set_letters_param(&"reveal", value)
@export var shine: float = -1.0:
	set(value):
		shine = value
		_set_letters_param(&"shine", value)
@export_range(0.0, 2.0) var star_power: float = 1.0
@export_range(0.0, 1.0) var orbit_progress: float = 1.0
@export_range(0.0, 1.0) var line_progress: float = 1.0

var _time: float = 0.0
var _letters: TextureRect = null
var _letters_material: ShaderMaterial = null
var _orbit_back: Control = null
var _orbit_front: Control = null
var _halo: Sprite2D = null
var _core: Sprite2D = null
var _spike_v: Sprite2D = null
var _spike_h: Sprite2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = TitleLayout.SOURCE_SIZE
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_orbit_back = _make_layer("OrbitBack")
	_orbit_back.draw.connect(_draw_orbit.bind(_orbit_back, false))
	_letters = TextureRect.new()
	_letters.name = "Letters"
	_letters.texture = LETTERS
	_letters.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_letters.stretch_mode = TextureRect.STRETCH_SCALE
	_letters.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_letters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letters.position = TitleLayout.LOGO_TEXTURE_ORIGIN
	_letters.size = TitleLayout.LOGO_TEXTURE_SIZE / TitleLayout.LOGO_TEXTURE_SCALE
	_letters_material = ShaderMaterial.new()
	_letters_material.shader = LETTERS_SHADER
	_letters.material = _letters_material
	add_child(_letters)
	_orbit_front = _make_layer("OrbitFront")
	_orbit_front.draw.connect(_draw_orbit.bind(_orbit_front, true))
	_orbit_front.draw.connect(_draw_underline.bind(_orbit_front))
	_halo = _make_sprite("StarHalo", FLARE, additive)
	_spike_h = _make_sprite("StarSpikeH", SPIKE, additive)
	_spike_h.rotation = PI * 0.5
	_spike_v = _make_sprite("StarSpikeV", SPIKE, additive)
	_core = _make_sprite("StarCore", FLARE, additive)
	letters_reveal = letters_reveal
	shine = shine
	_update_star()


func _process(delta: float) -> void:
	_time += delta
	_update_star()
	_orbit_back.queue_redraw()
	_orbit_front.queue_redraw()


## Posiciona o logotipo: `origin` é onde fica o (0, 0) da referência na tela e
## `pixel_scale` quantos pixels de tela valem um pixel da referência.
func place(origin: Vector2, pixel_scale: float) -> void:
	pivot_offset = TitleLayout.STAR_CENTER
	scale = Vector2(pixel_scale, pixel_scale)
	position = origin + TitleLayout.STAR_CENTER * pixel_scale - pivot_offset


## Retângulo das letras na tela (para testes e para posicionar a UI).
func get_letters_screen_rect() -> Rect2:
	return get_global_transform() * Rect2(TitleLayout.LOGO_RECT.position, TitleLayout.LOGO_RECT.size)


func _make_layer(layer_name: String) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.size = TitleLayout.SOURCE_SIZE
	add_child(layer)
	return layer


func _make_sprite(sprite_name: String, texture: Texture2D, blend: Material) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = sprite_name
	sprite.texture = texture
	sprite.material = blend
	sprite.position = TitleLayout.STAR_CENTER
	add_child(sprite)
	return sprite


func _set_letters_param(param: StringName, value: float) -> void:
	if _letters_material != null:
		_letters_material.set_shader_parameter(param, value)


func _update_star() -> void:
	var power := maxf(star_power, 0.0)
	var breathe := 1.0 + 0.06 * sin(_time * 2.3) + 0.03 * sin(_time * 5.1)
	var flare_scale := FLARE_SIZE / float(FLARE.get_width()) * power * breathe
	_core.scale = Vector2(flare_scale, flare_scale)
	_core.modulate = Color(1.0, 1.0, 1.0, clampf(power, 0.0, 1.0))
	_halo.scale = Vector2(flare_scale, flare_scale) * 2.6
	_halo.modulate = Color(1.0, 0.72, 0.42, 0.5 * clampf(power, 0.0, 1.0))
	var spike_x := SPIKE_WIDTH / float(SPIKE.get_width())
	var spike_y := SPIKE_LENGTH / float(SPIKE.get_height()) * minf(power, 1.25) * (1.0 + 0.04 * sin(_time * 1.7))
	_spike_v.scale = Vector2(spike_x, spike_y)
	_spike_v.modulate = Color(0.85, 0.92, 1.0, clampf(power, 0.0, 1.0))
	_spike_h.scale = Vector2(spike_x * 0.85, spike_y * 0.72)
	_spike_h.modulate = Color(1.0, 0.78, 0.45, 0.85 * clampf(power, 0.0, 1.0))


## Ponto da órbita no parâmetro `angle` (radianos) — elipse inclinada.
func _orbit_point(angle: float) -> Vector2:
	var tilt := deg_to_rad(TitleLayout.ORBIT_ANGLE_DEG)
	var local := Vector2(cos(angle) * TitleLayout.ORBIT_RADII.x, sin(angle) * TitleLayout.ORBIT_RADII.y)
	return TitleLayout.ORBIT_CENTER + local.rotated(tilt)


func _draw_orbit(layer: Control, front: bool) -> void:
	if orbit_progress <= 0.001:
		return
	# Desenha a partir da ponta inferior esquerda (ângulo PI), no sentido horário
	# da referência; a metade com seno positivo passa NA FRENTE do "O".
	var start := PI
	var span := TAU * orbit_progress
	var highlight := fposmod(_time * ORBIT_SPIN_SPEED * TAU, TAU)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var glow_colors := PackedColorArray()
	for index in ORBIT_SEGMENTS + 1:
		var angle := start + span * float(index) / float(ORBIT_SEGMENTS)
		var is_front := sin(angle) >= 0.0
		if is_front != front:
			_flush_orbit(layer, points, colors, glow_colors)
			points = PackedVector2Array()
			colors = PackedColorArray()
			glow_colors = PackedColorArray()
			continue
		# Mais clara nas pontas (curvas fechadas) e onde passa o brilho que gira.
		var tip := pow(absf(cos(angle)), 6.0)
		var distance := absf(wrapf(angle - highlight, -PI, PI))
		var spark := exp(-pow(distance / 0.45, 2.0))
		var alpha := clampf(0.62 + 0.38 * tip + 0.5 * spark, 0.0, 1.0)
		if not front:
			alpha *= 0.55
		points.append(_orbit_point(angle))
		colors.append(Color(ORBIT_COLOR.lerp(Color(0.85, 0.93, 1.0), spark * 0.7), alpha))
		glow_colors.append(Color(ORBIT_COLOR, alpha * 0.32))
	_flush_orbit(layer, points, colors, glow_colors)


func _flush_orbit(layer: Control, points: PackedVector2Array, colors: PackedColorArray,
		glow_colors: PackedColorArray) -> void:
	if points.size() < 2:
		return
	layer.draw_polyline_colors(points, glow_colors, ORBIT_GLOW_WIDTH, true)
	layer.draw_polyline_colors(points, colors, ORBIT_WIDTH, true)


func _draw_underline(layer: Control) -> void:
	if line_progress <= 0.001:
		return
	var center := TitleLayout.DIAMOND_CENTER
	var y := TitleLayout.UNDERLINE_Y
	var gap := TitleLayout.DIAMOND_OUTER + 6.0
	var left_end := lerpf(center.x - gap, TitleLayout.UNDERLINE_X.x, line_progress)
	var right_end := lerpf(center.x + gap, TitleLayout.UNDERLINE_X.y, line_progress)
	var alpha := clampf(line_progress * 1.5, 0.0, 1.0)
	_draw_fading_line(layer, Vector2(center.x - gap, y), Vector2(left_end, y), LINE_GOLD, LINE_BLUE, alpha)
	_draw_fading_line(layer, Vector2(center.x + gap, y), Vector2(right_end, y), LINE_GOLD, LINE_GOLD, alpha)
	var outer := TitleLayout.DIAMOND_OUTER * clampf(line_progress * 2.0, 0.0, 1.0)
	var inner := TitleLayout.DIAMOND_INNER * clampf(line_progress * 2.0 - 0.5, 0.0, 1.0)
	if outer > 0.5:
		var diamond := PackedVector2Array([center + Vector2(0, -outer), center + Vector2(outer, 0),
			center + Vector2(0, outer), center + Vector2(-outer, 0), center + Vector2(0, -outer)])
		layer.draw_polyline(diamond, Color(LINE_GOLD, 0.25 * alpha), 5.0, true)
		layer.draw_polyline(diamond, Color(1.0, 0.9, 0.75, alpha), 1.6, true)
	if inner > 0.5:
		layer.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -inner), center + Vector2(inner, 0),
			center + Vector2(0, inner), center + Vector2(-inner, 0)]), Color(1.0, 0.97, 0.92, alpha))


## Linha que sai forte do losango e some na ponta (com brilho por baixo).
func _draw_fading_line(layer: Control, from: Vector2, to: Vector2, near: Color, far: Color, alpha: float) -> void:
	if from.distance_to(to) < 1.0:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var glow := PackedColorArray()
	var steps := 8
	for index in steps + 1:
		var t := float(index) / float(steps)
		points.append(from.lerp(to, t))
		var fade := pow(1.0 - t, 1.4) * alpha
		var tint := near.lerp(far, t)
		colors.append(Color(tint, 0.95 * fade + 0.05 * alpha))
		glow.append(Color(tint, 0.25 * fade))
	layer.draw_polyline_colors(points, glow, 5.0, true)
	layer.draw_polyline_colors(points, colors, 1.6, true)
