extends Node3D
## Campo de poeira fictício. Mancha fixa, aviso visível, uma única descarga.
const RADIUS := 3.15
const WARNING := 1.21
const LINGER := 0.33
const SEGMENTS := 20

var _age := 0.0
var _damage := 0.0
var _source: WeakRef
var _target: WeakRef
var _rim: StandardMaterial3D
var _wash: StandardMaterial3D
var _armed := true


func setup(point: Vector3, source: Enemy, victim: Node3D, damage: float) -> void:
	global_position = point
	_source = weakref(source)
	_target = weakref(victim)
	_damage = damage
	_rim = _tint(Color(0.82, 0.50, 1.0, 0.92))
	_wash = _tint(Color(0.54, 0.27, 0.88, 0.31))
	_build_band(RADIUS - 0.19, RADIUS, _rim)
	_build_band(0.0, RADIUS - 0.19, _wash)



func _physics_process(delta: float) -> void:
	if _rim == null:
		return
	_age += delta
	var source := _source.get_ref() as Enemy
	if _armed and (not is_instance_valid(source) or source.is_dead()):
		_armed = false
		_age = WARNING + 0.03
	if _age < WARNING:
		var p := clampf(_age / WARNING, 0.0, 1.0)
		_rim.albedo_color.a = 0.71 + 0.27 * absf(sin(p * p * 23.0))
		_wash.albedo_color.a = lerpf(0.17, 0.49, p)
	elif _armed:
		_armed = false
		_try_damage(source)
		_rim.albedo_color = Color(0.99, 0.80, 1.0, 0.96)
		_wash.albedo_color = Color(0.76, 0.48, 1.0, 0.58)
	else:
		var fade := 1.0 - clampf((_age - WARNING) / LINGER, 0.0, 1.0)
		_rim.albedo_color.a = fade
		_wash.albedo_color.a = fade * 0.40
		if fade <= 0.0:
			queue_free()


func _try_damage(source: Enemy) -> void:
	var victim := _target.get_ref() as Node3D
	if not is_instance_valid(victim):
		return
	var offset := victim.global_position - global_position
	if Vector2(offset.x, offset.z).length_squared() > RADIUS * RADIUS or absf(offset.y) > 1.55:
		return
	var impact := victim.global_position + Vector3.UP * 0.82
	var cover := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.58, impact,
		PhysicsLayers.WORLD)
	if not get_world_3d().direct_space_state.intersect_ray(cover).is_empty():
		return
	var hp := HealthComponent.find_on(victim)
	if hp != null:
		var info := DamageInfo.create(_damage, source, impact)
		info.hit_normal = -offset.normalized() if offset.length_squared() > 0.001 else Vector3.UP
		hp.apply_damage(info)


func _build_band(inner: float, outer: float, finish: StandardMaterial3D) -> void:
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in range(SEGMENTS + 1):
		var angle := float(i) / float(SEGMENTS) * TAU
		var horiz := Vector3(cos(angle), 0.0, sin(angle))
		for radius: float in [inner, outer]:
			var local := horiz * radius
			var dot_world := to_global(local)
			var ground := PhysicsRayQueryParameters3D.create(dot_world + Vector3.UP * 1.58,
				dot_world - Vector3.UP * 1.70, PhysicsLayers.WORLD)
			var support := get_world_3d().direct_space_state.intersect_ray(ground)
			if not support.is_empty():
				local.y = clampf(to_local(support["position"]).y, -0.97, 1.2)
			local.y += 0.065
			ring.add_vertex(local)
	var view := MeshInstance3D.new()
	view.mesh = ring.commit()
	view.material_override = finish
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)


static func _tint(color: Color) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.albedo_color = color
	return finish
