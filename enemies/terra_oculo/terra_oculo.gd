extends Enemy
## Scout: short, readable ionic pulses followed by a bounded evasive retreat.
## Shared Enemy owns perception, obstacle/floor traversal, damage, death and loot.
## Hover is visual; the ground-following gameplay body cannot ignore terrain.

const HOVER_HEIGHT := 0.94
const CHARGE_CLIP_LENGTH := 0.50
const RETREAT_DISTANCE := 1.65
const RETREAT_DURATION := 0.72
const HOME_TETHER := 21.0

var _retreat_destination := Vector3.ZERO
var _retreat_remaining := 0.0
var _returning_home := false
var _lens: StandardMaterial3D


func _ready() -> void:
	super()
	var pieces := _visual.find_children("*", "MeshInstance3D", true, false)
	if not pieces.is_empty():
		_lens = (pieces[0] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	_set_eye_energy(IDLE_EYE_ENERGY)


func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.DEAD or _simulation_suspended:
		return
	# The imported skeleton owns hover/tilt. Remove the generic walking bob.
	_visual.position.y = move_toward(_visual.position.y, 0.13 if is_gravity_pinned() else HOVER_HEIGHT, 4.1 * delta)
	_visual.rotation.x = 0.0
	_visual.rotation.z = 0.0


func get_eye_position() -> Vector3:
	return global_position + Vector3.UP * HOVER_HEIGHT - global_basis.z * 0.30


func _set_eye_energy(amount: float) -> void:
	super(amount)
	if _lens != null:
		_lens.emission_energy_multiplier = amount * 0.65


func _process_chase(delta: float) -> void:
	if global_position.distance_squared_to(_home) > HOME_TETHER * HOME_TETHER:
		_returning_home = true
		_contact_time = 0.0
		_has_line_of_sight = false
	if _returning_home:
		var trail := _home - global_position
		trail.y = 0.0
		if trail.length_squared() > 2.25:
			_move_toward(_home, definition.move_speed * 0.64, delta)
			return
		_returning_home = false
		_sight_timer = 0.0
		_stop_horizontal(delta)
		_set_state(State.IDLE)
		return
	super(delta)


func _begin_attack() -> void:
	_retreat_remaining = 0.0
	super()


func _strike() -> void:
	# Parent rechecks world occlusion at impact, even with cached perception.
	# The warning and the retreat still play on a miss.
	super()
	_visual.play(&"pulse", 0.05)
	var flee := global_position - target.global_position if is_instance_valid(target) else global_basis.z
	flee.y = 0.0
	flee = flee.normalized() if not flee.is_zero_approx() else global_basis.z
	_retreat_destination = global_position + flee * RETREAT_DISTANCE
	_retreat_remaining = RETREAT_DURATION


func _process_attack(delta: float) -> void:
	# Let the pulse play its onset before taking over the same attack timer.
	# Calling the base brake as well would counteract retreat acceleration.
	if not _attack_struck or _retreat_remaining <= 0.0 or not _is_target_alive() \
			or _attack_elapsed < definition.attack_windup_seconds + 0.24 \
			or _attack_elapsed + delta >= definition.attack_windup_seconds + get_attack_recovery():
		super(delta)
		return
	_attack_elapsed += delta
	_retreat_remaining -= delta
	var offset := _retreat_destination - global_position
	offset.y = 0.0
	if offset.length_squared() < 0.14:
		_retreat_remaining = 0.0
		_stop_horizontal(delta)
		_visual.play(&"scan", 0.14)
		return
	if _visual.get_current_animation() != &"evade":
		_visual.play(&"evade", 0.08, 1.4)
	_move_toward(_retreat_destination, minf(offset.length() * 3.6, definition.move_speed * 0.87), delta)


func _update_animation() -> void:
	if _visual == null:
		return
	match state:
		State.IDLE:
			_visual.play(&"idle", 0.14)
		State.PATROL:
			_visual.play(&"scan", 0.14)
		State.CHASE:
			_visual.play(&"scan", 0.14, 1.28)
		State.ATTACK:
			_visual.play(&"charge", 0.07, CHARGE_CLIP_LENGTH / maxf(definition.attack_windup_seconds, 0.05))
		State.DEAD:
			_visual.play(&"hurt", 0.05)


func _on_died(info: DamageInfo) -> void:
	_retreat_remaining = 0.0
	super(info)
	create_tween().tween_property(_visual, "position:y", 0.25, DEATH_FADE_SECONDS)
