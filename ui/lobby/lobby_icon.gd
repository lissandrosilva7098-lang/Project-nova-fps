@tool
class_name LobbyIcon
extends Control
## Ícones vetoriais do lobby, desenhados em código (nítidos em qualquer escala e
## sem arquivos de imagem): personagem, arsenal, inventário, habilidades, mapa,
## atividades, menu, fragmento iônico e o emblema do NOVA (perfil).

const CHARACTER := &"character"
const ARSENAL := &"arsenal"
const INVENTORY := &"inventory"
const ABILITIES := &"abilities"
const MAP := &"map"
const ACTIVITIES := &"activities"
const MENU := &"menu"
const SHARD := &"shard"
const VEIL := &"veil"
const COMPANION := &"companion"
const EMBLEM := &"emblem"
const SETTINGS := &"settings"
const PLAY := &"play"
const RETURN := &"return"
const INFO := &"info"
const CAPTURE := &"capture"

## Só símbolos de menus usam a escolha do jogador; marcadores e habilidades mantêm sua cor.
@export var follow_menu_accent := false

@export var icon: StringName = CHARACTER:
	set(value):
		icon = value
		queue_redraw()
@export var tint: Color = Color(0.93, 0.96, 1.0):
	set(value):
		tint = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(32, 32)


func _ready() -> void:
	if not Engine.is_editor_hint() and follow_menu_accent:
		tint = MenuPalette.accent()
		GameSettings.setting_changed.connect(_on_menu_setting_changed)


func _on_menu_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.INTERFACE_ICON_ACCENT:
		tint = MenuPalette.accent()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	var w := maxf(2.0, s * 0.07)
	match icon:
		CHARACTER:
			draw_circle(o + Vector2(0.5, 0.3) * s, s * 0.16, tint)
			_poly(o, s, [Vector2(0.2, 0.92), Vector2(0.26, 0.6), Vector2(0.4, 0.5), Vector2(0.6, 0.5), Vector2(0.74, 0.6), Vector2(0.8, 0.92)])
		ARSENAL:
			_poly(o, s, [Vector2(0.06, 0.42), Vector2(0.74, 0.42), Vector2(0.94, 0.48), Vector2(0.94, 0.56), Vector2(0.5, 0.56),
				Vector2(0.44, 0.8), Vector2(0.3, 0.8), Vector2(0.34, 0.56), Vector2(0.06, 0.56)])
			draw_rect(Rect2(o + Vector2(0.52, 0.3) * s, Vector2(0.2, 0.1) * s), tint)
		INVENTORY:
			draw_rect(Rect2(o + Vector2(0.18, 0.3) * s, Vector2(0.64, 0.6) * s), tint, false, w)
			draw_arc(o + Vector2(0.5, 0.3) * s, s * 0.16, PI, TAU, 12, tint, w)
			draw_line(o + Vector2(0.18, 0.52) * s, o + Vector2(0.82, 0.52) * s, tint, w)
			draw_rect(Rect2(o + Vector2(0.44, 0.47) * s, Vector2(0.12, 0.12) * s), tint)
		ABILITIES:
			var pts := PackedVector2Array()
			for i in 16:
				var a := -PI / 2 + TAU * i / 16.0
				var r := 0.46 if i % 4 == 0 else (0.2 if i % 2 == 0 else 0.12)
				pts.append(o + (Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * r) * s)
			draw_colored_polygon(pts, tint)
		MAP:
			draw_arc(o + Vector2(0.5, 0.4) * s, s * 0.24, 0.0, TAU, 20, tint, w)
			_poly(o, s, [Vector2(0.3, 0.52), Vector2(0.7, 0.52), Vector2(0.5, 0.94)])
			draw_circle(o + Vector2(0.5, 0.4) * s, s * 0.08, tint)
		ACTIVITIES:
			_poly(o, s, [Vector2(0.5, 0.06), Vector2(0.94, 0.5), Vector2(0.5, 0.94), Vector2(0.06, 0.5)], true, w)
			draw_rect(Rect2(o + Vector2(0.45, 0.26) * s, Vector2(0.1, 0.32) * s), tint)
			draw_rect(Rect2(o + Vector2(0.45, 0.64) * s, Vector2(0.1, 0.1) * s), tint)
		MENU:
			for k in 3:
				draw_rect(Rect2(o + Vector2(0.16, 0.24 + k * 0.22) * s, Vector2(0.68, 0.09) * s), tint)
		PLAY:
			_poly(o, s, [Vector2(0.29, 0.14), Vector2(0.84, 0.50), Vector2(0.29, 0.86)], true, w)
		RETURN:
			draw_polyline(PackedVector2Array([o + Vector2(0.48, 0.19) * s,
				o + Vector2(0.15, 0.5) * s, o + Vector2(0.48, 0.81) * s]), tint, w, true)
			draw_line(o + Vector2(0.20, 0.5) * s, o + Vector2(0.85, 0.5) * s, tint, w, true)
		SETTINGS:
			var teeth := PackedVector2Array()
			for i: int in range(32):
				var angle := TAU * float(i) / 32.0
				var r := 0.42 if i % 4 in [1, 2] else 0.34
				teeth.append(o + (Vector2.ONE * 0.5 + Vector2.from_angle(angle) * r) * s)
			teeth.append(teeth[0])
			draw_polyline(teeth, tint, w * 0.75, true)
			draw_arc(o + Vector2.ONE * s * 0.5, 0.15 * s, 0.0, TAU, 24, tint, w * 0.75, true)
		INFO:
			draw_arc(o + Vector2.ONE * s * 0.5, 0.40 * s, 0.0, TAU, 32, tint, w, true)
			draw_circle(o + Vector2(0.5, 0.34) * s, w * 0.53, tint)
			draw_line(o + Vector2(0.5, 0.48) * s, o + Vector2(0.5, 0.70) * s, tint, w, true)
		CAPTURE:
			draw_rect(Rect2(o + Vector2(0.12, 0.26) * s, Vector2(0.76, 0.55) * s), tint, false, w)
			draw_arc(o + Vector2(0.5, 0.53) * s, 0.16 * s, 0.0, TAU, 24, tint, w, true)
		SHARD:
			_poly(o, s, [Vector2(0.5, 0.04), Vector2(0.84, 0.4), Vector2(0.5, 0.96), Vector2(0.16, 0.4)])
			_poly(o, s, [Vector2(0.5, 0.04), Vector2(0.84, 0.4), Vector2(0.5, 0.96), Vector2(0.16, 0.4)], true, maxf(1.0, w * 0.5),
				Color(1, 1, 1, 0.7))
			draw_line(o + Vector2(0.16, 0.4) * s, o + Vector2(0.84, 0.4) * s, Color(1, 1, 1, 0.55), maxf(1.0, w * 0.4))
		VEIL:
			TouchGlyphs.draw_glyph(self, TouchGlyphs.VEIL, o + Vector2.ONE * s * 0.5, 0.23 * s, tint)
		COMPANION:
			_poly(o, s, [Vector2(0.21, 0.31), Vector2(0.5, 0.14), Vector2(0.79, 0.31),
				Vector2(0.87, 0.61), Vector2(0.6, 0.83), Vector2(0.4, 0.83), Vector2(0.13, 0.61)],
				true, w * 0.7)
			draw_arc(o + Vector2(0.5, 0.48) * s, 0.18 * s, 0, TAU, 24, tint, w * 0.7, true)
			draw_line(o + Vector2(0.42, 0.49) * s, o + Vector2(0.58, 0.49) * s, tint, w, true)
		EMBLEM:
			# Estrela de quatro pontas do logotipo, com a órbita.
			var star := PackedVector2Array()
			for i in 8:
				var a := -PI / 2 + TAU * i / 8.0
				var r := (0.44 if i % 4 == 0 else 0.36) if i % 2 == 0 else 0.1
				star.append(o + (Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * r) * s)
			draw_colored_polygon(star, tint)
			draw_set_transform(o + Vector2(0.5, 0.5) * s, -0.3, Vector2(1.0, 0.38))
			draw_arc(Vector2.ZERO, s * 0.46, 0.0, TAU, 32, tint, maxf(1.5, w * 0.45))
			draw_set_transform(Vector2.ZERO)


func _poly(o: Vector2, s: float, points: Array, outline: bool = false, width: float = 2.0, override: Color = Color(0, 0, 0, 0)) -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in points:
		pts.append(o + p * s)
	var c := tint if override.a == 0.0 else override
	if outline:
		pts.append(pts[0])
		draw_polyline(pts, c, width, true)
	else:
		draw_colored_polygon(pts, c)
