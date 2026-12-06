class_name GameplayHud
extends Control
## Interface de combate (Fase 3): vida, arma e munição (com a arma secundária),
## mira dinâmica, marcadores de acerto/abate, direção do dano, vida do alvo, barra
## do chefe, objetivo da missão, habilidades, aviso "Interagir" e resultado da missão.
##
## Organização (princípios de um HUD mobile de tiro, sem copiar nenhum jogo):
## retrato/estado e objetivo no canto superior esquerdo; chefe e alvo no topo
## central; arma, munição e secundária no canto superior direito; vida embaixo ao
## centro, entre os espaços de habilidade; nada cobre o centro da tela (a mira e o
## anel do dano ficam livres). Em toque, os espaços de habilidade do HUD somem (os
## botões de toque mostram ícone e recarga).
##
## Não conhece o mundo: encontra o jogador pelo `EventBus.player_spawned` (ou
## pelo grupo `player`, se ele já existir) e escuta os componentes dele; missão,
## chefe e habilidades chegam pelos sinais do contrato no `EventBus`
## (docs/FASE3_PLANO.md §4). Nada aqui captura toques; os controles de toque
## ficam em `TouchControls`.

const LOW_HEALTH_FRACTION := 0.3
const LOW_AMMO_FRACTION := 0.25
const DAMAGE_FLASH_PEAK_ALPHA := 0.35
const DAMAGE_FLASH_SECONDS := 0.3
const HEALTH_COLOR := Color(0.96, 0.97, 1.0)
const HEALTH_LOW_COLOR := Color(1.0, 0.32, 0.36)
const AMMO_COLOR := Color(1.0, 1.0, 1.0)
const AMMO_LOW_COLOR := Color(1.0, 0.75, 0.25)
const AMMO_EMPTY_COLOR := Color(1.0, 0.32, 0.36)
const BOSS_COLOR := Color(0.62, 0.42, 1.0)
const RELOADING_TEXT := "RECARREGANDO"
const MISSION_COMPLETED_TEXT := "MISSÃO CONCLUÍDA"
const MISSION_FAILED_TEXT := "MISSÃO FALHOU"
const DEFAULT_INTERACT_TEXT := "Interagir"
## Categorias do `DataRegistry` consultadas só para nomes (contrato da Fase 3).
const MISSION_CATEGORY := &"mission"
const ITEM_CATEGORY := &"item"
## Mira dinâmica: florescer visual (pixels) por disparo e por movimento, e o fator da mira.
const FIRE_BLOOM_PIXELS := 7.0
const FIRE_BLOOM_MAX := 22.0
const FIRE_BLOOM_DECAY := 60.0
const MOVE_BLOOM_PIXELS := 14.0
const AIM_SPREAD_FACTOR := 0.45
## Barra do chefe: o rastro branco segue a vida com atraso.
const BOSS_TRAIL_SPEED := 0.35
const _TAG := "GameplayHud"

## Quanto tempo a vida do alvo fica na tela depois do último acerto.
@export var target_display_seconds: float = 3.0
## Quanto tempo o painel de resultado da missão fica na tela.
@export var result_display_seconds: float = 9.0

var _player: Player = null
var _health: HealthComponent = null
var _weapon: WeaponController = null
var _interaction: PlayerInteraction = null
var _camera: Camera3D = null
var _target_health: HealthComponent = null
var _target_time_left: float = 0.0
var _result_time_left: float = 0.0
var _flash_tween: Tween = null
var _weapon_tween: Tween = null
var _fire_bloom: float = 0.0
var _mission_id: StringName = &""
var _boss_id: StringName = &""
var _level: int = 1
var _xp_total: int = 0
var _abilities: Array[AbilityCooldown] = []
var _pulse_panel: PanelContainer
var _pulse_hint: Label
var _active_blade: WeaponDefinition = null
var _loadout_notice: Label
var _loadout_notice_tween: Tween

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _health_label: Label = %HealthLabel
@onready var _weapon_panel: PanelContainer = %WeaponPanel
@onready var _weapon_name: Label = %WeaponName
@onready var _weapon_icon: TextureRect = %WeaponIcon
@onready var _ammo_label: Label = %AmmoLabel
@onready var _reload_bar: ProgressBar = %ReloadBar
@onready var _secondary_row: Control = %Secondary
@onready var _secondary_icon: TextureRect = %SecondaryIcon
@onready var _secondary_name: Label = %SecondaryName
@onready var _secondary_ammo: Label = %SecondaryAmmo
@onready var _swap_hint: Label = %SwapHint
@onready var _target_panel: Control = %TargetPanel
@onready var _target_name: Label = %TargetName
@onready var _target_bar: ProgressBar = %TargetBar
@onready var _crosshair: Crosshair = %Crosshair
@onready var _damage_flash: ColorRect = %DamageFlash
@onready var _damage_indicator: DamageDirectionIndicator = %DamageIndicator
@onready var _death_label: Label = %DeathLabel
@onready var _portrait: HudPortrait = %Portrait
@onready var _level_label: Label = %LevelLabel
@onready var _objective_panel: Control = %ObjectivePanel
@onready var _mission_title: Label = %MissionTitle
@onready var _objective_text: Label = %ObjectiveText
@onready var _progress_row: Control = %ProgressRow
@onready var _objective_bar: ProgressBar = %ObjectiveBar
@onready var _objective_progress: Label = %ObjectiveProgress
@onready var _boss_panel: Control = %BossPanel
@onready var _boss_name: Label = %BossName
@onready var _boss_phase: Label = %BossPhase
@onready var _boss_bar: ProgressBar = %BossBar
@onready var _boss_trail: ProgressBar = %BossTrail
@onready var _ability_slots: Array[HudAbilitySlot] = [%Ability1Slot, %Ability2Slot]
@onready var _interact_prompt: Control = %InteractPrompt
@onready var _interact_key: Label = %InteractKey
@onready var _interact_text: Label = %InteractText
@onready var _result_panel: Control = %ResultPanel
@onready var _result_title: Label = %ResultTitle
@onready var _result_mission: Label = %ResultMission
@onready var _result_xp: Label = %ResultXp
@onready var _result_items: Label = %ResultItems
@onready var _result_hint: Label = %ResultHint


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_styles()
	_build_pulse_indicator()
	_build_loadout_notice()
	_target_panel.visible = false
	_reload_bar.visible = false
	_death_label.visible = false
	_objective_panel.visible = false
	_boss_panel.visible = false
	_interact_prompt.visible = false
	_result_panel.visible = false
	_secondary_row.visible = false
	for slot in _ability_slots.size():
		var state := AbilityCooldown.new(slot + 1)
		_abilities.append(state)
		_ability_slots[slot].setup(state, "")
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.player_despawned.connect(_on_player_despawned)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_respawned.connect(_on_player_respawned)
	EventBus.target_hit.connect(_on_target_hit)
	EventBus.mission_started.connect(_on_mission_started)
	EventBus.mission_objective_updated.connect(_on_mission_objective_updated)
	EventBus.mission_completed.connect(_on_mission_completed)
	EventBus.mission_failed.connect(_on_mission_failed)
	EventBus.boss_encounter_started.connect(_on_boss_encounter_started)
	EventBus.boss_encounter_ended.connect(_on_boss_encounter_ended)
	EventBus.boss_health_changed.connect(_on_boss_health_changed)
	EventBus.boss_phase_changed.connect(_on_boss_phase_changed)
	EventBus.ability_used.connect(_on_ability_used)
	EventBus.ability_ready.connect(_on_ability_ready)
	EventBus.xp_gained.connect(_on_xp_gained)
	EventBus.level_up.connect(_on_level_up)
	InputService.scheme_changed.connect(_on_scheme_changed)
	_refresh_status()
	_refresh_scheme()
	var existing := get_tree().get_first_node_in_group(&"player") as Player
	if existing != null:
		_bind_player(existing)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused or not is_instance_valid(_player):
		return
	var touch := event as InputEventScreenTouch
	if touch != null and touch.pressed and _weapon_panel.get_global_rect().has_point(touch.position):
		_player.request_light_weapon_swap()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if is_instance_valid(_player):
		%SuperEnergy.value = _player.super_energy()
	_refresh_pulse_indicator()
	if _weapon != null and _weapon.is_reloading():
		_reload_bar.value = _weapon.get_reload_progress() * 100.0
	if _target_time_left > 0.0:
		_target_time_left -= delta
		_refresh_target()
		if _target_time_left <= 0.0:
			_target_panel.visible = false
	if _result_time_left > 0.0:
		_result_time_left -= delta
		if _result_time_left <= 0.0:
			_result_panel.visible = false
	for state: AbilityCooldown in _abilities:
		state.advance(delta)
	if _boss_panel.visible and _boss_trail.value > _boss_bar.value:
		_boss_trail.value = maxf(_boss_trail.value - _boss_trail.max_value * BOSS_TRAIL_SPEED * delta, _boss_bar.value)
	_update_crosshair(delta)


func _build_pulse_indicator() -> void:
	_pulse_panel = PanelContainer.new()
	_pulse_panel.name = "PulseIndicator"
	_pulse_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%Layout.add_child(_pulse_panel)
	_pulse_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_pulse_panel.offset_left = -96.0
	_pulse_panel.offset_right = 96.0
	_pulse_panel.offset_top = -117.0
	_pulse_panel.offset_bottom = -85.0
	_pulse_panel.add_theme_stylebox_override(&"panel", HudStyle.panel(HudStyle.CYAN, HudStyle.PANEL_BG, 7, 9.0, 4.0))
	_pulse_hint = Label.new()
	_pulse_hint.name = "PulseCooldownHint"
	_pulse_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pulse_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pulse_hint.add_theme_font_size_override(&"font_size", 16)
	_pulse_panel.add_child(_pulse_hint)
	_pulse_panel.hide()


func _refresh_pulse_indicator() -> void:
	var scheme := InputService.current_scheme
	_pulse_panel.visible = is_instance_valid(_player) and _player.is_combat_enabled() and not _player.is_dead() \
		and scheme != InputService.Scheme.TOUCH and not InputService.are_touch_controls_shown()
	if not _pulse_panel.visible:
		return
	var hint := "D-PAD BAIXO" if scheme == InputService.Scheme.GAMEPAD else "G"
	var seconds := ceili(_player.get_pulse_cooldown_remaining())
	var state := "%d s" % seconds if seconds > 0 else "PRONTA"
	var label := "GRANADA %s  ·  %s" % [state, hint]
	if _pulse_hint.text != label:
		_pulse_hint.text = label
		_pulse_hint.modulate = HudStyle.WARNING if seconds > 0 else HudStyle.CYAN


func _apply_styles() -> void:
	for panel: PanelContainer in [%ObjectivePanel, _target_panel, _interact_prompt]:
		panel.add_theme_stylebox_override(&"panel", HudStyle.panel())
	for panel: PanelContainer in [%StatusPanel, _weapon_panel, %HealthPanel]:
		panel.add_theme_stylebox_override(&"panel", HudStyle.clear_panel())
	for label: Label in [%PlayerName, _level_label, _weapon_name, _ammo_label, _secondary_name,
			_secondary_ammo, _swap_hint, _health_label, %HealthTitle]:
		HudStyle.outline_label(label)
	(_boss_panel as PanelContainer).add_theme_stylebox_override(&"panel", HudStyle.panel(BOSS_COLOR))
	(_result_panel as PanelContainer).add_theme_stylebox_override(&"panel",
		HudStyle.panel(HudStyle.CYAN, HudStyle.PANEL_BG_STRONG, 18, 28.0, 18.0))
	for bar: ProgressBar in [_target_bar, _reload_bar, _objective_bar, _boss_bar]:
		HudStyle.style_bar(bar)
	HudStyle.style_open_bar(_health_bar)
	HudStyle.style_open_bar(%SuperEnergy, Color(1.0, 0.70, 0.18))
	HudStyle.style_bar(_boss_trail)
	_health_bar.self_modulate = HEALTH_COLOR
	_target_bar.self_modulate = HudStyle.DANGER
	_reload_bar.self_modulate = HudStyle.WARNING
	_objective_bar.self_modulate = HudStyle.CYAN
	_boss_bar.self_modulate = BOSS_COLOR
	_boss_trail.self_modulate = Color(1.0, 1.0, 1.0, 0.75)
	# A trilha fica atrás: só o fundo dela aparece; a barra da frente não desenha fundo.
	_boss_bar.add_theme_stylebox_override(&"background", StyleBoxEmpty.new())
	_swap_hint.add_theme_color_override(&"font_color", HudStyle.CYAN)
	var box := HudStyle.panel(HudStyle.CYAN, Color(HudStyle.CYAN, 0.92), 4, 6.0, 1.0)
	box.border_width_left = 1
	_interact_key.add_theme_stylebox_override(&"normal", box)


# --- Jogador -----------------------------------------------------------------

func _bind_player(player: Player) -> void:
	_player = player
	_abilities[0].bind_veil(player.get_veil_timeline())
	_ability_slots[0].queue_redraw()
	_health = player.get_health()
	_weapon = player.get_weapon()
	_active_blade = null
	player.active_blade_changed.connect(_on_active_blade_changed)
	player.weapon_swap_notice.connect(_on_weapon_swap_notice)
	_interaction = player.get_interaction()
	_camera = player.get_camera_rig().get_camera()
	_damage_indicator.set_camera(_camera)
	_health.health_changed.connect(_on_health_changed)
	_health.damaged.connect(_on_player_damaged)
	_weapon.ammo_changed.connect(_on_ammo_changed)
	_weapon.reload_started.connect(_on_reload_started)
	_weapon.reload_finished.connect(_on_reload_finished)
	_weapon.reload_cancelled.connect(_on_reload_finished)
	_weapon.weapon_equipped.connect(_on_weapon_equipped)
	_weapon.swap_started.connect(_on_swap_started)
	_weapon.fired.connect(_on_weapon_fired)
	if _interaction != null:
		_interaction.focus_changed.connect(_on_interaction_focus_changed)
		_on_interaction_focus_changed(_interaction.get_focused())
	_on_health_changed(_health.current_health, _health.max_health)
	if _weapon.definition != null:
		_on_weapon_equipped(_weapon.definition)
		_on_ammo_changed(_weapon.magazine, _weapon.reserve)
	_on_active_blade_changed(player.get_active_blade_definition())
	_death_label.visible = player.is_dead()


func _on_player_spawned(player: Node3D) -> void:
	if player is Player and player != _player:
		_bind_player(player as Player)


func _on_player_despawned() -> void:
	_abilities[0].bind_veil(null)
	_ability_slots[0].queue_redraw()
	_player = null
	_health = null
	_weapon = null
	_active_blade = null
	_loadout_notice.hide()
	_interaction = null
	_camera = null
	_damage_indicator.set_camera(null)
	_interact_prompt.visible = false


func get_bound_player() -> Player:
	return _player


# --- Vida --------------------------------------------------------------------

func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_label.text = "%d / %d" % [ceili(current), ceili(maximum)]
	var is_low := maximum > 0.0 and current / maximum <= LOW_HEALTH_FRACTION
	_health_bar.self_modulate = HEALTH_LOW_COLOR if is_low else HEALTH_COLOR
	_portrait.alert = 1.0 if is_low else 0.0


func _on_player_damaged(info: DamageInfo, _applied: float) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_damage_flash.color.a = DAMAGE_FLASH_PEAK_ALPHA
	_flash_tween = create_tween()
	_flash_tween.tween_property(_damage_flash, "color:a", 0.0, DAMAGE_FLASH_SECONDS)
	var source := info.source as Node3D if info != null else null
	if source != null and is_instance_valid(source) and source != _player:
		_damage_indicator.add_hit(source.global_position)


func _on_player_died() -> void:
	_death_label.visible = true


func _on_player_respawned() -> void:
	_death_label.visible = false
	_refresh_secondary()


# --- Arma --------------------------------------------------------------------

func _on_weapon_equipped(definition: WeaponDefinition) -> void:
	if _active_blade == null:
		_set_weapon_identity(definition)
	_refresh_secondary()


func _set_weapon_identity(definition: WeaponDefinition) -> void:
	if definition == null:
		return
	_weapon_name.text = definition.display_name.to_upper()
	if definition.get_ammo_kind() == WeaponDefinition.AmmoKind.SPECIAL:
		_weapon_name.text += " · ESP"
	_weapon_icon.texture = icon_for(definition)


func _on_active_blade_changed(definition: WeaponDefinition) -> void:
	_active_blade = definition
	if not is_instance_valid(_weapon):
		return
	_set_weapon_identity(definition if definition != null else _weapon.definition)
	_reload_bar.hide()
	if definition != null:
		_ammo_label.text = "CORPO A CORPO"
		_ammo_label.add_theme_font_size_override(&"font_size", 23)
		_ammo_label.modulate = AMMO_COLOR
	elif _weapon.is_reloading():
		_on_reload_started(0.0)
	else:
		_show_ammo(_weapon.magazine, _weapon.reserve)
	_refresh_secondary()


func _build_loadout_notice() -> void:
	_loadout_notice = Label.new()
	_loadout_notice.name = "LoadoutNotice"
	_loadout_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loadout_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loadout_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loadout_notice.add_theme_color_override(&"font_color", HudStyle.WARNING)
	_loadout_notice.add_theme_color_override(&"font_shadow_color", Color.BLACK)
	_loadout_notice.add_theme_constant_override(&"shadow_offset_y", 2)
	_loadout_notice.add_theme_font_size_override(&"font_size", 19)
	%Layout.add_child(_loadout_notice)
	_loadout_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_loadout_notice.offset_left = -250.0
	_loadout_notice.offset_right = 250.0
	_loadout_notice.offset_top = 38.0
	_loadout_notice.hide()


func _on_weapon_swap_notice(message: String) -> void:
	if _loadout_notice_tween != null and _loadout_notice_tween.is_valid():
		_loadout_notice_tween.kill()
	_loadout_notice.text = message
	_loadout_notice.modulate.a = 1.0
	_loadout_notice.show()
	_loadout_notice_tween = create_tween()
	_loadout_notice_tween.tween_interval(2.6)
	_loadout_notice_tween.tween_property(_loadout_notice, "modulate:a", 0.0, 0.25)
	_loadout_notice_tween.tween_callback(_loadout_notice.hide)


func _on_ammo_changed(magazine: int, reserve: int) -> void:
	_refresh_secondary()
	if _active_blade != null or (_weapon != null and _weapon.is_reloading()):
		return
	_show_ammo(magazine, reserve)


func _show_ammo(magazine: int, reserve: int) -> void:
	_ammo_label.add_theme_font_size_override(&"font_size", 34)
	_ammo_label.text = "%d / %d" % [magazine, reserve]
	var capacity := _weapon.definition.magazine_size if _weapon != null and _weapon.definition != null else 0
	if magazine <= 0:
		_ammo_label.modulate = AMMO_EMPTY_COLOR
	elif capacity > 0 and float(magazine) / float(capacity) <= LOW_AMMO_FRACTION:
		_ammo_label.modulate = AMMO_LOW_COLOR
	else:
		_ammo_label.modulate = AMMO_COLOR


func _on_reload_started(_duration: float) -> void:
	if _active_blade != null:
		return
	_ammo_label.add_theme_font_size_override(&"font_size", 34)
	_ammo_label.text = RELOADING_TEXT
	_ammo_label.modulate = AMMO_LOW_COLOR
	_reload_bar.value = 0.0
	_reload_bar.visible = true


func _on_reload_finished() -> void:
	_reload_bar.visible = false
	if _weapon != null and _active_blade == null:
		_show_ammo(_weapon.magazine, _weapon.reserve)


func _on_weapon_fired(_definition: WeaponDefinition) -> void:
	_fire_bloom = minf(_fire_bloom + FIRE_BLOOM_PIXELS, FIRE_BLOOM_MAX)


## Troca de arma: o painel da arma pisca (a animação da arma é do `ViewmodelFeedback`).
func _on_swap_started(_from_id: StringName, _to_id: StringName, duration: float) -> void:
	if _weapon_tween != null and _weapon_tween.is_valid():
		_weapon_tween.kill()
	_weapon_panel.modulate = Color(1.0, 1.0, 1.0, 0.35)
	_weapon_tween = create_tween()
	_weapon_tween.tween_property(_weapon_panel, "modulate", Color.WHITE, maxf(duration, 0.05))


## Linha da arma secundária: a outra arma do loadout, com a munição guardada dela.
func _refresh_secondary() -> void:
	var other := _secondary_definition()
	_secondary_row.visible = other != null
	if other == null:
		return
	_secondary_name.text = other.display_name.to_upper()
	_secondary_icon.texture = icon_for(other)
	var ammo := _weapon.get_ammo_for(other.id)
	_secondary_ammo.text = "%d / %d" % [ammo.x, ammo.y]


func _secondary_definition() -> WeaponDefinition:
	if _weapon == null:
		return null
	if _active_blade != null:
		return _weapon.definition
	var loadout := _weapon.get_loadout()
	if loadout.size() < 2:
		return null
	var active := _weapon.get_active_slot()
	var other_slot := posmod(active + 1, loadout.size()) if active >= 0 else 0
	return _weapon.get_weapon_in_slot(other_slot)


## Ícone de uma definição (`icon_path`), ou `null`.
static func icon_for(definition: GameDefinition) -> Texture2D:
	if definition == null or definition.icon_path.is_empty() or not ResourceLoader.exists(definition.icon_path):
		return null
	return load(definition.icon_path) as Texture2D


# --- Mira --------------------------------------------------------------------

func _update_crosshair(delta: float) -> void:
	_fire_bloom = maxf(_fire_bloom - FIRE_BLOOM_DECAY * delta, 0.0)
	if _weapon == null or _weapon.definition == null or _player == null:
		_crosshair.set_weapon_sight(null, false)
		_crosshair.set_spread_pixels(_fire_bloom)
		return
	_crosshair.visible = _player.should_show_crosshair()
	_crosshair.set_weapon_sight(_weapon.definition, _player.should_show_weapon_sight())
	_crosshair.set_spread_pixels(compute_spread_pixels())


## Abertura da mira em pixels: cone real da arma + florescer do disparo e do movimento.
func compute_spread_pixels() -> float:
	var fov := _camera.fov if _camera != null else 65.0
	var half_height := maxf(size.y, 1.0) * 0.5
	var cone := tan(deg_to_rad(_weapon.definition.spread_degrees)) / tan(deg_to_rad(fov) * 0.5) * half_height
	var horizontal_speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	var movement := clampf(horizontal_speed / Player.SPRINT_SPEED, 0.0, 1.0) * MOVE_BLOOM_PIXELS
	var pixels := cone + movement + _fire_bloom
	if _player.is_aiming():
		pixels *= AIM_SPREAD_FACTOR
	return pixels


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


# --- Missão ------------------------------------------------------------------

func _on_mission_started(mission_id: StringName) -> void:
	_mission_id = mission_id
	_mission_title.text = mission_display_name(mission_id).to_upper()
	_objective_text.text = ""
	_progress_row.visible = false
	_objective_panel.visible = true
	_result_panel.visible = false
	_result_time_left = 0.0


func _on_mission_objective_updated(mission_id: StringName, _objective_index: int, text: String, progress: int, goal: int) -> void:
	if mission_id != _mission_id:
		_on_mission_started(mission_id)
	_objective_text.text = text
	_progress_row.visible = goal > 0
	if goal > 0:
		_objective_bar.value = clampf(float(progress) / float(goal), 0.0, 1.0)
		_objective_progress.text = "%d / %d" % [mini(progress, goal), goal]
	_objective_panel.visible = true


func _on_mission_completed(mission_id: StringName, rewards: Dictionary) -> void:
	_objective_panel.visible = false
	_result_title.text = MISSION_COMPLETED_TEXT
	_result_title.add_theme_color_override(&"font_color", HudStyle.SUCCESS)
	_result_mission.text = mission_display_name(mission_id).to_upper()
	var xp := int(rewards.get("xp", 0))
	_result_xp.text = "+%d XP" % xp
	_result_xp.visible = xp > 0
	var names := PackedStringArray()
	for item_id: Variant in rewards.get("items", []):
		names.append(item_display_name(StringName(str(item_id))))
	_result_items.text = "Recompensas: " + ", ".join(names) if not names.is_empty() else ""
	_result_items.visible = not names.is_empty()
	_result_hint.text = ""
	_show_result()


func _on_mission_failed(mission_id: StringName, reason: String) -> void:
	_objective_panel.visible = false
	_result_title.text = MISSION_FAILED_TEXT
	_result_title.add_theme_color_override(&"font_color", HudStyle.DANGER)
	_result_mission.text = mission_display_name(mission_id).to_upper()
	_result_xp.visible = false
	_result_items.visible = false
	_result_hint.text = reason
	_show_result()


func _show_result() -> void:
	_mission_id = &""
	_result_panel.visible = true
	_result_time_left = result_display_seconds


## Nome de exibição de uma missão (definição no `DataRegistry`) ou o id legível.
static func mission_display_name(mission_id: StringName) -> String:
	return _display_name(MISSION_CATEGORY, mission_id)


static func item_display_name(item_id: StringName) -> String:
	return _display_name(ITEM_CATEGORY, item_id)


static func _display_name(category: StringName, definition_id: StringName) -> String:
	var definition := DataRegistry.get_definition(category, definition_id)
	if definition != null and not definition.display_name.is_empty():
		return definition.display_name
	return String(definition_id).replace("_", " ").capitalize()


# --- Chefe -------------------------------------------------------------------

func _on_boss_encounter_started(boss_id: StringName, display_name: String) -> void:
	_boss_id = boss_id
	_boss_name.text = display_name.to_upper() if not display_name.is_empty() else String(boss_id).to_upper()
	_boss_phase.text = "FASE 1"
	_boss_bar.value = _boss_bar.max_value
	_boss_trail.value = _boss_trail.max_value
	_boss_panel.visible = true


func _on_boss_encounter_ended(boss_id: StringName, _defeated: bool) -> void:
	if boss_id == _boss_id:
		_boss_panel.visible = false
		_boss_id = &""


func _on_boss_health_changed(boss_id: StringName, current: float, maximum: float) -> void:
	if boss_id != _boss_id:
		return
	var top := maxf(maximum, 0.001)
	# Mudou a escala (primeiro aviso de vida): o rastro mantém a mesma fração.
	if not is_equal_approx(_boss_trail.max_value, top):
		var ratio := _boss_trail.value / maxf(_boss_trail.max_value, 0.001)
		_boss_trail.max_value = top
		_boss_trail.value = ratio * top
	_boss_bar.max_value = top
	_boss_bar.value = clampf(current, 0.0, top)
	if _boss_trail.value < _boss_bar.value:
		_boss_trail.value = _boss_bar.value


func _on_boss_phase_changed(boss_id: StringName, phase: int, _health_ratio: float) -> void:
	if boss_id == _boss_id:
		_boss_phase.text = "FASE %d" % (phase + 1)


# --- Habilidades -------------------------------------------------------------

func _ability_index(slot: int) -> int:
	return slot - 1 if slot >= 1 and slot <= _abilities.size() else -1


func _on_ability_used(ability_id: StringName, slot: int) -> void:
	var index := _ability_index(slot)
	if index < 0:
		return
	_abilities[index].on_used(ability_id)
	_ability_slots[index].queue_redraw()


func _on_ability_ready(ability_id: StringName, slot: int) -> void:
	var index := _ability_index(slot)
	if index < 0:
		return
	_abilities[index].on_ready(ability_id)
	_ability_slots[index].flash_ready()


## Estado de exibição de um espaço de habilidade (1 ou 2), para testes e capturas.
func get_ability_state(slot: int) -> AbilityCooldown:
	var index := _ability_index(slot)
	return _abilities[index] if index >= 0 else null


# --- Estado (retrato, nível) -------------------------------------------------

func _on_xp_gained(_amount: int, total: int) -> void:
	_xp_total = total
	_refresh_status()


func _on_level_up(new_level: int) -> void:
	_level = new_level
	_refresh_status()


func _refresh_status() -> void:
	_level_label.text = "NÍVEL %d · %d XP" % [_level, _xp_total]


# --- Interação e esquema de entrada ------------------------------------------

func _on_interaction_focus_changed(target: Node) -> void:
	_interact_prompt.visible = target != null
	if target == null:
		return
	_interact_text.text = PlayerInteraction.prompt_text_of(target)
	_refresh_scheme()


func _on_scheme_changed(_scheme: int) -> void:
	_refresh_scheme()


## Teclas mostradas no aviso de interação, na troca de arma e nas habilidades.
func _refresh_scheme() -> void:
	var scheme := InputService.current_scheme
	_interact_key.text = interact_key_for(scheme)
	# Só ASCII nas dicas: a fonte padrão pode não ter setas e símbolos.
	_swap_hint.text = swap_hint_for(scheme)
	_swap_hint.visible = not _swap_hint.text.is_empty()
	var hints := ability_hints_for(scheme)
	for slot in _ability_slots.size():
		_ability_slots[slot].set_key_hint(hints[slot])
		# Em toque os botões já mostram as habilidades: os espaços do HUD somem.
		_ability_slots[slot].visible = scheme != InputService.Scheme.TOUCH


static func interact_key_for(scheme: int) -> String:
	match scheme:
		InputService.Scheme.GAMEPAD:
			return "D-PAD CIMA"
		InputService.Scheme.TOUCH:
			return "TOQUE"
		_:
			return "E"


## Dica da troca de arma (vazia em toque: o botão "Trocar" já está na tela).
static func swap_hint_for(scheme: int) -> String:
	match scheme:
		InputService.Scheme.GAMEPAD:
			return "Y"
		InputService.Scheme.TOUCH:
			return ""
		_:
			return "1/2"


static func ability_hints_for(scheme: int) -> Array[String]:
	if scheme == InputService.Scheme.GAMEPAD:
		return ["LB", "RB"]
	return ["Q", "F"]
