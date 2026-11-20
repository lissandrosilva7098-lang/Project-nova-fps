class_name CombatAudio
extends Node
## Liga os eventos de combate do jogador aos sons e à vibração.
##
## Fica como filho do `Player` e só escuta sinais (arma e vida); não conhece
## o mundo. Impactos e inimigos tocam na posição 3D do evento; o disparo, a
## recarga e o aviso de acerto tocam sem posição (são do próprio jogador).

## Vibração leve ao disparar e ao ser atingido (controle e celular).
const SHOT_HAPTIC_SECONDS := 0.05
const HURT_HAPTIC_SECONDS := 0.18

var _weapon: WeaponController = null
var _health: HealthComponent = null


## Conecta os sinais da arma e da vida do jogador.
func bind(weapon: WeaponController, health: HealthComponent) -> void:
	_weapon = weapon
	_health = health
	weapon.shot_fired.connect(_on_shot_fired)
	weapon.impact.connect(_on_impact)
	weapon.target_hit.connect(_on_target_hit)
	weapon.dry_fired.connect(_on_dry_fired)
	weapon.reload_started.connect(_on_reload_started)
	weapon.reload_finished.connect(_on_reload_finished)
	health.damaged.connect(_on_player_damaged)


func _on_shot_fired(_origin: Vector3, _end_point: Vector3, _did_hit: bool) -> void:
	var cue_id := AudioCueLibrary.WEAPON_PULSE_FIRE
	if _weapon != null and _weapon.definition != null and not _weapon.definition.fire_cue.is_empty():
		cue_id = _weapon.definition.fire_cue
	AudioManager.play_cue(cue_id)
	InputService.haptic(0.15, 0.25, SHOT_HAPTIC_SECONDS)


func _on_impact(point: Vector3, _normal: Vector3, hit_a_target: bool) -> void:
	if hit_a_target:
		AudioManager.play_cue(AudioCueLibrary.IMPACT_ENEMY, point)
	else:
		AudioManager.play_cue(AudioCueLibrary.IMPACT_WORLD, point)


func _on_target_hit(target: Node, _damage: float, killed: bool) -> void:
	AudioManager.play_cue(AudioCueLibrary.HIT_MARKER)
	var position: Variant = null
	if target is Node3D:
		position = (target as Node3D).global_position
	if killed:
		AudioManager.play_cue(AudioCueLibrary.ENEMY_KILL, position)
	else:
		AudioManager.play_cue(AudioCueLibrary.ENEMY_HURT, position)


func _on_dry_fired() -> void:
	AudioManager.play_cue(AudioCueLibrary.WEAPON_DRY_FIRE)


func _on_reload_started(_duration: float) -> void:
	AudioManager.play_cue(AudioCueLibrary.WEAPON_RELOAD_START)


func _on_reload_finished() -> void:
	AudioManager.play_cue(AudioCueLibrary.WEAPON_RELOAD_END)


func _on_player_damaged(_info: DamageInfo, applied: float) -> void:
	if applied <= 0.0:
		return
	AudioManager.play_cue(AudioCueLibrary.PLAYER_HURT)
	InputService.haptic(0.6, 0.8, HURT_HAPTIC_SECONDS)
