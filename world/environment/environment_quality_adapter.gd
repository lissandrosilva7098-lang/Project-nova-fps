class_name EnvironmentQualityAdapter
extends Node
## Ajusta a iluminação e o ambiente de UMA cena às configurações gráficas.
##
## Os ajustes globais (escala, MSAA, atlas de sombras, LOD, FPS) ficam em
## `GraphicsSettingsApplier`. Este nó cuida do que pertence à cena: ligar e
## desligar a sombra da luz direcional, a distância das sombras, o brilho
## (glow) do ambiente e a distância de desenho da câmera ativa.
## Adicione-o a qualquer mundo, apontando para a luz e o ambiente dele.

const _SHADOW_SETTINGS := {
	"low": {"mode": DirectionalLight3D.SHADOW_ORTHOGONAL, "distance": 40.0},
	"medium": {"mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "distance": 70.0},
	"high": {"mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "distance": 110.0},
}

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment

const _WATCHED_KEYS: Array[StringName] = [
	SettingKeys.GRAPHICS_SHADOW_QUALITY,
	SettingKeys.GRAPHICS_GLOW,
	SettingKeys.GRAPHICS_DRAW_DISTANCE,
]


func _ready() -> void:
	GameSettings.setting_changed.connect(_on_setting_changed)
	EventBus.player_spawned.connect(_on_player_spawned)
	apply_all()


func apply_all() -> void:
	_apply_shadows()
	_apply_glow()
	_apply_draw_distance()


func _apply_shadows() -> void:
	if sun == null:
		return
	var quality := GameSettings.get_string(SettingKeys.GRAPHICS_SHADOW_QUALITY)
	sun.shadow_enabled = quality != "off"
	if _SHADOW_SETTINGS.has(quality):
		var settings: Dictionary = _SHADOW_SETTINGS[quality]
		sun.directional_shadow_mode = settings["mode"]
		sun.directional_shadow_max_distance = settings["distance"]


func _apply_glow() -> void:
	if world_environment == null or world_environment.environment == null:
		return
	world_environment.environment.glow_enabled = GameSettings.get_bool(SettingKeys.GRAPHICS_GLOW)


func _apply_draw_distance() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		camera.far = GameSettings.get_float(SettingKeys.GRAPHICS_DRAW_DISTANCE)


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if _WATCHED_KEYS.has(key):
		apply_all()


## A câmera do jogador só existe depois que o jogador surge.
func _on_player_spawned(_player: Node3D) -> void:
	_apply_draw_distance()
