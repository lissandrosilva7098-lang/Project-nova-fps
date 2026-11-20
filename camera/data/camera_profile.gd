class_name CameraProfile
extends GameDefinition
## Perfil de câmera orientado a dados.
##
## Descreve onde a câmera fica em relação ao personagem para uma perspectiva.
## O `CameraRig` carrega um perfil por perspectiva; criar uma perspectiva nova
## (ex.: ombro, mira) é criar outro `.tres` em
## `res://resources/definitions/camera_profiles/`.

const CATEGORY := &"camera_profile"

## Valor de `SettingKeys.CAMERA_PERSPECTIVE` que usa este perfil.
@export var perspective_key: StringName = &"third_person"
## Posição do pivô de rotação em relação ao personagem (metros).
@export var pivot_offset: Vector3 = Vector3(0.0, 1.6, 0.0)
## Distância do pivô até a câmera (0 = primeira pessoa).
@export_range(0.0, 8.0, 0.1) var arm_length: float = 0.0
## Limites de inclinação vertical, em graus (negativo = olhar para baixo).
@export_range(-89.0, 0.0, 1.0) var pitch_min_degrees: float = -80.0
@export_range(0.0, 89.0, 1.0) var pitch_max_degrees: float = 80.0
## Velocidade da transição entre perfis (maior = mais rápido).
@export_range(1.0, 30.0, 0.5) var transition_speed: float = 10.0
## Verdadeiro quando o corpo do personagem deve ficar visível.
@export var shows_body: bool = true
## Verdadeiro quando `SettingKeys.CAMERA_TP_DISTANCE` substitui `arm_length`.
@export var uses_distance_setting: bool = false
## Posição do ponto de encaixe de armas/itens, relativa ao pivô da câmera
## (-Z = para onde o jogador olha). Muda por perspectiva para que a arma
## apareça bem tanto em primeira quanto em terceira pessoa.
@export var view_socket_offset: Vector3 = Vector3(0.2, -0.2, -0.5)


func get_category() -> StringName:
	return CATEGORY


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if perspective_key == &"":
		problems.append("perspective_key vazio")
	if pitch_min_degrees >= pitch_max_degrees:
		problems.append("limites de inclinação inválidos")
	return problems
