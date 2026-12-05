extends Node
## Mounted only in the two worlds that use the cloud sky. Load 2K panels / 4K sky on demand.
const SKY_PATH := "res://assets/thirdparty/orion/clouds_%d.jpg"
const STATION_PATH := "res://assets/thirdparty/orion/station/%d/%s_%s.jpg"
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
	_apply_quality(GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES))


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_ULTRA_TEXTURES:
		_apply_quality(bool(value))


func _apply_quality(ultra: bool) -> void:
	var sky := world_environment.environment.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter(&"cloud_panorama", load(SKY_PATH % (4096 if ultra else 2048)))
	sky.set_shader_parameter(&"volume_clouds", ultra)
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

