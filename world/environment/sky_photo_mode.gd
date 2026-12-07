class_name SkyPhotoMode
extends RefCounted
## O panorama é selecionado e carregado sob demanda apenas no modo fotografia.

const PANORAMA_PATH := "res://assets/thirdparty/orion/clouds_4096.jpg"
const ALLSKY_EARTH_PATH := "res://assets/thirdparty/allsky/overcast_low_4096.webp"


static func apply(world_environment: WorldEnvironment, enabled: bool, preferred_path: String = "") -> void:
	if world_environment == null or world_environment.environment == null:
		return
	var sky := world_environment.environment.sky
	if sky == null or not sky.sky_material is ShaderMaterial:
		return
	var material := sky.sky_material as ShaderMaterial
	var texture: Texture2D
	if enabled:
		if not preferred_path.is_empty() and ResourceLoader.exists(preferred_path, "Texture2D"):
			texture = load(preferred_path) as Texture2D
		if texture == null and ResourceLoader.exists(PANORAMA_PATH, "Texture2D"):
			texture = load(PANORAMA_PATH) as Texture2D
	material.set_shader_parameter(&"photo_sky_panorama", texture)
	material.set_shader_parameter(&"static_photo_sky", texture != null)
