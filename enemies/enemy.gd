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
## Emitido a cada dano recebido, antes da reação da IA. Gancho para efeitos e
## áudio de impacto no inimigo: `info.hit_position` e `info.hit_normal` são o
## ponto e a normal do acerto na cápsula (preenchidos pela arma), `info.source`
## é quem atirou e `applied` é o dano efetivo (> 0). Vale para qualquer
## `WeaponDefinition`: o inimigo não conhece a arma, só o `DamageInfo`.
signal hit_received(info: DamageInfo, applied: float)

enum State { IDLE, PATROL, CHASE, ATTACK, DEAD }

const ACCELERATION := 18.0
const TURN_RESPONSIVENESS := 8.0
const SIGHT_CHECK_INTERVAL_SECONDS := 0.2
const ARRIVE_DISTANCE := 0.4
const DEATH_FADE_SECONDS := 0.5
const HIT_FLASH_SECONDS := 0.12
const EYE_HEIGHT := 1.4
## Alturas no alvo, a partir dos pés (a origem do jogador). Conferidas com o
## protagonista da Fase 02.4 (1,86 m com as orelhas do capacete; cápsula de
## 1,8 m): osso `chest` a 1,24 m e tronco de 1,07 a 1,54 m; osso `head` a 1,58 m
## e capacete de 1,54 a 1,86 m. As duas ficam dentro da cápsula.
## Peito: linha de visão principal e ponto do golpe.
const TARGET_CHEST_HEIGHT := 1.2
## Cabeça: segunda checagem de visão (só a cabeça aparecendo atrás de cobertura).
const TARGET_HEAD_HEIGHT := 1.6
## O golpe ainda acerta se o alvo recuou até esta fração a mais do alcance.
const STRIKE_LENIENCY := 1.3
## Na perseguição, o inimigo freia para parar a esta fração do alcance do golpe.
## Sem a frenagem ele chegava a 3,6 m/s e, ao atacar, ainda deslizava ~0,4 m:
## parava a ~1,27 m do jogador, perto demais (o cano da arma do jogador ficava
## dentro da cápsula do inimigo e o tiro não contava).
const ATTACK_STOP_FRACTION := 0.95
const IDLE_EYE_ENERGY := 1.2
const WINDUP_EYE_ENERGY := 7.0
const _TAG := "Enemy"

@export var enemy_id: StringName = &"crawler"

var definition: EnemyDefinition = null
var state: State = State.IDLE
var target: Node3D = null
## Gerador de patrulha; os testes podem fixar a semente.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _stride_phase := 0.0
var _has_aurora_rig_motion := false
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


func _enter_tree() -> void:
	if enemy_id in [&"cyclop", &"scolitex", &"knighty", &"wolf"]:
		var visual := %Model as CharacterVisual
		var asset_path := "res://assets/models/enemies/aurora/%s.glb" % enemy_id
		if not ResourceLoader.exists(asset_path):
			return
		visual.model_scene = load(asset_path)
		visual.material = null
		visual.scale = Vector3.ONE
		(%EyeMesh as MeshInstance3D).hide()


func _ready() -> void:
	add_to_group(&"radar_hostiles")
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
	var real_lens := AuroraEnemyAppearance.install(_visual, enemy_id)
	if real_lens != null:
		_eye_material = real_lens
		_update_eye_color()
	_has_aurora_rig_motion = AuroraEnemyMotion.install(_visual, enemy_id)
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
	if _has_aurora_rig_motion:
		_update_rigged_gait_speed()
	elif enemy_id != &"crawler" and _visual.material == null:
		var speed := Vector2(velocity.x, velocity.z).length()
		_stride_phase = fmod(_stride_phase + delta * (2.0 + 2.2 * speed), TAU)
		var stride := minf(speed / definition.move_speed, 1.0)
		_visual.position.y = absf(sin(_stride_phase)) * (0.011 + 0.058 * stride)
		_visual.rotation.z = sin(_stride_phase) * 0.035 * stride
		_visual.rotation.x = -0.12 * sin(PI * clampf(_attack_elapsed / maxf(definition.attack_windup_seconds, 0.01), 0.0, 1.0)) if state == State.ATTACK else 0.0


## Aplica uma definição (vida, cores e comportamento).
func apply_definition(new_definition: EnemyDefinition) -> void:
	definition = new_definition
	_health.setup(definition.max_health)
	if _body_material == null:
		_build_materials()
	# O modelo é texturizado: a cor da definição vira um tom que multiplica a textura.
	_body_material.albedo_color = Color.WHITE.lerp(definition.body_color, BODY_TINT_WEIGHT)
	_update_eye_color()


func _update_eye_color() -> void:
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
	if target is Player and (target as Player).is_cloaked():
		return false
	var health := HealthComponent.find_on(target)
	return health == null or not health.is_dead


func _distance_to_target() -> float:
	return global_position.distance_to(target.global_position)


## Ponto do alvo para onde o inimigo olha e golpeia (peito, ou cabeça).
func get_target_point(head: bool = false) -> Vector3:
	if target == null or not is_instance_valid(target):
		return global_position
	return target.global_position + Vector3.UP * (TARGET_HEAD_HEIGHT if head else TARGET_CHEST_HEIGHT)


## Posição dos olhos do inimigo (origem dos raios de visão).
func get_eye_position() -> Vector3:
	return global_position + Vector3.UP * EYE_HEIGHT


## Linha de visão até o peito do alvo ou, se ele estiver encoberto, até a cabeça
## (checada a cada 0,2 s, não a cada tick). Os raios só enxergam a camada de
## mundo: o corpo do jogador, a capa e outros inimigos não bloqueiam.
func _can_see_target() -> bool:
	if _sight_timer > 0.0:
		return _has_line_of_sight
	_sight_timer = SIGHT_CHECK_INTERVAL_SECONDS
	_has_line_of_sight = _is_point_visible(get_target_point()) or _is_point_visible(get_target_point(true))
	return _has_line_of_sight


func _is_point_visible(point: Vector3) -> bool:
	_ray_query.from = get_eye_position()
	_ray_query.to = point
	return get_world_3d().direct_space_state.intersect_ray(_ray_query).is_empty()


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
	var distance := _distance_to_target()
	if distance <= definition.attack_range:
		_begin_attack()
		return
	_move_toward(target.global_position, _chase_speed(distance), delta)


## Velocidade de chegada: com a desaceleração de `ACCELERATION`, o inimigo para
## perto de `ATTACK_STOP_FRACTION` do alcance do golpe em vez de passar dele.
func _chase_speed(distance: float) -> float:
	var room := maxf(distance - definition.attack_range * ATTACK_STOP_FRACTION, 0.0)
	return minf(definition.move_speed, sqrt(2.0 * ACCELERATION * room))


func _process_attack(delta: float) -> void:
	_stop_horizontal(delta)
	if not _is_target_alive():
		_eye_material.emission_energy_multiplier = IDLE_EYE_ENERGY
		_set_state(State.IDLE)
		return
	else:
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
		# O golpe acerta o peito (não os pés, que são a origem do jogador); a normal
		# aponta do alvo para o inimigo, para indicadores de direção do dano.
		var point := get_target_point()
		var info := DamageInfo.create(definition.attack_damage, self, point)
		var toward_enemy := global_position - target.global_position
		toward_enemy.y = 0.0
		info.hit_normal = toward_enemy.normalized() if toward_enemy.length_squared() > 0.0001 else Vector3.UP
		health.apply_damage(info)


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
			_visual.play(&"run" if _visual.has_animation(&"run") else &"walk", 0.2, 1.25)
		State.ATTACK:
			var speed := AuroraEnemyMotion.STRIKE_TIME / maxf(definition.attack_windup_seconds, 0.05) if _has_aurora_rig_motion else 1.6
			_visual.play(&"attack", 0.1, speed)
		State.DEAD:
			_visual.play(&"hurt_heavy", 0.1)


## Sem adicionar passada quando a criatura fica presa em um obstáculo.
func _update_rigged_gait_speed() -> void:
	if state != State.PATROL and state != State.CHASE:
		return
	if _visual.get_current_animation() not in [&"walk", &"run"]:
		return
	var speed := get_real_velocity()
	var target_speed := definition.move_speed * (definition.patrol_speed_factor if state == State.PATROL else 1.0)
	var fraction := Vector2(speed.x, speed.z).length() / maxf(target_speed, 0.05)
	_visual.get_animation_player().speed_scale = clampf(fraction, 0.0, 1.35)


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

func _on_damaged(info: DamageInfo, applied: float) -> void:
	_flash_hit()
	hit_received.emit(info, applied)
	if state == State.IDLE or state == State.PATROL:
		if info.source is Node3D and target == null:
			target = info.source as Node3D
		if _is_target_alive():
			_set_state(State.CHASE)

	# O bote precisa continuar legível até o golpe. Durante ele, o clarão
	# continua sinalizando dano sem reiniciar a preparação visual.
	if _visual.has_animation(&"hurt") and not _health.is_dead and (state != State.ATTACK or not (_has_aurora_rig_motion or enemy_id == &"wolf")):
		_visual.play(&"hurt", 0.06, 2.1 if enemy_id == &"wolf" else 1.0)
		if not _visual.get_animation_player().animation_finished.is_connected(_after_hurt):
			_visual.get_animation_player().animation_finished.connect(_after_hurt)

func _after_hurt(clip: StringName) -> void:
	if clip == &"hurt" and state != State.DEAD:
		_update_animation()


func _on_died(_info: DamageInfo) -> void:
	_set_state(State.DEAD)
	_eye_material.emission_energy_multiplier = 0.0
	velocity = Vector3.ZERO
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var pickup := preload("res://combat/ammo_pickup.tscn").instantiate() as Area3D
	pickup.position = position + Vector3.UP * 0.35
	get_parent().call_deferred(&"add_child", pickup)
	died.emit(self)
	EventBus.enemy_killed.emit(enemy_id)
	EventBus.enemy_defeated.emit(enemy_id, global_position, false)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, DEATH_FADE_SECONDS)
	tween.tween_callback(queue_free)


func _flash_hit() -> void:
	# O backend sem renderizador acusa RID nulo ao remover o overlay de
	# uma malha GLB com materiais por superfície. Não há flash para desenhar
	# nesse backend; a reação animada continua rodando e sendo testada.
	if _visual.material == null and DisplayServer.get_name() == "headless":
		return
	_visual.flash(0.8, HIT_FLASH_SECONDS)


func _build_materials() -> void:
	# O visual já tem a própria cópia do material (tingir e piscar sem afetar os outros).
	_body_material = _visual.get_material()
	if _body_material == null:
		_body_material = StandardMaterial3D.new()
	_eye_material = _duplicate_material(_eye_mesh)
	_eye_material.emission_enabled = true
	_eye_mesh.material_override = _eye_material


func _duplicate_material(mesh_instance: MeshInstance3D) -> StandardMaterial3D:
	var source := mesh_instance.get_active_material(0) as StandardMaterial3D
	if source == null:
		return StandardMaterial3D.new()
	return source.duplicate() as StandardMaterial3D

