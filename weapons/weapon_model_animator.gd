class_name WeaponModelAnimator
extends Node
## Anima as PEÇAS do modelo da arma: pulso do núcleo (`Core`) a cada disparo e
## o carregador (`Magazine`) saindo e voltando na recarga.
##
## Funciona em qualquer perspectiva (o modelo pode estar no socket da câmera
## ou na mão do corpo). O movimento do modelo inteiro (recuo, inclinação) é do
## `ViewmodelFeedback`. Peças que o modelo não tiver são ignoradas (a Pulso
## Zéfiro não tem `Core`). Dorme quando não há nada animando.
##
## Linha do tempo da recarga (fração `p` da duração da definição; `f` =
## `reload_insert_fraction`, o mesmo instante do som `reload_mid` e do sinal
## `reload_inserted`):
##   0 .. UNLATCH_END           destrava (desce um pouco)
##   UNLATCH_END .. EJECT_END   cai para fora do poço e some (fora da tela em 1ª pessoa)
##   EJECT_END .. f - INSERT_SPAN  fora (escondido)
##   f - INSERT_SPAN .. f       o novo sobe e encaixa
##   f .. f + SEAT_SPAN         pequeno tranco de encaixe
## O núcleo esmaece enquanto o carregador (célula de energia) está fora.
## A fração vem do relógio da arma (`get_reload_progress`), então a peça,
## o som e o sinal não se desencontram nem com quadros lentos.

const UNLATCH_END := 0.1
const EJECT_END := 0.3
const INSERT_SPAN := 0.2
const CHALLENGER_FP_INSERT_SPAN := 0.295
const SEAT_SPAN := 0.08
## Descida ao destravar e distância da queda (metros, eixo local da arma).
const UNLATCH_DROP := 0.012
const EJECT_DROP := 0.26
## O carregador inclina para a frente ao cair (graus em X).
const EJECT_PITCH_DEGREES := 18.0
## Subida máxima do tranco de encaixe (metros).
const SEAT_BUMP := 0.006
## Pulso do núcleo: brilho extra no pico (multiplica a emissão do material) e
## aumento de escala; volta ao repouso com `CORE_RECOVERY_SPEED`.
const CORE_PULSE_GAIN := 1.8
const CORE_PULSE_SCALE := 0.16
const CORE_RECOVERY_SPEED := 9.0
## Brilho do núcleo enquanto o carregador está fora.
const CORE_RELOAD_DIM := 0.35
const _SETTLE_EPSILON := 0.002

var _weapon: WeaponController = null
var _model: Node3D = null
var _core: MeshInstance3D = null
var _core_material: StandardMaterial3D = null
var _core_rest_energy: float = 0.0
var _core_rest_scale: Vector3 = Vector3.ONE
var _magazine: Node3D = null
var _magazine_rest: Transform3D = Transform3D.IDENTITY
var _pulse: float = 0.0
var _reloading: bool = false
var _reload_elapsed: float = 0.0
var _reload_total: float = 0.0
var _insert_fraction: float = 0.7
var _use_body_model: bool = false
var _fps_reload_motion: FpsReloadChoreography


## `body_model` = anima o modelo da mão (3ª pessoa) em vez do da câmera.
func bind(weapon: WeaponController, body_model: bool = false) -> void:
	_weapon = weapon
	_use_body_model = body_model
	weapon.weapon_equipped.connect(_on_weapon_equipped)
	weapon.fired.connect(_on_fired)
	weapon.reload_started.connect(_on_reload_started)
	weapon.reload_finished.connect(_on_reload_finished)
	weapon.reload_cancelled.connect(_on_reload_finished)
	set_process(false)
	_capture_model()


## Intensidade atual do pulso do núcleo (1 = disparo agora, 0 = repouso).
func get_core_pulse() -> float:
	return _pulse


## Multiplicador de emissão atual do material do núcleo (0 sem núcleo).
func get_core_energy() -> float:
	return _core_material.emission_energy_multiplier if _core_material != null else 0.0


func get_core_rest_energy() -> float:
	return _core_rest_energy


## Deslocamento atual do carregador em relação ao repouso (metros, local).
func get_magazine_offset() -> Vector3:
	if _magazine == null:
		return Vector3.ZERO
	return _magazine.position - _magazine_rest.origin


func is_magazine_visible() -> bool:
	return _magazine != null and _magazine.visible


func has_core() -> bool:
	return _core_material != null


func has_magazine() -> bool:
	return _magazine != null


## Pose do carregador na fração `p` da recarga: (descida, inclinação em
## graus, visível). Pública para testes e para quem precisar da mesma curva.
static func magazine_pose(p: float, insert_fraction: float, lead_in := false) -> Vector3:
	var span := CHALLENGER_FP_INSERT_SPAN if lead_in else INSERT_SPAN
	var insert_start := maxf(insert_fraction - span, EJECT_END)
	if p <= 0.0 or p >= 1.0:
		return Vector3(0.0, 0.0, 1.0)
	if p < UNLATCH_END:
		return Vector3(UNLATCH_DROP * _smooth(p / UNLATCH_END), 0.0, 1.0)
	if p < EJECT_END:
		# Cai acelerando (como se a gravidade puxasse).
		var t := (p - UNLATCH_END) / (EJECT_END - UNLATCH_END)
		var eased := t * t
		return Vector3(lerpf(UNLATCH_DROP, EJECT_DROP, eased), EJECT_PITCH_DEGREES * eased, 1.0 if t < 0.999 else 0.0)
	if p < insert_start:
		return Vector3(EJECT_DROP, EJECT_PITCH_DEGREES, 0.0)
	if p < insert_fraction:
		# Sobe desacelerando até encaixar exatamente no instante do som.
		var t := (p - insert_start) / maxf(insert_fraction - insert_start, 0.001)
		var eased := _smooth(t) if lead_in else 1.0 - (1.0 - t) * (1.0 - t)
		var lead_drop := EJECT_DROP + 0.055 if lead_in else EJECT_DROP
		return Vector3(lerpf(lead_drop, 0.0, eased), lerpf(EJECT_PITCH_DEGREES * 0.5, 0.0, eased), 1.0)
	if p < insert_fraction + SEAT_SPAN:
		var t := (p - insert_fraction) / SEAT_SPAN
		return Vector3(-SEAT_BUMP * sin(t * PI), 0.0, 1.0)
	return Vector3(0.0, 0.0, 1.0)


static func _smooth(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _process(delta: float) -> void:
	if _model == null or not is_instance_valid(_model):
		set_process(false)
		return
	_pulse = lerpf(_pulse, 0.0, 1.0 - exp(-CORE_RECOVERY_SPEED * delta))
	var dim := 1.0
	if _reloading:
		_reload_elapsed += delta
		var p := _reload_progress()
		_apply_magazine(p)
		dim = _core_dim(p)
	_apply_core(dim)
	if not _reloading and _pulse < _SETTLE_EPSILON:
		_pulse = 0.0
		_restore_rest()
		set_process(false)


## Progresso da recarga no relógio da ARMA (o mesmo do som e do sinal de
## encaixe), suavizado entre ticks de física pela fração de interpolação; sem
## arma recarregando, usa o próprio relógio.
func _reload_progress() -> float:
	if _weapon != null and _weapon.is_reloading() and _reload_total > 0.0:
		return FpsReloadChoreography.phase(_weapon.get_reload_progress(), _reload_total)
	return clampf(_reload_elapsed / maxf(_reload_total, 0.01), 0.0, 1.0)


func _core_dim(p: float) -> float:
	var insert_start := maxf(_insert_fraction - INSERT_SPAN, EJECT_END)
	if _fps_reload_motion != null:
		var leaving := smoothstep(_fps_reload_motion.eject_start, _fps_reload_motion.eject_end, p)
		var seated := smoothstep(_fps_reload_motion.insertion_start(_insert_fraction), _insert_fraction, p)
		return lerpf(1.0, CORE_RELOAD_DIM, leaving * (1.0 - seated))
	if p < UNLATCH_END or p >= _insert_fraction:
		return 1.0
	if p < EJECT_END:
		return lerpf(1.0, CORE_RELOAD_DIM, _smooth((p - UNLATCH_END) / (EJECT_END - UNLATCH_END)))
	if p < insert_start:
		return CORE_RELOAD_DIM
	return lerpf(CORE_RELOAD_DIM, 1.0, _smooth((p - insert_start) / maxf(_insert_fraction - insert_start, 0.001)))


func _apply_magazine(p: float) -> void:
	if _magazine == null:
		return
	if _fps_reload_motion != null:
		_magazine.transform = _magazine_rest * _fps_reload_motion.magazine(p, _insert_fraction)
		_magazine.visible = _fps_reload_motion.piece_visible(p, _insert_fraction)
		return
	var lead_in := not _use_body_model and _weapon != null and _weapon.definition.id == &"challenger"
	var pose := magazine_pose(p, _insert_fraction, lead_in)
	_magazine.transform = _magazine_rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(pose.y)), Vector3(0.0, -pose.x, 0.0))
	_magazine.visible = pose.z > 0.5


func _apply_core(dim: float) -> void:
	if _core == null:
		return
	if _core_material != null:
		_core_material.emission_energy_multiplier = _core_rest_energy * dim * (1.0 + CORE_PULSE_GAIN * _pulse)
	_core.scale = _core_rest_scale * (1.0 + CORE_PULSE_SCALE * _pulse)


func _restore_rest() -> void:
	if _magazine != null:
		_magazine.transform = _magazine_rest
		_magazine.visible = true
	if _core != null:
		_core.scale = _core_rest_scale
	if _core_material != null:
		_core_material.emission_energy_multiplier = _core_rest_energy


## Volta a procurar as peças (o modelo foi trocado fora de `weapon_equipped`).
func refresh_model() -> void:
	_reloading = false
	_pulse = 0.0
	_capture_model()
	set_process(false)


func _capture_model() -> void:
	_model = null
	if _weapon != null:
		_model = _weapon.get_body_model() if _use_body_model else _weapon.get_view_model()
	_core = null
	_core_material = null
	_magazine = null
	_fps_reload_motion = null
	if not _use_body_model and _weapon != null and _weapon.definition != null:
		var fps := _weapon.definition.fps_grip_profile
		if fps != null:
			_fps_reload_motion = fps.reload_motion
	if _model == null:
		return
	_core = _model.get_node_or_null("Core") as MeshInstance3D
	if _core != null:
		_core_rest_scale = _core.scale
		# Cópia por modelo: o material do arquivo é compartilhado e não pode pulsar.
		var source := _core.material_override as StandardMaterial3D
		if source == null:
			source = _core.get_active_material(0) as StandardMaterial3D
		if source != null and source.emission_enabled:
			_core_material = source.duplicate() as StandardMaterial3D
			_core.material_override = _core_material
			_core_rest_energy = _core_material.emission_energy_multiplier
	_magazine = _model.find_child("Magazine", true, false) as Node3D
	if _magazine != null:
		_magazine_rest = _magazine.transform


func _on_weapon_equipped(definition: WeaponDefinition) -> void:
	_reloading = false
	_pulse = 0.0
	_insert_fraction = definition.reload_insert_fraction if definition != null else 0.7
	_capture_model()
	set_process(false)


func _on_fired(_definition: WeaponDefinition) -> void:
	# O modelo escondido (o da outra perspectiva) não pulsa. A recarga anima os
	# dois, para a troca de câmera no meio dela não mostrar o carregador no lugar errado.
	if _core == null or not _model.is_visible_in_tree():
		return
	_pulse = 1.0
	_apply_core(1.0)
	set_process(true)


func _on_reload_started(duration: float) -> void:
	if _model == null:
		return
	_reloading = true
	_reload_total = duration
	_reload_elapsed = 0.0
	if _weapon != null and _weapon.definition != null:
		_insert_fraction = _weapon.definition.reload_insert_fraction
	set_process(true)


func _on_reload_finished() -> void:
	if not _reloading:
		return
	_reloading = false
	if _magazine != null:
		_magazine.transform = _magazine_rest
		_magazine.visible = true
	set_process(true)
