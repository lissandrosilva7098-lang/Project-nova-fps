class_name NovaButton
extends Button
## Botão padrão dos menus.
##
## Acrescenta ao `Button` o retorno sonoro de interface. Use este script em
## todo botão de menu para manter o comportamento uniforme.

## Som tocado ao pressionar (ids em `UiToneFactory`).
@export var sound_id: StringName = &"click"


func _ready() -> void:
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	AudioManager.play_ui(sound_id)
