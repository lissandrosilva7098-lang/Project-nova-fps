class_name ViewmodelFeedback
extends Node
## Movimento do modelo da arma em reação ao disparo e à recarga.
##
## O recuo e a descida da recarga dão leitura imediata do que a arma está
## fazendo (principalmente em primeira pessoa e em tela pequena). Só mexe no
## nó do modelo, relativo à pose original, e dorme quando não há movimento.
##
## Na recarga a arma desce e inclina (rolando o fundo para o centro da tela)
## usando o movimento de punho adaptado do clipe de Quaternius; o
## `WeaponModelAnimator` sincroniza o carregador e o encaixe leva um tranco.
##
## Troca de arma (Fase 3, `swap_started`): a arma atual desce girando o cano para
## baixo até sair de cena; no meio da troca o modelo muda e a nova sobe do mesmo
## ponto. Em 3ª pessoa a arma da mão "materializa": encolhe até sumir e cresce de
## volta em torno da mão (o corpo não tem animação de troca ainda).

## Recuo ao disparar: para trás (+Z local) e subindo o cano (graus).
const KICK_BACK_METERS := 0.05
const KICK_PITCH_DEGREES := 4.0
## Quão rápido o recuo volta ao repouso (maior = mais rápido).
const RECOVERY_SPEED := 16.0
## Pose da recarga no ponto mais baixo.
const RELOAD_DROP_METERS := 0.07
const RELOAD_PITCH_DEGREES := 10.0
const RELOAD_ROLL_DEGREES := -22.0
## Fração da recarga gasta para entrar e para sair da pose de recarga.
const RELOAD_BLEND := 0.18
const RELOAD_MOTION := preload("res://assets/animations/quaternius_reload/pistol_reload_motion.gd")
## Tranco ao encaixar o carregador (fração do recuo de um disparo).
const INSERT_KICK := 0.45
const _SETTLE_EPSILON := 0.0005
## Pose da troca de arma no ponto mais baixo (1ª pessoa) e escala mínima (3ª pessoa).
const SWAP_DROP_METERS := 0.22
const SWAP_PITCH_DEGREES := -38.0
const SWAP_ROLL_DEGREES := 14.0
const SWAP_BODY_MIN_SCALE := 0.05

var _weapon: WeaponController = null
var _model: Node3D = null
var _rest: Transform3D = Transform3D.IDENTITY
var _kick: float = 0.0
var _reload_total: float = 0.0
var _reload_elapsed: float = 0.0
var _reloading: bool = false
var _swapping: bool = false
var _swap_total: float = 0.0
var _fps_swap_amplitude := 1.0
var _fps_swap_progress := 0.0
var _last_swap_grip := Vector3.ZERO
var _has_last_swap_grip := false
var _handoff_translation := Vector3.ZERO
var _body_model: Node3D = null
var _body_rest: Transform3D = Transform3D.IDENTITY


func bind(weapon: WeaponController) -> void:
	_weapon = weapon
	weapon.shot_fired.connect(_on_shot_fired)
	weapon.reload_started.connect(_on_reload_started)
	weapon.reload_finished.connect(_on_reload_finished)
	weapon.reload_cancelled.connect(_on_reload_finished)
	weapon.reload_inserted.connect(_on_reload_inserted)
	weapon.weapon_equipped.connect(_on_weapon_equipped)
	weapon.swap_started.connect(_on_swap_started)
	set_process(false)
	_capture_model()


## Deslocamento atual aplicado ao modelo (para testes).
func get_current_offset() -> Vector3:
	if _model == null:
		return Vector3.ZERO
	return _model.position - _rest.origin


## Verdadeiro enquanto a animação de troca de arma está tocando.
func is_swapping() -> bool:
	return _swapping


## Peso da pose de troca na fração `progress` da troca: desce até 1 no instante
## em que o modelo muda (`lower_fraction`) e sobe de volta a 0 no fim.
static func swap_weight(progress: float, lower_fraction: float) -> float:
	var p := clampf(progress, 0.0, 1.0)
	var f := clampf(lower_fraction, 0.05, 0.95)
	var t := p / f if p < f else 1.0 - (p - f) / (1.0 - f)
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _process(delta: float) -> void:
	var swap_curve := 0.0
	if _swapping:
		# O progresso vem da própria arma (que avança na física): a troca do modelo
		# cai exatamente no ponto mais baixo da curva.
		if _weapon == null or not _weapon.is_swapping():
			_swapping = false
		else:
			_fps_swap_progress = _weapon.get_swap_progress()
			swap_curve = swap_weight(_fps_swap_progress, WeaponController.SWAP_LOWER_SECONDS / maxf(_swap_total, 0.01))
		_apply_body_swap(swap_curve)
	if _model == null or not is_instance_valid(_model):
		if not _swapping:
			set_process(false)
		return
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-RECOVERY_SPEED * delta))
	var drop := 0.0
	var rotation := Vector3(_kick * KICK_PITCH_DEGREES, 0.0, 0.0)
	if _reloading:
		_reload_elapsed += delta
		var duration := maxf(_reload_total, 0.01)
		var progress := clampf(_reload_elapsed / duration, 0.0, 1.0)
		var compact := false
		var choreography: FpsReloadChoreography
		if _weapon != null and _weapon.is_reloading():
			progress = FpsReloadChoreography.phase(_weapon.get_reload_progress(), duration)
			if _weapon.definition != null and _weapon.definition.fps_grip_profile != null:
				choreography = _weapon.definition.fps_grip_profile.reload_motion
			compact = _weapon.definition != null and _weapon.definition.weapon_category == WeaponDefinition.Category.SIDEARM
		if choreography != null:
			var angle := choreography.presentation(progress, _weapon.definition.reload_insert_fraction)
			drop = choreography.display_drop * angle
			rotation += choreography.weapon_pose(progress, _weapon.definition.reload_insert_fraction)
		else:
			drop = reload_weight(progress) * RELOAD_DROP_METERS
			rotation += reload_rotation(progress, compact)
	# Hold one visual amplitude across the model-change boundary. The
	# body-view cut, socket phase and inventory keep their own motion.
	drop += swap_curve * SWAP_DROP_METERS * _fps_swap_amplitude
	rotation += Vector3(SWAP_PITCH_DEGREES, 0.0, SWAP_ROLL_DEGREES) * swap_curve * _fps_swap_amplitude
	_model.position = _rest.origin + Vector3(0.0, -drop, _kick * KICK_BACK_METERS)
	_model.rotation_degrees = _rest.basis.orthonormalized().get_euler() * (180.0 / PI) + rotation
	if _swapping and _fps_swap_amplitude < 1.0:
		var hinge := WeaponController.SWAP_LOWER_SECONDS / maxf(_swap_total, 0.01)
		_model.position += _handoff_translation * (1.0 - smoothstep(hinge, 0.88, _fps_swap_progress))
		var marker := _fps_swap_anchor()
		var pivot := _model.get_parent() as Node3D
		_has_last_swap_grip = marker != null and pivot != null
		if _has_last_swap_grip:
			_last_swap_grip = pivot.to_local(marker.global_position)
	if not _reloading and not _swapping and _kick < _SETTLE_EPSILON:
		_kick = 0.0
		_model.transform = _rest
		set_process(false)


## Peso da pose de recarga na fração `progress` (0 → 1 → 0, com patamar).
static func reload_weight(progress: float) -> float:
	var p := clampf(progress, 0.0, 1.0)
	var t := minf(p, 1.0 - p) / RELOAD_BLEND
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


## Redireciona os eixos e comprime a amplitude para manter a arma e os
## marcadores de pegada no quadro. Armas longas inclinam menos que pistolas.
static func reload_rotation(progress: float, sidearm: bool) -> Vector3:
	var weight := reload_weight(progress)
	var motion := RELOAD_MOTION.sample(progress)
	var baseline := Vector3(RELOAD_PITCH_DEGREES, 0.0, RELOAD_ROLL_DEGREES) * weight
	var retargeted := Vector3(-motion.x * 0.31, motion.y * 0.20, -motion.z * 0.40)
	var pose := baseline.lerp(retargeted, 0.80 if sidearm else 0.50)
	# The magazine exchange happens on camera. Open the chassis slightly only
	# while the gloved support hand is on it, and settle back to the aiming line.
	var reveal := smoothstep(0.12, 0.36, progress) * (1.0 - smoothstep(0.59, 0.9, progress))
	pose += (Vector3(8.0, 1.0, -5.0) if sidearm else Vector3(22.0, 4.0, -13.0)) * reveal
	return pose.limit_length(26.5 if sidearm else 29.0)


func _capture_model() -> void:
	# Só o modelo da 1ª pessoa: na 3ª pessoa o recuo vem da animação `shoot` do corpo.
	_model = _weapon.get_view_model() if _weapon != null else null
	_rest = _model.transform if _model != null else Transform3D.IDENTITY
	if _model != null:
		_model.set_meta(&"fps_rest_transform", _rest)
	_body_model = _weapon.get_body_model() if _weapon != null else null
	_body_rest = _body_model.transform if _body_model != null else Transform3D.IDENTITY


## Escala da arma da mão durante a troca, em torno da origem do osso da mão.
func _apply_body_swap(curve: float) -> void:
	if _body_model == null or not is_instance_valid(_body_model):
		return
	var factor := lerpf(1.0, SWAP_BODY_MIN_SCALE, curve)
	_body_model.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * factor), Vector3.ZERO) * _body_rest


func _on_weapon_equipped(_definition: WeaponDefinition) -> void:
	var carry := _has_last_swap_grip
	var previous := _last_swap_grip
	_handoff_translation = Vector3.ZERO
	_reloading = false
	_kick = 0.0
	_capture_model()
	if _swapping:
		# A arma nova nasce no ponto baixo, compartilha a âncora da mão
		# anterior neste quadro e volta ao próprio encaixe durante a subida.
		_process(0.0)
		if carry and _has_last_swap_grip and _fps_swap_amplitude < 1.0:
			_handoff_translation = (previous - _last_swap_grip).limit_length(0.14)
			_process(0.0)


func _fps_swap_anchor() -> Node3D:
	if not is_instance_valid(_model):
		return null
	var profile := _weapon.definition.fps_grip_profile if _weapon.definition != null else null
	var mark := _model.get_node_or_null(profile.dominant_anchor) as Node3D if profile != null else null
	return mark if mark != null else _model.get_node_or_null(^"GripRight") as Node3D


func _on_swap_started(from_id: StringName, to_id: StringName, duration: float) -> void:
	_fps_swap_amplitude = 1.0
	_fps_swap_progress = 0.0
	_has_last_swap_grip = false
	_handoff_translation = Vector3.ZERO
	var outgoing := DataRegistry.get_definition(WeaponDefinition.CATEGORY, from_id) as WeaponDefinition
	var incoming := DataRegistry.get_definition(WeaponDefinition.CATEGORY, to_id) as WeaponDefinition
	if outgoing != null and incoming != null and outgoing.fps_grip_profile != null and incoming.fps_grip_profile != null:
		_fps_swap_amplitude = maxf(outgoing.fps_grip_profile.swap_amplitude, incoming.fps_grip_profile.swap_amplitude)
	_swapping = true
	_swap_total = duration
	_reloading = false
	set_process(true)


func _on_shot_fired(_origin: Vector3, _end_point: Vector3, _did_hit: bool) -> void:
	if _model == null:
		return
	_kick = 1.0
	set_process(true)


func _on_reload_started(duration: float) -> void:
	if _model == null:
		return
	_reloading = true
	_reload_total = duration
	_reload_elapsed = 0.0
	set_process(true)


func _on_reload_finished() -> void:
	_reloading = false
	set_process(true)


func _on_reload_inserted() -> void:
	if _model == null:
		return
	_kick = maxf(_kick, INSERT_KICK)
	set_process(true)

