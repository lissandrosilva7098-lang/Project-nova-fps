extends Node
## Mounted only in the two worlds that use the cloud sky. Load 2K panels / 4K sky on demand.
const SKY_PATH := "res://assets/thirdparty/orion/clouds_%d.jpg"
const STATION_PATH := "res://assets/thirdparty/orion/station/%d/%s_%s.jpg"
const STATION_TEXTURE_FAMILIES := ["wall", "deck"]
const STATION_TEXTURE_CHANNELS := ["color", "normal", "orm"]
const HUB_MATERIALS := {
	"hub_facade_metal": "wall",
	"hub_painted_metal": "deck",
	"hub_wet_floor": "deck",
}

@export var station_surfaces := false
@export var world_environment: WorldEnvironment


func _ready() -> void:
	if station_surfaces:
		var sky := world_environment.environment.sky.sky_material as ShaderMaterial
		sky.set_shader_parameter(&"natural_horizon", preload("res://assets/thirdparty/orion/horizon/orion_terra_observatorio.jpg"))
	GameSettings.setting_changed.connect(_on_setting_changed)
	var ultra := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	var photo := GameSettings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO)
	if (ultra or photo) and OS.has_feature("android") and not _station_quality_is_resident(ultra, photo):
		# Enter a stable 3D frame before decoding and uploading the optional
		# high-resolution surfaces into an Android display that has just opened.
		_apply_quality(false)
		_finish_android_startup.call_deferred()
	else:
		_apply_quality(ultra)
		_apply_photo_sky(photo, ultra)


## Os mesmos arquivos usados pelo aplicador de qualidade, sem carregar ambas as resoluções.
static func station_texture_paths(ultra: bool, photo: bool) -> PackedStringArray:
	var paths := PackedStringArray([SKY_PATH % (4096 if ultra else 2048)])
	var size := 2048 if ultra else 1024
	for family: String in STATION_TEXTURE_FAMILIES:
		for channel: String in STATION_TEXTURE_CHANNELS:
			paths.append(STATION_PATH % [size, family, channel])
	if photo and not paths.has(SkyPhotoMode.PANORAMA_PATH):
		paths.append(SkyPhotoMode.PANORAMA_PATH)
	return paths


func _station_quality_is_resident(ultra: bool, photo: bool) -> bool:
	if not station_surfaces:
		return false
	for path: String in station_texture_paths(ultra, photo):
		if not ResourceLoader.has_cached(path):
			return false
	return true


func _finish_android_startup() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var ultra := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	if ultra:
		_apply_quality(true)
	_apply_photo_sky(GameSettings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO), ultra)


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_ULTRA_TEXTURES:
		_apply_quality(bool(value))
	elif key == SettingKeys.GRAPHICS_SKY_PHOTO:
		_apply_photo_sky(bool(value), GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES))


func _apply_photo_sky(enabled: bool, ultra: bool) -> void:
	SkyPhotoMode.apply(world_environment, enabled)
	var sky := world_environment.environment.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter(&"volume_clouds", not enabled and uses_volume_clouds(ultra, OS.has_feature("android")))


func _apply_quality(ultra: bool) -> void:
	var sky := world_environment.environment.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter(&"cloud_panorama", load(SKY_PATH % (4096 if ultra else 2048)))
	sky.set_shader_parameter(&"volume_clouds", not GameSettings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO) and uses_volume_clouds(ultra, OS.has_feature("android")))
	if not station_surfaces:
		return
	var size := 2048 if ultra else 1024
	for name_key: String in HUB_MATERIALS:
		var mat := load("res://world/hub/materials/%s.tres" % name_key) as Material
		var family: String = HUB_MATERIALS[name_key]
		var albedo := load(STATION_PATH % [size, family, "color"]) as Texture2D
		var normal := load(STATION_PATH % [size, family, "normal"]) as Texture2D
		var orm := load(STATION_PATH % [size, family, "orm"]) as Texture2D
		if mat is ShaderMaterial:
			var wet := mat as ShaderMaterial
			wet.set_shader_parameter(&"albedo_texture", albedo)
			wet.set_shader_parameter(&"normal_texture", normal)
			wet.set_shader_parameter(&"orm_texture", orm)
		else:
			var pbr := mat as StandardMaterial3D
			pbr.albedo_texture = albedo
			pbr.normal_texture = normal
			pbr.ao_texture = orm
			pbr.metallic_texture = orm
			pbr.roughness_texture = orm



## The 4K sky photograph is independent from an extra eight per-pixel cloud samples.
## Android keeps the sharp panorama and PBR surfaces without the ray-marched layer.
static func uses_volume_clouds(ultra: bool, is_android: bool) -> bool:
	return ultra and not is_android
