class_name GraphicsSettingsApplier
extends Node
## Aplica as configurações gráficas globais ao motor.
##
## Criado por `GameSettings` como nó filho. Cuida do que é global: viewport
## raiz (escala 3D, anti-aliasing, LOD), atlas de sombras e ritmo de quadros.
## O que pertence a uma cena (glow do ambiente, sombra do sol, distância da
## câmera) é ajustado por componentes da própria cena, que escutam
## `GameSettings.setting_changed` (ex.: `EnvironmentQualityAdapter`, `CameraRig`).

const GSR_PASS := preload("res://core/rendering/snapdragon_gsr_pass.gd")
const _FSR_SHARPNESS := 0.12
const ANDROID_3D_PIXEL_BUDGET := 1920.0 * 1080.0
## Atlas de sombras de luzes pontuais. A Arena Zênite não usa sombra em luzes
## pontuais (só no sol), então o atlas grande (até 4096x4096) só ocupava VRAM
## sem melhorar a imagem. Se um mundo futuro ligar sombras em luzes pontuais,
## aumente este valor ou torne-o parte do preset.
const POSITIONAL_ATLAS_SIZE := 1024


var _gsr: GSR_PASS


func _ready() -> void:
	_gsr = GSR_PASS.new()
	add_child(_gsr)
	GameSettings.setting_changed.connect(_on_setting_changed)
	get_tree().root.size_changed.connect(_apply_scaling)
	apply_all()


func apply_all() -> void:
	_apply_scaling()
	_apply_anti_aliasing()
	_apply_shadows()
	_apply_frame_pacing()
	_apply_mesh_lod()
	_apply_texture_sampling()
	_apply_ui_scale()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	match key:
		SettingKeys.GRAPHICS_RENDER_SCALE, SettingKeys.GRAPHICS_UPSCALER:
			_apply_scaling()
		SettingKeys.GRAPHICS_MSAA, SettingKeys.GRAPHICS_FXAA:
			_apply_anti_aliasing()
		SettingKeys.GRAPHICS_SHADOW_QUALITY:
			_apply_shadows()
		SettingKeys.GRAPHICS_FPS_LIMIT, SettingKeys.GRAPHICS_VSYNC:
			_apply_frame_pacing()
		SettingKeys.GRAPHICS_LOD_THRESHOLD:
			_apply_mesh_lod()
		SettingKeys.GRAPHICS_PRESET, SettingKeys.GRAPHICS_ULTRA_TEXTURES:
			_apply_texture_sampling()
		SettingKeys.GRAPHICS_UI_SCALE:
			_apply_ui_scale()


func _get_root_viewport() -> Viewport:
	return get_tree().root


## Resolução interna do 3D. A interface continua na resolução nativa.
func _apply_scaling() -> void:
	var viewport := _get_root_viewport()
	var render_scale := resolve_render_scale(GameSettings.get_float(SettingKeys.GRAPHICS_RENDER_SCALE),
		get_tree().root.size, OS.has_feature("android"))
	var requested_upscaler := GameSettings.get_string(SettingKeys.GRAPHICS_UPSCALER)
	var wants_fsr := requested_upscaler == "fsr1"
	if wants_fsr and render_scale < 1.0 and RenderCapabilities.supports_fsr1():
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		viewport.fsr_sharpness = _FSR_SHARPNESS
	else:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = render_scale
	if _gsr != null:
		_gsr.configure(requested_upscaler == "sgsr1", render_scale)


## A 4K Android desktop window can cost four times as much to shade as Full HD.
## Budget only the 3D render target; keep UI scale, texture levels and FPS independent.
static func resolve_render_scale(requested: float, window_pixels: Vector2i, is_android: bool) -> float:
	var pixels := float(window_pixels.x) * float(window_pixels.y)
	if not is_android or pixels <= ANDROID_3D_PIXEL_BUDGET:
		return requested
	return minf(requested, sqrt(ANDROID_3D_PIXEL_BUDGET / pixels))


func _apply_anti_aliasing() -> void:
	var viewport := _get_root_viewport()
	var msaa_level := GameSettings.get_int(SettingKeys.GRAPHICS_MSAA)
	if not RenderCapabilities.supports_msaa_3d():
		msaa_level = 0
	match msaa_level:
		2:
			viewport.msaa_3d = Viewport.MSAA_2X
		4:
			viewport.msaa_3d = Viewport.MSAA_4X
		_:
			viewport.msaa_3d = Viewport.MSAA_DISABLED
	if GameSettings.get_bool(SettingKeys.GRAPHICS_FXAA):
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	else:
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


## Tamanho dos atlas e filtro das sombras. Ligar/desligar a sombra de cada luz
## é responsabilidade da cena.
func _apply_shadows() -> void:
	var atlas_size := 2048
	var filter_quality := RenderingServer.SHADOW_QUALITY_SOFT_LOW
	match GameSettings.get_string(SettingKeys.GRAPHICS_SHADOW_QUALITY):
		"off", "low":
			atlas_size = 1024
			filter_quality = RenderingServer.SHADOW_QUALITY_HARD
		"high":
			atlas_size = 4096
			filter_quality = RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	RenderingServer.directional_shadow_atlas_set_size(atlas_size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(filter_quality)
	RenderingServer.positional_soft_shadow_filter_set_quality(filter_quality)
	_get_root_viewport().positional_shadow_atlas_size = POSITIONAL_ATLAS_SIZE


func _apply_frame_pacing() -> void:
	Engine.max_fps = GameSettings.get_int(SettingKeys.GRAPHICS_FPS_LIMIT)
	if GameSettings.get_bool(SettingKeys.GRAPHICS_VSYNC):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)


## Quanto maior o limiar, mais cedo as malhas trocam para LODs simples.
func _apply_mesh_lod() -> void:
	_get_root_viewport().mesh_lod_threshold = GameSettings.get_float(SettingKeys.GRAPHICS_LOD_THRESHOLD)


## Mantém superfícies oblíquas legíveis sem desativar mipmaps e provocar cintilação.
func _apply_texture_sampling() -> void:
	var viewport := _get_root_viewport()
	var ultra := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_4X
	if ultra:
		viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_8X if OS.has_feature("android") else Viewport.ANISOTROPY_16X
	viewport.texture_mipmap_bias = -0.12 if ultra else 0.0


## Tamanho da interface (monitor grande ou texto pequeno). Multiplica a escala
## automática do viewport lógico (1280x720).
func _apply_ui_scale() -> void:
	get_tree().root.content_scale_factor = GameSettings.get_float(SettingKeys.GRAPHICS_UI_SCALE)
