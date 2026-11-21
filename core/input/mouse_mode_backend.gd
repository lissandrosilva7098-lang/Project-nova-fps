class_name MouseModeBackend
extends RefCounted
## Ponte entre o `InputService` e o modo do mouse do motor.
##
## Existe para que os testes possam simular o comportamento do Android, em que
## um pedido de captura pode ser ignorado sem aviso (ver `docs/ENTRADA.md`).
## No jogo, usa `Input.mouse_mode` diretamente.
##
## Cursor escondido (Fase 02.3): no Android, o modo CAPTURADO do Godot pede a
## captura do ponteiro mas NÃO troca o ícone do cursor (só o modo ESCONDIDO faz
## isso, e o motor não combina os dois). Quando o sistema não concede a captura
## — ou entre um pedido e outro — o ponteiro do sistema aparece a cada movimento
## do mouse. Por isso, durante o gameplay, o ícone do cursor passa a ser uma
## imagem transparente: mesmo sem captura, nada aparece na tela. Nos menus, o
## cursor normal volta.

const HIDDEN_CURSOR_PATH := "user://nova_cursor_transparente.png"
const HIDDEN_CURSOR_SIZE := 16
## Formas de cursor que a interface pode pedir durante o gameplay.
const HIDDEN_SHAPES: Array[Input.CursorShape] = [
	Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_IBEAM, Input.CURSOR_CROSS,
	Input.CURSOR_MOVE, Input.CURSOR_DRAG,
]

static var _hidden_texture: ImageTexture = null

var _cursor_hidden: bool = false


func get_mode() -> Input.MouseMode:
	return Input.mouse_mode


func set_mode(mode: Input.MouseMode) -> void:
	Input.mouse_mode = mode


## Troca o ícone do cursor por um transparente (gameplay) ou volta ao normal (menus).
func set_cursor_hidden(hidden: bool) -> void:
	if hidden == _cursor_hidden:
		return
	_cursor_hidden = hidden
	_apply_cursor_hidden(hidden)


func is_cursor_hidden() -> bool:
	return _cursor_hidden


func _apply_cursor_hidden(hidden: bool) -> void:
	var texture: Texture2D = get_hidden_cursor_texture() if hidden else null
	for shape: Input.CursorShape in HIDDEN_SHAPES:
		Input.set_custom_mouse_cursor(texture, shape, Vector2.ZERO)


## Imagem totalmente transparente usada como cursor. No Android o motor entrega
## o CAMINHO do arquivo ao sistema, então a imagem é gravada em `user://`.
static func get_hidden_cursor_texture() -> ImageTexture:
	if _hidden_texture != null:
		return _hidden_texture
	var image := Image.create_empty(HIDDEN_CURSOR_SIZE, HIDDEN_CURSOR_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	image.save_png(HIDDEN_CURSOR_PATH)
	_hidden_texture = ImageTexture.create_from_image(image)
	_hidden_texture.take_over_path(HIDDEN_CURSOR_PATH)
	return _hidden_texture
