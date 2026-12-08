extends Node3D

const CENTRO := Vector3(0, 0.064, 0)
const NOMES := ["Frente", "Perfil", "Costas", "Perspectiva"]
var azimute := 0.0
var altura := 0.0

func _ready() -> void:
    for i in NOMES.size():
        var botao := Button.new()
        botao.text = NOMES[i]
        botao.custom_minimum_size = Vector2(96, 50)
        botao.pressed.connect(mostrar_vista.bind(i))
        $Interface/Vistas.add_child(botao)
    mostrar_vista(3)

func mostrar_vista(indice: int) -> void:
    azimute = deg_to_rad([0.0, 90.0, 180.0, 44.0][indice])
    altura = deg_to_rad([5.0, 0.0, 1.8, 10.0][indice])
    $Camera.projection = Camera3D.PROJECTION_PERSPECTIVE if indice == 3 else Camera3D.PROJECTION_ORTHOGONAL
    atualizar_camera()

func _unhandled_input(evento: InputEvent) -> void:
    var movimento := Vector2.ZERO
    if evento is InputEventScreenDrag:
        movimento = evento.relative
    elif evento is InputEventMouseMotion and evento.button_mask == MOUSE_BUTTON_MASK_LEFT and evento.device != InputEvent.DEVICE_ID_EMULATION:
        movimento = evento.relative
    if movimento != Vector2.ZERO:
        azimute -= movimento.x * 0.007
        altura = clampf(altura + movimento.y * 0.006, -1.2, 1.2)
        atualizar_camera()

func atualizar_camera() -> void:
    var radial := Vector3(-sin(azimute) * cos(altura), sin(altura), -cos(azimute) * cos(altura))
    $Camera.position = CENTRO + radial * 0.66
    $Camera.look_at(CENTRO)
