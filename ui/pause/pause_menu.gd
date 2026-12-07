extends Control
## Menu de pausa.
##
## Aparece quando o `GameManager` entra no estado PAUSED e some ao sair dele.
## Inclua esta cena no HUD de toda cena jogável (missões e mundos de combate).
## O lobby usa o próprio menu (`ui/lobby/lobby_menu.gd`).

const _SETTINGS_SCENE := preload("res://ui/settings/settings_screen.tscn")
const _SAVED_TEXT := "Progresso salvo."
const _SAVE_FAILED_TEXT := "Não foi possível salvar."
const _VEHICLE_FAILED_TEXT := "Sem espaço seguro. Tente em terreno aberto."
const _IVORY := Color("#f1f1e7")
const _SECONDARY := Color("#d3d5c5")
const _ACTIVE := Color("#d9dfb3")
const _HIGHLIGHT_VEHICLE := Color("#e6bf84")
const _STAGE_MIN_WIDTH := 940.0

var _settings_screen: Control = null
var _arsenal: LobbyPanel = null
var _concealed: Dictionary = {}

@onready var _resume_button: Button = %ResumeButton
@onready var _settings_button: Button = %SettingsButton
@onready var _map_button: Button = %MapButton
@onready var _vehicle_button: Button = %VehicleButton
@onready var _arsenal_button: Button = %ArsenalButton
@onready var _capture_button: Button = %CaptureButton
@onready var _save_button: Button = %SaveButton
@onready var _lobby_button: Button = %LobbyButton
@onready var _status_label: Label = %Status
@onready var _overlay_host: Control = %OverlayHost
@onready var _field_tag: Label = %FieldTag
@onready var _field_location: Label = %FieldLocation
@onready var _field_notes: Label = %FieldNotes
@onready var _stage: Control = %Stage
@onready var _panel: PanelContainer = %Panel
@onready var _frame: HBoxContainer = $Center/Frame


func _ready() -> void:
	visible = false
	_install_field_styles()
	resized.connect(_layout_field)
	_layout_field()
	_resume_button.pressed.connect(_on_resume_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_map_button.pressed.connect(_on_map_pressed)
	_vehicle_button.pressed.connect(_on_vehicle_pressed)
	_arsenal_button.pressed.connect(_on_arsenal_pressed)
	_capture_button.pressed.connect(_on_capture_pressed)
	_save_button.pressed.connect(_on_save_pressed)
	_lobby_button.pressed.connect(_on_lobby_pressed)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	GameManager.options_requested.connect(_on_options_requested)


func _on_game_state_changed(_previous_state: int, new_state: int) -> void:
	var should_show := new_state == GameState.Id.PAUSED
	if should_show == visible:
		return
	visible = should_show
	if should_show:
		$Center.show()
		_status_label.text = ""
		_map_button.visible = get_tree().get_first_node_in_group(&"pause_map") != null
		var driver := _find_driver()
		_vehicle_button.visible = driver != null and driver.can_call_exploration_vehicle()
		_update_field_copy(driver)
		_conceal_gameplay_layers(driver)
		if InputService.current_scheme != InputService.Scheme.TOUCH:
			_resume_button.grab_focus()
	else:
		_restore_gameplay_layers()
		if is_instance_valid(_settings_screen):
			_settings_screen.queue_free()
			_settings_screen = null
		if is_instance_valid(_arsenal):
			_arsenal.close()


func _exit_tree() -> void:
	_restore_gameplay_layers()


func _conceal_gameplay_layers(driver: Player) -> void:
	# The paused scene is a clean landscape, not a second copy of the combat HUD.
	# Hide only visible render parents; no weapon, camera or input state changes.
	var hud := get_parent().get_node_or_null(^"GameplayHud") as CanvasItem
	if hud != null:
		_concealed[hud] = hud.visible
		hud.hide()
	if driver != null:
		var socket := driver.get_camera_rig().get_view_socket()
		if is_instance_valid(socket):
			_concealed[socket] = socket.visible
			socket.hide()
			var hands := socket.get_parent().get_node_or_null(^"FpsArmRig") as Node3D
			if hands != null:
				_concealed[hands] = hands.visible
				hands.hide()


func _restore_gameplay_layers() -> void:
	for layer: Object in _concealed:
		if is_instance_valid(layer) and not layer.is_queued_for_deletion():
			layer.set(&"visible", _concealed[layer])
	_concealed.clear()


func _layout_field() -> void:
	# Keep the navigation central on a narrow window and leave the terrain
	# visible on the wide Android/DeskPad layout. Both respect the safe area.
	var show_stage := size.x >= _STAGE_MIN_WIDTH
	_stage.visible = show_stage
	_frame.alignment = BoxContainer.ALIGNMENT_BEGIN if show_stage else BoxContainer.ALIGNMENT_CENTER
	_panel.custom_minimum_size.x = clampf(size.x - 92.0, 280.0, 425.0)


func _update_field_copy(driver: Player) -> void:
	var is_earth := _map_button.visible and get_tree().get_first_node_in_group(&"earth_frontier") != null
	_field_tag.text = "T E R R A   /   S E T O R   D E   F R O N T E I R A" if is_earth else "N O V A   /   C O M A N D O   D E   C A M P O"
	_field_location.text = "Vale da Fronteira" if is_earth else "Operação em curso"
	if driver != null and driver.is_riding_exploration_vehicle():
		_field_notes.text = "NVR-04 SABIÁ   /   EM CONDUÇÃO"
	elif _vehicle_button.visible:
		_field_notes.text = "NVR-04 SABIÁ   /   CHAMADA DE EXPLORAÇÃO DISPONÍVEL"
	else:
		_field_notes.text = "SESSÃO PAUSADA"


func _install_field_styles() -> void:
	var actions: Array[Button] = [_resume_button, _settings_button, _map_button,
		_vehicle_button, _arsenal_button, _capture_button, _save_button, _lobby_button]
	for button: Button in actions:
		var accent := _HIGHLIGHT_VEHICLE if button == _vehicle_button else _ACTIVE
		var tint := accent if button in [_resume_button, _vehicle_button] else _SECONDARY
		var normal := Color(0.18, 0.19, 0.138, 0.92) if button == _resume_button else Color(0.113, 0.118, 0.103, 0.87)
		if button == _vehicle_button:
			normal = Color(0.19, 0.158, 0.106, 0.93)
		button.add_theme_stylebox_override(&"normal", _field_button(normal, tint.darkened(0.54), 2 if button in [_resume_button, _vehicle_button] else 1))
		button.add_theme_stylebox_override(&"hover", _field_button(normal.lightened(0.085), accent, 3))
		button.add_theme_stylebox_override(&"pressed", _field_button(normal.lightened(0.15), tint, 3))
		var focus := _field_button(Color.TRANSPARENT, accent, 2)
		focus.draw_center = false
		focus.set_border_width_all(1)
		focus.border_width_left = 3
		button.add_theme_stylebox_override(&"focus", focus)
		button.add_theme_color_override(&"font_color", _IVORY)
		button.add_theme_color_override(&"font_hover_color", _IVORY)
		button.add_theme_color_override(&"font_pressed_color", _IVORY)
		button.add_theme_color_override(&"font_focus_color", _IVORY)
		button.add_theme_color_override(&"icon_normal_color", tint)
		button.add_theme_color_override(&"icon_hover_color", accent)
		button.add_theme_color_override(&"icon_pressed_color", accent)
		button.add_theme_color_override(&"icon_focus_color", accent)
	_vehicle_button.tooltip_text = "Chama o NVR-04 Sabiá até um local seguro por perto."


func _field_button(fill: Color, border: Color, emphasis: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = emphasis
	style.border_width_bottom = 1
	style.set_corner_radius_all(2)
	style.content_margin_left = 13.0
	style.content_margin_right = 11.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	return style


func _on_options_requested() -> void:
	if visible:
		_on_settings_pressed()


func _on_resume_pressed() -> void:
	GameManager.set_paused(false)


func _on_settings_pressed() -> void:
	if is_instance_valid(_settings_screen) or is_instance_valid(_arsenal):
		return
	_settings_screen = _SETTINGS_SCENE.instantiate() as Control
	_settings_screen.connect(&"closed", _on_settings_closed)
	_overlay_host.add_child(_settings_screen)


func _on_settings_closed() -> void:
	_settings_screen = null
	if visible and InputService.current_scheme != InputService.Scheme.TOUCH:
		_settings_button.grab_focus()


func _on_map_pressed() -> void:
	if visible and not is_instance_valid(_settings_screen):
		var atlas := get_tree().get_first_node_in_group(&"pause_map")
		if atlas != null:
			atlas.call(&"open_from_pause", _map_button)


func _find_driver() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _on_vehicle_pressed() -> void:
	if not visible or not _vehicle_button.is_visible_in_tree() \
			or is_instance_valid(_settings_screen) or is_instance_valid(_arsenal):
		return
	var driver := _find_driver()
	if driver != null and driver.summon_exploration_vehicle():
		GameManager.set_paused(false)
	else:
		_status_label.text = _VEHICLE_FAILED_TEXT


func _on_arsenal_pressed() -> void:
	if not visible or is_instance_valid(_settings_screen) or is_instance_valid(_arsenal):
		return
	_arsenal = LobbyPanels.build(LobbyPanels.ARSENAL, get_tree())
	if _arsenal == null:
		return
	$Center.hide()
	_arsenal.closed.connect(_on_arsenal_closed)
	_overlay_host.add_child(_arsenal)


func _on_arsenal_closed() -> void:
	_arsenal = null
	$Center.show()
	if visible and InputService.current_scheme != InputService.Scheme.TOUCH:
		_arsenal_button.grab_focus()


func _on_capture_pressed() -> void:
	GameCapture.request_capture()


func _on_save_pressed() -> void:
	if GameManager.save_progress():
		_status_label.text = _SAVED_TEXT
	else:
		_status_label.text = _SAVE_FAILED_TEXT


## "Sair" da missão/mundo: salva e volta ao lobby (o menu principal intermediário
## foi removido; o lobby é a casa do jogador).
func _on_lobby_pressed() -> void:
	GameManager.return_to_lobby()
