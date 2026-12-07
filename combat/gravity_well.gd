class_name NovaGravityWell
extends Node3D
## Relógio comandado pelo jogador. Consultas de física acontecem só nos pulsos.

const CAPACITY := 48
const FX_PARTICLES := 16
const FIELD_SOUND := preload("res://assets/audio/kenney/forceField_000.ogg")
const SCREEN_FX := preload("res://assets/vfx/gravity/compression.gdshader")
var definition: GravityDefinition
var _source: WeakRef
var _previously_pinned: Dictionary = {}
var _query := PhysicsShapeQueryParameters3D.new()
var _cover := PhysicsRayQueryParameters3D.new()
var _age := 0.0
var _until_pulse := 0.0
var _cookie := 0
var _rings: Array[MeshInstance3D] = []
var _motes: MultiMesh
var _screen: CanvasLayer
var _screen_mat: ShaderMaterial


func setup(source: Node3D, center: Vector3, new_definition: GravityDefinition, effects := true) -> void:
	global_position = center
	definition = new_definition
	_source = weakref(source)
	source.tree_exiting.connect(close, CONNECT_ONE_SHOT)
	_cookie = get_instance_id()
	var sphere := SphereShape3D.new()
	sphere.radius = definition.radius + 0.35
	_query.shape = sphere
	_query.transform = Transform3D(Basis.IDENTITY, center + Vector3.UP * 0.5)
	_query.collision_mask = PhysicsLayers.ENEMIES
	_cover.collision_mask = PhysicsLayers.WORLD
	_cover.from = center + Vector3.UP * 0.34
	if effects and DisplayServer.get_name() != "headless":
		_build_fx(source)


func advance(delta: float) -> void:
	if definition == null or delta <= 0.0:
		return
	var until := minf(definition.duration_seconds, _age + delta)
	while _until_pulse < definition.duration_seconds and _until_pulse < until:
		_pulse()
		_until_pulse += definition.pulse_interval
	_age = until
	_update_fx()


func _pulse() -> void:
	var source := _source.get_ref() as Node3D
	if not is_instance_valid(source):
		return
	var space := get_world_3d().direct_space_state
	var seen := {}
	for hit: Dictionary in space.intersect_shape(_query, CAPACITY):
		var hostile := hit.get("collider") as Enemy
		if hostile == null or hostile.is_dead():
			continue
		var id := hostile.get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		var offset := hostile.global_position - global_position
		if absf(offset.y) > 3.6 or Vector2(offset.x, offset.z).length_squared() > definition.radius * definition.radius:
			continue
		_cover.to = hostile.get_eye_position()
		if not space.intersect_ray(_cover).is_empty():
			continue
		if definition.repel_speed > 0.0:
			hostile.repel_from_gravity(global_position, definition.repel_speed)
		else:
			_previously_pinned[id] = weakref(hostile)
			hostile.apply_gravity_pin(_cookie, definition.pulse_interval + 0.14)
		hostile.get_health().apply_damage(DamageInfo.create(definition.pulse_damage, source, hostile.global_position))


func close() -> void:
	_release()
	visible = false
	if is_instance_valid(_screen):
		_screen.hide()
	queue_free()


func _release() -> void:
	for ref: WeakRef in _previously_pinned.values():
		var hostile := ref.get_ref() as Enemy
		if is_instance_valid(hostile):
			hostile.release_gravity_pin(_cookie)
	_previously_pinned.clear()


func _exit_tree() -> void:
	_release()
	if is_instance_valid(_screen):
		_screen.queue_free()


func _build_fx(source: Node3D) -> void:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = FIELD_SOUND
	speaker.bus = &"SFX"
	speaker.pitch_scale = 0.66
	speaker.volume_db = -12.0
	add_child(speaker)
	speaker.play()
	for index: int in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.93
		torus.outer_radius = 1.0
		torus.rings = 40
		torus.ring_segments = 8
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.material_override = _glow(Color(0.45 + 0.13 * index, 0.22 + 0.10 * index, 1.0, 0.62))
		add_child(ring)
		_rings.append(ring)
	var batch := MultiMeshInstance3D.new()
	_motes = MultiMesh.new()
	_motes.transform_format = MultiMesh.TRANSFORM_3D
	var shard := BoxMesh.new()
	shard.size = Vector3(0.041, 0.32, 0.041)
	shard.material = _glow(Color(0.78, 0.61, 1.0, 0.67))
	_motes.mesh = shard
	_motes.instance_count = FX_PARTICLES
	batch.multimesh = _motes
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	_screen = CanvasLayer.new()
	_screen.layer = 1
	_screen.name = "GravityCompression"
	source.add_child(_screen)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = SCREEN_FX
	rect.material = _screen_mat
	_update_fx()


func _update_fx() -> void:
	if _rings.is_empty():
		return
	var phase: float = clampf(_age / definition.duration_seconds, 0.0, 1.0)
	var onset: float = smoothstep(0.0, 0.18, _age)
	var fade: float = 1.0 - smoothstep(0.78, 1.0, phase)
	for index: int in _rings.size():
		var pulse := fposmod(_age * 1.3 - 0.17 * index, 1.0)
		var radius := definition.radius * (0.95 if index == 0 else 0.16 + 0.72 * pulse)
		var ring := _rings[index]
		ring.position.y = 0.045 + 0.095 * index + (1.0 - pulse) * 0.32 * index
		ring.scale = Vector3(radius, 0.18 + index * 0.025, radius)
		var material := ring.material_override as StandardMaterial3D
		var color := material.albedo_color
		color.a = fade * onset * (0.58 if index == 0 else (1.0 - pulse) * 0.48)
		material.albedo_color = color
	for index: int in FX_PARTICLES:
		var fall := fposmod(_age * 1.1 + float(index % 7) / 7.0, 1.0)
		var angle := index * TAU / FX_PARTICLES + _age * 0.78
		var spread := definition.radius * (0.16 + (1.0 - fall) * 0.74)
		var at := Vector3(cos(angle) * spread, (1.0 - fall) * 3.0 + 0.14, sin(angle) * spread)
		_motes.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(fade * onset, 0.03)), at))
	if _screen_mat != null:
		var launch := 1.0 - smoothstep(0.16, 1.24, _age)
		_screen_mat.set_shader_parameter(&"strength", onset * fade * (0.35 + launch * 0.57))
		_screen_mat.set_shader_parameter(&"phase", minf(_age / 1.20, 1.0))


static func _glow(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = tint
	return m
