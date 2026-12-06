class_name BladeMotionRibbon
extends MeshInstance3D
## Cosmético em primeira pessoa. Desenha só o caminho recente da ponta da
## lâmina que o rig realmente moveu. Sem nós de colisão, dano ou relógio de ataque.

const LIFE := 0.080
const DAGGER_LIFE := 0.054
const LIMIT := 7

var _shape := ImmediateMesh.new()
var _surface := StandardMaterial3D.new()
var _inner := PackedVector3Array()
var _outer := PackedVector3Array()
var _ages := PackedFloat32Array()
var _was_dagger := false


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = 1 << 2
	extra_cull_margin = 0.10
	_surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	_surface.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_surface.vertex_color_use_as_albedo = true
	mesh = _shape
	hide()


func sample(blade: Node3D, phase: float, dagger: bool, delta: float) -> void:
	if dagger != _was_dagger:
		clear_trail()
	_was_dagger = dagger
	var lifetime := DAGGER_LIFE if dagger else LIFE
	for i in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > lifetime:
		_remove_first()
	var emitting := phase >= (0.21 if dagger else 0.28) and phase <= (0.53 if dagger else 0.62)
	if emitting:
		var a := blade.to_global(Vector3(0.0, -0.011, -0.215 if dagger else -0.57))
		var b := blade.to_global(Vector3(0.0, 0.002, -0.330 if dagger else -0.90))
		if not _outer.is_empty() and b.distance_to(_outer[-1]) > 0.47:
			# A troca brusca de pose não pode desenhar uma faixa de um lado ao outro.
			clear_trail()
		if _outer.is_empty() or b.distance_squared_to(_outer[-1]) >= 0.00009:
			if _outer.is_empty():
				global_position = a
			_inner.append(a)
			_outer.append(b)
			_ages.append(0.0)
			if _ages.size() > LIMIT:
				_remove_first()
	if _ages.size() < 2:
		if visible:
			_shape.clear_surfaces()
			hide()
		return
	var tint := Color(0.37, 0.90, 0.89) if dagger else Color(1.0, 0.39, 0.24)
	var origin := global_position
	_shape.clear_surfaces()
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _surface)
	for interval in _ages.size():
		var alpha := (1.0 - clampf(_ages[interval] / lifetime, 0.0, 1.0)) ** 1.55
		alpha *= float(interval + 1) / float(_ages.size())
		_shape.surface_set_color(Color(tint, 0.0))
		_shape.surface_add_vertex(_inner[interval] - origin)
		_shape.surface_set_color(Color(tint, alpha * (0.26 if dagger else 0.30)))
		_shape.surface_add_vertex(_outer[interval] - origin)
	_shape.surface_end()
	show()


func clear_trail() -> void:
	if _ages.is_empty():
		return
	_inner.clear()
	_outer.clear()
	_ages.clear()
	_shape.clear_surfaces()
	hide()


func get_sample_count() -> int:
	return _ages.size()


func _remove_first() -> void:
	_inner.remove_at(0)
	_outer.remove_at(0)
	_ages.remove_at(0)
