class_name MouseModeBackend
extends RefCounted
## Ponte entre o `InputService` e o modo do mouse do motor.
##
## Existe para que os testes possam simular o comportamento do Android, em que
## um pedido de captura pode ser ignorado sem aviso (ver `docs/ENTRADA.md`).
## No jogo, usa `Input.mouse_mode` diretamente.


func get_mode() -> Input.MouseMode:
	return Input.mouse_mode


func set_mode(mode: Input.MouseMode) -> void:
	Input.mouse_mode = mode
