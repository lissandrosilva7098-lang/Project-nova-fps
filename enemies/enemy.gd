class_name Enemy
extends CharacterBody3D
## Inimigo básico: patrulha, percebe o jogador, persegue, ataca e morre.
##
## Comportamento por estados simples (sem navegação por malha): o inimigo
## anda em linha reta e desliza nas paredes. Todos os números vêm da
## `EnemyDefinition`, então variantes e dificuldades futuras são só dados.
##
## Estados: IDLE (parado, esperando) -> PATROL (anda até um ponto próximo) ->
## CHASE (persegue o jogador percebido) -> ATTACK (prepara e desfere o golpe)
## -> DEAD. Levar dano chama o inimigo para a briga mesmo fora do alcance de
## percepção.

signal state_changed(new_state: State, previous_state: State)
signal died(enemy: Enemy)

enum State { IDLE, PATROL, CHASE, ATTACK, DEAD }

const ACCELERATION := 18.0
const TURN_RESPONSIVENESS := 8.0
const SIGHT_CHECK_INTERVAL_SECONDS := 0.2
const ARRIVE_DISTANCE := 0.4
const DEATH_FADE_SECONDS := 0.5
const HIT_FLASH_SECONDS := 0.12
const EYE_HEIGHT := 1.4
## Altura do alvo (peito) usada na checagem de linha de visão.
const TARGET_CHEST_HEIGHT := 1.2
## O golpe ainda acerta se o alvo recuou até esta fração a mais do alcance.
const STRIKE_LENIENCY := 1.3
const IDLE_EYE_ENERGY := 1.2
const WINDUP_EYE_ENERGY := 7.0
const _TAG := "Enemy"

@export var enemy_id: StringName = &"crawler"

var definition: EnemyDefinition = null
var state: State = State.IDLE
var target: Node3D = null
## Gerador de patrulha; os testes podem fixar a semente.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _home: Vector3 = Vector3.ZERO
var _patrol_point: Vector3 = Vector3.ZERO
var _idle_timer: float = 0.0
var _sight_timer: float = 0.0
var _has_line_of_sight: bool = false
var _attack_elapsed: float = 0.0
var _attack_struck: bool = false
## Peso da cor da definição sobre o branco ao tingir a textura do corpo.
const BODY_TINT_WEIGHT := 0.12

var _body_material: StandardMaterial3D = null
var _eye_material: StandardMaterial3D = null
var _ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()

@onready var _health: HealthComponent = %Health
@onready var _visual: CharacterVisual = %Model
@onready var _eye_mesh: MeshInstance3D = %EyeMesh


func _ready() -> void:
	collision_layer = PhysicsLayers.ENEMIES
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER
	_ray_query.collision_mask = PhysicsLayers.WORLD
	rng.randomize()
	_home = global_position
	_health.damaged.connect(_on_damaged)
	_health.died.connect(_on_died)
	var loaded := DataRegistry.get_definition(EnemyDefinition.CATEGORY, enemy_id) as EnemyDefinition
	if loaded == null:
		Log.error(_TAG, "Definição de inimigo inexistente: %s" % enemy_id)
		loaded = EnemyDefinition.new()
	apply_definition(loaded)
	_idle_timer = definition.patrol_wait_seconds * rng.randf()
	_update_animation()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	_acquire_target()
	_sight_timer -= delta
	match state:
		State.IDLE:
			_process_idle(delta)
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)
	move_and_slide()


## Aplica uma definição (vida, cores e comportamento).
func apply_definition(new_definition: EnemyDefinition) -> void:
	definition = new_definition
	_health.setup(definition.max_health)
	if _body_material == null:
		_build_materials()
	# O modelo é texturizado: a cor da definição vira um tom que multiplica a textura.
	_body_material.albedo_color = Color.WHITE.lerp(definition.body_color, BODY_TINT_WEIGHT)
	_eye_material.albedo_color = definition.eye_color
	_eye_material.emission = definition.eye_color
	_eye_material.emission_energy_multiplier = IDLE_EYE_ENERGY


func get_health() -> HealthComponent:
	return _health


func get_display_name() -> String:
	if definition != null and not definition.display_name.is_empty():
		return definition.display_name
	return String(enemy_id)


## Define quem o inimigo persegue (por padrão, o nó do grupo `player`).
func set_target(new_target: Node3D) -> void:
	target = new_target


func is_dead() -> bool:
	return state == State.DEAD


# --- Percepção ---------------------------------------------------------------

func _acquire_target() -> void:
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group(&"player") as Node3D


func _is_target_alive() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var health := HealthComponent.find_on(target)
	return health == null or not health.is_dead


func _distance_to_target() -> float:
	return global_position.distance_to(target.global_position)


## Linha de visão até o peito do alvo (checada a cada 0,2 s, não a cada tick).
func _can_see_target() -> bool:
	if _sight_timer > 0.0:
		return _has_line_of_sight
	_sight_timer = SIGHT_CHECK_INTERVAL_SECONDS
	_ray_query.from = global_position + Vector3.UP * EYE_HEIGHT
	_ray_query.to = target.global_position + Vector3.UP * TARGET_CHEST_HEIGHT
	_has_line_of_sight = get_world_3d().direct_space_state.intersect_ray(_ray_query).is_empty()
	return _has_line_of_sight


func _can_detect_target() -> bool:
	if not _is_target_alive():
		return false
	return _distance_to_target() <= definition.detection_range and _can_see_target()


# --- Estados -------------------------------------------------------------------

func _process_idle(delta: float) -> void:
	_stop_horizontal(delta)
	if _can_detect_target():
		_set_state(State.CHASE)
		return
	_idle_timer -= delta
	if _idle_timer <= 0.0 and definition.patrol_radius > 0.0:
		_pick_patrol_point()
		_set_state(State.PATROL)


func _process_patrol(delta: float) -> void:
	if _can_detect_target():
		_set_state(State.CHASE)
		return
	var offset := _patrol_point - global_position
	offset.y = 0.0
	if offset.length() <= ARRIVE_DISTANCE:
		_idle_timer = definition.patrol_wait_seconds
		_set_state(State.IDLE)
		return
	_move_toward(_patrol_point, definition.move_speed * definition.patrol_speed_factor, delta)


func _process_chase(delta: float) -> void:
	if not _is_target_alive() or _distance_to_target() > definition.lose_target_range:
		_idle_timer = definition.patrol_wait_seconds
		_set_state(State.IDLE)
		return
	if _distance_to_target() <= definition.attack_range:
		_begin_attack()
		return
	_move_toward(target.global_position, definition.move_speed, delta)


func _process_attack(delta: float) -> void:
	_stop_horizontal(delta)
	if _is_target_alive():
		_face(target.global_position, delta)
	_attack_elapsed += delta
	if not _attack_struck:
		var progress := clampf(_attack_elapsed / maxf(definition.attack_windup_seconds, 0.01), 0.0, 1.0)
		_eye_material.emission_energy_multiplier = lerpf(IDLE_EYE_ENERGY, WINDUP_EYE_ENERGY, progress)
		if _attack_elapsed >= definition.attack_windup_seconds:
			_strike()
	elif _attack_elapsed >= definition.attack_windup_seconds + definition.attack_cooldown_seconds:
		_eye_material.emission_energy_multiplier = IDLE_EYE_ENERGY
		_set_state(State.CHASE)


func _begin_attack() -> void:
	_attack_elapsed = 0.0
	_attack_struck = false
	_set_state(State.ATTACK)


func _strike() -> void:
	_attack_struck = true
	_eye_material.emission_energy_multiplier = IDLE_EYE_ENERGY
	if not _is_target_alive():
		return
	if _distance_to_target() > definition.attack_range * STRIKE_LENIENCY:
		return
	var health := HealthComponent.find_on(target)
	if health != null:
		health.apply_damage(DamageInfo.create(definition.attack_damage, self, target.global_position))


func _set_state(new_state: State) -> void:
	if new_state == state:
		return
	var previous_state := state
	state = new_state
	_update_animation()
	state_changed.emit(state, previous_state)


## Animação de acordo com o estado (o visual não interfere na IA).
func _update_animation() -> void:
	if _visual == null:
		return
	match state:
		State.IDLE:
			_visual.play(&"idle")
		State.PATROL:
			_visual.play(&"walk", 0.25, 0.8)
		State.CHASE:
			_visual.play(&"walk", 0.2, 1.25)
		State.ATTACK:
			_visual.play(&"attack", 0.1, 1.6)
		State.DEAD:
			_visual.play(&"hurt_heavy", 0.1)


# --- Movimento -------------------------------------------------------------------

func _pick_patrol_point() -> void:
	var angle := rng.randf() * TAU
	var radius := definition.patrol_radius * sqrt(rng.randf())
	_patrol_point = _home + Vector3(cos(angle), 0.0, sin(angle)) * radius


func _move_toward(point: Vector3, speed: float, delta: float) -> void:
	var direction := point - global_position
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		direction = direction.normalized()
	velocity.x = move_toward(velocity.x, direction.x * speed, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, ACCELERATION * delta)
	_face(point, delta)


func _stop_horizontal(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, 0.0, ACCELERATION * delta)


func _face(point: Vector3, delta: float) -> void:
	var direction := point - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return
	var wanted_yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, wanted_yaw, 1.0 - exp(-TURN_RESPONSIVENESS * delta))


# --- Vida --------------------------------------------------------------------------

func _on_damaged(info: DamageInfo, _applied: float) -> void:
	_flash_hit()
	if state == State.IDLE or state == State.PATROL:
		if info.source is Node3D and target == null:
			target = info.source as Node3D
		if _is_target_alive():
			_set_state(State.CHASE)


func _on_died(_info: DamageInfo) -> void:
	_set_state(State.DEAD)
	velocity = Vector3.ZERO
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	died.emit(self)
	EventBus.enemy_killed.emit(enemy_id)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, DEATH_FADE_SECONDS)
	tween.tween_callback(queue_free)


func _flash_hit() -> void:
	_visual.flash(0.8, HIT_FLASH_SECONDS)


func _build_materials() -> void:
	# O visual já tem a própria cópia do material (tingir e piscar sem afetar os outros).
	_body_material = _visual.get_material()
	_eye_material = _duplicate_material(_eye_mesh)
	_eye_material.emission_enabled = true
	_eye_mesh.material_override = _eye_material


func _duplicate_material(mesh_instance: MeshInstance3D) -> StandardMaterial3D:
	var source := mesh_instance.get_active_material(0) as StandardMaterial3D
	if source == null:
		return StandardMaterial3D.new()
	return source.duplicate() as StandardMaterial3D
