extends TestCase

const EARTH := "res://world/earth/earth_frontier.tscn"
const ORION := "res://world/hub/hub_orion.tscn"
const ZENITH := "res://world/missions/assault_zenith_core.tscn"


func _attach_environment(path: String, env_path: NodePath, adapter_path: NodePath) -> Dictionary:
	# Keep the actual authored sky and configuration node, without starting
	# gameplay, spawning enemies or opening a save just to compare shaders.
	var scene := load(path) as PackedScene
	var world := scene.instantiate()
	var env := world.get_node(env_path) as WorldEnvironment
	var adapter := world.get_node(adapter_path)
	world.remove_child(adapter)
	world.remove_child(env)
	world.free()
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(128, 72)
	viewport.add_child(env)
	viewport.add_child(adapter)
	add_node(viewport)
	return {"environment": env.environment, "viewport": viewport}


func test_photo_option_is_persistent_and_independent_of_graphics_presets() -> void:
	var settings := tree.root.get_node(^"GameSettings")
	var existing: bool = settings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO)
	var spec: SettingSpec = settings.get_spec(SettingKeys.GRAPHICS_SKY_PHOTO)
	check_eq(spec.default_value, false, "usar foto é opcional")
	check_eq(spec.get_section(), &"graphics", "opção fica na seção Gráficos")
	check(not GraphicsPreset.get_managed_keys().has(SettingKeys.GRAPHICS_SKY_PHOTO), "preset não redefine a preferência")
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, true)
	settings.save_now()
	var saved := ConfigFile.new()
	check_eq(saved.load("user://settings.cfg"), OK, "preferência gravada")
	check_eq(saved.get_value("graphics", "sky_photo", false), true, "foto reabre ativa")
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, existing)
	settings.save_now()


func test_orion_and_zenith_disable_expensive_clouds_without_replacing_terrain_or_lighting() -> void:
	var settings := tree.root.get_node(^"GameSettings")
	var before: bool = settings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO)
	var before_ultra: bool = settings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, false)
	settings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, true)
	for path in [ORION, ZENITH]:
		var scene := _attach_environment(path, ^"WorldEnvironment", ^"SurfaceQuality")
		var env := scene["environment"] as Environment
		var sky := env.sky.sky_material as ShaderMaterial
		var original_ambient := env.ambient_light_color
		var original_horizon := sky.get_shader_parameter(&"natural_horizon") as Texture2D
		check_eq(sky.get_shader_parameter(&"volume_clouds"), not OS.has_feature("android"), "Ultra mantém política anterior com opção desligada")
		settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, true)
		check_eq(sky.get_shader_parameter(&"static_photo_sky"), true, "muda o ramo real do material")
		check_eq(sky.get_shader_parameter(&"volume_clouds"), false, "sem nuvens volumétricas")
		if path == ORION:
			check(original_horizon != null and original_horizon == sky.get_shader_parameter(&"natural_horizon"), "panorama sob Órion preservado")
		check_eq(env.ambient_light_color, original_ambient, "luz ambiente mantida")
		settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, false)
		check_eq(sky.get_shader_parameter(&"static_photo_sky"), false, "reativa céu original ao vivo")
		check_eq(sky.get_shader_parameter(&"volume_clouds"), not OS.has_feature("android"), "restaura política Ultra")
		(scene["viewport"] as Node).queue_free()
		await wait_frames(2)
	settings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, before_ultra)
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, before)


func test_earth_photo_reuses_the_4k_panorama_without_replacing_terrain_or_fog() -> void:
	var settings := tree.root.get_node(^"GameSettings")
	var previous: bool = settings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO)
	var previous_ultra: bool = settings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	var previous_preset: String = settings.get_string(SettingKeys.GRAPHICS_PRESET)
	settings.set_value(SettingKeys.GRAPHICS_PRESET, "high")
	settings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, true)
	var scene := _attach_environment(EARTH, ^"Environment", ^"EnvironmentQuality")
	var env := scene["environment"] as Environment
	var sky := env.sky.sky_material as ShaderMaterial
	var original_noise: Variant = sky.get_shader_parameter(&"cloud_density")
	var fog := env.fog_density
	check_eq(sky.get_shader_parameter(&"static_photo_sky"), true, "opção já ativa ao abrir a Terra")
	var panorama := sky.get_shader_parameter(&"photo_sky_panorama") as Texture2D
	check(panorama != null and panorama.get_width() == 4096 and panorama.get_height() == 2048, "imagem 360º original em 4K")
	check_eq(sky.get_shader_parameter(&"cloud_density"), original_noise, "fonte das nuvens dinâmicas preservada")
	check_eq(env.fog_density, fog, "não altera a neblina do terreno")
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, false)
	check_eq(sky.get_shader_parameter(&"static_photo_sky"), false, "restauração imediata")
	check_eq(sky.get_shader_parameter(&"photo_sky_panorama"), null, "não segura a textura em memória fora do modo")
	settings.set_value(SettingKeys.GRAPHICS_PRESET, previous_preset)
	settings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, previous_ultra)
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, previous)


func test_earth_allsky_ultra_is_opt_in_and_falls_back_deterministically() -> void:
	var settings := tree.root.get_node(^"GameSettings")
	var before: bool = settings.get_bool(SettingKeys.GRAPHICS_SKY_PHOTO)
	var before_ultra: bool = settings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	var before_preset: String = settings.get_string(SettingKeys.GRAPHICS_PRESET)
	settings.set_value(SettingKeys.GRAPHICS_PRESET, "high")
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, false)
	settings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, true)
	var scene := _attach_environment(EARTH, ^"Environment", ^"EnvironmentQuality")
	var env := scene["environment"] as Environment
	var sky := env.sky.sky_material as ShaderMaterial
	check_eq(sky.get_shader_parameter(&"photo_sky_panorama"), null, "Ultra sozinho não prende panorama")
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, true)
	var chosen := sky.get_shader_parameter(&"photo_sky_panorama") as Texture2D
	check(chosen != null and chosen.resource_path == SkyPhotoMode.ALLSKY_EARTH_PATH, "Terra Ultra usa panorama AllSky")
	check(chosen != null and chosen.get_size() == Vector2(4096, 2048), "panorama na resolução nativa em 2:1")
	var viewport := scene["viewport"] as SubViewport
	var node := viewport.get_node(^"Environment") as WorldEnvironment
	SkyPhotoMode.apply(node, true, SkyPhotoMode.ALLSKY_EARTH_PATH + ".missing")
	var fallback := sky.get_shader_parameter(&"photo_sky_panorama") as Texture2D
	check(fallback != null and fallback.resource_path == SkyPhotoMode.PANORAMA_PATH, "fallback se ausência de pacote")
	settings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	check_eq(sky.get_shader_parameter(&"photo_sky_panorama"), fallback, "alternar Ultra preserva céu padrão")
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, false)
	check_eq(sky.get_shader_parameter(&"photo_sky_panorama"), null, "desligar libera a textura")
	check_eq(sky.get_shader_parameter(&"static_photo_sky"), false, "desligar restaura o céu procedural")
	settings.set_value(SettingKeys.GRAPHICS_PRESET, before_preset)
	settings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, before_ultra)
	settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, before)
