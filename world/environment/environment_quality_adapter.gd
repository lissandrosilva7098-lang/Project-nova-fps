class_name EnvironmentQualityAdapter
extends Node
## Ajusta a iluminação e o ambiente de UMA cena às configurações gráficas.
##
## Os ajustes globais (escala, MSAA, atlas de sombras, LOD, FPS) ficam em
## `GraphicsSettingsApplier`. Este nó cuida do que pertence à cena: ligar e
## desligar a sombra da luz direcional, a distância das sombras, o brilho
## (glow) do ambiente, a distância de desenho da câmera ativa e as luzes extras
## que só os presets altos pagam (`high_quality_lights`).
## Adicione-o a qualquer mundo, apontando para a luz e o ambiente dele.

## Fase 02.4: até aqui este adaptador não agia na arena (a cena não declarava `node_paths`,
## então `sun`/`world_environment` ficavam nulos) e valia o que a cena fixava: 2 divisões
## até 50 m. Com ele ativo, "high" com 4 divisões/110 m custaria ~30% mais primitivas no
## preset que o RedMagic usa; por isso "high" fica em 2 divisões e só ganha alcance.
const _SHADOW_SETTINGS := {
	"low": {"mode": DirectionalLight3D.SHADOW_ORTHOGONAL, "distance": 40.0},
	"medium": {"mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "distance": 50.0},
	"high": {"mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "distance": 60.0},
}

## Nível de iluminação da cena, derivado do preset gráfico.
enum LightingTier { LOW, MEDIUM, HIGH }

## Preset -> nível. "custom" (ajuste manual) usa a qualidade de sombra como guia.
const _TIER_BY_PRESET := {
	"low": LightingTier.LOW,
	"medium": LightingTier.MEDIUM,
	"high": LightingTier.HIGH,
	"ultra": LightingTier.HIGH,
}
const _TIER_BY_SHADOW_QUALITY := {
	"off": LightingTier.LOW,
	"low": LightingTier.MEDIUM,
	"medium": LightingTier.HIGH,
	"high": LightingTier.HIGH,
}

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var supports_photo_sky := false
@export var allsky_ultra_photo := false
## Raiz das luzes de preenchimento extras (sem sombra). Ficam visíveis só no nível HIGH.
@export var high_quality_lights: Node3D

const _WATCHED_KEYS: Array[StringName] = [
	SettingKeys.GRAPHICS_PRESET,
	SettingKeys.GRAPHICS_SHADOW_QUALITY,
	SettingKeys.GRAPHICS_GLOW,
	SettingKeys.GRAPHICS_DRAW_DISTANCE,
]


func _ready() -> void:
	GameSettings.setting_changed.connect(_on_setting_changed)
	EventBus.player_spawned.connect(_on_player_spawned)
	apply_all()
	if supports_photo_sky:
		_refresh_photo_sky()


func apply_all() -> void:
	_apply_shadows()
	_apply_glow()
	_apply_draw_distance()
	_apply_extra_lights()


## Nível de iluminação para um preset (e a qualidade de sombra, usada quando o preset é "custom").
static func lighting_tier_for(preset_id: String, shadow_quality: String) -> LightingTier:
	if _TIER_BY_PRESET.has(preset_id):
		return _TIER_BY_PRESET[preset_id]
	return _TIER_BY_SHADOW_QUALITY.get(shadow_quality, LightingTier.MEDIUM)


func get_lighting_tier() -> LightingTier:
	return lighting_tier_for(GameSettings.get_string(SettingKeys.GRAPHICS_PRESET),
		GameSettings.get_string(SettingKeys.GRAPHICS_SHADOW_QUALITY))


func _apply_extra_lights() -> void:
	if high_quality_lights == null:
		return
	high_quality_lights.visible = get_lighting_tier() == LightingTier.HIGH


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
	if supports_photo_sky and (key == SettingKeys.GRAPHICS_SKY_PHOTO
			or (allsky_ultra_photo and key in [SettingKeys.GRAPHICS_PRESET, SettingKeys.GRAPHICS_ULTRA_TEXTURES])):
		_refresh_photo_sky()


func _refresh_photo_sky() -> void:
	var use_allsky := allsky_ultra_photo and (GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
		or GameSettings.get_string(SettingKeys.GRAPHICS_PRESET) == "ultra")
	SkyPhotoMode.apply(world_environment, GameSettings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO),
		SkyPhotoMode.ALLSKY_EARTH_PATH if use_allsky else "")


## A câmera do jogador só existe depois que o jogador surge.
func _on_player_spawned(_player: Node3D) -> void:
	_apply_draw_distance()
