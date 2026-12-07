extends Enemy
## Vigia: quebra da previsão ao esquivar ou usar cobertura. Semeador: ferramenta
## de sílex em arco curto. Ambos usam vida, radar, defesa, XP e drops padrão.
const BOLT := preload("res://world/mars/mars_enemies_bolt.gd")
const ARM_POSE := preload("res://world/mars/mars_enemies_arm_pose.gd")
const GEAR := preload("res://world/mars/mars_enemies_gear.gd")
const ENERGY_SOUND := preload("res://assets/audio/kenney/laserLarge_001.ogg")
const ARC_SOUND := preload("res://assets/audio/kenney/forceField_002.ogg")
const FIELD := preload("res://world/mars/mars_enemies_field.gd")
const FIELD_SOUND := preload("res://assets/audio/kenney/forceField_000.ogg")
const CASTER := &"mars_dust_weaver"
const VIGIA := &"mars_helium_watch"
const POLYY := "res://assets/thirdparty/polyy_mars/"
const LEASH := 34.0
const MARS_CONTACT := 6.5
const SQUAD_ALERT_DISTANCE := 12.5
const AIM_LOCK_FRACTION := 0.67
const LUNGE_MARGIN := 0.65
const LUNGE_SPEED := 5.25
const ROUTE_REFRESH := 0.62
const ROUTE_HORIZON := 6.0
const ROUTE_STEP := 1.13
const ROUTE_BODY_HEIGHT := 0.69

var _ranged := false
var _caster := false
var _has_alien := false
var _aim_point := Vector3.ZERO
var _recovery := 0.0
var _sidestep_sign := 1.0
var _route_goal := Vector3.INF
var _routed_target := Vector3.ZERO
var _route_refresh := 0.0
var _path_probe := PhysicsRayQueryParameters3D.new()
var _swing_direction := Vector3.FORWARD
var _returning := false
var _tool: Node3D
var _grip: BoneAttachment3D
var _muzzle: Marker3D
var _flash: MeshInstance3D
var _flash_tween: Tween
var _support_target: Marker3D
var _support_pose: ARM_POSE
var _forearm: BoneAttachment3D
var _pose: ARM_POSE
var _sound: AudioStreamPlayer3D
var _glow: StandardMaterial3D
var _arc: MeshInstance3D
var _accent := Color("#ffa34e")


static func model_resource_path(id: StringName) -> String:
	if id == CASTER:
		return POLYY + "mars_alien_enforcer.glb"
	return POLYY + ("mars_alien_scout.glb" if id == VIGIA else "mars_alien_soldier.glb")


func _enter_tree() -> void:
	super()
	_caster = enemy_id == CASTER
	_ranged = enemy_id == VIGIA or _caster
	_accent = Color("#d596f9") if _caster else (Color("#68ede5") if _ranged else Color("#ffa34e"))
	var visual := %Model as CharacterVisual
	var source := model_resource_path(enemy_id)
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
	_sidestep_sign = -1.0 if rng.randf() < 0.5 else 1.0
	_path_probe.collision_mask = PhysicsLayers.WORLD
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
	_recovery = maxf(0.0, _recovery - delta)
	_route_refresh = maxf(0.0, _route_refresh - delta)
	super(delta)
	if _tool == null or is_dead() or _simulation_suspended:
		return
	var pose := 0.0
	if state == State.ATTACK:
		pose = clampf(_attack_elapsed / maxf(definition.attack_windup_seconds, 0.05), 0.0, 1.0)
	var hand := Vector3(0.43, 1.02 + pose * 0.12, -0.49)
	var rotation_goal := Vector3(-0.18, 0.0, 0.0)
	if is_instance_valid(_grip):
		# Bone origin is the wrist; the handles are mounted across the palm.
		hand = to_local(_grip.to_global(Vector3(0.0, 0.058 if not _caster else 0.0, 0.012)))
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
	if _ranged and not _caster and state == State.ATTACK and not _attack_struck:
		var look := _tool.position.direction_to(to_local(_aim_point))
		if absf(look.dot(Vector3.UP)) < 0.97 and look.length_squared() > 0.01:
			var facing := Basis.looking_at(look).get_rotation_quaternion()
			_tool.quaternion = _tool.quaternion.slerp(facing, minf(delta * 22.0, 1.0))
	else:
		_tool.rotation = _tool.rotation.lerp(rotation_goal, minf(delta * 19.0, 1.0))
	if _glow != null:
		_glow.emission_energy_multiplier = lerpf(0.43, 3.8, pose) if not _attack_struck and state == State.ATTACK else 0.43
	_update_offhand(delta, pose)


func _can_detect_target() -> bool:
	if is_instance_valid(target) and _planar(target.global_position - _home).length_squared() > LEASH * LEASH:
		return false
	if not super():
		return false
	# O alerta transmite só a última posição vista. A outra patrulha nunca
	# ganha visão, tiro livre ou a posição atual através de um obstáculo.
	for sibling: Node in get_parent().get_children():
		if sibling != self and sibling.has_method(&"receive_mars_contact") and sibling is Node3D:
			if global_position.distance_squared_to(sibling.global_position) <= SQUAD_ALERT_DISTANCE * SQUAD_ALERT_DISTANCE:
				sibling.receive_mars_contact(target, _last_contact)
	return true


func receive_mars_contact(victim: Node3D, spot: Vector3) -> void:
	if state not in [State.IDLE, State.PATROL] or _returning:
		return
	if _planar(spot - _home).length_squared() > LEASH * LEASH:
		return
	target = victim
	_last_contact = spot
	_contact_time = MARS_CONTACT * 0.75
	_sight_timer = 0.0
	_set_state(State.CHASE)


func _remember_target() -> void:
	super()
	_contact_time = MARS_CONTACT


func _process_chase(delta: float) -> void:
	if _planar(global_position - _home).length_squared() > LEASH * LEASH:
		if not _returning:
			_route_goal = Vector3.INF
			_route_refresh = 0.0
		_returning = true
		_contact_time = 0.0
	if _returning:
		if _planar(global_position - _home).length_squared() <= 1.2:
			_returning = false
			_stop_horizontal(delta)
			_set_state(State.IDLE)
		else:
			_move_toward(_route_to_contact(_home), definition.move_speed, delta)
		return
	if not _is_target_alive() or _distance_to_target() > definition.lose_target_range:
		_idle_timer = definition.patrol_wait_seconds
		_stop_horizontal(delta)
		_set_state(State.IDLE)
		return
	var visible_now := _can_see_target()
	if visible_now:
		_remember_target()
	else:
		_contact_time -= delta
		if _contact_time <= 0.0:
			_idle_timer = definition.patrol_wait_seconds
			_stop_horizontal(delta)
			_set_state(State.IDLE)
			return
	var destination := target.global_position if visible_now else _last_contact
	if _traversal.try_begin_mantle(self, destination, delta) or _traversal.try_begin_descent(self, destination):
		return
	if visible_now and _recovery <= 0.0:
		var strike_distance := definition.attack_range
		if not _ranged:
			# Um alvo recuando desafia a curta duração da investida. Não
			# telegrafa cedo demais: alcança primeiro, ainda sem teleportar.
			var retreat := 0.0
			if target is CharacterBody3D:
				var fleeing := _planar(target.global_position - global_position).normalized()
				retreat = maxf(0.0, (target as CharacterBody3D).get_real_velocity().dot(fleeing))
			strike_distance += LUNGE_MARGIN - minf(retreat * 0.32, 1.52)
		if _can_start_attack(strike_distance):
			_begin_attack()
			return
	var distance := global_position.distance_to(destination)
	if visible_now and _ranged and distance <= definition.attack_range * 0.93:
		_take_firing_angle(destination, distance, delta)
	elif not visible_now and distance <= ARRIVE_DISTANCE:
		_stop_horizontal(delta)
		_face(_last_contact, delta)
	else:
		var step := _route_to_contact(destination)
		var speed := definition.move_speed
		if visible_now and not _ranged and _recovery > 0.0 and distance <= definition.attack_range:
			_stop_horizontal(delta)
			_face(destination, delta)
			return
		_move_toward(step, speed, delta)


func _can_start_attack(strike_range: float) -> bool:
	if _ranged:
		return _can_reach_target(strike_range)
	return absf(target.global_position.y - global_position.y) <= MAX_ATTACK_ELEVATION \
		and _distance_to_target() <= strike_range and _is_point_visible(get_target_point())


func _can_reach_target(strike_range: float) -> bool:
	if not _ranged:
		return super(minf(strike_range, definition.attack_range + 0.12))
	# Um alvo de cabeça exposta ainda pode ser atingido pelo Vigia, mas o
	# Tecelão deve ver os pés/torso do alvo antes de projetar o círculo.
	return _distance_to_target() <= strike_range and (_is_point_visible(get_target_point()) \
		or (not _caster and _is_point_visible(get_target_point(true))))


func _begin_attack() -> void:
	_aim_point = _targeted_aim()
	_swing_direction = _planar(_aim_point - global_position).normalized()
	super()


func _process_attack(delta: float) -> void:
	if not _is_target_alive():
		_stop_horizontal(delta)
		_set_eye_energy(IDLE_EYE_ENERGY)
		_set_state(State.IDLE)
		return
	_attack_elapsed += delta
	if _attack_struck:
		_stop_horizontal(delta)
		# Só a conclusão do gesto para de locomover. O restante da recarga
		# ocorre em CHASE: reposiciona, encurta a distância ou protege o flanco.
		var settle := 0.17 if not _ranged else 0.11
		if _attack_elapsed >= definition.attack_windup_seconds + settle:
			_set_eye_energy(IDLE_EYE_ENERGY)
			_set_state(State.CHASE)
		return
	var phase := clampf(_attack_elapsed / maxf(definition.attack_windup_seconds, 0.05), 0.0, 1.0)
	var snapshot := phase <= AIM_LOCK_FRACTION or _attack_elapsed - delta < definition.attack_windup_seconds * AIM_LOCK_FRACTION
	# A cache de percepção escolhe o estado, mas a mira só lê um alvo
	# ainda exposto no tick de atualização (nunca acompanha atrás da parede).
	if snapshot and (_is_point_visible(get_target_point())
			or (_ranged and not _caster and _is_point_visible(get_target_point(true)))):
		_aim_point = _targeted_aim()
		if not _ranged:
			var ahead := _planar(_aim_point - global_position).normalized()
			if ahead.dot(_swing_direction) > 0.79:
				_swing_direction = ahead
	_face(_aim_point, delta)
	_set_eye_energy(lerpf(IDLE_EYE_ENERGY, WINDUP_EYE_ENERGY, phase))
	if not _ranged and phase >= 0.12 and phase <= 0.91 and _distance_to_target() > definition.attack_range * 0.58 \
		and _can_lunge_along(_swing_direction):
		_move_heading = _swing_direction
		velocity.x = move_toward(velocity.x, _swing_direction.x * LUNGE_SPEED, ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, _swing_direction.z * LUNGE_SPEED, ACCELERATION * delta)
	else:
		_stop_horizontal(delta)
	if phase >= 1.0:
		_strike()


func _can_lunge_along(direction: Vector3) -> bool:
	if not is_on_floor() or direction.is_zero_approx():
		return false
	var ahead := global_position + direction * 0.60
	var floor_hit := _path_ray(ahead + Vector3.UP * 0.24, ahead - Vector3.UP * 0.39)
	return not floor_hit.is_empty() and Vector3(floor_hit["normal"]).dot(Vector3.UP) >= 0.73


func _targeted_aim() -> Vector3:
	var chest := get_target_point()
	if not _ranged or _caster:
		return chest
	if not _is_point_visible(chest) and _is_point_visible(get_target_point(true)):
		chest = get_target_point(true)
	var moving := target as CharacterBody3D
	if moving == null:
		return chest
	# Previsão curta do movimento no jogo, travada na parte final da carga.
	# Não persegue o jogador após o disparo e errará se ele mudar de direção.
	var running := _planar(moving.get_real_velocity())
	var lead_time := clampf(global_position.distance_to(chest) / BOLT.SPEED, 0.0, 0.52)
	var predicted := chest + (running * (lead_time + 0.12)).limit_length(2.9)
	if not _is_point_visible(predicted):
		return chest
	return predicted


func _take_firing_angle(destination: Vector3, distance: float, delta: float) -> void:
	var toward := _planar(destination - global_position).normalized()
	var tangent := toward.rotated(Vector3.UP, PI * 0.5 * _sidestep_sign)
	var clearance := maxf(0.0, 7.0 - distance) / 7.0
	var path := global_position + (tangent - toward * clearance * 1.4) * 3.0
	if not _path_ray(global_position + Vector3.UP * 0.94, path + Vector3.UP * 0.94).is_empty():
		_sidestep_sign = -_sidestep_sign
		path = global_position + (-tangent - toward * clearance * 1.4) * 3.0
	var facing := rotation.y
	_move_toward(path, definition.move_speed * 0.62, delta)
	rotation.y = facing
	_face(destination, delta)


func _route_to_contact(destination: Vector3) -> Vector3:
	if _route_goal != Vector3.INF and _planar(_route_goal - global_position).length_squared() > 0.75 \
		and _planar(destination - _routed_target).length_squared() < 12.0:
		return _route_goal
	_route_goal = Vector3.INF
	if _route_refresh > 0.0 or not is_on_floor():
		return destination
	_route_refresh = ROUTE_REFRESH
	var source := global_position
	var heading := _planar(destination - source).normalized()
	if heading.is_zero_approx() or _walk_leg_end(source, destination, ROUTE_HORIZON) != Vector3.INF:
		return destination
	var right := heading.cross(Vector3.UP)
	# Investigar por fora do desnível quando o contato visual passa por cima
	# da barreira ou da vala, mas a cápsula não cabe na rota direta.
	var alternate := Vector3.INF
	var alternate_score := -INF
	for reach: float in [2.8, 4.5, 6.4]:
		for side: float in [_sidestep_sign, -_sidestep_sign]:
			var offset := right * reach * side
			var candidate := _walk_leg_end(source, source + offset, reach + 0.05)
			if candidate == Vector3.INF:
				continue
			var approach := _walk_leg_end(candidate, destination, 6.75)
			var margin := _walk_leg_end(candidate - right * side * 0.38, destination, 3.2)
			if approach != Vector3.INF and margin != Vector3.INF:
				_route_goal = candidate
				_routed_target = destination
				_sidestep_sign = side
				return _route_goal
			# Uma volta aberta pode precisar de outra sondagem depois da
			# primeira curva (por exemplo, ao entrar/saír de uma rampa).
			var ahead := _walk_leg_end(candidate, candidate + heading * 2.3, 2.3)
			if ahead != Vector3.INF:
				var score := -ahead.distance_squared_to(destination) - reach * 0.6
				if score > alternate_score:
					alternate_score = score
					alternate = candidate
	if alternate != Vector3.INF:
		_route_goal = alternate
		_routed_target = destination
		return _route_goal
	return destination


func _walk_leg_end(origin: Vector3, goal: Vector3, horizon: float) -> Vector3:
	var heading := _planar(goal - origin)
	var length := minf(horizon, heading.length())
	if length <= 0.09:
		return origin
	var count := ceili(length / ROUTE_STEP)
	var advance := heading.normalized() * (length / float(count))
	var previous := origin
	for index in count:
		var sample := previous + advance
		var support := _path_ray(sample + Vector3.UP * 0.64, sample - Vector3.UP * 0.87)
		if support.is_empty() or Vector3(support["normal"]).dot(Vector3.UP) < 0.72:
			return Vector3.INF
		var floor_point: Vector3 = support["position"]
		# Uma leitura no plano da cápsula, não na altura dos olhos do
		# ator: ver por cima não é o mesmo que poder andar pelo obstáculo.
		if not _path_ray(previous + Vector3.UP * ROUTE_BODY_HEIGHT,
				floor_point + Vector3.UP * ROUTE_BODY_HEIGHT).is_empty():
			return Vector3.INF
		previous = floor_point
	return previous


func _path_ray(start: Vector3, finish: Vector3) -> Dictionary:
	_path_probe.from = start
	_path_probe.to = finish
	return get_world_3d().direct_space_state.intersect_ray(_path_probe)


func _strike() -> void:
	_recovery = definition.attack_cooldown_seconds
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
	var muzzle := _muzzle.global_position if _muzzle != null else _tool.to_global(Vector3(0.0, 0.0, -0.44))
	# O projétil nasce junto à arma sem atravessar uma chapa entre peito e bocal.
	var obstruction := PhysicsRayQueryParameters3D.create(get_eye_position(), muzzle, PhysicsLayers.WORLD)
	if not get_world_3d().direct_space_state.intersect_ray(obstruction).is_empty():
		return
	_play_weapon()
	_show_emitter_flash()
	# O disparo é um projétil visível com colisão, inclusive após a mira
	# travar, e não um acerto instantâneo do ator.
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
				0.91 if state == State.PATROL else (1.28 if _ranged else 1.55))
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
	if not _caster:
		_glow = GEAR.mount(_tool, _ranged, _accent)
		if _ranged:
			_muzzle = _tool.get_node(^"CodreanuHelio/Muzzle") as Marker3D
			_flash = _muzzle.get_node(^"MuzzleFlash") as MeshInstance3D
			_support_target = _tool.get_node(^"CodreanuHelio/GripLeft") as Marker3D
			if rig != null:
				_build_offhand(rig)
		return
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#172832")
	metal.metallic = 0.63
	metal.roughness = 0.54
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = _accent
	_glow.emission_enabled = true
	_glow.emission = _accent
	_piece(Vector3(0, 0, -0.035), Vector3(0.13, 0.14, 0.31), metal)
	_piece(Vector3(0, 0, -0.30), Vector3(0.067, 0.067, 0.58), metal)
	for side: float in [-1.0, 1.0]:
		_piece(Vector3(side * 0.097, 0.0, -0.54), Vector3(0.036, 0.07, 0.27), metal, -side * 0.48)
		_piece(Vector3(side * 0.146, 0.0, -0.65), Vector3(0.035, 0.04, 0.12), _glow, -side * 0.48)
	_piece(Vector3(0, 0, -0.60), Vector3(0.072, 0.082, 0.12), _glow, PI * 0.25)


func _build_offhand(rig: Skeleton3D) -> void:
	var upper := -1
	var forearm := -1
	var wrist := -1
	for idx: int in rig.get_bone_count():
		var bone := String(rig.get_bone_name(idx)).to_lower().replace("_", "").replace(":", "")
		if bone.ends_with("lefthand"):
			wrist = idx
		elif bone.ends_with("leftforearm"):
			forearm = idx
		elif bone.ends_with("leftarm"):
			upper = idx
	if upper < 0 or forearm < 0 or wrist < 0:
		return
	_support_pose = ARM_POSE.new()
	_support_pose.name = &"ApoioProjetorHelio"
	_support_pose.upper = upper
	_support_pose.forearm = forearm
	_support_pose.wrist = wrist
	rig.add_child(_support_pose)


func _update_offhand(delta: float, pose: float) -> void:
	if _support_pose == null or _support_target == null:
		return
	var rig := _support_pose.get_skeleton()
	_support_pose.goal = rig.to_local(_support_target.global_position)
	var shoulder := rig.get_bone_global_pose(_support_pose.upper).origin
	var elbow := rig.get_bone_global_pose(_support_pose.forearm).origin
	var wrist := rig.get_bone_global_pose(_support_pose.wrist).origin
	var reach := shoulder.distance_to(elbow) + elbow.distance_to(wrist)
	var distance := shoulder.distance_to(_support_pose.goal)
	# Don't stretch the rig to a position the offhand cannot reach.
	var amount := smoothstep(0.1, 0.6, pose) * (1.0 - smoothstep(reach, reach + 0.14, distance))
	_support_pose.blend = move_toward(_support_pose.blend, amount if state == State.ATTACK else 0.0, delta * 12.0)


func _show_emitter_flash() -> void:
	if _flash == null:
		return
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	_flash.scale = Vector3.ONE * 2.3
	_flash.show()
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, ^"scale", Vector3.ONE * 0.28, 0.11)
	_flash_tween.tween_callback(_flash.hide)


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
