class_name Player
extends CharacterBody3D
## Personagem jogável da Fase 01 (cápsula de validação).
##
## Existe para provar a fundação: leitura de entrada (teclado, controle e
## toque pelas mesmas ações), câmera com troca de perspectiva e camadas de
## física. Combate, habilidades, equipamento e animações entram nas próximas
## fases como componentes em `res://player/components/`, sem reescrever este
## script.

const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.0
const JUMP_VELOCITY := 5.5
const GROUND_ACCELERATION := 40.0
const AIR_ACCELERATION := 12.0
## Altura abaixo da qual o personagem é devolvido ao ponto de surgimento.
const FALL_LIMIT_Y := -30.0

var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _spawn_transform: Transform3D = Transform3D.IDENTITY

@onready var _rig: CameraRig = %CameraRig
@onready var _body_mesh: MeshInstance3D = %BodyMesh


func _ready() -> void:
	collision_layer = PhysicsLayers.PLAYER
	collision_mask = PhysicsLayers.WORLD
	_rig.perspective_changed.connect(_on_perspective_changed)
	_on_perspective_changed(_rig.perspective)


func _physics_process(delta: float) -> void:
	_apply_look(delta)
	_apply_movement(delta)
	if global_position.y < FALL_LIMIT_Y:
		respawn()


## Posiciona o personagem e define este local como o ponto de retorno.
func place_at_spawn(spawn_transform: Transform3D) -> void:
	_spawn_transform = spawn_transform
	respawn()


## Devolve o personagem ao ponto de surgimento.
func respawn() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func get_camera_rig() -> CameraRig:
	return _rig


func _apply_look(delta: float) -> void:
	var look := InputService.consume_look_delta() + InputService.get_gamepad_look_degrees(delta)
	if look.is_zero_approx():
		return
	var vertical_sign := 1.0 if GameSettings.get_bool(SettingKeys.CONTROLS_INVERT_Y) else -1.0
	rotate_y(deg_to_rad(-look.x))
	_rig.add_pitch(look.y * vertical_sign)


func _apply_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed(InputActions.JUMP):
		velocity.y = JUMP_VELOCITY

	var input_vector := Input.get_vector(
		InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
		InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
	var direction := (global_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_action_pressed(InputActions.SPRINT) else WALK_SPEED
	var acceleration := GROUND_ACCELERATION if is_on_floor() else AIR_ACCELERATION
	var target := direction * speed * minf(input_vector.length(), 1.0)
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	move_and_slide()


func _on_perspective_changed(_perspective: CameraRig.Perspective) -> void:
	_body_mesh.visible = _rig.get_active_profile().shows_body
