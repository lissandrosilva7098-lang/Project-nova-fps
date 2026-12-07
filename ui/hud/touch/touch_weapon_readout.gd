extends TouchButton
## O painel ainda é um único alvo: toque alterna leves; segurar saca a
## pesada. As duas leves permanecem visíveis e a terceira só entra em mãos.

const SILHOUETTE := preload("res://ui/hud/weapon_silhouette.gdshader")
const ICE := Color(0.63, 0.85, 0.96)
const INACTIVE := Color(0.74, 0.81, 0.88)
const INSIDE := 4.0
const ROW_HEIGHT := 38.0
const LIMIT := 3

var _player: Player
var _active: WeaponDefinition
var _defs: Array[WeaponDefinition] = []
var _ammo: Array[Vector2i] = []
var _icons: Array[TextureRect] = []
var _reload_step := -1
# Buffers reutilizados: não criar texturas nem dicionários a cada quadro.
var _next_defs: Array[WeaponDefinition] = []
var _next_ammo: Array[Vector2i] = []


func _ready() -> void:
	super()
	custom_minimum_size = Vector2.ZERO
	var silhouette := ShaderMaterial.new()
	silhouette.shader = SILHOUETTE
	for i in LIMIT:
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.material = silhouette
		icon.position = Vector2(118.0, INSIDE + i * ROW_HEIGHT + 4.0)
		icon.size = Vector2(58.0, ROW_HEIGHT - 8.0)
		icon.hide()
		add_child(icon)
		_icons.append(icon)
	resized.connect(queue_redraw)
	visibility_changed.connect(_sync_processing)
	_init_preview.call_deferred()
	_sync_processing()


func bind_player(player: Player) -> void:
	_player = player
	if not is_instance_valid(player):
		_apply_readout([], [], null, -1)
	elif is_visible_in_tree():
		_update_weapon()
	_sync_processing()


func _sync_processing() -> void:
	set_process(is_visible_in_tree() and is_instance_valid(_player))


func _process(_delta: float) -> void:
	_update_weapon()


func get_displayed_weapon_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for item in _defs:
		result.append(item.id)
	return result


func _init_preview() -> void:
	# TouchControls marca o modo passivo após os filhos entrarem na árvore.
	if not get_meta(&"hud_layout_preview", false):
		return
	_next_defs.clear()
	_next_ammo.clear()
	for id: StringName in [&"nemesis_vortex", &"zephyr_pulse"]:
		var item := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		if item != null:
			_next_defs.append(item)
			_next_ammo.append(Vector2i(item.magazine_size, item.reserve_ammo))
	if not _next_defs.is_empty():
		_apply_readout(_next_defs, _next_ammo, _next_defs[0], -1)


func _update_weapon() -> void:
	var gun := _player.get_weapon()
	if not is_instance_valid(gun):
		return
	var blade := _player.get_active_blade_definition()
	var active := blade if blade != null else gun.definition
	_next_defs.clear()
	_next_ammo.clear()
	# IDs e ordem vêm do Arsenal. Outras pesadas e lâminas equipadas não aparecem.
	for id: StringName in gun.get_loadout():
		var gun_def := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		if gun_def != null and not gun_def.is_heavy():
			var ammo := gun.get_ammo_for(id)
			_next_defs.append(gun_def)
			_next_ammo.append(ammo)
			if _next_defs.size() >= LIMIT - 1:
				break
	if active != null and not _next_defs.has(active):
		_next_defs.append(active)
		_next_ammo.append(Vector2i.ZERO if active.is_melee() else Vector2i(gun.magazine, gun.reserve))
	var step := roundi(gun.get_reload_progress() * 100.0) if blade == null and gun.is_reloading() else -1
	_apply_readout(_next_defs, _next_ammo, active, step)


func _apply_readout(defs: Array[WeaponDefinition], ammo: Array[Vector2i], active: WeaponDefinition, step: int) -> void:
	var changed := _defs != defs or _active != active
	if changed:
		for i in LIMIT:
			var item := defs[i] if i < defs.size() else null
			var old := _defs[i] if i < _defs.size() else null
			var icon := _icons[i]
			if item != old:
				icon.texture = null
				if item != null and not item.icon_path.is_empty() and ResourceLoader.exists(item.icon_path):
					icon.texture = load(item.icon_path) as Texture2D
			icon.visible = item != null and icon.texture != null
			icon.modulate = Color.WHITE if item == active else INACTIVE
		_defs.assign(defs)
		_active = active
	if changed or _ammo != ammo or _reload_step != step:
		_ammo.assign(ammo)
		_reload_step = step
		queue_redraw()


func _panel_height() -> float:
	return 2.0 * INSIDE + maxf(1.0, _defs.size()) * ROW_HEIGHT


func _has_point(point: Vector2) -> bool:
	return Rect2(0.0, 0.0, size.x, minf(_panel_height(), size.y)).has_point(point)


func _draw() -> void:
	var w := size.x
	var h := minf(size.y, _panel_height())
	if w < 95.0 or h < 10.0 or _defs.is_empty():
		return
	var font := get_theme_default_font()
	for i in _defs.size():
		var item := _defs[i]
		var picked := item == _active
		var y := INSIDE + ROW_HEIGHT * i
		var tint := Color.WHITE if picked else INACTIVE
		var edge := Color(0.91,0.96,1.0,.94) if picked else Color(0.72,0.62,0.94,.69)
		var plate := PackedVector2Array([Vector2(15,y+1), Vector2(w-1,y+1),
			Vector2(w-12,y+ROW_HEIGHT-2), Vector2(1,y+ROW_HEIGHT-2)])
		var fill := Color(0.038,0.065,0.103,.93) if picked else Color(.022,.038,.079,.86)
		if is_held():
			fill = fill.lightened(.13)
		draw_colored_polygon(plate, fill)
		draw_polyline(HudStyle.closed(plate), Color(edge,.6), 1.0, true)
		draw_line(plate[1], plate[2], edge, 2.7 if picked else 1.65, true)
		if picked:
			draw_line(plate[2], plate[3], Color(edge,.86), 1.55, true)
		var count := "–" if item.is_melee() else str(_ammo[i].x)
		var num_pos := Vector2(61.0,y+26.0)
		var big := 25 if picked else 21
		num_pos.x -= font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		var mag_tint := HudStyle.DANGER if picked and not item.is_melee() and _ammo[i].x <= 0 else tint
		draw_string(font, num_pos, count, HORIZONTAL_ALIGNMENT_LEFT, -1, big, mag_tint)
		if not item.is_melee():
			var reserve := item.format_reserve(_ammo[i].y)
			var right := 109.0-font.get_string_size(reserve,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
			draw_string(font, Vector2(67.0,y+25.0), "/", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(tint,.55))
			draw_string(font, Vector2(right,y+25.0), reserve, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tint)
		if picked and _reload_step >= 0:
			draw_line(Vector2(8,y+ROW_HEIGHT-2.0), Vector2(lerpf(8.0,w-9.0,_reload_step/100.0),y+ROW_HEIGHT-2.0),
				HudStyle.WARNING, 2.5, true)
