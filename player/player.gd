class_name Player
extends CharacterBody3D
## Personagem jogável (corpo provisório em cápsula).
##
## Lê a entrada (teclado, controle e toque pelas mesmas ações), move o corpo
## relativo à câmera e delega o resto a componentes filhos: `HealthComponent`
## (vida), `PlayerLocomotion` (estado de movimento) e `WeaponController`
## (arma). Armas, habilidades,
## equipamento e animações entram como novos componentes, sem reescrever este
## script.

## Emitido quando a vida chega a zero.
signal died
## Emitido ao reaparecer depois de morrer.
signal respawned
## Soco pedido, independentemente do equipamento nas mãos.
signal melee_requested
## Explica como equipar quando o gesto longo não tem uma opção disponível.
signal weapon_swap_notice(message: String)
## null ao guardar; definição efetivamente visível ao sacar.
signal active_blade_changed(definition: WeaponDefinition)

const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.0
const JUMP_VELOCITY := 5.5
const AIR_JUMP_VELOCITY := 5.75
const AIR_JUMP_DIRECTIONAL_ASSIST := 2.7
const PUNCH_REACH := 2.55
const PUNCH_WINDUP := 0.10
const PUNCH_POSE_SECONDS := 0.31
const PUNCH_COOLDOWN := 0.51
const PULSE_COOLDOWN_SECONDS := 8.0
const AirJump := preload("res://player/components/air_jump.gd")
const PlayerParkour := preload("res://player/components/player_parkour.gd")
const GroundStepAssist := preload("res://player/components/ground_step_assist.gd")
const PulseGrenade := preload("res://combat/pulse_grenade.gd")
const ROVER_SCENE := preload("res://world/vehicle/exploration_rover.tscn")
const RoverTransfer := preload("res://player/components/rover_transfer.gd")
const RoverSites := preload("res://world/vehicle/exploration_rover_sites.gd")
const RoverSeatedBody := preload("res://player/components/rover_seated_body.gd")
const ROVER_EYE_OFFSET := -0.20
const ROVER_PITCH_DEGREES := -23.0
const GROUND_ACCELERATION := 40.0
const AIR_ACCELERATION := 12.0
## Altura abaixo da qual o personagem é devolvido ao ponto de surgimento.
const FALL_LIMIT_Y := -30.0
## Uma aterrissagem normal (inclusive salto duplo) não cruza 10.6 m/s.
## Quedas livres de aproximadamente seis metros começam a causar dano.
const SAFE_LANDING_SPEED := 10.6
const FALL_DAMAGE_PER_SPEED := 14.0
const MAX_FALL_DAMAGE := 160.0
## Tempo entre morrer e reaparecer.
const RESPAWN_DELAY_SECONDS := 2.5
## Vida máxima do jogador.
const MAX_HEALTH := 100.0
## Abaixo desta distância pivô-câmera o corpo é escondido (evita ver o
## interior da cápsula durante a transição para a primeira pessoa).
const BODY_HIDE_DISTANCE := 0.8
## Fração da sensibilidade usada enquanto se mira.
const AIM_SENSITIVITY_FACTOR := 0.6
## Aceita pequenas imprecisões do analógico, não diagonais abertas.
const GAMEPAD_SPRINT_FORWARD_DOT := 0.90

var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
## Arma equipada ao surgir (id de uma `WeaponDefinition`).
@export var starting_weapon_id: StringName = WeaponController.DEFAULT_WEAPON_ID
## Armas dos espaços do loadout (Fase 3), na ordem dos espaços (1, 2...). A troca
## (`weapon_swap`, teclas 1/2) alterna entre elas preservando a munição de cada uma.
@export var loadout_weapon_ids: Array[StringName] = [WeaponController.DEFAULT_WEAPON_ID, &"zephyr_pulse"]

var _spawn_transform: Transform3D = Transform3D.IDENTITY
var _is_dead: bool = false
var _is_aiming: bool = false
## No modo "alternar", o estado da mira muda a cada clique (ou gatilho) novo.
var _aim_toggled: bool = false
var _controller_sprint_toggled: bool = false
var _sprint_requested: bool = false
var _respawn_timer: float = 0.0
## Combate ligado (disparo, mira, recarga, troca de arma, golpe). O lobby
## (Bastião Órion) desliga: o protagonista anda com a arma baixada, sem atirar.
var _combat_enabled: bool = true
var _exploration_rover: ExplorationRover
var _riding_rover := false
var _walking_collision_mask := PhysicsLayers.WORLD
var _rover_pending_fire_release := false
var _rover_pending_aim_release := false
var _rover_saved_pitch := 0.0
var _rover_body := RoverSeatedBody.new()
var _rover_transfer := RoverTransfer.new()
var _rover_transfer_ground := Transform3D.IDENTITY
var _rover_transfer_exit := Vector3.ZERO
var _fp_arms: FpsArmRig

@onready var _rig: CameraRig = %CameraRig
@onready var _body_mesh: CharacterVisual = %BodyMesh
@onready var _health: HealthComponent = %Health
@onready var _locomotion: PlayerLocomotion = %Locomotion
@onready var _weapon: WeaponController = %Weapon
var _body_animator: PlayerBodyAnimator = null
var _interaction: PlayerInteraction = null
var _katana: PlayerKatana = null
const WeaponButtonGesture := preload("res://core/input/weapon_button_gesture.gd")
var _gamepad_weapon := WeaponButtonGesture.new()
var _air_jump := AirJump.new()
var _parkour := PlayerParkour.new()
var _ground_step := GroundStepAssist.new()
var _crouch_requested := false
var _ledge_intent := false
var _mantle_press_remaining := 0.0
var _jump_requested := false
var _jump_event_held := false
var _jump_polled_held := false
var _pulse_requested := false
var _pulse_cooldown := 0.0
var _active_pulse: PulseGrenade


const VEIL = preload("res://resources/definitions/abilities/veil.tres")
const VEIL_PATH := "res://Vefects/Invisible VFX/VFX/Materials/M_VFX_Invisible_01_Mesh.tres"
var _veil_material: Material
const VeilFX := preload("res://player/components/veil_status_fx.gd")
var _veil_fx: VeilFX = null
const VeilTimeline = preload("res://player/components/veil_timeline.gd")
const PlayerStance = preload("res://player/components/player_stance.gd")
var _veil := VeilTimeline.new()
const GRAVITY_WELL = preload("res://resources/definitions/abilities/gravity_well.tres")
var _gravity_timeline := VeilTimeline.new()
var _gravity_well: NovaGravityWell
var _gravity_requested := false
var _active_veil_id := &"veil"
const GRAVITY_HOLD_SECONDS := 2.0
var _rb_seconds := 0.0
var _rb_device := -1
var _rb_consumed := false
var _stance := PlayerStance.new()
var _mobility := 1.0
var _recovery := 1.0
var _regen_delay := 0.0

var _punch_pending := false
var _punch_delay := 0.0
var _punch_pose_remaining := 0.0
var _punch_impact_pending := false
var _blade_swing_pending := false
var _blade_delay := 0.0
var _last_light_slot := -1
var _last_heavy_slot := -1
var _refresh_weapon_slots := false
var _hud_blade: WeaponDefinition
var _original_materials: Dictionary = {}


func get_equipped_power_slot() -> int:
	return 2 if NovaPower.is_gravity(PlayerData.loadout.equipped_power) else 1


func _reset_rb() -> void:
	_rb_device = -1
	_rb_seconds = 0.0
	_rb_consumed = false


func _advance_rb(delta: float) -> void:
	if _rb_device < 0:
		return
	if not is_combat_enabled() or _is_dead or _rover_transfer.active():
		_reset_rb()
		return
	_rb_seconds += delta
	if not _rb_consumed and _rb_seconds + 0.00001 >= GRAVITY_HOLD_SECONDS:
		_rb_consumed = true
		if get_equipped_power_slot() == 2:
			request_gravity()


func is_cloaked() -> bool:
	return _veil.phase == VeilTimeline.Phase.ACTIVE


func is_equipped_power_active() -> bool:
	return _gravity_timeline.phase == VeilTimeline.Phase.ACTIVE if get_equipped_power_slot() == 2 else is_cloaked()


func super_energy() -> float:
	var selected := _gravity_timeline if get_equipped_power_slot() == 2 else _veil
	match selected.phase:
		VeilTimeline.Phase.ACTIVE:
			return 0.0
		VeilTimeline.Phase.RECHARGING:
			return 1.0 - selected.seconds_left / selected.phase_total
	return 1.0


func get_veil_timeline() -> VeilTimeline:
	return _veil


func get_gravity_timeline() -> VeilTimeline:
	return _gravity_timeline


func request_gravity() -> void:
	if not _is_dead and is_combat_enabled() and get_equipped_power_slot() == 2 and _gravity_timeline.phase == VeilTimeline.Phase.READY:
		_gravity_requested = true


func _gravity_target(definition: GravityDefinition) -> Vector3:
	var camera := _rig.get_camera()
	var eye := camera.global_position
	var direction := -camera.global_transform.basis.z
	var world := get_world_3d().direct_space_state
	var sight := PhysicsRayQueryParameters3D.create(eye, eye + direction * definition.cast_range,
		PhysicsLayers.WORLD | PhysicsLayers.ENEMIES, [get_rid()])
	var hit := world.intersect_ray(sight)
	var probe := eye + direction * minf(definition.cast_range, 9.0)
	if not hit.is_empty():
		var point: Vector3 = hit["position"]
		probe = point - direction * 0.20
	var ground := PhysicsRayQueryParameters3D.create(probe + Vector3.UP * 1.6,
		probe - Vector3.UP * 5.5, PhysicsLayers.WORLD, [get_rid()])
	var floor_hit := world.intersect_ray(ground)
	if floor_hit.is_empty() or Vector3(floor_hit["normal"]).dot(Vector3.UP) < 0.60:
		return Vector3.INF
	var center := Vector3(floor_hit["position"]) + Vector3.UP * 0.035
	if global_position.distance_to(center) > definition.cast_range + 1.5:
		return Vector3.INF
	# A câmera em terceira pessoa não permite conjurar pelo lado de fora da cobertura.
	var origin := global_position + Vector3.UP * 1.15
	var cover := PhysicsRayQueryParameters3D.create(origin, center + Vector3.UP * 0.37, PhysicsLayers.WORLD)
	return center if world.intersect_ray(cover).is_empty() else Vector3.INF


func _try_create_gravity() -> void:
	var definition := GRAVITY_WELL as GravityDefinition
	var power_id := PlayerData.loadout.equipped_power
	var center := Vector3.INF
	match power_id:
		&"gravity_clamp":
			definition = GRAVITY_WELL.duplicate() as GravityDefinition
			definition.radius = 2.6
			definition.duration_seconds = 2.4
			definition.cooldown_seconds = 14.0
			definition.pulse_damage = 3.0
		&"gravity_repel":
			definition = GRAVITY_WELL.duplicate() as GravityDefinition
			definition.radius = 3.3
			definition.duration_seconds = 0.65
			definition.cooldown_seconds = 12.0
			definition.pulse_interval = 0.65
			definition.pulse_damage = 16.0
			definition.repel_speed = 5.4
	if power_id == &"gravity_repel":
		var floor_query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP,
			global_position - Vector3.UP * 2.1, PhysicsLayers.WORLD, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(floor_query)
		if not hit.is_empty():
			center = Vector3(hit["position"]) + Vector3.UP * 0.035
	else:
		center = _gravity_target(definition)
	if center == Vector3.INF:
		return
	if not _gravity_timeline.activate(definition.duration_seconds,
			definition.cooldown_seconds * PlayerData.get_stat_modifier(EquipmentStats.FOCUS)):
		return
	_gravity_well = NovaGravityWell.new()
	_gravity_well.name = &"PocoGravitacional"
	get_parent().add_child(_gravity_well, true)
	_gravity_well.setup(self, center, definition)
	EventBus.ability_used.emit(GRAVITY_WELL.id, GRAVITY_WELL.slot)


func _advance_gravity(delta: float) -> void:
	if _gravity_requested:
		_gravity_requested = false
		if not _is_dead and is_combat_enabled() and _gravity_timeline.phase == VeilTimeline.Phase.READY:
			_try_create_gravity()
	var before := _gravity_timeline.phase
	if before == VeilTimeline.Phase.ACTIVE and is_instance_valid(_gravity_well):
		_gravity_well.advance(minf(delta, _gravity_timeline.seconds_left))
	_gravity_timeline.advance(delta)
	if before == VeilTimeline.Phase.ACTIVE and _gravity_timeline.phase != before:
		_remove_gravity_well()
	if before != VeilTimeline.Phase.READY and _gravity_timeline.phase == VeilTimeline.Phase.READY:
		EventBus.ability_ready.emit(GRAVITY_WELL.id, GRAVITY_WELL.slot)


func _remove_gravity_well() -> void:
	if is_instance_valid(_gravity_well):
		_gravity_well.close()
	_gravity_well = null


func _cancel_gravity() -> void:
	_gravity_requested = false
	var was_active := _gravity_timeline.phase == VeilTimeline.Phase.ACTIVE
	_gravity_timeline.end_effect()
	_remove_gravity_well()
	if was_active and _gravity_timeline.phase == VeilTimeline.Phase.READY:
		EventBus.ability_ready.emit(GRAVITY_WELL.id, GRAVITY_WELL.slot)


func is_crouched() -> bool:
	return _stance.crouched


func activate_veil() -> bool:
	if _is_dead or not is_combat_enabled() or get_equipped_power_slot() != 1:
		return false
	var power_id := PlayerData.loadout.equipped_power
	var duration: float = VEIL.duration_seconds
	var recharge: float = VEIL.cooldown_seconds
	if power_id == &"ghost_step":
		duration = 2.8
		recharge = 14.0
	elif power_id == &"vanishing_guard":
		duration = 4.0
		recharge = 18.0
	if not _veil.activate(duration,
			recharge * PlayerData.get_stat_modifier(EquipmentStats.FOCUS)):
		return false
	if _veil_material == null:
		if ResourceLoader.exists(VEIL_PATH):
			_veil_material = load(VEIL_PATH)
		else:
			var fallback := StandardMaterial3D.new()
			fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fallback.albedo_color = Color(0.45, 0.75, 1.0, 0.08)
			_veil_material = fallback
	_active_veil_id = power_id
	_read_armor()
	_apply_veil()
	if _veil_fx == null:
		_veil_fx = VeilFX.new()
		_veil_fx.name = &"VeilStatusFX"
		add_child(_veil_fx)
	_veil_fx.start(true)
	EventBus.ability_used.emit(VEIL.id, VEIL.slot)
	return true


func _apply_veil() -> void:
	if not is_cloaked():
		return
	var view_socket := _rig.get_view_socket()
	var hands := view_socket.get_parent().get_node_or_null(^"FpsArmRig") as Node3D
	for root: Node3D in [_body_mesh, view_socket, hands]:
		if root == null:
			continue
		for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var key := mesh.get_instance_id()
			if not _original_materials.has(key):
				_original_materials[key] = mesh.material_override
				mesh.material_override = _veil_material


func _end_veil() -> void:
	var was_active := is_cloaked()
	_veil.end_effect()
	_read_armor()
	_restore_veil_materials()
	if _veil_fx != null:
		_veil_fx.cancel()
	if was_active and _veil.phase == VeilTimeline.Phase.READY:
		EventBus.ability_ready.emit(VEIL.id, VEIL.slot)


func _restore_veil_materials() -> void:
	for key: int in _original_materials:
		if is_instance_id_valid(key):
			var mesh := instance_from_id(key) as MeshInstance3D
			if mesh != null:
				mesh.material_override = _original_materials[key]
	_original_materials.clear()


func _advance_veil(delta: float) -> void:
	var previous := _veil.phase
	_veil.advance(delta)
	if previous == VeilTimeline.Phase.ACTIVE and not is_cloaked():
		_read_armor()
		_restore_veil_materials()
		if _veil_fx != null:
			_veil_fx.start(false)
	if previous != VeilTimeline.Phase.READY and _veil.phase == VeilTimeline.Phase.READY:
		EventBus.ability_ready.emit(VEIL.id, VEIL.slot)


func _read_armor(_slot: StringName = &"", _item: StringName = &"") -> void:
	_mobility = PlayerData.get_stat_modifier(EquipmentStats.MOBILITY)
	_recovery = PlayerData.get_stat_modifier(EquipmentStats.RECOVERY)
	_health.damage_multiplier = PlayerData.get_stat_modifier(EquipmentStats.RESILIENCE)
	if is_cloaked() and _active_veil_id == &"vanishing_guard":
		_health.damage_multiplier *= 0.68


func _on_player_hit(_info: DamageInfo, _amount: float) -> void:
	_regen_delay = 6.0
	_body_mesh.flash(0.55, 0.15)


func _ready() -> void:
	EventBus.game_state_changed.connect(_on_weapon_gesture_state_changed)
	Input.joy_connection_changed.connect(_on_weapon_gesture_connection_changed)
	_body_mesh.set_combat_helmet_visible(_combat_enabled)
	collision_layer = PhysicsLayers.PLAYER
	collision_mask = PhysicsLayers.WORLD
	_stance.bind(self, $CollisionShape as CollisionShape3D)
	add_to_group(&"player")
	_health.setup(MAX_HEALTH)
	_health.died.connect(_on_health_died)
	_health.damaged.connect(_on_player_hit)
	InputService.scheme_changed.connect(_on_sprint_scheme_changed)
	InputService.gamepad_disconnected.connect(_on_sprint_gamepad_disconnected)
	_read_armor()
	PlayerData.loadout.equipped_changed.connect(_read_armor)
	PlayerData.loadout.power_changed.connect(_on_power_changed)
	PlayerData.loadout.equipped_changed.connect(_on_combat_slots_changed)
	PlayerData.data_restored.connect(_queue_combat_slots_refresh)
	PlayerData.data_restored.connect(_read_armor)
	_weapon.ammo_changed.connect(_on_sight_ammo_changed)
	_weapon.weapon_equipped.connect(_on_sight_weapon_equipped)
	_weapon.setup(self, _rig.get_camera(), _rig.get_view_socket())
	# Corpo em 3ª pessoa: camadas de animação e a arma presa ao osso `weapon.R`.
	_body_animator = PlayerBodyAnimator.new()
	_body_animator.name = "BodyAnimator"
	add_child(_body_animator)
	var body_socket := _body_animator.setup(_body_mesh, _weapon, _rig.get_camera())
	_weapon.set_body_socket(body_socket)
	_katana = PlayerKatana.new()
	_katana.name = "Katana"
	add_child(_katana)
	_katana.bind(self, _weapon, _rig, _body_mesh, body_socket)
	var kit := get_node_or_null(^"/root/PlayerData") as PlayerDataService
	if kit != null:
		_weapon.bind_limited_ammo(kit.loadout.limited_ammo)
	_weapon.set_loadout(_resolve_loadout())
	var loadout := _weapon.get_loadout()
	_weapon.equip_from_loadout(starting_weapon_id if loadout.is_empty() or loadout.has(starting_weapon_id) else loadout[0])
	_interaction = PlayerInteraction.new()
	_interaction.name = "Interaction"
	add_child(_interaction)
	_interaction.setup(self)
	_rig.perspective_changed.connect(_on_perspective_changed)
	_on_perspective_changed(_rig.perspective)
	var combat_audio := CombatAudio.new()
	combat_audio.name = "CombatAudio"
	add_child(combat_audio)
	combat_audio.bind(_weapon, _health)
	var viewmodel := ViewmodelFeedback.new()
	viewmodel.name = "ViewmodelFeedback"
	add_child(viewmodel)
	viewmodel.bind(_weapon)
	_fp_arms = FpsArmRig.new()
	_fp_arms.name = "FpsArmRig"
	_rig.get_view_socket().get_parent().add_child(_fp_arms)
	_fp_arms.bind(_weapon, _katana, _rig)


func _process(_delta: float) -> void:
	_update_body_visibility()


## O gatilho é lido por evento (e não só a cada tick de física), então um
## toque mais curto que um tick ainda registra o disparo.
func _on_power_changed(_power_id: StringName) -> void:
	_end_veil()
	_cancel_gravity()
	_reset_rb()


func _on_weapon_gesture_state_changed(_previous: int, _current: int) -> void:
	_gamepad_weapon.reset()
	_reset_rb()


func _on_weapon_gesture_connection_changed(_device: int, _connected: bool) -> void:
	_gamepad_weapon.reset()
	_reset_rb()


func _input(event: InputEvent) -> void:
	if _is_dead:
		return
	if _rover_transfer.active():
		if event.is_action_pressed(InputActions.ROVER_EXIT) or event.is_action_pressed(InputActions.ROVER_BOARD) \
				or event.is_action_pressed(InputActions.INTERACT):
			if event.is_action_pressed(InputActions.ROVER_EXIT):
				InputService.note_gamepad_crouch()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.TOGGLE_CAMERA) and not event.is_echo():
		_rig.toggle_perspective()
		get_viewport().set_input_as_handled()
		return
	if _riding_rover:
		if event.is_action_pressed(InputActions.ROVER_EXIT) and not event.is_echo():
			# Alguns aparelhos emitem Voltar junto com B. Não pausar/agachar ao sair.
			InputService.note_gamepad_crouch()
			request_leave_exploration_vehicle()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(InputActions.INTERACT) and not event.is_echo():
			_interaction.interact() # E / toque, também disponível como alternativa.
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.ROVER_BOARD) and not event.is_echo():
		var nearby_rover := get_exploration_vehicle()
		if nearby_rover != null and request_board_exploration_vehicle(nearby_rover):
			get_viewport().set_input_as_handled()
			return
	# Se saiu do banco com um gatilho pressionado, esse mesmo movimento
	# termina sem atirar ou iniciar a mira. A próxima pressão é uma ação nova.
	if _rover_pending_fire_release and not Input.is_action_pressed(InputActions.ROVER_THROTTLE):
		_rover_pending_fire_release = false
	if _rover_pending_aim_release and not Input.is_action_pressed(InputActions.ROVER_BRAKE):
		_rover_pending_aim_release = false
	if event.is_action_released(InputActions.JUMP):
		_jump_event_held = false
	elif event.is_action_pressed(InputActions.JUMP) and not event.is_echo() and not _jump_event_held:
		_jump_event_held = true
		_jump_requested = true
	if event.is_action_pressed(InputActions.CROUCH) and not event.is_echo():
		_crouch_requested = true
		if event is InputEventJoypadButton:
			# B é Voltar nos menus. Durante o jogo já escolheu Agachar:
			# não deixe o mesmo evento chegar ao _unhandled_input global.
			InputService.note_gamepad_crouch()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.SPRINT_TOGGLE) and not event.is_echo():
		_controller_sprint_toggled = not _controller_sprint_toggled
		if _controller_sprint_toggled and _stance.crouched and not _parkour.is_sliding():
			_stance.toggle() # A própria postura verifica se existe espaço acima.
	if not _combat_enabled:
		if event.is_action_pressed(InputActions.INTERACT) and not event.is_echo():
			_interaction.interact()
		return
	if event.is_action_pressed(InputActions.WEAPON_GESTURE) and not event.is_echo():
		_gamepad_weapon.press()
		return
	if event.is_action_released(InputActions.WEAPON_GESTURE):
		if _gamepad_weapon.release() == WeaponButtonGesture.Result.TAP:
			_switch_light_weapon()
		return
	if not _rover_pending_fire_release and event.is_action_pressed(InputActions.FIRE) and not _katana.is_swinging():
		if _katana.is_drawn():
			_weapon.set_trigger(false)
			_blade_swing_pending = true
		else:
			_weapon.set_trigger(true)
	elif event.is_action_released(InputActions.FIRE):
		_weapon.set_trigger(false)
	if not _rover_pending_aim_release and event.is_action_pressed(InputActions.AIM) and not event.is_echo() and _is_aim_toggle_mode():
		_aim_toggled = not _aim_toggled
	if event.is_echo():
		return
	# A roda e o botão de toque alternam; 1/2 escolhem o espaço diretamente.
	if not _katana.is_swinging():
		if event.is_action_pressed(InputActions.WEAPON_SWAP):
			_switch_light_weapon(_swap_step(event))
		elif event.is_action_pressed(InputActions.WEAPON_SLOT_1):
			_select_combat_slot(LoadoutSlots.KINETIC, 0)
		elif event.is_action_pressed(InputActions.WEAPON_SLOT_2):
			_select_combat_slot(LoadoutSlots.ENERGY, 1)
	if event is InputEventJoypadButton and event.is_action(InputActions.PULSE_GRENADE):
		if event.pressed:
			if _rb_device < 0:
				_rb_device = event.device
		elif _rb_device == event.device:
			if not _rb_consumed:
				_pulse_requested = true
			_reset_rb()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.PULSE_GRENADE):
		_pulse_requested = true
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.ABILITY_1):
		activate_veil()
	if event.is_action_pressed(InputActions.ABILITY_2):
		if not event is InputEventJoypadButton:
			request_gravity()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.MELEE):
		# D-pad direito também navega em menus; aqui só quando o combate está ativo.
		get_viewport().set_input_as_handled()
		melee_requested.emit()
		_punch_pending = true
	if event.is_action_pressed(InputActions.INTERACT):
		_interaction.interact()


func _on_combat_slots_changed(slot: StringName, _item_id: StringName) -> void:
	if LoadoutSlots.is_weapon_slot(slot):
		_queue_combat_slots_refresh()


func _queue_combat_slots_refresh() -> void:
	_refresh_weapon_slots = true


func _apply_combat_slots_refresh() -> void:
	if not _refresh_weapon_slots or _weapon.is_swapping():
		return
	_refresh_weapon_slots = false
	_weapon.set_loadout(_resolve_loadout())
	_last_heavy_slot = -1
	_last_light_slot = -1
	if _weapon.get_active_slot() < 0 and not _weapon.cycle_light_weapon():
		_weapon.switch_to_slot(0)


## Loadout de armas de fogo: o do autoload `PlayerData` (ids [cinética, energia,
## glaive], quando existir) ou `loadout_weapon_ids`. A glaive (onda B) não entra na
## troca de armas de fogo; ids sem `WeaponDefinition` são ignorados pelo controlador.
func _resolve_loadout() -> Array[StringName]:
	var ids: Array[StringName] = []
	var data := get_node_or_null(^"/root/PlayerData")
	if data != null and data.has_method(&"get_weapon_loadout"):
		for value: Variant in data.call(&"get_weapon_loadout"):
			var weapon_id := StringName(str(value))
			var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, weapon_id) as WeaponDefinition
			if definition != null and not definition.is_melee() and not ids.has(weapon_id):
				ids.append(weapon_id)
		return ids
	if ids.size() < 2:
		for fallback: StringName in loadout_weapon_ids:
			if not ids.has(fallback):
				ids.append(fallback)
	return ids


func _select_combat_slot(slot: StringName, fallback_index: int) -> void:
	var kit := get_node_or_null(^"/root/PlayerData") as PlayerDataService
	var index := fallback_index
	if kit != null:
		index = _weapon.get_loadout().find(kit.get_equipped_weapon_id(slot))
	if index < 0:
		return
	if _katana.is_drawn():
		_katana.cancel()
	_weapon.switch_to_slot(index)


func request_light_weapon_swap() -> bool:
	return _switch_light_weapon()


func _switch_light_weapon(step: int = 1) -> bool:
	if not is_inside_tree() or not can_process() or get_tree().paused or not is_combat_enabled() or _is_dead:
		return false
	if _katana.is_swinging() or _weapon.is_swapping():
		return false
	var drawn := _katana.is_drawn()
	if drawn:
		_katana.cancel()
	if drawn or (_weapon.definition != null and _weapon.definition.is_heavy()):
		var held_slot := _weapon.get_active_slot()
		if held_slot == _last_light_slot:
			return drawn
		return _weapon.cycle_light_weapon(step, _last_light_slot) or drawn
	return _weapon.cycle_light_weapon(step)


## Ao segurar, a lâmina equipada tem prioridade partindo de uma arma leve.
## Novas pressões longas percorrem as armas pesadas equipadas e a lâmina.
func _switch_heavy_weapon() -> void:
	if _katana.is_swinging() or _weapon.is_swapping():
		return
	var active := _weapon.get_active_slot()
	if not _katana.is_drawn() and _weapon.definition != null and not _weapon.definition.is_heavy():
		_last_light_slot = active
	var heavy := _weapon.get_heavy_firearm_slots()
	if not _katana.is_drawn() and (active not in heavy or active == heavy[-1]):
		if _katana.toggle_drawn():
			return
	if heavy.is_empty():
		# Sem arma pesada de fogo, outro gesto longo recolhe a lâmina.
		if _katana.is_drawn():
			_katana.cancel()
		else:
			_explain_heavy_loadout()
		return
	var index := heavy.find(active if not _katana.is_drawn() else _last_heavy_slot)
	var slot := heavy[posmod(index + 1, heavy.size())]
	if _katana.is_drawn():
		_katana.cancel()
	if _weapon.switch_to_slot(slot) or active == slot:
		_last_heavy_slot = slot


func _explain_heavy_loadout() -> void:
	for item_id: StringName in PlayerData.inventory.get_item_ids():
		var item := PlayerData.catalog.get_item(item_id)
		if item == null or not item.is_weapon():
			continue
		var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition
		if weapon != null and weapon.is_heavy():
			weapon_swap_notice.emit("Equipe %s no Arsenal." % weapon.display_name)
			return
	weapon_swap_notice.emit("Sem pesada equipada. Fabrique uma arma pesada ou lâmina na Síntese e equipe no Arsenal.")


## Roda para baixo volta uma arma; o resto (roda para cima, toque) avança.
## Com duas armas os dois sentidos dão no mesmo.
static func _swap_step(event: InputEvent) -> int:
	var wheel := event as InputEventMouseButton
	return -1 if wheel != null and wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1


func _physics_process(delta: float) -> void:
	_advance_rb(delta)
	_advance_veil(delta)
	_advance_gravity(delta)
	_pulse_cooldown = maxf(_pulse_cooldown - delta, 0.0)
	_punch_delay = maxf(_punch_delay - delta, 0.0)
	_blade_delay = maxf(_blade_delay - delta, 0.0)
	if _is_dead:
		_gamepad_weapon.reset()
		_process_death(delta)
		return
	_apply_combat_slots_refresh()
	_regen_delay = maxf(0.0, _regen_delay - delta)
	if _regen_delay <= 0.0 and _health.current_health < _health.max_health:
		_health.heal(4.0 * _recovery * delta)
	if _rover_transfer.active():
		_advance_rover_transfer(delta)
		return
	if _riding_rover:
		_advance_rover(delta)
		return
	if _combat_enabled and _gamepad_weapon.advance(delta) == WeaponButtonGesture.Result.HOLD:
		_weapon.set_trigger(false)
		_switch_heavy_weapon()
	_apply_look(delta)
	_apply_crouch_request()
	_stance.update()
	_apply_movement(delta)
	if _is_dead:
		return
	_rig.set_stance_offset(_stance.eye_offset())
	if _parkour.is_climbing():
		_pulse_requested = false
		_cancel_melee()
	_update_pulse_request()
	_update_melee(delta)
	_publish_active_blade()
	_apply_weapon_input()
	_locomotion.update(self, delta, _sprint_requested)
	# O protagonista (Fase 02.4) já olha para -Z, a frente do jogador: sem o giro de 180°
	# do robô antigo. Sem esse giro, os eixos locais X/Z invertem; os sinais da
	# inclinação são trocados para o corpo continuar inclinando para o mesmo lado no mundo.
	_body_mesh.rotation_degrees = Vector3(-_locomotion.lean_degrees.x, 0.0, -_locomotion.lean_degrees.y)
	_update_body_animation(delta)
	if global_position.y < FALL_LIMIT_Y:
		respawn()


func _update_melee(delta: float) -> void:
	_katana.advance(delta)
	_punch_pose_remaining = maxf(_punch_pose_remaining - delta, 0.0)
	if _punch_impact_pending and _punch_pose_remaining <= PUNCH_POSE_SECONDS - PUNCH_WINDUP:
		_punch_impact_pending = false
		_apply_punch()
	if _blade_swing_pending:
		_blade_swing_pending = false
		if _combat_enabled and _blade_delay <= 0.0 and _punch_pose_remaining <= 0.0 and _katana.is_drawn():
			_blade_delay = maxf(_katana.try_swing(), 0.0)
	if not _punch_pending:
		return
	_punch_pending = false
	if not _combat_enabled or _punch_delay > 0.0 or _katana.is_swinging():
		return
	_punch_delay = PUNCH_COOLDOWN
	_punch_pose_remaining = PUNCH_POSE_SECONDS
	_punch_impact_pending = true
	_weapon.clear_trigger_intent()


func get_active_blade_definition() -> WeaponDefinition:
	if _katana == null or not _katana.is_blade_active():
		return null
	var blade_id := PlayerData.get_equipped_weapon_id(LoadoutSlots.GLAIVE)
	return DataRegistry.get_definition(WeaponDefinition.CATEGORY, blade_id) as WeaponDefinition


func _publish_active_blade() -> void:
	var visible_blade := get_active_blade_definition()
	if visible_blade == _hud_blade:
		return
	_hud_blade = visible_blade
	active_blade_changed.emit(visible_blade)


func get_punch_animation_progress() -> float:
	return 1.0 - _punch_pose_remaining / PUNCH_POSE_SECONDS if _punch_pose_remaining > 0.0 else -1.0


func _apply_punch() -> void:
	var camera := _rig.get_camera()
	var start := camera.global_position
	var heading := -camera.global_basis.z
	var target_point := start + heading * PUNCH_REACH
	var state := get_world_3d().direct_space_state
	# Pequeno arco na direção da mira; cada raio respeita cobertura independente.
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	for offset: Vector3 in [Vector3.ZERO, -up * 0.42, -up * 0.22 + right * 0.26,
			-up * 0.22 - right * 0.26, up * 0.20]:
		var finish := start + (target_point + offset - start).normalized() * PUNCH_REACH
		var ray := PhysicsRayQueryParameters3D.create(start, finish, PhysicsLayers.WORLD | PhysicsLayers.ENEMIES, [get_rid()])
		var hit := state.intersect_ray(ray)
		var target := hit.get("collider") as CollisionObject3D
		if target == null or (target.collision_layer & PhysicsLayers.ENEMIES) == 0:
			continue
		var health := HealthComponent.find_on(target)
		if health != null and not health.is_dead:
			health.apply_damage(DamageInfo.create(
				24.0 * PlayerData.get_stat_modifier(EquipmentStats.STRENGTH), self, hit["position"]))
			return


func _cancel_melee() -> void:
	_punch_pending = false
	_punch_pose_remaining = 0.0
	_punch_impact_pending = false
	_blade_swing_pending = false
	_katana.cancel()
	_publish_active_blade()


## Posiciona o personagem e define este local como o ponto de retorno.
func place_at_spawn(spawn_transform: Transform3D) -> void:
	_spawn_transform = spawn_transform
	respawn()


## Devolve o personagem ao ponto de surgimento.
func respawn() -> void:
	_release_rover(true)
	_air_jump.reset()
	_parkour.reset()
	_ledge_intent = false
	_mantle_press_remaining = 0.0
	_crouch_requested = false
	_jump_requested = false
	_jump_polled_held = Input.is_action_pressed(InputActions.JUMP)
	_jump_event_held = _jump_polled_held
	_cancel_pulse()
	_cancel_melee()
	_end_veil()
	_cancel_gravity()
	_stance.reset_request()
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	_rig.reset_orbit_yaw()
	_rig.reset_ground_gait()
	reset_physics_interpolation()


## Liga/desliga o combate (lobby: desligado). Desligar solta o gatilho, cancela
## a mira e a recarga; movimento, câmera e interação continuam.
func set_combat_enabled(enabled: bool) -> void:
	_combat_enabled = enabled
	_gamepad_weapon.reset()
	if not enabled:
		_parkour.stop_climb()
		_ledge_intent = false
		_mantle_press_remaining = 0.0
	if is_instance_valid(_body_mesh):
		_body_mesh.set_combat_helmet_visible(enabled)
	_weapon.set_models_visible(enabled)
	if not enabled:
		_cancel_pulse()
		_cancel_melee()
		_end_veil()
		_cancel_gravity()
		_weapon.set_trigger(false)
		_weapon.cancel_reload()
		_is_aiming = false
		_aim_toggled = false
		_rig.set_aiming(false)


func is_combat_enabled() -> bool:
	return _combat_enabled and not _riding_rover


func _exploration_world() -> Node3D:
	# A future outdoor map opts in with the same group; interiors, arena and
	# Órion do not inherit permission merely by being gameplay scenes.
	var current := get_parent()
	while current != null:
		if current is Node3D and current.is_in_group(ExplorationRover.WORLD_GROUP):
			return current as Node3D
		current = current.get_parent()
	return null


func get_exploration_vehicle() -> ExplorationRover:
	return _exploration_rover if is_instance_valid(_exploration_rover) else null


func is_riding_exploration_vehicle() -> bool:
	return _riding_rover


func can_call_exploration_vehicle() -> bool:
	return is_inside_tree() and not _is_dead and not _riding_rover and _exploration_world() != null


func summon_exploration_vehicle() -> bool:
	if not can_call_exploration_vehicle() or not is_on_floor() or _parkour.is_climbing() or _parkour.is_sliding():
		return false
	var placement := RoverSites.dispatch(self, get_exploration_vehicle())
	if placement.is_empty():
		return false
	if not is_instance_valid(_exploration_rover):
		_exploration_rover = ROVER_SCENE.instantiate() as ExplorationRover
		_exploration_world().add_child(_exploration_rover)
	_exploration_rover.stop()
	_exploration_rover.global_transform = placement["ground"]
	_exploration_rover.reset_physics_interpolation()
	return true


func can_board_exploration_vehicle(rover: ExplorationRover) -> bool:
	return rover == get_exploration_vehicle() and can_call_exploration_vehicle() and is_on_floor() \
		and not _parkour.is_climbing() and not _parkour.is_sliding() \
		and global_position.distance_to(rover.global_position) <= 2.60 \
		and RoverSites.can_reach(self, rover)


## Gameplay entry points used by Y, E and the touch interaction.
func request_board_exploration_vehicle(rover: ExplorationRover) -> bool:
	if _rover_transfer.active() or not can_board_exploration_vehicle(rover):
		return false
	_rover_transfer_ground = global_transform
	var outside := _rig.get_fps_eye_transform(_rover_transfer_ground, _rig.get_pitch_degrees(), _stance.eye_offset())
	var inside := _rig.get_fps_eye_transform(rover.driver_seat_transform(), ROVER_PITCH_DEGREES, ROVER_EYE_OFFSET)
	var lane := RoverTransfer.find_lane(self, rover, outside, inside)
	if lane.is_empty() or not board_exploration_vehicle(rover):
		return false
	rover.stop()
	_rig.set_perspective_locked(true)
	_rover_transfer.start(_rig.get_camera(), lane, RoverTransfer.Mode.ENTER,
		_rig.perspective == CameraRig.Perspective.THIRD_PERSON, _rig.get_active_profile().arm_length)
	_apply_rover_transfer_body()
	return true


func request_leave_exploration_vehicle() -> bool:
	var rover := get_exploration_vehicle()
	if _rover_transfer.active() or not _riding_rover or rover == null:
		return false
	var exit := RoverSites.dismount(self, rover)
	if exit.is_empty():
		return false
	_rover_transfer_exit = exit["point"]
	var forward := global_basis.z
	var yaw := atan2(forward.x, forward.z)
	_rover_transfer_ground = Transform3D(Basis(Vector3.UP, yaw), _rover_transfer_exit)
	var outside := _rig.get_fps_eye_transform(_rover_transfer_ground, _rover_saved_pitch, 0.0)
	var inside := _rig.get_fps_eye_transform(global_transform, _rig.get_pitch_degrees(), ROVER_EYE_OFFSET)
	var lane := RoverTransfer.find_lane(self, rover, outside, inside)
	if lane.is_empty():
		return false
	rover.stop()
	_rig.set_perspective_locked(true)
	_rover_transfer.start(_rig.get_camera(), lane, RoverTransfer.Mode.EXIT,
		_rig.perspective == CameraRig.Perspective.THIRD_PERSON, _rig.get_active_profile().arm_length)
	_apply_rover_transfer_body()
	return true


func is_rover_transition_active() -> bool:
	return _rover_transfer.active()


func _advance_rover_transfer(delta: float) -> void:
	var rover := get_exploration_vehicle()
	if rover == null:
		_release_rover(false)
		return
	InputService.clear_look_delta()
	_sync_rover_seat(rover)
	_update_seated_appearance(rover)
	var exiting := _rover_transfer.mode == RoverTransfer.Mode.EXIT
	var finished := _rover_transfer.advance(delta)
	_apply_rover_transfer_body()
	if not finished:
		return
	if exiting:
		var exit := RoverSites.dismount(self, rover)
		if exit.is_empty() or _rover_transfer_exit.distance_to(exit["point"]) > 0.13:
			_rover_transfer.return_to_seat()
			return
		_finish_rover_disembark(_rover_transfer_exit)
	else:
		_rover_transfer.finish()
		_rig.set_perspective_locked(false)


func _apply_rover_transfer_body() -> void:
	var t := _rover_transfer.seat_progress()
	var coasting_body := _rover_transfer_ground
	var eye := _rover_transfer.eye_position()
	coasting_body.origin.x = eye.x
	coasting_body.origin.z = eye.z
	coasting_body.origin.y += _rover_transfer.step_height()
	_rover_body.blend_transfer_pose(coasting_body, t)


func board_exploration_vehicle(rover: ExplorationRover) -> bool:
	if not can_board_exploration_vehicle(rover):
		return false
	_riding_rover = true
	_walking_collision_mask = collision_mask
	collision_mask = 0
	rover.set_driver(self)
	_rig.set_driving_camera(rover)
	_interaction.set_exclusive_target(rover)
	_gamepad_weapon.reset()
	_parkour.reset()
	_stance.reset_request()
	_stance.update()
	_sprint_requested = false
	_crouch_requested = false
	_jump_requested = false
	_air_jump.reset()
	_ledge_intent = false
	_mantle_press_remaining = 0.0
	_cancel_melee()
	_cancel_pulse()
	_end_veil()
	_cancel_gravity()
	_weapon.clear_trigger_intent()
	_weapon.cancel_reload()
	_is_aiming = false
	_aim_toggled = false
	_rig.set_aiming(false)
	_rig.reset_ground_gait()
	_rover_saved_pitch = _rig.get_pitch_degrees()
	InputService.clear_look_delta()
	_rig.snap_stance_offset(ROVER_EYE_OFFSET)
	_rig.set_pitch_degrees(ROVER_PITCH_DEGREES)
	var grips := rover.get_steering_grips()
	if is_instance_valid(_fp_arms):
		_fp_arms.set_driving_pose(grips[0], grips[1])
	if rover.get_driver_hip() != null:
		_rover_body.begin(_body_mesh, _rig.get_camera())
	velocity = Vector3.ZERO
	_sync_rover_seat(rover)
	_update_seated_appearance(rover)
	reset_physics_interpolation()
	_update_body_visibility()
	return true


func leave_exploration_vehicle() -> bool:
	var rover := get_exploration_vehicle()
	if not _riding_rover or rover == null:
		return false
	var exit := RoverSites.dismount(self, rover)
	if exit.is_empty():
		return false
	_finish_rover_disembark(exit["point"])
	return true


func _finish_rover_disembark(point: Vector3) -> void:
	_rover_pending_fire_release = Input.is_action_pressed(InputActions.ROVER_THROTTLE)
	_rover_pending_aim_release = Input.is_action_pressed(InputActions.ROVER_BRAKE)
	_release_rover(false)
	global_position = point
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	_update_body_visibility()


func _advance_rover(delta: float) -> void:
	var rover := get_exploration_vehicle()
	if rover == null:
		_release_rover(false)
		return
	var axes := Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
		InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
	var reverse_pedal := 0.0
	if InputService.current_scheme == InputService.Scheme.GAMEPAD:
		# RT acelera. LT freia até parar e mantém a marcha à ré se pressionado.
		# Teclado e toque preservam o movimento pelo eixo longitudinal.
		axes.y = -Input.get_action_strength(InputActions.ROVER_THROTTLE)
		reverse_pedal = Input.get_action_strength(InputActions.ROVER_BRAKE)
	rover.drive(axes, delta, reverse_pedal)
	# Na cabine e na câmera externa a direção vem só do veículo.
	# Limpar o olhar também evita jogar um arrasto antigo ao desembarcar.
	InputService.clear_look_delta()
	_rig.set_pitch_degrees(ROVER_PITCH_DEGREES)
	_sync_rover_seat(rover)
	_update_seated_appearance(rover)
	if global_position.y < FALL_LIMIT_Y:
		respawn()


func _sync_rover_seat(rover: ExplorationRover) -> void:
	# Mantém olho, volante e painel no mesmo referencial da cabine,
	# com direção, arfagem e rolagem vindas do próprio chassi.
	global_transform = rover.driver_seat_transform()


func _update_seated_appearance(rover: ExplorationRover) -> void:
	if _rover_body.is_active():
		_rover_body.advance(rover.get_driver_hip(), rover.get_steering_grips(), rover.get_driver_pedals(), 0.0)


func _release_rover(despawn: bool) -> void:
	_rover_transfer.finish()
	if is_instance_valid(_rig):
		_rig.set_perspective_locked(false)
	var rover := get_exploration_vehicle()
	if _riding_rover:
		_riding_rover = false
		InputService.clear_look_delta()
		var camera_back := global_basis.z
		global_rotation = Vector3(0.0, atan2(camera_back.x, camera_back.z), 0.0)
		collision_mask = _walking_collision_mask
		_rover_body.end()
		if is_instance_valid(_fp_arms):
			_fp_arms.clear_driving_pose()
		if is_instance_valid(_rig):
			_rig.set_driving_camera(null)
			_rig.snap_stance_offset(0.0)
			_rig.set_pitch_degrees(_rover_saved_pitch)
		if rover != null:
			rover.set_driver(null)
		if _interaction != null:
			_interaction.set_exclusive_target(null)
	if despawn and rover != null:
		_exploration_rover = null
		rover.remove_from_group(&"interactable")
		rover.queue_free()


func get_camera_rig() -> CameraRig:
	return _rig


func get_health() -> HealthComponent:
	return _health


func get_locomotion() -> PlayerLocomotion:
	return _locomotion


func get_weapon() -> WeaponController:
	return _weapon


## Busca e acionamento de interativos próximos (`PlayerInteraction`).
func get_interaction() -> PlayerInteraction:
	return _interaction


func is_dead() -> bool:
	return _is_dead


func _is_aim_toggle_mode() -> bool:
	return GameSettings.get_string(SettingKeys.CONTROLS_AIM_MODE) == "toggle"


func is_aiming() -> bool:
	return _is_aiming


func is_body_visible() -> bool:
	return _body_mesh.visible


func _apply_look(delta: float) -> void:
	var free_orbit := _rig.perspective == CameraRig.Perspective.THIRD_PERSON and not _is_aiming
	if free_orbit:
		var move := Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
			InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
		free_orbit = move.is_zero_approx() and not _parkour.is_sliding() and not _parkour.is_climbing()
		if _combat_enabled and (Input.is_action_pressed(InputActions.AIM)
				or Input.is_action_pressed(InputActions.FIRE) or _punch_pending or _blade_swing_pending):
			free_orbit = false
	if not free_orbit:
		_rig.sync_orbit_heading()
	var look := InputService.consume_look_delta() + InputService.get_gamepad_look_degrees(delta)
	if look.is_zero_approx():
		return
	if _is_aiming:
		look *= AIM_SENSITIVITY_FACTOR
	var vertical_sign := 1.0 if GameSettings.get_bool(SettingKeys.CONTROLS_INVERT_Y) else -1.0
	if free_orbit:
		_rig.add_orbit_yaw(deg_to_rad(-look.x))
	else:
		rotate_y(deg_to_rad(-look.x))
	_rig.add_pitch(look.y * vertical_sign)


## Animação do corpo em terceira pessoa (locomoção, mira, disparo e recarga):
## ver `PlayerBodyAnimator`. Roda também em 1ª pessoa (corpo escondido), para a
## pose já estar certa quando a câmera volta para trás.
func _update_body_animation(delta: float) -> void:
	_body_animator.set_crouch(_stance.crouched, delta)
	_body_animator.update(_locomotion, _is_aiming, not _combat_enabled, delta)
	var suppress_steps := _parkour.is_sliding() or _parkour.is_climbing()
	_rig.set_ground_gait(_body_animator.gait_phase, 0.0 if suppress_steps else _body_animator.gait_weight,
		not suppress_steps and _locomotion.state == PlayerLocomotion.State.SPRINT)


func get_body_animator() -> PlayerBodyAnimator:
	return _body_animator


func _apply_crouch_request() -> void:
	if not _crouch_requested:
		return
	_crouch_requested = false
	if _parkour.is_sliding() or _parkour.is_climbing():
		return
	if not _stance.crouched and _parkour.begin_slide(self, _sprint_requested):
		_stance.requested = true
		return
	_stance.toggle()


## 0–1 durante o gesto, -1 se inativo, para a apresentação em primeira pessoa.
func get_slide_animation_progress() -> float:
	return _parkour.slide_progress()


## Inclui a curta pose de apoio antes de puxar o corpo até o topo.
func get_mantle_animation_progress() -> float:
	return _parkour.climb_progress(self)


## Ponto e tangente mundiais da borda real, válidos durante a animação de apoio.
func get_mantle_visual_contact() -> Vector3:
	return _parkour.visual_contact if _parkour.is_climbing() else Vector3.ZERO


func get_mantle_visual_right() -> Vector3:
	return _parkour.visual_right if _parkour.is_climbing() else global_basis.x


func _can_grab_ledges() -> bool:
	# Órion é seguro por regra própria, e os mundos sem combate não ganham
	# acesso involuntário a telhados e áreas fora da navegação.
	return _combat_enabled and SceneManager.get_current_scene_id() != SceneIds.LOBBY


func _apply_movement(delta: float) -> void:
	var grounded := is_on_floor()
	var button_held := Input.is_action_pressed(InputActions.JUMP)
	# Notificação captura um toque curtíssimo. A transição de estado cobre a
	# entrada simulada, sem contar a mesma pressão via polling no tick seguinte.
	var requested := _jump_requested or (button_held and not _jump_polled_held)
	_jump_polled_held = button_held
	_jump_requested = false
	if grounded or not _can_grab_ledges():
		_ledge_intent = false
		_mantle_press_remaining = 0.0
	else:
		_mantle_press_remaining = maxf(0.0, _mantle_press_remaining - delta)
	if _parkour.is_climbing():
		_sprint_requested = false
		_parkour.advance_climb(self, delta)
		return
	if _parkour.is_sliding():
		_air_jump.reset()
		_sprint_requested = false
		if _parkour.advance_slide(self, delta):
			_parkour.finish_slide()
			_stance.requested = false
			_stance.update() # Reerguer só com espaço; senão a solicitação continua pendente.
		return
	var lift := _air_jump.sample(grounded, requested, not _stance.crouched)
	if not grounded:
		velocity.y -= _gravity * delta
	match lift:
		AirJump.Impulse.TAKEOFF:
			_ledge_intent = true
			velocity.y = JUMP_VELOCITY
		AirJump.Impulse.REBOOST:
			# Depois do reforço, a borda é agarrada só com uma nova pressão.
			_ledge_intent = false
			# O reforço vence a queda, mas aproveita só parte da subida
			# anterior. Não acumula empuxo nem mantém voo se segurar o botão.
			velocity.y = AIR_JUMP_VELOCITY + clampf(velocity.y, 0.0, JUMP_VELOCITY) * 0.20
			_rig.pulse_air_thrust()
		AirJump.Impulse.MANTLE:
			if _can_grab_ledges():
				_mantle_press_remaining = PlayerParkour.MANTLE_BUFFER_SECONDS

	var input_vector := Input.get_vector(
		InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
		InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
	var direction := (global_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var manual_mantle := _mantle_press_remaining > 0.0
	var forward_assist := _ledge_intent and input_vector.y < -0.52
	if (manual_mantle or forward_assist) and not _stance.crouched and not grounded and _can_grab_ledges():
		var capsule := ($CollisionShape as CollisionShape3D).shape as CapsuleShape3D
		var facing := -global_basis.z
		var approach := facing if manual_mantle and (direction.is_zero_approx() or input_vector.y >= -0.24) else direction
		if _parkour.begin_climb(self, approach, capsule.radius, manual_mantle):
			_air_jump.reset()
			_ledge_intent = false
			_mantle_press_remaining = 0.0
			_sprint_requested = false
			_weapon.cancel_reload()
			return
	var pad_forward := InputService.current_scheme == InputService.Scheme.GAMEPAD \
		and not input_vector.is_zero_approx() and -input_vector.normalized().y >= GAMEPAD_SPRINT_FORWARD_DOT
	_sprint_requested = not _stance.crouched and (Input.is_action_pressed(InputActions.SPRINT) \
		or (_controller_sprint_toggled and pad_forward))
	var speed := SPRINT_SPEED if _sprint_requested else WALK_SPEED
	if _stance.crouched:
		speed *= PlayerStance.CROUCH_SPEED_FACTOR
	var acceleration := GROUND_ACCELERATION if grounded else AIR_ACCELERATION
	var target := direction * speed * _mobility * (1.24 if is_cloaked() and _active_veil_id == &"ghost_step" else 1.0) * minf(input_vector.length(), 1.0)
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	if lift == AirJump.Impulse.REBOOST and not direction.is_zero_approx():
		var planar := Vector2(velocity.x, velocity.z)
		var limit := maxf(planar.length(), WALK_SPEED * _mobility * 1.12)
		planar = (planar + Vector2(direction.x, direction.z) * AIR_JUMP_DIRECTIONAL_ASSIST
			* minf(input_vector.length(), 1.0)).limit_length(limit)
		velocity.x = planar.x
		velocity.z = planar.y
	var impact_speed := maxf(0.0, -velocity.dot(up_direction))
	var before_slide := global_position
	var intended := velocity
	move_and_slide()
	if grounded and is_on_floor() and is_on_wall() and not requested and not input_vector.is_zero_approx():
		var stride := intended.slide(up_direction) * delta
		if stride.length_squared() > GroundStepAssist.MIN_TRAVEL_SQUARED:
			var direction_on_ground := stride.normalized()
			var progress := maxf(0.0, (global_position - before_slide).dot(direction_on_ground))
			var remaining := direction_on_ground * maxf(0.0, stride.length() - progress)
			var step_rise := _ground_step.try_step(self, remaining, intended)
			if step_rise > 0.0:
				_rig.damp_ground_step(step_rise)
	if is_on_floor():
		_air_jump.reset()
		if not grounded and impact_speed > SAFE_LANDING_SPEED:
			var harm := minf(MAX_FALL_DAMAGE, (impact_speed - SAFE_LANDING_SPEED) * FALL_DAMAGE_PER_SPEED)
			var impact := DamageInfo.create(harm, null, global_position)
			impact.hit_normal = get_floor_normal()
			_health.apply_damage(impact)


func has_air_jump_charge() -> bool:
	return _air_jump.has_charge


func get_pulse_cooldown_remaining() -> float:
	return _pulse_cooldown


func get_pulse_cooldown_duration() -> float:
	return PULSE_COOLDOWN_SECONDS


func is_pulse_ready() -> bool:
	return _combat_enabled and not _is_dead and is_zero_approx(_pulse_cooldown)


func _update_pulse_request() -> void:
	if not _pulse_requested:
		return
	_pulse_requested = false
	if not is_pulse_ready() or not is_instance_valid(get_parent()):
		return
	var camera := _rig.get_camera()
	var pulse := PulseGrenade.new()
	pulse.name = "GranadaIonica"
	pulse.configure(self, -camera.global_basis.z)
	# Origem dentro da posição já validada da câmera: não aparece através da
	# parede quando o jogador arremessa junto a uma cobertura.
	get_parent().add_child(pulse)
	pulse.global_position = camera.global_position
	_active_pulse = pulse
	_pulse_cooldown = PULSE_COOLDOWN_SECONDS


func _cancel_pulse() -> void:
	_pulse_requested = false
	# Uma descarga já executada termina sua apresentação mesmo se derrubar
	# o arremessador. As granadas ainda em voo são canceladas normalmente.
	if is_instance_valid(_active_pulse) and _active_pulse.phase != PulseGrenade.Phase.DISCHARGED:
		_active_pulse.queue_free()
	_active_pulse = null


func _on_sprint_scheme_changed(scheme: InputService.Scheme) -> void:
	if scheme != InputService.Scheme.GAMEPAD:
		_controller_sprint_toggled = false


func _on_sprint_gamepad_disconnected(_device: int) -> void:
	_controller_sprint_toggled = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_controller_sprint_toggled = false
		_gamepad_weapon.reset()
		_jump_requested = false
		_jump_event_held = false
		_jump_polled_held = false
		_pulse_requested = false
		_crouch_requested = false


func _on_perspective_changed(_perspective: CameraRig.Perspective) -> void:
	_update_body_visibility()


## O corpo e a arma da mão aparecem juntos; com o corpo escondido, aparece a arma
## da câmera. A mesma condição decide os dois: nunca as duas armas ao mesmo tempo.
func _update_body_visibility() -> void:
	var third_person := _rig.perspective == CameraRig.Perspective.THIRD_PERSON and _rig.get_pivot_distance() > BODY_HIDE_DISTANCE
	_body_mesh.visible = third_person or (_riding_rover and _rover_body.is_active())
	if _riding_rover and _rover_body.is_active():
		_rig.get_camera().set_cull_mask_value(RoverSeatedBody.DRIVER_LAYER_NUMBER, third_person)
	_weapon.set_third_person(third_person)
	if _katana != null:
		_katana.set_third_person(third_person)
		_weapon.set_models_visible(is_combat_enabled() and not _katana.is_blade_active())


func _apply_weapon_input() -> void:
	if _rover_pending_fire_release and not Input.is_action_pressed(InputActions.ROVER_THROTTLE):
		_rover_pending_fire_release = false
	if _rover_pending_aim_release and not Input.is_action_pressed(InputActions.ROVER_BRAKE):
		_rover_pending_aim_release = false
	if _katana.is_blade_active() or _punch_pose_remaining > 0.0 or _parkour.is_climbing():
		_weapon.clear_trigger_intent()
		_is_aiming = false
		_rig.set_aiming(false)
		return
	if not _combat_enabled:
		_weapon.set_trigger(false)
		_is_aiming = false
		return
	_weapon.set_trigger(not _rover_pending_fire_release and Input.is_action_pressed(InputActions.FIRE))
	if Input.is_action_just_pressed(InputActions.RELOAD):
		_weapon.request_reload()
	# Mirar e mexer a câmera são independentes: o estado da mira só depende do botão
	# (ou do gatilho), nunca do movimento do mouse ou do analógico.
	var manual_aim := _aim_toggled if _is_aim_toggle_mode() else (not _rover_pending_aim_release and Input.is_action_pressed(InputActions.AIM))
	var fire_aim := not _rover_pending_fire_release and GameSettings.get_bool(SettingKeys.CONTROLS_FIRE_AIM) and Input.is_action_pressed(InputActions.FIRE) \
		and _weapon.magazine > 0 and not _weapon.is_reloading() and not _weapon.is_swapping()
	_is_aiming = manual_aim or fire_aim
	_rig.set_aiming(_is_aiming and should_show_crosshair())


func _on_health_died(_info: DamageInfo) -> void:
	_release_rover(true)
	_parkour.reset()
	_ledge_intent = false
	_mantle_press_remaining = 0.0
	_crouch_requested = false
	_air_jump.reset()
	_jump_requested = false
	_cancel_pulse()
	_cancel_melee()
	_end_veil()
	_cancel_gravity()
	_is_dead = true
	_is_aiming = false
	_aim_toggled = false
	_controller_sprint_toggled = false
	_rig.reset_ground_gait()
	_rig.set_aiming(false)
	_weapon.set_trigger(false)
	_weapon.cancel_reload()
	_interaction.set_enabled(false)
	_respawn_timer = RESPAWN_DELAY_SECONDS
	velocity = Vector3.ZERO
	died.emit()
	EventBus.player_died.emit()


func _process_death(delta: float) -> void:
	_respawn_timer -= delta
	if _respawn_timer > 0.0:
		return
	_is_dead = false
	_health.revive()
	_weapon.refill_ammo()
	_interaction.set_enabled(true)
	respawn()
	respawned.emit()
	EventBus.player_respawned.emit()


func _on_sight_ammo_changed(_magazine: int, _reserve: int) -> void:
	# O WeaponController devolve READY antes de emitir ammo_changed.
	# Restaura a mira que já estava pressionada sem esperar outro tiro.
	_rig.set_aiming(_is_aiming and should_show_crosshair())


func _on_sight_weapon_equipped(_definition: WeaponDefinition) -> void:
	if is_cloaked():
		_apply_veil.call_deferred()


func should_show_crosshair() -> bool:
	return is_combat_enabled() and not _is_dead and not (_katana != null and _katana.is_blade_active()) \
		and _weapon.magazine > 0 and not _weapon.is_reloading() and not _weapon.is_swapping()


func should_show_weapon_sight() -> bool:
	return is_aiming() and should_show_crosshair()
