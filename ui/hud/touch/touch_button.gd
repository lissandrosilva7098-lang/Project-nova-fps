class_name TouchButton
extends Control
## Botão virtual que aciona uma ação de entrada enquanto está pressionado.
##
## Usa as mesmas ações do teclado e do controle (`InputActions`). Só reage a
## eventos de toque.
##
## Fase 3: forma octogonal (identidade "chanfrada" do HUD), ícone vetorial
## (`glyph`, ver `TouchGlyphs`), legenda curta nos botões grandes e, nos espaços de
## habilidade (`ability_slot` 1 ou 2), ícone da definição e recarga radial pelos
## sinais `EventBus.ability_used/ability_ready`. Espaço sem habilidade = desenho
## desabilitado (o botão ainda envia a ação: quem decide é o `AbilityController`).
## Dois botões com a mesma ação (tiro à direita e à esquerda) não se atrapalham: a
## ação só é solta quando o último dedo sai.

@export var action: StringName = InputActions.JUMP
@export var label_text: String = ""
@export var button_radius: float = 44.0
## Ícone vetorial (`TouchGlyphs`). Vazio = só o texto, como antes.
@export var glyph: StringName = &""
@export var accent: Color = Color(0.208, 0.839, 1.0)
## Espaço de habilidade mostrado (0 = não é botão de habilidade).
@export_range(0, 2, 1) var ability_slot: int = 0

## O texto ocupa no máximo esta fração do diâmetro do botão.
const LABEL_MAX_WIDTH_FRACTION := 0.84
const LABEL_MIN_FONT_SIZE := 12
const LABEL_MAX_FONT_SIZE := 22
## Botões a partir deste raio mostram a legenda embaixo do ícone.
const CAPTION_MIN_RADIUS := 38.0
const CAPTION_FONT_SIZE := 12
const BUTTON_ALLOY := preload("res://assets/ui/mobile/button_smoked_alloy.svg")
const BUTTON_POWER := preload("res://assets/ui/mobile/button_power_alloy.svg")
const BUTTON_VEIL := preload("res://assets/ui/mobile/button_veil_crystal.svg")

## Dedos segurando cada ação (entre todos os botões de toque).
static var _held_by_action: Dictionary = {}

var _touch_index: int = -1
var _cooldown: AbilityCooldown = null
var _crouch_player: Player = null
var _crouch_selected: bool = false
var _pulse_player: Player = null
var _pulse_steps := 0
var _pulse_seconds := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2.ONE * button_radius * 2.0
	if ability_slot > 0:
		_cooldown = AbilityCooldown.new(ability_slot)
		EventBus.ability_used.connect(_on_ability_used)
		EventBus.ability_ready.connect(_on_ability_ready)
	set_process(false)


func _gui_input(event: InputEvent) -> void:
	if get_meta(&"hud_layout_preview", false):
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if action == InputActions.FIRE and drag.index == _touch_index:
			InputService.add_touch_look_drag(drag.screen_relative)
			accept_event()
		return
	if not event is InputEventScreenTouch:
		return
	var touch := event as InputEventScreenTouch
	if touch.pressed and _touch_index == -1:
		_touch_index = touch.index
		_send(true)
		accept_event()
	elif not touch.pressed and touch.index == _touch_index:
		release()
		accept_event()


## Solta o botão (se estiver pressionado).
func release() -> void:
	if _touch_index == -1:
		return
	_touch_index = -1
	_send(false)


func is_held() -> bool:
	return _touch_index != -1


func _exit_tree() -> void:
	release()


func _send(pressed: bool) -> void:
	var held := int(_held_by_action.get(action, 0))
	held = held + 1 if pressed else maxi(held - 1, 0)
	_held_by_action[action] = held
	# Soltar só quando nenhum outro botão da mesma ação estiver apertado.
	if pressed or held == 0:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		event.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
	queue_redraw()


## Estado da habilidade mostrado (ou `null` se não for botão de habilidade).
func get_cooldown() -> AbilityCooldown:
	return _cooldown


func bind_player(player: Player) -> void:
	if _cooldown != null:
		if ability_slot == 1:
			_cooldown.bind_veil(player.get_veil_timeline() if is_instance_valid(player) else null)
		elif ability_slot == 2:
			_cooldown.bind_gravity(player.get_gravity_timeline() if is_instance_valid(player) else null)
		set_process(_cooldown.is_timing())
		queue_redraw()
	if action == InputActions.CROUCH:
		_crouch_player = player
		set_process(is_instance_valid(player))
		_crouch_selected = is_instance_valid(player) and player.is_crouched()
		queue_redraw()

	if action == InputActions.PULSE_GRENADE:
		_pulse_player = player
		_pulse_steps = 0
		_pulse_seconds = 0
		set_process(is_instance_valid(player))
		queue_redraw()


func _on_ability_used(ability_id: StringName, slot: int) -> void:
	if slot != ability_slot:
		return
	_cooldown.on_used(ability_id)
	set_process(true)
	queue_redraw()


func _on_ability_ready(ability_id: StringName, slot: int) -> void:
	if slot != ability_slot:
		return
	_cooldown.on_ready(ability_id)
	queue_redraw()


func _process(delta: float) -> void:
	if action == InputActions.CROUCH and is_instance_valid(_crouch_player):
		var new_selection := _crouch_player.is_crouched()
		if new_selection != _crouch_selected:
			_crouch_selected = new_selection
			queue_redraw()
		return
	if action == InputActions.PULSE_GRENADE and is_instance_valid(_pulse_player):
		if is_visible_in_tree():
			var remaining := _pulse_player.get_pulse_cooldown_remaining()
			var total := _pulse_player.get_pulse_cooldown_duration()
			var steps := ceili(100.0 * clampf(remaining / maxf(total, 0.001), 0.0, 1.0))
			var seconds := ceili(remaining)
			if steps != _pulse_steps or seconds != _pulse_seconds:
				_pulse_steps = steps
				_pulse_seconds = seconds
				queue_redraw()
		return
	if _cooldown == null or not _cooldown.is_timing():
		set_process(false)
		return
	_cooldown.advance(delta)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var is_down := _touch_index != -1 or _crouch_selected
	var empty_ability := _cooldown != null and _cooldown.is_empty()
	var skin := BUTTON_ALLOY
	if glyph == TouchGlyphs.VEIL:
		skin = BUTTON_VEIL
	elif action == InputActions.PULSE_GRENADE or ability_slot > 0:
		skin = BUTTON_POWER
	var surface := Rect2(center - Vector2.ONE * button_radius, Vector2.ONE * button_radius * 2.0)
	var tint := Color(0.67, 0.73, 0.86, 0.80) if empty_ability else Color.WHITE
	if is_down:
		tint = Color(0.71, 0.87, 1.0)
	draw_texture_rect(skin, surface, false, tint)
	if is_down:
		draw_circle(center, button_radius * 0.70, Color(accent, 0.21), true, -1.0, true)
	var content_alpha := 0.35 if empty_ability else 1.0
	var show_caption := button_radius >= CAPTION_MIN_RADIUS or action in [InputActions.WEAPON_GESTURE, InputActions.MELEE, InputActions.PULSE_GRENADE, InputActions.ABILITY_1]
	# Os maiores controles se leem pela silhueta, sem repetir rótulos.
	var has_caption := show_caption and (ability_slot > 0 or action == InputActions.PULSE_GRENADE) 		and not label_text.is_empty() and not glyph.is_empty()
	var glyph_center := center - Vector2(0.0, button_radius * 0.14) if has_caption else center
	var glyph_size := button_radius * (0.43 if has_caption else 0.60)
	if _cooldown != null and _cooldown.icon != null and glyph != TouchGlyphs.VEIL:
		var icon_size := Vector2.ONE * glyph_size * 2.0
		draw_texture_rect(_cooldown.icon, Rect2(glyph_center - icon_size * 0.5, icon_size), false, Color(1, 1, 1, content_alpha))
	elif not glyph.is_empty():
		TouchGlyphs.draw_glyph(self, glyph, glyph_center, glyph_size, Color(Color.WHITE, 0.92 * content_alpha))
	elif not label_text.is_empty():
		var font := get_theme_default_font()
		var font_size := get_label_font_size()
		var text_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var baseline := center + Vector2(-text_size.x * 0.5, text_size.y * 0.3)
		draw_string(font, baseline, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
	if has_caption:
		_draw_caption(center + Vector2(0.0, button_radius * 0.56), content_alpha)
	if _cooldown != null:
		_draw_cooldown(center)
	if _pulse_steps > 0:
		_draw_pulse_cooldown(center)


func _draw_pulse_cooldown(center: Vector2) -> void:
	var start := -PI * 0.5
	var end := start + TAU * float(_pulse_steps) / 100.0
	draw_colored_polygon(HudStyle.sector(center, button_radius - 3.0, start, end), Color(0.02, 0.04, 0.08, 0.78))
	draw_arc(center, button_radius - 2.0, start, end, 32, accent, 2.0, true)
	var font := get_theme_default_font()
	var countdown := str(_pulse_seconds)
	var text_size := font.get_string_size(countdown, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_MAX_FONT_SIZE)
	draw_string(font, center + Vector2(-text_size.x * 0.5, text_size.y * 0.18), countdown,
		HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_MAX_FONT_SIZE, Color.WHITE)


func _draw_caption(position: Vector2, alpha: float, custom: String = "") -> void:
	var font := get_theme_default_font()
	var caption := (label_text if custom.is_empty() else custom).to_upper()
	var font_size := CAPTION_FONT_SIZE
	var text_size := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	while text_size.x > button_radius * 1.5 and font_size > 9:
		font_size -= 1
		text_size = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	if text_size.x > button_radius * 1.5:
		return
	draw_string(font, position + Vector2(-text_size.x * 0.5, text_size.y * 0.3), caption,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(Color.WHITE, 0.8 * alpha))


func _draw_cooldown(center: Vector2) -> void:
	var fraction := _cooldown.get_remaining_fraction()
	if fraction <= 0.0:
		return
	var timer_color := HudStyle.CYAN if _cooldown.is_active() and ability_slot == 1 else accent
	var start := -PI * 0.5
	draw_colored_polygon(HudStyle.sector(center, button_radius - 3.0, start, start + TAU * fraction), Color(0, 0, 0, 0.6))
	draw_arc(center, button_radius + 3.0, start + TAU * fraction, start + TAU, 32, Color(timer_color, 0.95), 3.0, true)
	var countdown := _cooldown.get_countdown_text()
	if countdown.is_empty():
		return
	var font := get_theme_default_font()
	var text_size := font.get_string_size(countdown, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_MAX_FONT_SIZE)
	draw_string(font, center + Vector2(-text_size.x * 0.5, text_size.y * 0.18), countdown,
		HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_MAX_FONT_SIZE, Color.WHITE)
	if _cooldown.is_active():
		_draw_caption(center + Vector2(0.0, button_radius * 0.66), 1.0,
			"GRAVIDADE" if ability_slot == 2 else "VÉU")


## Maior tamanho de fonte (entre o mínimo e o máximo) em que o rótulo cabe no círculo.
func get_label_font_size() -> int:
	var font := get_theme_default_font()
	var max_width := button_radius * 2.0 * LABEL_MAX_WIDTH_FRACTION
	var font_size := mini(get_theme_default_font_size(), LABEL_MAX_FONT_SIZE)
	while font_size > LABEL_MIN_FONT_SIZE \
			and font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		font_size -= 1
	return font_size
