extends Node
## Renders just the 3D world to a reduced target, then resolves it under the native UI.
## The live gameplay camera stays on the root for input, interaction and audio.
const SHADER := preload("res://core/rendering/snapdragon_gsr.gdshader")

var _window: Window
var _source: SubViewport
var _mirror: Camera3D
var _plate: ColorRect
var _layer: CanvasLayer
var _scale := 1.0
var _allowed := false
var _active := false
var _prior_disabled := false
var _preparing := false
var _primed := false


func _ready() -> void:
	_window = get_tree().root
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.frame_pre_draw.connect(_sync_camera_late)
	RenderingServer.frame_post_draw.connect(_on_frame_drawn)
	set_process(false)


func configure(enabled: bool, render_scale: float) -> void:
	# Native resolution skips offscreen rendering and the upscaler entirely.
	_allowed = enabled and render_scale < 0.999 and DisplayServer.get_name() != "headless"
	_scale = render_scale
	set_process(_allowed)
	if not _allowed:
		_suspend()


static func target_size(window_pixels: Vector2i, scale: float) -> Vector2i:
	return Vector2i(maxi(2, roundi(window_pixels.x * scale)), maxi(2, roundi(window_pixels.y * scale)))


func _process(_dt: float) -> void:
	if not _allowed or not is_instance_valid(_window.get_camera_3d()) or _window.size.x < 8 or _window.size.y < 8:
		_suspend()
		return
	if _source == null:
		_make_target()
	var size := target_size(_window.size, _scale)
	if _source.size != size or _source.world_3d != _window.find_world_3d():
		_source.size = size
		_source.world_3d = _window.find_world_3d()
		_suspend()
	_copy_viewport_settings()
	if not _active:
		# One new source frame before the native camera output is hidden.
		_source.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_preparing = true
		if _primed:
			_prior_disabled = _window.disable_3d
			if not _prior_disabled:
				_window.disable_3d = true
				_plate.show()
				_active = true


func _make_target() -> void:
	_source = SubViewport.new()
	_source.world_2d = World2D.new()
	_source.name = "GSRSource"
	_source.gui_disable_input = true
	_source.handle_input_locally = false
	_source.audio_listener_enable_3d = false
	_source.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_source)
	_mirror = Camera3D.new()
	_mirror.name = "GSRViewCamera"
	_mirror.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_source.add_child(_mirror)
	_mirror.make_current()

	_layer = CanvasLayer.new()
	_layer.name = "GSROutput"
	# All game HUD, setup screens and title UI draw at 0 or above.
	_layer.layer = -1
	add_child(_layer)
	_plate = ColorRect.new()
	_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var resolve := ShaderMaterial.new()
	resolve.shader = SHADER
	resolve.set_shader_parameter(&"scene_frame", _source.get_texture())
	_plate.material = resolve
	_plate.hide()
	_layer.add_child(_plate)


func _copy_viewport_settings() -> void:
	for setting: StringName in [&"msaa_3d", &"screen_space_aa", &"mesh_lod_threshold",
		&"positional_shadow_atlas_size", &"anisotropic_filtering_level",
		&"texture_mipmap_bias", &"use_hdr_2d", &"use_occlusion_culling"]:
		var source_value: Variant = _window.get(setting)
		if _source.get(setting) != source_value:
			_source.set(setting, source_value)


func _sync_camera_late() -> void:
	if not _allowed or not is_instance_valid(_mirror):
		return
	var original := _window.get_camera_3d()
	if not is_instance_valid(original):
		return
	_mirror.global_transform = original.get_global_transform_interpolated()
	_mirror.projection = original.projection
	_mirror.keep_aspect = original.keep_aspect
	_mirror.fov = original.fov
	_mirror.size = original.size
	_mirror.near = original.near
	_mirror.far = original.far
	_mirror.h_offset = original.h_offset
	_mirror.v_offset = original.v_offset
	_mirror.frustum_offset = original.frustum_offset
	_mirror.cull_mask = original.cull_mask
	_mirror.environment = original.environment
	_mirror.attributes = original.attributes


func _on_frame_drawn() -> void:
	if _preparing and _allowed:
		_primed = true


func _suspend() -> void:
	if _active and is_instance_valid(_window):
		_window.disable_3d = _prior_disabled
	_active = false
	_preparing = false
	_primed = false
	if is_instance_valid(_plate):
		_plate.hide()
	if is_instance_valid(_source):
		_source.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _exit_tree() -> void:
	_suspend()
