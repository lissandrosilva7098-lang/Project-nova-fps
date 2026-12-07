class_name Enemy
extends CharacterBody3D
## Patrulha, investiga o último contato, desvia obstáculos e sobe desníveis
## baixos quando há apoio e espaço para a cápsula. Variantes usam EnemyDefinition.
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
const TARGET_MEMORY_SECONDS := 3.6
const ZENITH_CONTACT_SECONDS := 9.0
# Floors are already correct for the capsule; these variants' own animated
# feet/lowest parts extend below their authored origins. Keep the collider
# unchanged, calibrating only the visible model by clip.
const VISUAL_FOOT_CLEARANCE := {
	&"city_soldier": {&"default": 0.018},
	&"crawler": {&"default": 0.028},
	&"cyclop": {&"default": 0.086, &"walk": 0.106, &"run": 0.096, &"attack": 0.139},
	&"scolitex": {&"default": 0.017, &"walk": 0.0, &"run": 0.068},
	&"wolf": {&"default": 0.0, &"walk": 0.146, &"run": 0.146, &"attack": 0.041},
}
const ZenithRoutes := preload("res://world/arena/zenith_enemy_routes.gd")
const MAX_ATTACK_ELEVATION := 0.75
const Traversal := preload("res://enemies/enemy_traversal.gd")
const BatedorStyle := preload("res://enemies/batedor_melee_style.gd")
const CITY_SOLDIER_ID := &"city_soldier"
const CITY_SOLDIER_MODEL := "res://assets/thirdparty/city_soldier/city_soldier_enemy.glb"
const NATIVE_MODELS := {
	&"carapaca": ["res://assets/models/enemies/quaternius/carapaca.glb", 0.76, 0.98, 0.52],
	&"trilobita": ["res://assets/models/enemies/quaternius/trilobita.glb", 0.65, 1.32, 0.52],
}

@export var enemy_id: StringName = &"crawler"
## Zero mantém o comportamento sempre ativo (inimigos das missões/testes).
@export var simulation_radius: float = 0.0

var definition: EnemyDefinition = null
var _combat_level := 1
var _gravity_pin_left := 0.0
var _gravity_pin_source := 0
var state: State = State.IDLE
var target: Node3D = null
## Gerador de patrulha; os testes podem fixar a semente.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _stride_phase := 0.0
var _visual_clearance := 0.0
var _has_aurora_rig_motion := false
var _native_motion := false
var _native_material: StandardMaterial3D
var _native_eye_height := EYE_HEIGHT
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _home: Vector3 = Vector3.ZERO
var _patrol_point: Vector3 = Vector3.ZERO
var _idle_timer: float = 0.0
var _sight_timer: float = 0.0
var _has_line_of_sight: bool = false
var _attack_elapsed: float = 0.0
var _attack_struck: bool = false
var _batedor_style: BatedorStyle = null
var _traversal := Traversal.new()
var _zenith_routes := ZenithRoutes.new()
var _in_zenith := false
var _last_contact := Vector3.ZERO
var _contact_time := 0.0
var _move_heading := Vector3.ZERO
var _patrol_time := 0.0
var _simulation_suspended := false
## Peso da cor da definição sobre o branco ao tingir a textura do corpo.
const BODY_TINT_WEIGHT := 0.12

var _body_material: StandardMaterial3D = null
var _eye_material: StandardMaterial3D = null
var _ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()

@onready var _health: HealthComponent = %Health
@onready var _visual: CharacterVisual = %Model
@onready var _eye_mesh: MeshInstance3D = %EyeMesh


static func model_resource_path(id: StringName) -> String:
	if id == CITY_SOLDIER_ID:
		return CITY_SOLDIER_MODEL
	if NATIVE_MODELS.has(id):
		return String(NATIVE_MODELS[id][0])
	if id in [&"cyclop", &"scolitex", &"knighty", &"wolf"]:
		return "res://assets/models/enemies/aurora/%s.glb" % id
	return ""


func _enter_tree() -> void:
	if enemy_id == CITY_SOLDIER_ID:
		var soldier_scene := load(model_resource_path(enemy_id)) as PackedScene
		if soldier_scene != null:
			var soldier_visual := %Model as CharacterVisual
			soldier_visual.model_scene = soldier_scene
			soldier_visual.material = null
			soldier_visual.scale = Vector3.ONE
			soldier_visual.rotation.y = PI
			(%EyeMesh as MeshInstance3D).hide()
		return
	if NATIVE_MODELS.has(enemy_id):
		var props: Array = NATIVE_MODELS[enemy_id]
		var native_visual := %Model as CharacterVisual
		native_visual.model_scene = load(model_resource_path(enemy_id)) as PackedScene
		native_visual.material = null
		native_visual.scale = Vector3.ONE * float(props[1])
		native_visual.rotation.y = PI
		_native_eye_height = float(props[2])
		var collider := get_node("CollisionShape") as CollisionShape3D
		var native_capsule := collider.shape.duplicate() as CapsuleShape3D
		native_capsule.radius = float(props[3])
		if enemy_id == &"carapaca":
			native_capsule.height = 1.18
		collider.shape = native_capsule
		collider.position.y = native_capsule.height * 0.5
		(%EyeMesh as MeshInstance3D).hide()
		return
	if enemy_id in [&"cyclop", &"scolitex", &"knighty", &"wolf"]:
		var visual := %Model as CharacterVisual
		var asset_path := model_resource_path(enemy_id)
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
	_traversal.configure(PhysicsLayers.WORLD)
	var zenith := ZenithRoutes.locate(self)
	_in_zenith = zenith != null
	_zenith_routes.bind(zenith)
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
	_native_motion = (NATIVE_MODELS.has(enemy_id) or enemy_id == CITY_SOLDIER_ID) and _visual.has_animation(&"walk")
	if enemy_id == CITY_SOLDIER_ID and _native_motion:
		_batedor_style = BatedorStyle.new()
	if _native_motion and enemy_id != CITY_SOLDIER_ID:
		for mesh: MeshInstance3D in _visual.find_children("*", "MeshInstance3D", true, false):
			if _native_material == null:
				var source := mesh.get_active_material(0) as StandardMaterial3D
				if source != null:
					_native_material = source.duplicate() as StandardMaterial3D
			if _native_material != null:
				mesh.material_override = _native_material
		_set_eye_energy(IDLE_EYE_ENERGY)
	_idle_timer = definition.patrol_wait_seconds * rng.randf()
	_update_animation()
	_visual_clearance = _visual_floor_offset()
	_visual.position.y = _visual_clearance


func apply_gravity_pin(cookie: int, seconds: float) -> void:
	if state == State.DEAD or seconds <= 0.0:
		return
	if not is_gravity_pinned():
		_traversal.interrupt()
		if state == State.ATTACK:
			_attack_struck = true
			_set_eye_energy(IDLE_EYE_ENERGY)
			_set_state(State.CHASE)
	_gravity_pin_source = cookie
	_gravity_pin_left = maxf(_gravity_pin_left, seconds)


var _repelled_planar := Vector3.ZERO
var _repelled_seconds := 0.0


func repel_from_gravity(origin: Vector3, speed: float) -> void:
	if state == State.DEAD or speed <= 0.0:
		return
	var displacement := global_position - origin
	displacement.y = 0.0
	_repelled_planar = displacement.normalized() * speed
	_repelled_seconds = 0.34
	_traversal.interrupt()
	if state == State.ATTACK:
		_attack_struck = true
		_set_eye_energy(IDLE_EYE_ENERGY)
		_set_state(State.CHASE)


func release_gravity_pin(cookie: int) -> void:
	if _gravity_pin_source == cookie:
		_gravity_pin_left = 0.0
		_gravity_pin_source = 0


func is_gravity_pinned() -> bool:
	return _gravity_pin_left > 0.0


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if is_gravity_pinned():
		_gravity_pin_left = maxf(0.0, _gravity_pin_left - delta)
		_move_heading = Vector3.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y = -0.35 if is_on_floor() else maxf(minf(0.0, velocity.y) - _gravity * 3.25 * delta, -18.0)
		move_and_slide()
		return
	if _repelled_seconds > 0.0:
		velocity.x = _repelled_planar.x * (_repelled_seconds / 0.34)
		velocity.z = _repelled_planar.z * (_repelled_seconds / 0.34)
		velocity.y -= _gravity * delta
		move_and_slide()
		_repelled_seconds = maxf(0.0, _repelled_seconds - delta)
		return
	_acquire_target()
	var suspended := simulation_radius > 0.0 and is_instance_valid(target) and is_on_floor() \
		and (state == State.IDLE or state == State.PATROL) \
		and global_position.distance_squared_to(target.global_position) > simulation_radius * simulation_radius
	if suspended != _simulation_suspended:
		_simulation_suspended = suspended
		var animation := _visual.get_animation_player()
		if animation != null:
			animation.active = not suspended
		_sight_timer = 0.0
	if suspended:
		velocity = Vector3.ZERO
		return
	if _traversal.advance_traversal(self, delta):
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	_sight_timer -= delta
	_move_heading = Vector3.ZERO
	match state:
		State.IDLE:
			_process_idle(delta)
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)
	if _traversal.advance_traversal(self, delta):
		return
	_traversal.try_step(self, _move_heading)
	move_and_slide()
	_visual_clearance = lerpf(_visual_clearance, _visual_floor_offset(), 1.0 - exp(-17.0 * delta))
	_visual.position.y = _visual_clearance
	if _batedor_style != null:
		var lean := 0.0
		if state == State.ATTACK and _attack_struck and is_on_floor():
			lean = _batedor_style.recovery_lean(_attack_elapsed - definition.attack_windup_seconds,
				get_attack_recovery())
		_visual.rotation.z = lerpf(_visual.rotation.z, lean, 1.0 - exp(-20.0 * delta))
	if _has_aurora_rig_motion or _native_motion:
		_update_rigged_gait_speed()
	elif enemy_id != &"crawler" and _visual.material == null:
		var speed := Vector2(velocity.x, velocity.z).length()
		_stride_phase = fmod(_stride_phase + delta * (2.0 + 2.2 * speed), TAU)
		var stride := minf(speed / definition.move_speed, 1.0)
		# Lobo already puts its weight into the imported rigid-leg gait;
		# a second procedural bob would visibly float the corrected paws.
		if enemy_id != &"wolf" or _visual.get_current_animation() not in [&"walk", &"run"]:
			_visual.position.y += absf(sin(_stride_phase)) * (0.011 + 0.058 * stride)
		_visual.rotation.z = sin(_stride_phase) * 0.035 * stride
		_visual.rotation.x = -0.12 * sin(PI * clampf(_attack_elapsed / maxf(definition.attack_windup_seconds, 0.01), 0.0, 1.0)) if state == State.ATTACK else 0.0


func _visual_floor_offset() -> float:
	if not VISUAL_FOOT_CLEARANCE.has(enemy_id):
		return 0.0
	var by_clip: Dictionary = VISUAL_FOOT_CLEARANCE[enemy_id]
	return float(by_clip.get(_visual.get_current_animation(), by_clip[&"default"]))


func get_combat_level() -> int:
	return _combat_level


func get_attack_damage() -> float:
	return definition.attack_damage * EnemyCombatProfile.damage_factor(_combat_level)


func get_attack_recovery() -> float:
	return definition.attack_cooldown_seconds * EnemyCombatProfile.recovery_factor(_combat_level)


## Projeção para disparos e magia: usa somente a velocidade horizontal observada.
## O ator escolhe quando travar a mira; não há rastreamento após o lançamento.
func _lead_visible_target(point: Vector3, projectile_speed: float, is_field: bool) -> Vector3:
	var moving := target as CharacterBody3D
	if moving == null:
		return point
	var motion := moving.get_real_velocity()
	var offset := EnemyCombatProfile.field_offset(motion, _combat_level) if is_field \
		else EnemyCombatProfile.projectile_offset(global_position.distance_to(point), projectile_speed, motion, _combat_level)
	if offset.is_zero_approx():
		return point
	var predicted := point + offset
	return predicted if _is_point_visible(predicted) else point


## Aplica uma definição (vida, cores e comportamento).
func apply_definition(new_definition: EnemyDefinition) -> void:
	definition = new_definition
	_combat_level = EnemyCombatProfile.bounded_level(PlayerData.get_level())
	_health.setup(definition.max_health * EnemyCombatProfile.health_factor(_combat_level))
	if _body_material == null:
		_build_materials()
	# O modelo é texturizado: a cor da definição vira um tom que multiplica a textura.
	_body_material.albedo_color = Color.WHITE.lerp(definition.body_color, BODY_TINT_WEIGHT)
	_update_eye_color()


func _update_eye_color() -> void:
	_eye_material.albedo_color = definition.eye_color
	_eye_material.emission = definition.eye_color
	_set_eye_energy(IDLE_EYE_ENERGY)


func _set_eye_energy(amount: float) -> void:
	_eye_material.emission_energy_multiplier = amount
	if _native_material != null:
		_native_material.emission_energy_multiplier = clampf(amount * 0.6, 0.0, 4.5)


func get_health() -> HealthComponent:
	return _health


func get_display_name() -> String:
	if definition != null and not definition.display_name.is_empty():
		return definition.display_name
	return String(enemy_id)


## Define quem o inimigo persegue (por padrão, o nó do grupo `player`).
func set_target(new_target: Node3D) -> void:
	target = new_target
	_has_line_of_sight = false
	_sight_timer = 0.0
	_contact_time = 0.0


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
	var height := TARGET_HEAD_HEIGHT if head else TARGET_CHEST_HEIGHT
	if target is Player and (target as Player).is_crouched():
		height -= 0.51
	return target.global_position + Vector3.UP * height


## Posição dos olhos do inimigo (origem dos raios de visão).
func get_eye_position() -> Vector3:
	return global_position + Vector3.UP * _native_eye_height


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
	if _distance_to_target() <= definition.detection_range and _can_see_target():
		_remember_target()
		return true
	return false


func _remember_target() -> void:
	_last_contact = target.global_position
	_contact_time = ZENITH_CONTACT_SECONDS if _in_zenith else TARGET_MEMORY_SECONDS


func _can_reach_target(strike_range: float) -> bool:
	return absf(target.global_position.y - global_position.y) <= MAX_ATTACK_ELEVATION \
		and _distance_to_target() <= strike_range and _is_point_visible(get_target_point())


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
	_patrol_time -= delta
	if offset.length() <= ARRIVE_DISTANCE or _patrol_time <= 0.0:
		_idle_timer = definition.patrol_wait_seconds
		_set_state(State.IDLE)
		return
	_move_toward(_patrol_point, definition.move_speed * definition.patrol_speed_factor, delta)


func _process_chase(delta: float) -> void:
	if not _is_target_alive() or _distance_to_target() > definition.lose_target_range:
		_idle_timer = definition.patrol_wait_seconds
		_set_state(State.IDLE)
		return
	var visible_now := _can_see_target()
	if visible_now:
		_remember_target()
	else:
		_contact_time -= delta
		if _contact_time <= 0.0:
			_idle_timer = definition.patrol_wait_seconds
			_set_state(State.IDLE)
			_stop_horizontal(delta)
			return
	if visible_now and _can_reach_target(definition.attack_range):
		_begin_attack()
		return
	var destination := target.global_position if visible_now else _last_contact
	if _traversal.try_begin_mantle(self, destination, delta) or _traversal.try_begin_descent(self, destination):
		return
	var distance := global_position.distance_to(destination)
	if not visible_now and distance <= ARRIVE_DISTANCE:
		# Mantém posição no último contato, examinando o local até expirar.
		_stop_horizontal(delta)
		_face(_last_contact, delta)
		return
	# A chegada suave serve ao golpe, não a alvos encobertos ou acima de
	# um degrau: parar longe nesses casos impediria a cápsula de subi-lo.
	var speed := _chase_speed(distance) if visible_now and distance > definition.attack_range else definition.move_speed
	_move_toward(destination, speed, delta)


## Velocidade de chegada: com a desaceleração de `ACCELERATION`, o inimigo para
## perto de `ATTACK_STOP_FRACTION` do alcance do golpe em vez de passar dele.
func _chase_speed(distance: float) -> float:
	var room := maxf(distance - definition.attack_range * ATTACK_STOP_FRACTION, 0.0)
	return minf(definition.move_speed, sqrt(2.0 * ACCELERATION * room))


func _process_attack(delta: float) -> void:
	_stop_horizontal(delta)
	if not _is_target_alive():
		_set_eye_energy(IDLE_EYE_ENERGY)
		_set_state(State.IDLE)
		return
	var next_progress := (_attack_elapsed + delta) / maxf(definition.attack_windup_seconds, 0.01)
	if _batedor_style == null or _batedor_style.can_track(next_progress, -global_basis.z):
		_face(target.global_position, delta)
	_attack_elapsed += delta
	if not _attack_struck:
		var progress := clampf(_attack_elapsed / maxf(definition.attack_windup_seconds, 0.01), 0.0, 1.0)
		_set_eye_energy(lerpf(IDLE_EYE_ENERGY, WINDUP_EYE_ENERGY, progress))
		if _attack_elapsed >= definition.attack_windup_seconds:
			_strike()
	elif _attack_elapsed >= definition.attack_windup_seconds + get_attack_recovery():
		_set_eye_energy(IDLE_EYE_ENERGY)
		_set_state(State.CHASE)
	elif _batedor_style != null and is_on_floor():
		var step := _batedor_style.recovery_velocity(_attack_elapsed - definition.attack_windup_seconds,
			get_attack_recovery())
		# Não iniciar o passo lateral para fora de um piso ou passarela.
		if step.length_squared() > 0.0001 and test_move(global_transform.translated(step * 0.18), Vector3.DOWN * 0.40):
			velocity.x = step.x
			velocity.z = step.z


func _begin_attack() -> void:
	_attack_elapsed = 0.0
	_attack_struck = false
	if _batedor_style != null:
		_batedor_style.begin(-global_basis.z)
	_set_state(State.ATTACK)


func _strike() -> void:
	_attack_struck = true
	_set_eye_energy(IDLE_EYE_ENERGY)
	if not _is_target_alive():
		return
	if _batedor_style != null and not _batedor_style.can_strike(target.global_position - global_position):
		return
	if not _can_reach_target(definition.attack_range * STRIKE_LENIENCY):
		return
	var health := HealthComponent.find_on(target)
	if health != null:
		# O golpe acerta o peito (não os pés, que são a origem do jogador); a normal
		# aponta do alvo para o inimigo, para indicadores de direção do dano.
		var point := get_target_point()
		var info := DamageInfo.create(get_attack_damage(), self, point)
		var toward_enemy := global_position - target.global_position
		toward_enemy.y = 0.0
		info.hit_normal = toward_enemy.normalized() if toward_enemy.length_squared() > 0.0001 else Vector3.UP
		health.apply_damage(info)


func _set_state(new_state: State) -> void:
	if new_state == state:
		return
	var previous_state := state
	state = new_state
	if state == State.DEAD and _batedor_style != null and _visual != null:
		_visual.rotation.z = 0.0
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
			if _native_motion and _visual.has_animation(&"attack"):
				var clip := _visual.get_animation_player().get_animation(&"attack")
				var strike_fraction := BatedorStyle.ANIMATION_STRIKE_FRACTION if _batedor_style != null else 0.5
				speed = clip.length * strike_fraction / maxf(definition.attack_windup_seconds, 0.05)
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
	_patrol_time = 3.0 + radius / maxf(definition.move_speed * definition.patrol_speed_factor, 0.1)


func _move_toward(point: Vector3, speed: float, delta: float) -> void:
	var direction := point - global_position
	direction.y = 0.0
	var path_heading := _zenith_routes.heading(self, point, delta)
	direction = _traversal.steer(self, direction.normalized(), delta) if path_heading == Vector3.INF else path_heading
	_move_heading = direction
	velocity.x = move_toward(velocity.x, direction.x * speed, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, ACCELERATION * delta)
	_face(global_position + direction, delta)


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
			_remember_target()
			_set_state(State.CHASE)

	# O bote precisa continuar legível até o golpe. Durante ele, o clarão
	# continua sinalizando dano sem reiniciar a preparação visual.
	if _visual.has_animation(&"hurt") and not _health.is_dead and (state != State.ATTACK or not (_has_aurora_rig_motion or _native_motion or enemy_id == &"wolf")):
		_visual.play(&"hurt", 0.06, 2.1 if enemy_id == &"wolf" else 1.0)
		if not _visual.get_animation_player().animation_finished.is_connected(_after_hurt):
			_visual.get_animation_player().animation_finished.connect(_after_hurt)

func _after_hurt(clip: StringName) -> void:
	if clip == &"hurt" and state != State.DEAD:
		_update_animation()


func _on_died(_info: DamageInfo) -> void:
	_set_state(State.DEAD)
	_set_eye_energy(0.0)
	velocity = Vector3.ZERO
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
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
