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

var _settings_screen: Control = null
var _arsenal: LobbyPanel = null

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


func _ready() -> void:
	visible = false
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
		_status_label.text = ""
		_map_button.visible = get_tree().get_first_node_in_group(&"pause_map") != null
		var driver := _find_driver()
		_vehicle_button.visible = driver != null and driver.can_call_exploration_vehicle()
		if InputService.current_scheme != InputService.Scheme.TOUCH:
			_resume_button.grab_focus()
	else:
		if is_instance_valid(_settings_screen):
			_settings_screen.queue_free()
			_settings_screen = null
		if is_instance_valid(_arsenal):
			_arsenal.close()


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
