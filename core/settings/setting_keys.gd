class_name SettingKeys
extends RefCounted
## Chaves das configurações do jogo, no formato "seção/nome".
##
## Use sempre estas constantes ao ler ou gravar em `GameSettings`. As
## configurações em si (tipo, padrão, limites, rótulo) são declaradas em
## `SettingsSchema`.

# --- Gráficos ---
const GRAPHICS_ULTRA_TEXTURES := &"graphics/ultra_textures"
const GRAPHICS_SKY_PHOTO := &"graphics/sky_photo"
const GRAPHICS_PLANET_VIBRANCE := &"graphics/planet_vibrance"
const GRAPHICS_PRESET := &"graphics/quality_preset"
const GRAPHICS_RENDER_SCALE := &"graphics/render_scale"
const GRAPHICS_UPSCALER := &"graphics/upscaler"
const GRAPHICS_MSAA := &"graphics/msaa"
const GRAPHICS_FXAA := &"graphics/fxaa"
const GRAPHICS_SHADOW_QUALITY := &"graphics/shadow_quality"
const GRAPHICS_GLOW := &"graphics/glow"
const GRAPHICS_FPS_LIMIT := &"graphics/fps_limit"
const GRAPHICS_VSYNC := &"graphics/vsync"
const GRAPHICS_LOD_THRESHOLD := &"graphics/mesh_lod_threshold"
const GRAPHICS_DRAW_DISTANCE := &"graphics/draw_distance"
const GRAPHICS_UI_SCALE := &"graphics/ui_scale"
const GRAPHICS_HUD_MARGIN := &"graphics/hud_margin"

# --- Interface ---
const INTERFACE_ICON_ACCENT := &"interface/icon_accent"

# --- Áudio ---
const AUDIO_MASTER_VOLUME := &"audio/master_volume"
const AUDIO_MUSIC_VOLUME := &"audio/music_volume"
const AUDIO_SFX_VOLUME := &"audio/sfx_volume"
const AUDIO_VOICE_VOLUME := &"audio/voice_volume"
const AUDIO_UI_VOLUME := &"audio/ui_volume"

# --- Controles ---
const CONTROLS_TOUCH_SENSITIVITY := &"controls/touch_look_sensitivity"
const CONTROLS_MOUSE_SENSITIVITY := &"controls/mouse_look_sensitivity"
const CONTROLS_GAMEPAD_SENSITIVITY := &"controls/gamepad_look_sensitivity"
const CONTROLS_INVERT_Y := &"controls/invert_y"
const CONTROLS_GAMEPAD_DEADZONE := &"controls/gamepad_deadzone"
const CONTROLS_VIBRATION := &"controls/vibration"
const CONTROLS_FIRE_AIM := &"controls/fire_aim"
const CONTROLS_AUTO_FIRE := &"controls/auto_fire"
const CONTROLS_AIM_MODE := &"controls/aim_mode"
const CONTROLS_GAMEPAD_LAYOUT := &"controls/gamepad_layout"
const CONTROLS_HUD_LAYOUT := &"controls/touch_hud_layout"
const CONTROLS_TOUCH_MODE := &"controls/touch_controls_mode"
const CONTROLS_TOUCH_OPACITY := &"controls/touch_controls_opacity"
const CONTROLS_TOUCH_SCALE := &"controls/touch_controls_scale"
## Fase 3 (HUD mobile): escala por grupo (lado do movimento e cluster de combate),
## multiplicada pela escala geral, e o botão de tiro secundário à esquerda.
const CONTROLS_TOUCH_SCALE_MOVE := &"controls/touch_scale_move"
const CONTROLS_TOUCH_SCALE_COMBAT := &"controls/touch_scale_combat"
const CONTROLS_TOUCH_SHOW_STICK := &"controls/show_virtual_stick"
const CONTROLS_TOUCH_LEFT_FIRE := &"controls/touch_left_fire"

# --- Câmera ---
const CAMERA_PERSPECTIVE := &"camera/perspective"
const CAMERA_FOV := &"camera/field_of_view"
const CAMERA_TP_DISTANCE := &"camera/third_person_distance"

# --- Depuração ---
const DEBUG_PERFORMANCE_OVERLAY := &"debug/performance_overlay"
const DEBUG_INPUT_DIAGNOSTICS := &"debug/input_diagnostics"
