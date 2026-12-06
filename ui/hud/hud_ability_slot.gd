class_name HudAbilitySlot
extends Control
## Habilidade compacta (teclado/mouse e controle): célula chanfrada,
## progresso e contagem, com tecla/botão do esquema em uso.
##
## O estado vem de um `AbilityCooldown` (sinais do contrato). Espaço vazio = desenho
## desabilitado (contorno apagado, sem ícone). Não captura toques.

const RADIUS := 18.0
const HINT_FONT_SIZE := 11
const COUNT_FONT_SIZE := 14

var cooldown: AbilityCooldown = null
## Texto da tecla/botão (ex.: "Q", "LB").
var key_hint: String = ""
var _ready_flash: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(RADIUS * 2.0 + 8.0, RADIUS * 2.0 + 18.0)


func setup(p_cooldown: AbilityCooldown, hint: String) -> void:
	cooldown = p_cooldown
	key_hint = hint
	queue_redraw()


func set_key_hint(hint: String) -> void:
	if hint != key_hint:
		key_hint = hint
		queue_redraw()


## Brilho rápido quando a habilidade volta a ficar pronta.
func flash_ready() -> void:
	_ready_flash = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if _ready_flash > 0.0:
		_ready_flash = maxf(_ready_flash - delta * 2.5, 0.0)
		queue_redraw()
	elif cooldown != null and cooldown.is_timing():
		queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, RADIUS + 4.0)
	var empty := cooldown == null or cooldown.is_empty()
	var accent := HudStyle.CYAN if cooldown != null and cooldown.is_active() else HudStyle.VIOLET
	var r := RADIUS
	var shape := PackedVector2Array([
		center + Vector2(-r + 5.0, -r), center + Vector2(r, -r),
		center + Vector2(r, r - 5.0), center + Vector2(r - 5.0, r),
		center + Vector2(-r, r), center + Vector2(-r, -r + 5.0),
	])
	draw_colored_polygon(shape, Color(0.025, 0.046, 0.068, 0.84))
	if empty:
		draw_polyline(HudStyle.closed(shape), Color(HudStyle.DIM, 0.35), 1.5, true)
		# Traço diagonal: espaço sem habilidade.
		draw_line(center + Vector2(-9.0, 9.0), center + Vector2(9.0, -9.0), Color(HudStyle.DIM, 0.45), 2.0, true)
	else:
		if cooldown.icon != null:
			var icon_size := Vector2.ONE * RADIUS * 1.2
			draw_texture_rect(cooldown.icon, Rect2(center - icon_size * 0.5, icon_size), false,
				Color(1, 1, 1, 0.45 if cooldown.cooling_down else 1.0))
		else:
			draw_colored_polygon(HudStyle.octagon(center, RADIUS * 0.34), Color(accent, 0.8))
		var fraction := cooldown.get_remaining_fraction()
		if fraction > 0.0:
			# Parte que ainda falta, escurecida, a partir do topo no sentido horário.
			var start := -PI * 0.5
			draw_colored_polygon(HudStyle.sector(center, RADIUS - 2.0, start, start + TAU * fraction),
				Color(0.0, 0.0, 0.0, 0.58))
			draw_rect(Rect2(center.x - RADIUS + 3.0, center.y + RADIUS - 4.0,
				(RADIUS * 2.0 - 6.0) * (1.0 - fraction), 2.0), Color(accent, 0.95))
		var ring_alpha := 0.9 if not cooldown.cooling_down else 0.4
		draw_polyline(HudStyle.closed(shape), Color(accent.lerp(Color.WHITE, _ready_flash), ring_alpha), 2.0, true)
		var countdown := cooldown.get_countdown_text()
		if not countdown.is_empty():
			_draw_centered(countdown, center, COUNT_FONT_SIZE, HudStyle.WHITE)
	if not key_hint.is_empty():
		_draw_centered(key_hint, Vector2(center.x, RADIUS * 2.0 + 12.0), HINT_FONT_SIZE, Color(HudStyle.WHITE, 0.75 if not empty else 0.4))


func _draw_centered(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center + Vector2(-text_size.x * 0.5, text_size.y * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
