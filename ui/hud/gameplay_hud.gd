class_name GameplayHud
extends Control
## Interface de gameplay: vida, arma e munição, mira, vida do alvo e avisos.
##
## Não conhece o mundo: encontra o jogador pelo `EventBus.player_spawned` (ou
## pelo grupo `player`, se ele já existir) e escuta os componentes dele. A vida
## do alvo aparece quando um disparo acerta algo (`EventBus.target_hit`).
## Nada aqui captura toques; os controles de toque ficam em `TouchControls`.

const LOW_HEALTH_FRACTION := 0.3
const LOW_AMMO_FRACTION := 0.25
const DAMAGE_FLASH_PEAK_ALPHA := 0.35
const DAMAGE_FLASH_SECONDS := 0.3
const HEALTH_COLOR := Color(0.208, 0.839, 1.0)
const HEALTH_LOW_COLOR := Color(1.0, 0.32, 0.36)
const AMMO_COLOR := Color(1.0, 1.0, 1.0)
const AMMO_LOW_COLOR := Color(1.0, 0.75, 0.25)
const AMMO_EMPTY_COLOR := Color(1.0, 0.32, 0.36)
const RELOADING_TEXT := "RECARREGANDO"
const _TAG := "GameplayHud"

## Quanto tempo a vida do alvo fica na tela depois do último acerto.
@export var target_display_seconds: float = 3.0

var _player: Player = null
var _health: HealthComponent = null
var _weapon: WeaponController = null
var _target_health: HealthComponent = null
var _target_time_left: float = 0.0
var _flash_tween: Tween = null

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _health_label: Label = %HealthLabel
@onready var _weapon_name: Label = %WeaponName
@onready var _ammo_label: Label = %AmmoLabel
@onready var _reload_bar: ProgressBar = %ReloadBar
@onready var _target_panel: Control = %TargetPanel
@onready var _target_name: Label = %TargetName
@onready var _target_bar: ProgressBar = %TargetBar
@onready var _crosshair: Crosshair = %Crosshair
@onready var _damage_flash: ColorRect = %DamageFlash
@onready var _death_label: Label = %DeathLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.visible = false
	_reload_bar.visible = false
	_death_label.visible = false
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.player_despawned.connect(_on_player_despawned)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_respawned.connect(_on_player_respawned)
	EventBus.target_hit.connect(_on_target_hit)
	var existing := get_tree().get_first_node_in_group(&"player") as Player
	if existing != null:
		_bind_player(existing)


func _process(delta: float) -> void:
	if _weapon != null and _weapon.is_reloading():
		_reload_bar.value = _weapon.get_reload_progress() * 100.0
	if _target_time_left > 0.0:
		_target_time_left -= delta
		_refresh_target()
		if _target_time_left <= 0.0:
			_target_panel.visible = false


func _bind_player(player: Player) -> void:
	_player = player
	_health = player.get_health()
	_weapon = player.get_weapon()
	_health.health_changed.connect(_on_health_changed)
	_health.damaged.connect(_on_player_damaged)
	_weapon.ammo_changed.connect(_on_ammo_changed)
	_weapon.reload_started.connect(_on_reload_started)
	_weapon.reload_finished.connect(_on_reload_finished)
	_weapon.weapon_equipped.connect(_on_weapon_equipped)
	_on_health_changed(_health.current_health, _health.max_health)
	if _weapon.definition != null:
		_on_weapon_equipped(_weapon.definition)
		_on_ammo_changed(_weapon.magazine, _weapon.reserve)
	_death_label.visible = player.is_dead()


func _on_player_spawned(player: Node3D) -> void:
	if player is Player:
		_bind_player(player as Player)


func _on_player_despawned() -> void:
	_player = null
	_health = null
	_weapon = null


# --- Vida --------------------------------------------------------------------

func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_label.text = "%d / %d" % [ceili(current), ceili(maximum)]
	var is_low := maximum > 0.0 and current / maximum <= LOW_HEALTH_FRACTION
	_health_bar.self_modulate = HEALTH_LOW_COLOR if is_low else HEALTH_COLOR


func _on_player_damaged(_info: DamageInfo, _applied: float) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_damage_flash.color.a = DAMAGE_FLASH_PEAK_ALPHA
	_flash_tween = create_tween()
	_flash_tween.tween_property(_damage_flash, "color:a", 0.0, DAMAGE_FLASH_SECONDS)


func _on_player_died() -> void:
	_death_label.visible = true


func _on_player_respawned() -> void:
	_death_label.visible = false


# --- Arma --------------------------------------------------------------------

func _on_weapon_equipped(definition: WeaponDefinition) -> void:
	_weapon_name.text = definition.display_name.to_upper()


func _on_ammo_changed(magazine: int, reserve: int) -> void:
	if _weapon != null and _weapon.is_reloading():
		return
	_show_ammo(magazine, reserve)


func _show_ammo(magazine: int, reserve: int) -> void:
	_ammo_label.text = "%d / %d" % [magazine, reserve]
	var capacity := _weapon.definition.magazine_size if _weapon != null and _weapon.definition != null else 0
	if magazine <= 0:
		_ammo_label.modulate = AMMO_EMPTY_COLOR
	elif capacity > 0 and float(magazine) / float(capacity) <= LOW_AMMO_FRACTION:
		_ammo_label.modulate = AMMO_LOW_COLOR
	else:
		_ammo_label.modulate = AMMO_COLOR


func _on_reload_started(_duration: float) -> void:
	_ammo_label.text = RELOADING_TEXT
	_ammo_label.modulate = AMMO_LOW_COLOR
	_reload_bar.value = 0.0
	_reload_bar.visible = true


func _on_reload_finished() -> void:
	_reload_bar.visible = false
	if _weapon != null:
		_show_ammo(_weapon.magazine, _weapon.reserve)


# --- Alvo --------------------------------------------------------------------

func _on_target_hit(target: Node, _damage: float, killed: bool) -> void:
	_crosshair.flash_hit(killed)
	_target_health = HealthComponent.find_on(target)
	if _target_health == null:
		return
	var enemy := target as Enemy
	_target_name.text = enemy.get_display_name().to_upper() if enemy != null else String(target.name).to_upper()
	_target_time_left = target_display_seconds
	_target_panel.visible = true
	_refresh_target()


func _refresh_target() -> void:
	if _target_health == null or not is_instance_valid(_target_health):
		_target_panel.visible = false
		_target_time_left = 0.0
		return
	_target_bar.max_value = _target_health.max_health
	_target_bar.value = _target_health.current_health
