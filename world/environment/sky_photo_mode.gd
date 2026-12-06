class_name SkyPhotoMode
extends RefCounted
## A imagem 360º de Órion já faz parte do jogo. A mesma importação de 4K é
## compartilhada; não incluímos nem carregamos uma segunda cópia.

const PANORAMA_PATH := "res://assets/thirdparty/orion/clouds_4096.jpg"


static func apply(world_environment: WorldEnvironment, enabled: bool) -> void:
	if world_environment == null or world_environment.environment == null:
		return
	var sky := world_environment.environment.sky
	if sky == null or not sky.sky_material is ShaderMaterial:
		return
	var material := sky.sky_material as ShaderMaterial
	material.set_shader_parameter(&"photo_sky_panorama", load(PANORAMA_PATH) if enabled else null)
	material.set_shader_parameter(&"static_photo_sky", enabled)
