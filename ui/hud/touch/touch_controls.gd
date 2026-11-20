class_name TouchControls
extends Control
## Conjunto de controles na tela: analógico, área de olhar e botões.
##
## Aparece apenas quando `InputService` indica que os controles de toque
## estão ativos e o jogo não está pausado. Ao esconder, solta tudo para que
## nenhuma ação fique "presa".
##
## Aparência: opacidade e tamanho vêm das configurações. Posição e tamanho de
## cada elemento podem ser personalizados com `apply_layout()`; o formato do
## dicionário já é o que uma futura tela de edição de layout irá gravar.

## Elementos que a personalização pode mexer (analógico e botões).
const ELEMENT_MOVE_STICK := &"move_stick"
const ELEMENT_FIRE := &"fire"
const ELEMENT_JUMP := &"jump"
const ELEMENT_RELOAD := &"reload"
const ELEMENT_SPRINT := &"sprint"
const ELEMENT_CAMERA := &"camera"
const ELEMENT_PAUSE := &"pause"

## Chaves do dicionário de cada elemento em `apply_layout()`.
const LAYOUT_OFFSET := "offset"
const LAYOUT_SCALE := "scale"

var _is_paused: bool = false
var _elements: Dictionary = {}
## Margens originais de cada elemento: id -> Vector4(left, top, right, bottom).
var _default_margins: Dictionary = {}
var _layout: Dictionary = {}

@onready var _stick: VirtualStick = %MoveStick
@onready var _look_area: TouchLookArea = %LookArea
@onready var _buttons_root: Control = %Layout
@onready var _buttons: Array[TouchButton] = [
	%JumpButton, %SprintButton, %CameraButton, %PauseButton, %FireButton, %ReloadButton]


func _ready() -> void:
	_register_elements()
	InputService.touch_controls_visibility_changed.connect(_on_visibility_requested)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	GameSettings.setting_changed.connect(_on_setting_changed)
	_apply_appearance()
	_refresh()


func _notification(what: int) -> void:
	# Perder o foco ou ir para segundo plano pode "engolir" o fim do toque:
	# solta tudo para nenhuma ação ficar presa.
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()


## Solta o analógico, a área de olhar e todos os botões.
func release_all() -> void:
	_stick.release()
	_look_area.release()
	for button: TouchButton in _buttons:
		button.release()


## Elementos personalizáveis, por id.
func get_elements() -> Dictionary:
	return _elements


## Aplica uma personalização: `{ id: { "offset": Vector2, "scale": float } }`.
## Elementos ausentes voltam ao padrão. O deslocamento é em pixels do
## viewport lógico (1280x720), relativo à posição padrão.
func apply_layout(layout: Dictionary) -> void:
	_layout = layout.duplicate(true)
	_apply_appearance()


func _register_elements() -> void:
	_elements = {
		ELEMENT_MOVE_STICK: _stick,
		ELEMENT_FIRE: %FireButton,
		ELEMENT_JUMP: %JumpButton,
		ELEMENT_RELOAD: %ReloadButton,
		ELEMENT_SPRINT: %SprintButton,
		ELEMENT_CAMERA: %CameraButton,
		ELEMENT_PAUSE: %PauseButton,
	}
	for id: StringName in _elements:
		var control: Control = _elements[id]
		_default_margins[id] = Vector4(control.offset_left, control.offset_top, control.offset_right, control.offset_bottom)


func _apply_appearance() -> void:
	_buttons_root.modulate.a = GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_OPACITY)
	var global_scale := GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_SCALE)
	for id: StringName in _elements:
		var control: Control = _elements[id]
		var margins: Vector4 = _default_margins[id]
		var entry: Dictionary = _layout.get(id, {})
		var offset: Vector2 = entry.get(LAYOUT_OFFSET, Vector2.ZERO)
		control.offset_left = margins.x + offset.x
		control.offset_right = margins.z + offset.x
		control.offset_top = margins.y + offset.y
		control.offset_bottom = margins.w + offset.y
		control.pivot_offset = control.size * 0.5
		control.scale = Vector2.ONE * global_scale * float(entry.get(LAYOUT_SCALE, 1.0))


func _refresh() -> void:
	var should_show := InputService.are_touch_controls_shown() and not _is_paused
	if visible and not should_show:
		release_all()
	visible = should_show


func _on_visibility_requested(_is_shown: bool) -> void:
	_refresh()


func _on_game_state_changed(_previous_state: int, new_state: int) -> void:
	_is_paused = new_state == GameState.Id.PAUSED
	_refresh()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.CONTROLS_TOUCH_OPACITY or key == SettingKeys.CONTROLS_TOUCH_SCALE:
		_apply_appearance()
