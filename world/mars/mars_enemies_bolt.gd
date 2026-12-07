extends Node3D
## Pulso de jogo sem homing: cada passo varre o trecho real para impedir que
## atravesse paredes, jogador ou chão quando a taxa de quadros oscila.
const SPEED := 18.0
const RANGE := 22.0
var direction := Vector3.FORWARD
var damage := 0.0
var _source: WeakRef
var _distance := 0.0
var _query := PhysicsRayQueryParameters3D.new()


func setup(origin: Vector3, heading: Vector3, damage_amount: float, source: Enemy) -> void:
	global_position = origin
	direction = heading.normalized()
	damage = damage_amount
	_source = weakref(source)
	_query.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER
	_query.exclude = [source.get_rid()]
	if absf(direction.dot(Vector3.UP)) < 0.99:
		look_at(origin + direction)
	var prism := MeshInstance3D.new()
	var shape := CapsuleMesh.new()
	shape.radius = 0.085
	shape.height = 0.68
	shape.radial_segments = 6
	shape.rings = 2
	prism.mesh = shape
	prism.rotation.x = PI * 0.5
	var trail := StandardMaterial3D.new()
	trail.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail.albedo_color = Color("#9afff4")
	prism.material_override = trail
	prism.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(prism)


func _physics_process(delta: float) -> void:
	var step := minf(delta * SPEED, RANGE - _distance)
	_query.from = global_position
	_query.to = global_position + direction * step
	var hit := get_world_3d().direct_space_state.intersect_ray(_query)
	if not hit.is_empty():
		var node := hit.get("collider") as Node
		var health := HealthComponent.find_on(node) if node != null and node.is_in_group(&"player") else null
		if health != null:
			var info := DamageInfo.create(damage, _source.get_ref(), hit["position"])
			info.hit_normal = -direction
			health.apply_damage(info)
		set_physics_process(false)
		queue_free()
		return
	global_position = _query.to
	_distance += step
	if _distance >= RANGE:
		queue_free()
