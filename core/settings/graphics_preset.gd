class_name GraphicsPreset
extends GameDefinition
## Preset de qualidade gráfica (definição orientada a dados).
##
## Cada preset é um `.tres` em `res://resources/definitions/graphics_presets/`.
## Aplicar um preset apenas preenche as configurações gráficas individuais de
## `GameSettings`; o jogador pode ajustar qualquer uma depois (o preset passa a
## ser "Personalizado").

const CATEGORY := &"graphics_preset"

## Posição na lista do menu (menor primeiro).
@export var sort_order: int = 0
@export_range(0.5, 1.0, 0.05) var render_scale: float = 0.85
@export_enum("bilinear", "fsr1") var upscaler: String = "bilinear"
@export_enum("Desligado:0", "2x:2", "4x:4") var msaa: int = 0
@export var fxaa: bool = false
@export_enum("off", "low", "medium", "high") var shadow_quality: String = "medium"
@export var glow: bool = true
@export var ultra_textures: bool = false
@export_enum("30:30", "45:45", "60:60", "90:90", "120:120", "Ilimitado:0") var fps_limit: int = 60
@export_range(0.5, 4.0, 0.25) var mesh_lod_threshold: float = 1.0
@export_range(100.0, 1000.0, 50.0) var draw_distance: float = 300.0


func get_category() -> StringName:
	return CATEGORY


## Converte o preset em pares chave -> valor de `GameSettings`.
func to_settings() -> Dictionary:
	return {
		SettingKeys.GRAPHICS_RENDER_SCALE: render_scale,
		SettingKeys.GRAPHICS_UPSCALER: upscaler,
		SettingKeys.GRAPHICS_MSAA: msaa,
		SettingKeys.GRAPHICS_FXAA: fxaa,
		SettingKeys.GRAPHICS_SHADOW_QUALITY: shadow_quality,
		SettingKeys.GRAPHICS_ULTRA_TEXTURES: ultra_textures,
		SettingKeys.GRAPHICS_GLOW: glow,
		SettingKeys.GRAPHICS_FPS_LIMIT: fps_limit,
		SettingKeys.GRAPHICS_LOD_THRESHOLD: mesh_lod_threshold,
		SettingKeys.GRAPHICS_DRAW_DISTANCE: draw_distance,
	}


## Chaves de `GameSettings` controladas por um preset. Alterar qualquer uma
## delas manualmente transforma o preset ativo em "Personalizado".
static func get_managed_keys() -> Array[StringName]:
	var keys: Array[StringName] = [
		SettingKeys.GRAPHICS_RENDER_SCALE,
		SettingKeys.GRAPHICS_UPSCALER,
		SettingKeys.GRAPHICS_MSAA,
		SettingKeys.GRAPHICS_FXAA,
		SettingKeys.GRAPHICS_SHADOW_QUALITY,
		SettingKeys.GRAPHICS_ULTRA_TEXTURES,
		SettingKeys.GRAPHICS_GLOW,
		SettingKeys.GRAPHICS_FPS_LIMIT,
		SettingKeys.GRAPHICS_LOD_THRESHOLD,
		SettingKeys.GRAPHICS_DRAW_DISTANCE,
	]
	return keys
