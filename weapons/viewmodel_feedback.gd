class_name ViewmodelFeedback
extends Node
## Movimento do modelo da arma em reação ao disparo e à recarga.
##
## O recuo e a descida da recarga dão leitura imediata do que a arma está
## fazendo (principalmente em primeira pessoa e em tela pequena). Só mexe no
## nó do modelo, relativo à pose original, e dorme quando não há movimento.

## Recuo ao disparar: para trás (+Z local) e subindo o cano (graus).
const KICK_BACK_METERS := 0.05
const KICK_PITCH_DEGREES := 4.0
## Quão rápido o recuo volta ao repouso (maior = mais rápido).
const RECOVERY_SPEED := 16.0
## Pose da recarga no ponto mais baixo.
const RELOAD_DROP_METERS := 0.12
const RELOAD_PITCH_DEGREES := -24.0
const RELOAD_ROLL_DEGREES := 12.0
const _SETTLE_EPSILON := 0.0005

var _weapon: WeaponController = null
var _model: Node3D = null
var _rest: Transform3D = Transform3D.IDENTITY
var _kick: float = 0.0
var _reload_total: float = 0.0
var _reload_elapsed: float = 0.0
var _reloading: bool = false


func bind(weapon: WeaponController) -> void:
	_weapon = weapon
	weapon.shot_fired.connect(_on_shot_fired)
	weapon.reload_started.connect(_on_reload_started)
	weapon.reload_finished.connect(_on_reload_finished)
	weapon.weapon_equipped.connect(_on_weapon_equipped)
	set_process(false)
	_capture_model()


## Deslocamento atual aplicado ao modelo (para testes).
func get_current_offset() -> Vector3:
	if _model == null:
		return Vector3.ZERO
	return _model.position - _rest.origin


func _process(delta: float) -> void:
	if _model == null or not is_instance_valid(_model):
		set_process(false)
		return
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-RECOVERY_SPEED * delta))
	var drop := 0.0
	var pitch := _kick * KICK_PITCH_DEGREES
	var roll := 0.0
	if _reloading:
		_reload_elapsed += delta
		var progress := clampf(_reload_elapsed / maxf(_reload_total, 0.01), 0.0, 1.0)
		var curve := sin(progress * PI)
		drop = curve * RELOAD_DROP_METERS
		pitch += curve * RELOAD_PITCH_DEGREES
		roll = curve * RELOAD_ROLL_DEGREES
	_model.position = _rest.origin + Vector3(0.0, -drop, _kick * KICK_BACK_METERS)
	_model.rotation_degrees = _rest.basis.orthonormalized().get_euler() * (180.0 / PI) + Vector3(pitch, 0.0, roll)
	if not _reloading and _kick < _SETTLE_EPSILON:
		_kick = 0.0
		_model.transform = _rest
		set_process(false)


func _capture_model() -> void:
	_model = _weapon.get_model() if _weapon != null else null
	_rest = _model.transform if _model != null else Transform3D.IDENTITY


func _on_weapon_equipped(_definition: WeaponDefinition) -> void:
	_reloading = false
	_kick = 0.0
	_capture_model()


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
