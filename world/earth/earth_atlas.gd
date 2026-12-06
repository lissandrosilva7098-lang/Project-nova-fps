class_name NovaEarthAtlas
extends CanvasLayer
## Cartografia local: exibe o relevo e a posição real, sem revelar os esconderijos.

const ICE := Color("#74d8ef")
const ROAD_TINT := Color("#d2ac77")
const MAP_LIMIT := 144.0
const GRID := 28
const LANDMARKS := {
	&"landing": "Campo de pouso",
	&"campaign_terminal": "Bastilha",
	&"relay": "Relé Norte",
	&"lab_surface": "Arquivo",
}
const HELP := "Planícies de Vidro · trilhas em azul, estrada antiga em dourado. Os pontos secretos não aparecem no mapa."

var _earth: WorldRoot
var _button: Button
var _panel: Control
var _plot: AtlasPlot
var _active := false
var _ammo_panel: Control


static func install(world: WorldRoot, routes: Array) -> void:
	var atlas := NovaEarthAtlas.new()
	atlas.name = "AtlasTerra"
	atlas._earth = world
	world.add_child(atlas)
	atlas._plot.configure(world, routes)


func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button = LobbyStyle.button("MAPA · M", ICE, 17)
	_button.name = "MapShortcut"
	root.add_child(_button)
	_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_button.offset_left = -148.0
	_button.offset_right = -22.0
	_button.offset_top = 220.0
	_button.offset_bottom = 264.0
	_button.pressed.connect(_open)
	call_deferred(&"_align_to_hud")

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
	var title := LobbyStyle.label("TERRA / MAPA DE EXPLORAÇÃO", 25, ICE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	var close := LobbyStyle.button("VOLTAR", ICE, 18)
	close.custom_minimum_size = Vector2(120, 42)
	bar.add_child(close)
	close.pressed.connect(_close)

	_plot = AtlasPlot.new()
	_plot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_plot)

	var help := LobbyStyle.label(HELP, 16, Color("#a9b8c4"))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(help)


## A arma muda de altura ao recarregar, trocar de slot ou alterar a escala de interface.
func _align_to_hud() -> void:
	_ammo_panel = _earth.get_node_or_null("GameHUD/GameplayHud/Safe/Layout/WeaponPanel") as Control
	if _ammo_panel == null:
		return
	_ammo_panel.item_rect_changed.connect(_place_shortcut)
	_place_shortcut()


func _place_shortcut() -> void:
	if not is_instance_valid(_ammo_panel) or not is_instance_valid(_button):
		return
	var canvas_rect := _ammo_panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _ammo_panel.size)
	var parent := _button.get_parent() as Control
	var local_rect := parent.get_global_transform_with_canvas().affine_inverse() * canvas_rect
	var button_size := Vector2(126.0, 44.0)
	var y := local_rect.end.y + 12.0
	var safe_right := clampf(local_rect.end.x, button_size.x + 12.0, parent.size.x - 12.0)
	_button.position = Vector2(safe_right - button_size.x, y)
	_button.size = button_size


func _process(_delta: float) -> void:
	_button.visible = not _active and GameManager.state == GameState.Id.GAMEPLAY and is_instance_valid(_earth.player)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_M and event.pressed and not event.echo:
		if _active:
			_close()
		elif GameManager.state == GameState.Id.GAMEPLAY:
			_open()
		get_viewport().set_input_as_handled()


func _open() -> void:
	if _active or GameManager.state != GameState.Id.GAMEPLAY:
		return
	_active = true
	GameManager.set_paused(true)
	GameManager.push_back_handler(_close)
	_panel.show()
	_plot.queue_redraw()


func _close() -> void:
	if not _active:
		return
	_active = false
	_panel.hide()
	GameManager.remove_back_handler(_close)
	if GameManager.state == GameState.Id.PAUSED:
		GameManager.set_paused(false)


func _exit_tree() -> void:
	GameManager.remove_back_handler(_close)


class AtlasPlot extends Control:
	var _world: WorldRoot
	var _routes: Array
	var _heights := PackedFloat32Array()
	var _points: Dictionary = {}

	func configure(world: WorldRoot, routes: Array) -> void:
		_world = world
		_routes = routes
		for z in GRID:
			for x in GRID:
				var p := (Vector2(x, z) / GRID * 2.0 - Vector2.ONE) * MAP_LIMIT
				_heights.append(float(world.call(&"ground_height", p)))
		for id: StringName in LANDMARKS:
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
				var tint := Color("#163847").lerp(Color("#6b8777"), clampf((elevation + 5.0) / 32.0, 0.0, 1.0))
				draw_rect(Rect2(box.position + Vector2(x, z) * pitch, Vector2.ONE * (pitch + 0.35)), tint)
		draw_rect(box, ICE, false, 1.5)
		for j in _routes.size():
			var route: Array = _routes[j]
			for i in range(1, route.size()):
				draw_line(_point(box, route[i - 1]), _point(box, route[i]), ROAD_TINT if j == 0 else ICE * 0.72, 2.0, true)
		var font := get_theme_default_font()
		draw_string(font, box.position + Vector2(8, 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, ICE)
		for id: StringName in _points:
			var p := _point(box, _points[id])
			draw_circle(p, 4.5, ROAD_TINT)
			var label_text := str(LANDMARKS.get(id, ""))
			var label_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14)
			var label_pos := p + Vector2(7, -4)
			label_pos.x = clampf(label_pos.x, box.position.x, box.end.x - label_size.x)
			draw_string(font, label_pos + Vector2(1, 1), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#061018"))
			draw_string(font, label_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f2f2dc"))
		if is_instance_valid(_world.player):
			var local := _world.to_local(_world.player.global_position)
			var p := _point(box, Vector2(local.x, local.z))
			draw_circle(p, 7.0, ICE, false, 2.0, true)
			draw_circle(p, 3.0, Color.WHITE)

	func _point(box: Rect2, point: Vector2) -> Vector2:
		return box.position + (point.clamp(Vector2.ONE * -MAP_LIMIT, Vector2.ONE * MAP_LIMIT) / (MAP_LIMIT * 2.0) + Vector2.ONE * 0.5) * box.size
