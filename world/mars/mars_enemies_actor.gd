extends Enemy
## Vigia: quebra da previsão ao esquivar ou usar cobertura. Semeador: ferramenta
## de sílex em arco curto. Ambos usam vida, radar, defesa, XP e drops padrão.
const BOLT := preload("res://world/mars/mars_enemies_bolt.gd")
const ARM_POSE := preload("res://world/mars/mars_enemies_arm_pose.gd")
const ENERGY_SOUND := preload("res://assets/audio/kenney/laserLarge_001.ogg")
const ARC_SOUND := preload("res://assets/audio/kenney/forceField_002.ogg")
const FIELD := preload("res://world/mars/mars_enemies_field.gd")
const FIELD_SOUND := preload("res://assets/audio/kenney/forceField_000.ogg")
const CASTER := &"mars_dust_weaver"
const VIGIA := &"mars_helium_watch"
const POLYY := "res://assets/thirdparty/polyy_mars/"
const LEASH := 23.0

var _ranged := false
var _caster := false
var _has_alien := false
var _aim_point := Vector3.ZERO
var _swing_direction := Vector3.FORWARD
var _returning := false
var _tool: Node3D
var _grip: BoneAttachment3D
var _forearm: BoneAttachment3D
var _pose: ARM_POSE
var _sound: AudioStreamPlayer3D
var _glow: StandardMaterial3D
var _arc: MeshInstance3D
var _accent := Color("#ffa34e")


func _enter_tree() -> void:
	super()
	_caster = enemy_id == CASTER
	_ranged = enemy_id == VIGIA or _caster
	_accent = Color("#d596f9") if _caster else (Color("#68ede5") if _ranged else Color("#ffa34e"))
	var visual := %Model as CharacterVisual
	var filename := "mars_alien_scout.glb" if _ranged else "mars_alien_soldier.glb"
	if _caster:
		filename = "mars_alien_enforcer.glb"
	var source := POLYY + filename
	if ResourceLoader.exists(source, "PackedScene"):
		var model := load(source) as PackedScene
		if model != null:
			visual.model_scene = model
			visual.material = null
			visual.scale = Vector3.ONE
			visual.rotation.y = PI
			visual.loop_animations.append_array(PackedStringArray(["hover_idle", "hover_move"]))
			visual.cape_simulation = false
			(%EyeMesh as MeshInstance3D).hide()
			_has_alien = true
			if _caster:
				var hitbox := get_node(^"CollisionShape") as CollisionShape3D
				var capsule := hitbox.shape.duplicate() as CapsuleShape3D
				capsule.height = 1.96
				hitbox.shape = capsule
				hitbox.position.y = 0.98
	if not _has_alien:
		var tint := (visual.material as StandardMaterial3D).duplicate() as StandardMaterial3D
		tint.albedo_color = Color("#633e79") if _caster else (Color("#305b5d") if _ranged else Color("#794933"))
		visual.material = tint


func _ready() -> void:
	super()
	_build_tool()
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = FIELD_SOUND if _caster else (ENERGY_SOUND if _ranged else ARC_SOUND)
	_sound.volume_db = -14.0 if _ranged else -17.0
	_sound.max_distance = 24.0
	_sound.bus = &"SFX"
	_sound.position.y = 1.0
	add_child(_sound)
	if not _ranged:
		_build_arc()


func _physics_process(delta: float) -> void:
	super(delta)
	if _tool == null or is_dead() or _simulation_suspended:
		return
	var pose := 0.0
	if state == State.ATTACK:
		pose = clampf(_attack_elapsed / maxf(definition.attack_windup_seconds, 0.05), 0.0, 1.0)
	var hand := Vector3(0.43, 1.02 + pose * 0.12, -0.49)
	var rotation_goal := Vector3(-0.18, 0.0, 0.0)
	if is_instance_valid(_grip):
		hand = to_local(_grip.global_position)
		if is_instance_valid(_forearm) and state != State.ATTACK:
			var arm := hand - to_local(_forearm.global_position)
			if arm.length_squared() > 0.01:
				rotation_goal.x = atan2(arm.y, maxf(absf(arm.z), 0.11))
	_tool.position = hand
	if _pose != null:
		var local_goal := Vector3(0.51, 1.28, -0.92)
		if _caster:
			local_goal = Vector3(0.41, 1.21 + 0.68 * pose, -0.72)
		elif not _ranged:
			var swing := lerpf(0.94, 0.29, pose) if not _attack_struck else -0.68
			local_goal = Vector3(swing, 1.43 if not _attack_struck else 1.18, -0.58)
		_pose.goal = _pose.get_skeleton().to_local(to_global(local_goal))
		_pose.blend = move_toward(_pose.blend, 1.0 if state == State.ATTACK else 0.0, delta * 11.0)
	if _caster:
		rotation_goal.x = lerpf(0.0, 0.72, pose)
	elif _ranged:
		rotation_goal.x = lerpf(rotation_goal.x, 0.0, pose)
		rotation_goal.z = 0.18 * (1.0 - pose)
	else:
		rotation_goal.y = lerpf(0.15, -0.78, pose) if not _attack_struck else 1.11
		rotation_goal.x = lerpf(0.08, 0.66, pose) if not _attack_struck else -0.33
	_tool.rotation = _tool.rotation.lerp(rotation_goal, minf(delta * 19.0, 1.0))
	_glow.emission_energy_multiplier = lerpf(0.43, 3.8, pose) if not _attack_struck and state == State.ATTACK else 0.43


func _can_detect_target() -> bool:
	if is_instance_valid(target) and _planar(target.global_position - _home).length_squared() > LEASH * LEASH:
		return false
	return super()


func _process_chase(delta: float) -> void:
	if _planar(global_position - _home).length_squared() > LEASH * LEASH:
		_returning = true
		_contact_time = 0.0
	if _returning:
		if _planar(global_position - _home).length_squared() <= 1.2:
			_returning = false
			_stop_horizontal(delta)
			_set_state(State.IDLE)
		else:
			_move_toward(_home, definition.move_speed, delta)
		return
	super(delta)


func _can_reach_target(strike_range: float) -> bool:
	if not _ranged:
		return super(minf(strike_range, definition.attack_range))
	return _distance_to_target() <= strike_range and _is_point_visible(get_target_point())


func _begin_attack() -> void:
	_aim_point = get_target_point()
	_swing_direction = _planar(_aim_point - global_position).normalized()
	super()


func _process_attack(delta: float) -> void:
	# No último terço, o Vigia mantém a pontaria anunciada; não corrige no disparo.
	if not _attack_struck and _attack_elapsed < definition.attack_windup_seconds * 0.64 			and _is_target_alive() and _can_see_target():
		_aim_point = get_target_point()
		if not _ranged:
			var ahead := _planar(_aim_point - global_position).normalized()
			if ahead.dot(_swing_direction) > 0.84:
				_swing_direction = ahead
	super(delta)


func _strike() -> void:
	if not _ranged:
		_play_weapon()
		_show_arc()
		var actual := _planar(target.global_position - global_position).normalized() if _is_target_alive() else Vector3.ZERO
		if _swing_direction.dot(actual) >= 0.61:
			super()
		else:
			_attack_struck = true
		return
	_attack_struck = true
	_set_eye_energy(IDLE_EYE_ENERGY)
	if not _is_target_alive() or not is_instance_valid(_tool):
		return
	if _caster:
		_cast_field()
		return
	var muzzle := _tool.to_global(Vector3(0.0, 0.0, -0.44))
	# O projétil nasce junto à arma sem atravessar uma chapa entre peito e bocal.
	var obstruction := PhysicsRayQueryParameters3D.create(get_eye_position(), muzzle, PhysicsLayers.WORLD)
	if not get_world_3d().direct_space_state.intersect_ray(obstruction).is_empty():
		return
	_play_weapon()
	var pulse := BOLT.new()
	pulse.name = &"PulsoMarciano"
	get_parent().add_child(pulse, true)
	pulse.setup(muzzle, _aim_point - muzzle, definition.attack_damage, self)


func _cast_field() -> void:
	# A última posição que o inimigo viu é travada antes do gesto acabar.
	if not _is_point_visible(_aim_point):
		return
	var query := PhysicsRayQueryParameters3D.create(_aim_point + Vector3.UP * 0.28,
		_aim_point - Vector3.UP * 2.05, PhysicsLayers.WORLD)
	var ground := get_world_3d().direct_space_state.intersect_ray(query)
	if ground.is_empty():
		return
	_play_weapon()
	var field := FIELD.new()
	field.name = &"CampoDaPoeira"
	get_parent().add_child(field, true)
	field.setup(ground["position"], self, target, definition.attack_damage)


func _update_animation() -> void:
	if not _has_alien:
		super()
		return
	if _visual == null:
		return
	match state:
		State.IDLE:
			_visual.play(&"hover_idle" if _visual.has_animation(&"hover_idle") else &"idle")
		State.PATROL, State.CHASE:
			_visual.play(&"hover_move" if _visual.has_animation(&"hover_move") else &"idle", 0.13,
				0.89 if state == State.PATROL else 1.15)
		State.ATTACK:
			var gesture := &"cast_gesture" if _caster and _visual.has_animation(&"cast_gesture") else &"signal"
			var speed := 1.0
			if gesture == &"cast_gesture":
				var cast_clip := _visual.get_animation_player().get_animation(gesture)
				speed = cast_clip.length * 0.52 / maxf(definition.attack_windup_seconds, 0.05)
			_visual.play(gesture if _visual.has_animation(gesture) else &"idle", 0.12, speed)
		State.DEAD:
			_visual.play(&"idle", 0.08)


func _build_tool() -> void:
	_tool = Node3D.new()
	_tool.name = &"FocoDaPoeira" if _caster else (&"ProjetorHelio" if _ranged else &"LaminaDeSilex")
	_tool.position = Vector3(0.43, 1.02, -0.49)
	add_child(_tool)
	var rig := _visual.get_skeleton()
	if rig != null and _has_alien:
		var upper := -1
		var forearm := -1
		var wrist := -1
		for idx: int in rig.get_bone_count():
			var bone := String(rig.get_bone_name(idx)).to_lower().replace("_", "").replace(":", "")
			if bone.ends_with("righthand"):
				wrist = idx
				_grip = _attachment(rig, idx)
			elif bone.ends_with("rightforearm"):
				forearm = idx
				_forearm = _attachment(rig, idx)
			elif bone.ends_with("rightarm"):
				upper = idx
		if upper >= 0 and forearm >= 0 and wrist >= 0:
			_pose = ARM_POSE.new()
			_pose.name = &"GestoDeArmaMarciano"
			_pose.upper = upper
			_pose.forearm = forearm
			_pose.wrist = wrist
			rig.add_child(_pose)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#172832") if _ranged else Color("#362d29")
	metal.metallic = 0.63
	metal.roughness = 0.54
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = _accent
	_glow.emission_enabled = true
	_glow.emission = _accent
	_piece(Vector3(0, 0, -0.035), Vector3(0.13, 0.14, 0.31), metal)
	if _caster:
		_piece(Vector3(0, 0, -0.30), Vector3(0.067, 0.067, 0.58), metal)
		for side: float in [-1.0, 1.0]:
			_piece(Vector3(side * 0.097, 0.0, -0.54), Vector3(0.036, 0.07, 0.27), metal, -side * 0.48)
			_piece(Vector3(side * 0.146, 0.0, -0.65), Vector3(0.035, 0.04, 0.12), _glow, -side * 0.48)
		_piece(Vector3(0, 0, -0.60), Vector3(0.072, 0.082, 0.12), _glow, PI * 0.25)
	elif _ranged:
		_piece(Vector3(0, 0, -0.27), Vector3(0.145, 0.13, 0.37), metal)
		_piece(Vector3(0, 0, -0.453), Vector3(0.15, 0.13, 0.055), _glow)
		for side: float in [-1.0, 1.0]:
			_piece(Vector3(side * 0.080, 0.0, -0.245), Vector3(0.022, 0.05, 0.20), _glow)
	else:
		_piece(Vector3(0, 0, -0.36), Vector3(0.093, 0.065, 0.52), metal)
		_piece(Vector3(0.04, 0, -0.38), Vector3(0.03, 0.027, 0.47), _glow)
		_piece(Vector3(0.10, 0, -0.57), Vector3(0.13, 0.045, 0.24), _glow, -0.37)


func _piece(at: Vector3, dimensions: Vector3, finish: Material, yaw := 0.0) -> void:
	var box := BoxMesh.new()
	box.size = dimensions
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = finish
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = at
	mesh.rotation.y = yaw
	_tool.add_child(mesh)


func _attachment(rig: Skeleton3D, idx: int) -> BoneAttachment3D:
	var socket := BoneAttachment3D.new()
	socket.bone_idx = idx
	rig.add_child(socket)
	return socket


func _build_arc() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in 17:
		var rad := lerpf(-0.92, 0.92, float(i) / 16.0)
		var point := Vector3(sin(rad), 0.0, -cos(rad))
		surface.add_vertex(point * definition.attack_range * 0.88)
		surface.add_vertex(point * definition.attack_range)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.albedo_color = _accent
	_arc = MeshInstance3D.new()
	_arc.mesh = surface.commit()
	_arc.material_override = light
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.position.y = 0.88
	_arc.hide()
	add_child(_arc)


func _play_weapon() -> void:
	if _sound != null and not DisplayServer.get_name() == "headless":
		_sound.pitch_scale = rng.randf_range(0.89, 1.07)
		_sound.play()


func _show_arc() -> void:
	if _arc == null:
		return
	var local_heading := global_basis.inverse() * _swing_direction
	_arc.rotation.y = atan2(-local_heading.x, -local_heading.z)
	_arc.show()
	var fading := create_tween()
	fading.tween_interval(0.14)
	fading.tween_callback(_arc.hide)


static func _planar(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)
