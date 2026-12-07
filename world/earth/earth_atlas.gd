class_name NovaEarthAtlas
extends CanvasLayer
## Cartografia local: exibe o relevo e a posição real, sem revelar os esconderijos.

const ICE := Color("#74d8ef")
const ROAD_TINT := Color("#d2ac77")
const MAP_LIMIT := 144.0
const GRID := 28
const LANDMARKS := {
	&"landing": "Campo de pouso",
	&"mirante_s17": "Mirante S-17",
	&"campaign_terminal": "Bastilha",
	&"relay": "Relé Norte",
	&"lab_surface": "Arquivo",
	&"aurora_access": "Estação Aurora",
}
const HELP := "Planícies de Vidro · trilhas em azul, estrada antiga em dourado. Os pontos secretos não aparecem no mapa."

var _profile: Dictionary
var _panel: Control
var _plot: AtlasPlot
var _active := false
var _return_to_pause: Button
var _close_button: Button


static func install(world: WorldRoot, routes: Array, profile: Dictionary = {}) -> void:
	var atlas := NovaEarthAtlas.new()
	atlas.name = String(profile.get("node_name", "AtlasTerra"))
	atlas._profile = profile
	world.add_child(atlas)
	atlas._plot.configure(world, routes, profile)


func _ready() -> void:
	layer = 22
	add_to_group(&"capture_ui")
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(&"pause_map")
	EventBus.game_state_changed.connect(_on_game_state_changed)

	var backdrop := ColorRect.new()
	_panel = backdrop
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#081019f5")
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.hide()

	var layout := VBoxContainer.new()
	backdrop.add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 32
	layout.offset_right = -32
	layout.offset_top = 23
	layout.offset_bottom = -21
	layout.add_theme_constant_override(&"separation", 8)

	var bar := HBoxContainer.new()
	layout.add_child(bar)
	var accent: Color = _profile.get("accent", ICE)
	var title := LobbyStyle.label(String(_profile.get("title", "TERRA / MAPA DE EXPLORAÇÃO")), 25, accent)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	var close := LobbyStyle.button("VOLTAR", accent, 18)
	close.custom_minimum_size = Vector2(120, 42)
	bar.add_child(close)
	# Um único controle no atlas: a navegação não deve vazar para o menu atrás dele.
	close.focus_neighbor_left = ^"."
	close.focus_neighbor_top = ^"."
	close.focus_neighbor_right = ^"."
	close.focus_neighbor_bottom = ^"."
	close.focus_next = ^"."
	close.focus_previous = ^"."
	_close_button = close
	close.pressed.connect(_close)

	_plot = AtlasPlot.new()
	_plot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_plot)

	var help := LobbyStyle.label(String(_profile.get("help", HELP)), 16, Color("#a9b8c4"))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(help)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode != KEY_M and event.physical_keycode != KEY_M:
		return
	if _active:
		_close()
	elif GameManager.state == GameState.Id.GAMEPLAY:
		_open()
	else:
		return
	get_viewport().set_input_as_handled()


## O menu de pausa fornece o botão que deve recuperar o foco ao voltar.
func open_from_pause(return_focus: Button) -> void:
	if _active or GameManager.state != GameState.Id.PAUSED:
		return
	_return_to_pause = return_focus
	_show_atlas()


func _open() -> void:
	if _active or GameManager.state != GameState.Id.GAMEPLAY:
		return
	GameManager.set_paused(true)
	_show_atlas()


func _show_atlas() -> void:
	_active = true
	GameManager.push_back_handler(_close)
	_panel.show()
	if InputService.current_scheme != InputService.Scheme.TOUCH:
		_close_button.grab_focus()
	_plot.queue_redraw()


func _close() -> void:
	if not _active:
		return
	_active = false
	_panel.hide()
	GameManager.remove_back_handler(_close)
	if is_instance_valid(_return_to_pause):
		if GameManager.state == GameState.Id.PAUSED and InputService.current_scheme != InputService.Scheme.TOUCH:
			_return_to_pause.grab_focus()
	elif GameManager.state == GameState.Id.PAUSED:
		GameManager.set_paused(false)
	_return_to_pause = null


func _on_game_state_changed(_old_state: int, new_state: int) -> void:
	if _active and new_state != GameState.Id.PAUSED:
		_close()


func _exit_tree() -> void:
	GameManager.remove_back_handler(_close)


class AtlasPlot extends Control:
	var _world: WorldRoot
	var _routes: Array
	var _heights := PackedFloat32Array()
	var _points: Dictionary = {}
	var _names: Dictionary
	var _accent: Color
	var _shadow: Color
	var _highland: Color
	var _limit: float
	var _center: Vector2

	func configure(world: WorldRoot, routes: Array, profile: Dictionary) -> void:
		_world = world
		_routes = routes
		_names = profile.get("landmarks", LANDMARKS)
		_accent = profile.get("accent", ICE)
		_shadow = profile.get("shadow", Color("#163847"))
		_highland = profile.get("highland", Color("#6b8777"))
		_limit = profile.get("limit", MAP_LIMIT)
		_center = profile.get("center", Vector2.ZERO)
		var sample: Callable = profile.get("height", func(p: Vector2) -> float: return float(world.call(&"ground_height", p)))
		for z in GRID:
			for x in GRID:
				var p := (Vector2(x, z) / GRID * 2.0 - Vector2.ONE) * _limit + _center
				_heights.append(float(sample.call(p)))
		for id: StringName in _names:
			var marker := world.call(&"get_anchor", id) as Marker3D
			if marker != null:
				_points[id] = Vector2(marker.position.x, marker.position.z)

	func _draw() -> void:
		if _heights.size() != GRID * GRID:
			return
		var side := maxf(16.0, minf(size.x - 32.0, size.y - 15.0))
		var box := Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
		var pitch := side / GRID
		for z in GRID:
			for x in GRID:
				var elevation := _heights[z * GRID + x]
				var tint := _shadow.lerp(_highland, clampf((elevation + 5.0) / 32.0, 0.0, 1.0))
				draw_rect(Rect2(box.position + Vector2(x, z) * pitch, Vector2.ONE * (pitch + 0.35)), tint)
		draw_rect(box, _accent, false, 1.5)
		for j in _routes.size():
			var route: Array = _routes[j]
			for i in range(1, route.size()):
				draw_line(_point(box, route[i - 1]), _point(box, route[i]), ROAD_TINT if j == 0 else _accent * 0.72, 2.0, true)
		var font := get_theme_default_font()
		draw_string(font, box.position + Vector2(8, 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, _accent)
		for id: StringName in _points:
			var p := _point(box, _points[id])
			draw_circle(p, 4.5, ROAD_TINT)
			var label_text := str(_names.get(id, ""))
			var label_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14)
			var label_pos := p + Vector2(7, -4)
			label_pos.x = clampf(label_pos.x, box.position.x, box.end.x - label_size.x)
			draw_string(font, label_pos + Vector2(1, 1), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#061018"))
			draw_string(font, label_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f2f2dc"))
		if is_instance_valid(_world.player):
			var local := _world.to_local(_world.player.global_position)
			var p := _point(box, Vector2(local.x, local.z))
			draw_circle(p, 7.0, _accent, false, 2.0, true)
			draw_circle(p, 3.0, Color.WHITE)

	func _point(box: Rect2, point: Vector2) -> Vector2:
		return box.position + ((point - _center).clamp(Vector2.ONE * -_limit, Vector2.ONE * _limit) / (_limit * 2.0) + Vector2.ONE * 0.5) * box.size
