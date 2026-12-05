class_name CombatAudio
extends Node
## Liga os eventos de combate do jogador aos sons e à vibração.
##
## Fica como filho do `Player` e só escuta sinais (arma e vida); não conhece
## o mundo. Impactos e inimigos tocam na posição 3D do evento; o disparo, a
## recarga e o aviso de acerto tocam sem posição (são do próprio jogador).
##
## Os sons da arma vêm do conjunto da arma equipada (`WeaponSoundSet`), via
## `AudioManager.play_weapon_cue`; o que a arma não tiver cai no som genérico.
## Mapa evento → som:
## - disparo (`fired`, uma vez por tiro): `fire` + camada `fire_energy`;
## - impacto (`impact`): no cenário, `impact_projectile` (detonação) +
##   `impact_metal`; em inimigo, `impact_enemy` — que, quando é da própria arma,
##   SUBSTITUI o genérico `enemy_hurt` (duas camadas de "acerto" no mesmo ponto
##   somavam pico demais); `hit_marker` e `enemy_kill` continuam;
## - recarga: `reload_start` no início, `reload_mid` no encaixe do carregador
##   (`reload_inserted`), `reload_end` ao terminar;
## - `equip` ao trocar de arma; `dry_fire` no gatilho com pente vazio.

## Vibração leve ao disparar e ao ser atingido (controle e celular).
const SHOT_HAPTIC_SECONDS := 0.05
const HURT_HAPTIC_SECONDS := 0.18

var _weapon: WeaponController = null
var _health: HealthComponent = null


## Conecta os sinais da arma e da vida do jogador.
func bind(weapon: WeaponController, health: HealthComponent) -> void:
	_weapon = weapon
	_health = health
	weapon.fired.connect(_on_fired)
	weapon.impact.connect(_on_impact)
	weapon.target_hit.connect(_on_target_hit)
	weapon.dry_fired.connect(_on_dry_fired)
	weapon.reload_started.connect(_on_reload_started)
	weapon.reload_inserted.connect(_on_reload_inserted)
	weapon.reload_finished.connect(_on_reload_finished)
	weapon.weapon_equipped.connect(_on_weapon_equipped)
	health.damaged.connect(_on_player_damaged)
	if weapon.definition != null:
		AudioManager.register_weapon_sounds(weapon.definition)


## Definição da arma equipada (ou `null`).
func _definition() -> WeaponDefinition:
	return _weapon.definition if _weapon != null else null


func _on_fired(definition: WeaponDefinition) -> void:
	AudioManager.play_weapon_cue(definition, WeaponSoundSet.FIRE)
	if definition != null and ((definition.sound_set != null and definition.sound_set.energy_layer_on_every_shot) or definition.id == &"caldera"):
		AudioManager.play_weapon_cue(definition, WeaponSoundSet.FIRE_ENERGY)
	InputService.haptic(0.15, 0.25, SHOT_HAPTIC_SECONDS)


func _on_impact(point: Vector3, _normal: Vector3, hit_a_target: bool) -> void:
	var definition := _definition()
	if hit_a_target:
		AudioManager.play_weapon_cue(definition, WeaponSoundSet.IMPACT_ENEMY, point)
	else:
		AudioManager.play_weapon_cue(definition, WeaponSoundSet.IMPACT_PROJECTILE, point)
		AudioManager.play_weapon_cue(definition, WeaponSoundSet.IMPACT_SURFACE, point)


func _on_target_hit(target: Node, _damage: float, killed: bool) -> void:
	AudioManager.play_cue(AudioCueLibrary.HIT_MARKER)
	var position: Variant = null
	if target is Node3D:
		position = (target as Node3D).global_position
	if killed:
		AudioManager.play_cue(AudioCueLibrary.ENEMY_KILL, position)
	elif not weapon_has_own_enemy_impact(_definition()):
		AudioManager.play_cue(AudioCueLibrary.ENEMY_HURT, position)


## Verdadeiro quando a arma tem o próprio som de impacto em inimigo (que
## substitui o `enemy_hurt` genérico).
func weapon_has_own_enemy_impact(definition: WeaponDefinition) -> bool:
	return AudioManager.resolve_weapon_cue(definition, WeaponSoundSet.IMPACT_ENEMY) != AudioCueLibrary.IMPACT_ENEMY


func _on_dry_fired() -> void:
	AudioManager.play_weapon_cue(_definition(), WeaponSoundSet.DRY_FIRE)


func _on_reload_started(_duration: float) -> void:
	AudioManager.play_weapon_cue(_definition(), WeaponSoundSet.RELOAD_START)


func _on_reload_inserted() -> void:
	AudioManager.play_weapon_cue(_definition(), WeaponSoundSet.RELOAD_MID)


func _on_reload_finished() -> void:
	AudioManager.play_weapon_cue(_definition(), WeaponSoundSet.RELOAD_END)


func _on_weapon_equipped(definition: WeaponDefinition) -> void:
	AudioManager.register_weapon_sounds(definition)
	AudioManager.play_weapon_cue(definition, WeaponSoundSet.EQUIP)


func _on_player_damaged(_info: DamageInfo, applied: float) -> void:
	if applied <= 0.0:
		return
	AudioManager.play_cue(AudioCueLibrary.PLAYER_HURT)
	InputService.haptic(0.6, 0.8, HURT_HAPTIC_SECONDS)
