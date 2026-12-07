class_name NovaEarthAtlas
extends CanvasLayer
## Cartografia local: exibe o relevo e a posição real, sem revelar os esconderijos.

const ICE := Color("#d9d4be")
const PALETTE := preload("res://ui/common/menu_palette.gd")
const LINE_ART := preload("res://world/earth/atlas_relief.gd")
const NAV := preload("res://missions/mission_navigation.gd")
const ROAD_TINT := Color("#d2ac77")
const OUTPOST_TINT := Color("#f3a06e")
const MAP_EXTENT := Rect2(-144.0, -144.0, 288.0, 288.0)
const LANDMARKS := {
	&"landing": "Campo de pouso",
	&"mirante_s17": "Mirante S-17",
	&"campaign_terminal": "Bastilha",
	&"relay": "Relé Norte",
	&"lab_surface": "Arquivo",
	&"aurora_access": "Estação Aurora",
	&"cobalto": "Cobalto",
}
const HELP := "Planícies de Vidro  /  Curvas de nível e rotas da superfície. Esconderijos não são exibidos."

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
	backdrop.color = PALETTE.BLACK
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
	var title := LobbyStyle.label(String(_profile.get("title", "TERRA / PLANÍCIES DE VIDRO")), 25, Color("#efeee6"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	var close := LobbyStyle.button("VOLTAR", PALETTE.accent(), 18)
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

	var help := LobbyStyle.label(String(_profile.get("help", HELP)), 16, Color("#b0aea7"))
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
	preload("res://ui/common/menu_backdrop.gd").mount(_panel, &"earth_atlas", 0.65)
	_panel.show()
	_plot.begin_relief()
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
	const PAPER := Color("#f2eee5")
	const MUTED := Color("#b7b4a8")
	const CARBON := Color("#111315")
	const PORTION := Color("#afaaa2")
	const PLOT_MARGIN := 22.0

	var _world: WorldRoot
	var _routes: Array
	var _relief: LINE_ART
	var _points: Dictionary = {}
	var _names: Dictionary
	var _accent: Color
	var _contour_step: float
	var _bounds: Rect2
	var _chart_box := Rect2()
	var _minor_screen := PackedVector2Array()
	var _major_screen := PackedVector2Array()

	func configure(world: WorldRoot, routes: Array, profile: Dictionary) -> void:
		_world = world
		_routes = routes
		_names = profile.get("landmarks", LANDMARKS)
		_accent = profile.get("accent", ICE)
		_bounds = profile.get("bounds", MAP_EXTENT)
		_contour_step = float(profile.get("contour_step", 3.0))
		var sample: Callable = profile.get("height", func(p: Vector2) -> float: return float(world.call(&"ground_height", p)))
		_relief = LINE_ART.new()
		_relief.configure(_bounds, sample, profile.get("shadow", Color("#16231e")),
			profile.get("highland", Color("#9eac86")), _contour_step)
		for id: StringName in _names:
			var marker := world.call(&"get_anchor", id) as Marker3D
			if marker != null:
				_points[id] = _local_point(marker.global_position)
		set_process(false)
		queue_redraw()

	func begin_relief() -> void:
		if _relief != null and _relief.terrain == null:
			set_process(true)

	func _process(_delta: float) -> void:
		if not is_visible_in_tree():
			return
		if _relief.advance():
			set_process(false)
			_chart_box = Rect2()
			queue_redraw()

	func _draw() -> void:
		if _relief == null:
			return
		var available := (size - Vector2.ONE * PLOT_MARGIN * 2.0).max(Vector2.ONE * 16.0)
		var scale := minf(available.x / _bounds.size.x, available.y / _bounds.size.y)
		var chart_size := _bounds.size * scale
		var box := Rect2((size - chart_size) * 0.5, chart_size)
		draw_rect(box.grow(7.0), Color("#151718"))
		draw_rect(box, CARBON)
		if _relief.terrain != null:
			var map_transform := Transform2D(Vector2(box.size.x, 0.0), Vector2(0.0, box.size.y), box.position)
			draw_mesh(_relief.terrain, null, map_transform)
			if _chart_box != box:
				_chart_box = box
				_minor_screen = _screen_segments(_relief.minor, box)
				_major_screen = _screen_segments(_relief.major, box)
			if not _minor_screen.is_empty():
				draw_multiline(_minor_screen, Color(_accent, 0.25), 0.8, true)
			if not _major_screen.is_empty():
				draw_multiline(_major_screen, Color(_accent, 0.46), 1.1, true)
		_draw_coordinates(box)
		for j in _routes.size():
			var route: Array = _routes[j]
			var path := PackedVector2Array()
			for world_point: Vector2 in route:
				path.append(map_point(box, world_point))
			if path.size() >= 2:
				draw_polyline(path, Color(0.04, 0.04, 0.05, 0.72), 5.3 if j == 0 else 4.3, true)
				draw_polyline(path, ROAD_TINT if j == 0 else Color(_accent, 0.93), 2.6 if j == 0 else 1.9, true)
		_draw_outposts(box)
		_draw_landmarks(box)
		if is_instance_valid(_world.player):
			_draw_player(box, _world.player)
			var active := NAV.current(_world.player, _world)
			if not active.is_empty():
				_draw_objective(box, active, _world.player)
			_draw_legend(box, active)

	func _draw_coordinates(box: Rect2) -> void:
		var font := get_theme_default_font()
		for i in range(1, 8):
			var fraction := float(i) / 8.0
			var x := box.position.x + box.size.x * fraction
			var y := box.position.y + box.size.y * fraction
			draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), Color(0.94, 0.9, 0.82, 0.10), 0.7)
			draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), Color(0.94, 0.9, 0.82, 0.10), 0.7)
			draw_string(font, Vector2(x - 5.0, box.position.y - 6.0), String.chr(65 + i - 1),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MUTED)
			draw_string(font, Vector2(box.position.x - 16.0, y + 4.0), str(i),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MUTED)
		draw_rect(box, Color(PORTION, 0.62), false, 1.0)
		var compass := box.position + Vector2(21.0, 35.0)
		draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -9), compass + Vector2(-5, 6),
			compass + Vector2(0, 2), compass + Vector2(5, 6)]), PAPER)
		_ink(font, compass + Vector2(-5, -13), "N", 14, PAPER)
		var ruler := Vector2(box.end.x - 12.0, box.end.y - 14.0)
		var length := 50.0 * box.size.x / _bounds.size.x
		var start := ruler - Vector2(length, 0.0)
		draw_polyline(PackedVector2Array([start - Vector2(0, 4), start, ruler, ruler - Vector2(0, 4)]), PAPER, 1.3, true)
		_ink(font, start + Vector2(0, -6), "50 m", 12, PAPER)

	func _draw_landmarks(box: Rect2) -> void:
		var font := get_theme_default_font()
		var occupied: Array[Rect2] = []
		for id: StringName in _points:
			var p := map_point(box, _points[id])
			var mark := PackedVector2Array([p + Vector2(0, -4), p + Vector2(4, 0), p + Vector2(0, 4),
				p + Vector2(-4, 0), p + Vector2(0, -4)])
			draw_polyline(mark, CARBON, 4.3, true)
			draw_polyline(mark, PAPER, 1.3, true)
			var title := String(_names.get(id, ""))
			var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var label_pos := p + Vector2(9.0, -5.0)
			for displacement: float in [0.0, 15.0, -15.0, 30.0, -30.0]:
				var x := clampf(p.x + 9.0, box.position.x + 8.0, box.end.x - width - 7.0)
				var y := clampf(p.y - 5.0 + displacement, box.position.y + 17.0, box.end.y - 9.0)
				var candidate := Rect2(x - 2.0, y - 13.0, width + 4.0, 17.0)
				label_pos = Vector2(x, y)
				var overlaps := false
				for rect: Rect2 in occupied:
					if rect.intersects(candidate):
						overlaps = true
						break
				if not overlaps:
					occupied.append(candidate)
					break
			_ink(font, label_pos, title, 15, PAPER)

	func _draw_outposts(box: Rect2) -> void:
		for site: Node in get_tree().get_nodes_in_group(&"planet_enemy_outpost"):
			if not site is Node3D or not _world.is_ancestor_of(site):
				continue
			var p := map_point(box, _local_point((site as Node3D).global_position))
			draw_circle(p, 6.0, CARBON, true, -1.0, true)
			_draw_outpost_diamond(p)

	func _draw_outpost_diamond(p: Vector2) -> void:
		draw_polyline(PackedVector2Array([p + Vector2(0, -5), p + Vector2(5, 0),
			p + Vector2(0, 5), p + Vector2(-5, 0), p + Vector2(0, -5)]),
			OUTPOST_TINT, 1.7, true)

	func _draw_player(box: Rect2, player: Player) -> void:
		var p := map_point(box, _local_point(player.global_position))
		var facing := _world.global_basis.inverse() * -player.global_basis.z
		var rotation := atan2(facing.x, -facing.z)
		draw_circle(p, 12.0, Color("#0d1112b8"), true, -1.0, true)
		draw_circle(p, 11.5, Color("#ede9d992"), false, 1.05, true)
		var tri := PackedVector2Array()
		for vertex: Vector2 in [Vector2(0, -8), Vector2(5.5, 5), Vector2(0, 3), Vector2(-5.5, 5)]:
			tri.append(p + vertex.rotated(rotation))
		draw_colored_polygon(tri, PAPER)

	func _draw_objective(box: Rect2, active: Dictionary, player: Player) -> void:
		var position: Vector3 = active["position"]
		var p := map_point(box, _local_point(position))
		var badge := PackedVector2Array([p + Vector2(0, -10), p + Vector2(10, 0),
			p + Vector2(0, 10), p + Vector2(-10, 0), p + Vector2(0, -10)])
		draw_circle(p, 14.0, Color("#15161adc"), true, -1.0, true)
		draw_polyline(badge, PALETTE.accent(), 2.3, true)
		draw_circle(p, 2.6, PALETTE.accent(), true, -1.0, true)
		var meters := "%d m" % roundi(position.distance_to(player.global_position))
		var _font := get_theme_default_font()
		_ink(_font, p + Vector2(-12, 27), meters, 14, PAPER)

	func _draw_legend(box: Rect2, active: Dictionary) -> void:
		var start := Vector2(box.end.x + 29.0, box.position.y + 26.0)
		if size.x - start.x < 166.0:
			return
		var font := get_theme_default_font()
		draw_line(start, start + Vector2(35, 0), PALETTE.accent(), 2.7, true)
		draw_string(font, start + Vector2(0, 24), "CARTOGRAFIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PAPER)
		draw_string(font, start + Vector2(0, 46), "NORTE VERDADEIRO", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MUTED)
		draw_string(font, start + Vector2(0, 91), "MARCADOR ATIVO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)
		# A área reduzida usa a legenda do rodapé.
		var text := "Sem missão neste setor" if active.is_empty() else String(active["action"])
		draw_string(font, start + Vector2(0, 112), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - start.x - 4.0, 13, MUTED)
		draw_line(start + Vector2(0, 146), start + Vector2(21, 146), ROAD_TINT, 2.0, true)
		draw_string(font, start + Vector2(30, 150), "Rota principal", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)
		draw_line(start + Vector2(0, 166), start + Vector2(21, 166), _accent, 2.0, true)
		draw_string(font, start + Vector2(30, 170), "Trilhas", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)
		_draw_outpost_diamond(start + Vector2(10, 186))
		draw_string(font, start + Vector2(30, 190), "Base inimiga", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)
		draw_string(font, start + Vector2(0, 216), "Curvas: %d m" % roundi(_contour_step), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUTED)

	func _ink(font: Font, at: Vector2, text: String, font_size: int, color: Color) -> void:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, CARBON)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	func _screen_segments(segments: PackedVector2Array, box: Rect2) -> PackedVector2Array:
		var result := PackedVector2Array()
		result.resize(segments.size())
		for j in segments.size():
			result[j] = box.position + segments[j] * box.size
		return result

	func _local_point(position: Vector3) -> Vector2:
		var local := _world.to_local(position)
		return Vector2(local.x, local.z)

	func map_point(box: Rect2, point: Vector2) -> Vector2:
		var normalized := (point - _bounds.position) / _bounds.size
		return box.position + normalized.clamp(Vector2.ZERO, Vector2.ONE) * box.size
