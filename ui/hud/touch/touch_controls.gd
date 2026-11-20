class_name TouchControls
extends Control
## Conjunto de controles na tela: analógico, área de olhar e botões.
##
## Aparece apenas quando `InputService` indica que os controles de toque
## estão ativos e o jogo não está pausado. Ao esconder, solta tudo para que
## nenhuma ação fique "presa".

@onready var _stick: VirtualStick = %MoveStick
@onready var _look_area: TouchLookArea = %LookArea
@onready var _buttons: Array[TouchButton] = [%JumpButton, %SprintButton, %CameraButton, %PauseButton]

var _is_paused: bool = false


func _ready() -> void:
	InputService.touch_controls_visibility_changed.connect(_on_visibility_requested)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	_refresh()


func _refresh() -> void:
	var should_show := InputService.are_touch_controls_shown() and not _is_paused
	if visible and not should_show:
		_release_all()
	visible = should_show


func _release_all() -> void:
	_stick.release()
	_look_area.release()
	for button: TouchButton in _buttons:
		button.release()


func _on_visibility_requested(_is_shown: bool) -> void:
	_refresh()


func _on_game_state_changed(_previous_state: int, new_state: int) -> void:
	_is_paused = new_state == GameState.Id.PAUSED
	_refresh()
