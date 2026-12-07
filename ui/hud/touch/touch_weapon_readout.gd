extends TouchButton
## A faixa de munição ocupa o mesmo lugar e mantém o mesmo id do botão
## antigo de troca. O gesto é o mesmo: toque alterna leves; segurar, pesadas.

const SILHOUETTE := preload("res://ui/hud/weapon_silhouette.gdshader")
const ICE := Color(0.63, 0.85, 0.96)

var _player: Player
var _shown_weapon: WeaponDefinition
var _icon: TextureRect
var _mag := 24
var _reserve := 144
var _reload_step := -1
var _blade := false


func _ready() -> void:
	super()
	# O hitbox é retangular; preservar o centro e a escala do editor.
	custom_minimum_size = Vector2.ZERO
	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var silhouette := ShaderMaterial.new()
	silhouette.shader = SILHOUETTE
	_icon.material = silhouette
	add_child(_icon)
	resized.connect(_resize_icon)
	_resize_icon()
	visibility_changed.connect(_sync_processing)
	_sync_processing()


func _resize_icon() -> void:
	_icon.position = Vector2(8.0, 6.0)
	_icon.size = Vector2(34.0, maxf(16.0, size.y - 12.0))
	queue_redraw()


func bind_player(player: Player) -> void:
	_player = player
	_shown_weapon = null
	if not is_instance_valid(player):
		_icon.texture = null
		_mag = 0
		_reserve = 0
		_blade = false
		_reload_step = -1
	elif is_visible_in_tree():
		_update_weapon()
	_sync_processing()
	queue_redraw()


func _sync_processing() -> void:
	set_process(is_visible_in_tree() and is_instance_valid(_player))


func _process(_delta: float) -> void:
	if is_visible_in_tree() and is_instance_valid(_player):
		_update_weapon()


func _update_weapon() -> void:
	var gun := _player.get_weapon()
	if not is_instance_valid(gun):
		return
	var blade := _player.get_active_blade_definition()
	var active := blade if blade != null else gun.definition
	var is_blade := blade != null
	var step := roundi(gun.get_reload_progress() * 100.0) if not is_blade and gun.is_reloading() else -1
	if active != _shown_weapon:
		_shown_weapon = active
		_icon.texture = null
		if active != null and not active.icon_path.is_empty() and ResourceLoader.exists(active.icon_path):
			_icon.texture = load(active.icon_path) as Texture2D
		queue_redraw()
	if _mag != gun.magazine or _reserve != gun.reserve or _blade != is_blade or _reload_step != step:
		_mag = gun.magazine
		_reserve = gun.reserve
		_blade = is_blade
		_reload_step = step
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 1 or h < 1:
		return
	var shell := PackedVector2Array([Vector2(7,1), Vector2(w-1,1), Vector2(w-1,h-8),
		Vector2(w-8,h-1), Vector2(1,h-1), Vector2(1,7)])
	draw_colored_polygon(shell, Color(0.13,0.32,0.40,0.8) if is_held() else Color(0.03,0.07,0.11,0.72))
	draw_polyline(HudStyle.closed(shell), Color(ICE, 0.68), 1.0, true)
	var font := get_theme_default_font()
	if _icon == null or _icon.texture == null:
		var c := Vector2(25,h*0.46)
		draw_polyline(PackedVector2Array([c+Vector2(-9,-2), c+Vector2(8,-2), c+Vector2(4,-6)]), ICE, 1.5, true)
		draw_polyline(PackedVector2Array([c+Vector2(9,3), c+Vector2(-8,3), c+Vector2(-4,7)]), ICE, 1.5, true)
	var count := "–" if _blade else str(_mag)
	var accent := Color(1.0,0.52,0.40) if not _blade and _mag == 0 else Color.WHITE
	var value_x := w-52.0
	var baseline := h * 0.5 + 7.0
	draw_string(font, Vector2(value_x - font.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x,baseline),
		count,HORIZONTAL_ALIGNMENT_LEFT,-1,21,accent)
	if not _blade:
		var reserve := str(_reserve)
		draw_string(font, Vector2(w-11.0-font.get_string_size(reserve,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x,baseline),
			reserve,HORIZONTAL_ALIGNMENT_LEFT,-1,14,ICE)
	if _reload_step >= 0:
		draw_line(Vector2(7,h-3), Vector2(lerpf(7,w-8,_reload_step/100.0),h-3), HudStyle.WARNING, 2.5, true)
