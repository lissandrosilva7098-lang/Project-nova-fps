extends Enemy
## Native floating rigs; attack gestures are repurposed presentation,
## not claims of source melee/shoot/death animation clips.
const ROSTER := preload("res://world/missions/polyy_containment/crew_manifest.gd")
const BOLT := preload("res://world/mars/mars_enemies_bolt.gd")
const FIELD := preload("res://world/mars/mars_enemies_field.gd")
const SHOOT_SOUND := preload("res://assets/audio/kenney/laserLarge_001.ogg")
const FIELD_SOUND := preload("res://assets/audio/kenney/forceField_000.ogg")
const BLADE_SOUND := preload("res://assets/audio/kenney/forceField_002.ogg")
const LOOPS := ["Float Idle", "Float Forward", "Idle Alert"]

var _source_ready := false
var _ranged := false
var _field := false
var _aim := Vector3.ZERO
var _audio: AudioStreamPlayer3D
var _hand: BoneAttachment3D


func _enter_tree() -> void:
	var role: Array = ROSTER.HOSTILES.get(enemy_id, [])
	if role.is_empty():
		super()
		return
	var path := ROSTER.path_for(role[0])
	_ranged = enemy_id in [&"containment_scout", &"containment_bounty_hunter"]
	_field = enemy_id == &"containment_enforcer"
	var model := get_node(^"Model") as CharacterVisual
	model.model_scene = load(path) as PackedScene
	_source_ready = model.model_scene != null
	var height := float(role[1])
	if _source_ready:
		model.material = null
		model.scale = Vector3.ONE
		model.rotation.y = PI
		model.cape_simulation = false
		(get_node(^"EyeMesh") as MeshInstance3D).hide()
		var collider := get_node(^"CollisionShape") as CollisionShape3D
		var profile := collider.shape.duplicate() as CapsuleShape3D
		profile.height = height
		profile.radius = .38
		collider.shape = profile
		collider.position.y = height * .5
		_native_eye_height = height * .84


func _ready() -> void:
	super()
	if _source_ready:
		var player := _visual.get_animation_player()
		for name_source: String in LOOPS:
			var authored := ROSTER.clip(player, name_source)
			if authored != &"":
				player.get_animation(authored).loop_mode = Animation.LOOP_LINEAR
		var rig := _visual.get_skeleton()
		if rig != null and _ranged:
			for index: int in rig.get_bone_count():
				var label := String(rig.get_bone_name(index)).to_lower().replace(":", "").replace("_", "")
				if label.ends_with("righthand"):
					_hand = BoneAttachment3D.new()
					_hand.name = "EmissorNaPalma"
					_hand.bone_idx = index
					rig.add_child(_hand)
					break
		_update_animation()
	_audio = AudioStreamPlayer3D.new()
	_audio.stream = FIELD_SOUND if _field else (SHOOT_SOUND if _ranged else BLADE_SOUND)
	_audio.bus = &"SFX"
	_audio.volume_db = -16.0
	_audio.max_distance = 25.0
	_audio.position.y = 1.05
	add_child(_audio)


func _begin_attack() -> void:
	_aim = _combat_aim() if _ranged or _field else get_target_point()
	super()


func _process_attack(delta: float) -> void:
	var ranged := _ranged or _field
	var lock := lerpf(0.61, 0.76, EnemyCombatProfile.experience(get_combat_level()))
	if ranged and _is_target_alive() and _attack_elapsed < definition.attack_windup_seconds * lock \
			and _is_point_visible(get_target_point()):
		_aim = _combat_aim()
	super(delta)
	if ranged and _attack_struck and state == State.ATTACK and get_combat_level() >= 4:
		_reposition_after_cast(delta)


func _combat_aim() -> Vector3:
	return _lead_visible_target(get_target_point(), BOLT.SPEED, _field)


func _reposition_after_cast(delta: float) -> void:
	if not is_on_floor() or not _is_target_alive() or not _is_point_visible(get_target_point()):
		return
	var toward := target.global_position - global_position
	toward.y = 0.0
	if toward.is_zero_approx():
		return
	var side := toward.normalized().cross(Vector3.UP)
	if get_instance_id() % 2 == 0:
		side = -side
	for offset: Vector3 in [side * 0.85, -side * 0.85]:
		if not test_move(global_transform, offset) and test_move(global_transform.translated(offset), Vector3.DOWN * 0.45):
			var facing := rotation.y
			_move_toward(global_position + offset, definition.move_speed * 0.65, delta)
			rotation.y = facing
			_face(_aim, delta)
			return


func _strike() -> void:
	if not _ranged and not _field:
		_play_sound()
		super()
		return
	_attack_struck = true
	if not _is_target_alive() or not _is_point_visible(_aim):
		return
	if _field:
		var floor_ray := PhysicsRayQueryParameters3D.create(_aim + Vector3.UP, _aim - Vector3.UP * 3.0,
			PhysicsLayers.WORLD)
		var result := get_world_3d().direct_space_state.intersect_ray(floor_ray)
		if result.is_empty():
			return
		var warning := FIELD.new()
		warning.name = &"PulsoDeContencao"
		get_parent().add_child(warning, true)
		warning.setup(result["position"], self, target, get_attack_damage())
	else:
		var release := _hand.global_position - global_basis.z * .10 if _hand != null \
			else global_position + Vector3.UP * 1.19 - global_basis.z * .42
		var safe := PhysicsRayQueryParameters3D.create(get_eye_position(), release, PhysicsLayers.WORLD)
		if not get_world_3d().direct_space_state.intersect_ray(safe).is_empty():
			return
		var pulse := BOLT.new()
		pulse.name = &"ImpulsoCorsario"
		get_parent().add_child(pulse, true)
		pulse.setup(release, _aim - release, get_attack_damage(), self)
	_play_sound()


func _update_animation() -> void:
	if not _source_ready:
		super()
		return
	if _visual == null:
		return
	var player := _visual.get_animation_player()
	var name_source := "Idle Alert"
	var speed := 1.0
	match state:
		State.IDLE:
			name_source = "Float Idle" if _ranged else "Idle Alert"
		State.PATROL, State.CHASE:
			name_source = "Float Forward"
			speed = 1.25 if state == State.CHASE else .75
		State.ATTACK:
			name_source = "Hand Over" if _ranged or _field else "Interact"
			var clip_name := ROSTER.clip(player, name_source)
			if clip_name != &"":
				speed = player.get_animation(clip_name).length * .43 / maxf(.07, definition.attack_windup_seconds)
		State.DEAD:
			name_source = "Float Spread"
			create_tween().set_parallel(true).tween_property(_visual, ^"rotation:z", 1.18, .46)
			create_tween().tween_property(_visual, ^"position:y", -.31, .58)
	var animation := ROSTER.clip(player, name_source)
	if animation != &"":
		_visual.play(animation, .16, speed)


func _play_sound() -> void:
	if _audio != null and DisplayServer.get_name() != "headless":
		_audio.play()
