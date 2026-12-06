extends Enemy
## Slow grounded bastion. Amber ring telegraphs a fictional short pulse;
## hard cover and stepping outside the ring both avoid damage.
const ARMOR := preload("res://enemies/terra_coletor_guardiao/coletor_armor.glb")
const ARENA_LEASH := 13.0
const RING_SECTIONS := 48

var _plates: Node3D
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _cells: Array[StandardMaterial3D] = []
var _falling_back := false


func _ready() -> void:
	super()
	# Use the original walk/run rig, but not the common Carapaça paint.
	_native_motion = true
	_mount_armor()
	_build_warning()


func _mount_armor() -> void:
	var rig := _visual.get_skeleton()
	if rig == null:
		return
	var spine := rig.find_bone("Body")
	if spine < 0:
		return
	var mount := BoneAttachment3D.new()
	mount.name = &"CrownMount"
	mount.bone_idx = spine
	rig.add_child(mount)
	_plates = ARMOR.instantiate() as Node3D
	_plates.name = &"CrownPlates"
	mount.add_child(_plates)
	# Mesh authored in the original rest-space; binding follows the animated body.
	_plates.transform = rig.get_bone_global_rest(spine).affine_inverse()
	for piece: Node in _plates.find_children("*", "MeshInstance3D", true, false):
		var mesh := piece as MeshInstance3D
		var source := mesh.get_active_material(0) as StandardMaterial3D
		if source != null and source.resource_name.begins_with("Célula"):
			var cell := source.duplicate() as StandardMaterial3D
			mesh.set_surface_override_material(0, cell)
			_cells.append(cell)
	_update_cells(0.65)


func _build_warning() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in RING_SECTIONS:
		var a := TAU * float(i) / RING_SECTIONS
		var b := TAU * float(i + 1) / RING_SECTIONS
		var start := Vector3(cos(a), 0, sin(a))
		var end := Vector3(cos(b), 0, sin(b))
		for point: Vector3 in [start, end, end * 0.963, start, end * 0.963, start * 0.963]:
			surface.add_vertex(point)
	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.albedo_color = Color(1.0, 0.47, 0.12, 0.76)
	_ring = MeshInstance3D.new()
	_ring.name = &"PulseWarning"
	_ring.mesh = surface.commit()
	_ring.material_override = _ring_material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_ring.position.y = 0.07
	_ring.hide()


func get_eye_position() -> Vector3:
	return global_position + Vector3.UP * 1.21


func _process_chase(delta: float) -> void:
	if global_position.distance_squared_to(_home) > ARENA_LEASH * ARENA_LEASH:
		_falling_back = true
		_contact_time = 0
	if _falling_back:
		var path := _home - global_position
		path.y = 0.0
		if path.length_squared() > 1.0:
			_move_toward(_home, definition.move_speed, delta)
		else:
			_falling_back = false
			_sight_timer = 0.0
			_set_state(State.IDLE)
		return
	super(delta)


func _can_detect_target() -> bool:
	if is_instance_valid(target) and target.global_position.distance_squared_to(_home) > pow(ARENA_LEASH + 2.0, 2.0):
		return false
	return super()


func _can_reach_target(_strike_range: float) -> bool:
	# No invisible leniency beyond the perimeter the player was shown.
	return super(definition.attack_range)


func _begin_attack() -> void:
	super()
	_ring.show()
	_ring.scale = Vector3(definition.attack_range, 1.0, definition.attack_range)
	_ring_material.albedo_color = Color(1.0, 0.47, 0.12, 0.66)


func _process_attack(delta: float) -> void:
	super(delta)
	if state != State.ATTACK:
		_ring.hide()
		_update_cells(0.65)
	elif not _attack_struck:
		var progress := clampf(_attack_elapsed / definition.attack_windup_seconds, 0.0, 1.0)
		_ring_material.albedo_color = Color(1.0, lerpf(0.52, 0.25, progress), 0.10, lerpf(0.66, 1.0, progress))
		_update_cells(lerpf(0.65, 4.2, progress))
	else:
		var age := _attack_elapsed - definition.attack_windup_seconds
		_ring.visible = age < 0.12
		_ring_material.albedo_color = Color(1.0, 0.78, 0.42, 0.9)
		_update_cells(0.12)


func _update_cells(energy: float) -> void:
	for cell: StandardMaterial3D in _cells:
		cell.emission_energy_multiplier = energy


func _on_died(info: DamageInfo) -> void:
	_ring.hide()
	_update_cells(0.0)
	super(info)
