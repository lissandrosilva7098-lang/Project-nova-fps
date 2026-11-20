class_name PlatformInfo
extends RefCounted
## Informações sobre a plataforma e o aparelho em execução.

enum DeviceTier { LOW, MEDIUM, HIGH }

const _BYTES_PER_MEGABYTE := 1048576.0
const _LOW_TIER_MEMORY_MB := 3500
const _MEDIUM_TIER_MEMORY_MB := 7000
const _LOW_TIER_MAX_CORES := 4


static func is_mobile() -> bool:
	return OS.has_feature("mobile")


static func is_android() -> bool:
	return OS.get_name() == "Android"


static func has_touchscreen() -> bool:
	return DisplayServer.is_touchscreen_available()


## Memória física total em MB, ou -1 quando o sistema não informa.
static func get_physical_memory_mb() -> int:
	var memory_info: Dictionary = OS.get_memory_info()
	var physical_bytes := int(memory_info.get("physical", -1))
	if physical_bytes <= 0:
		return -1
	return int(float(physical_bytes) / _BYTES_PER_MEGABYTE)


## Classificação aproximada do aparelho, usada apenas para escolher o preset
## gráfico da primeira execução. É uma heurística: o jogador pode alterar a
## qualidade a qualquer momento nas configurações.
static func get_device_tier() -> DeviceTier:
	if not is_mobile():
		return DeviceTier.HIGH
	if RenderCapabilities.is_compatibility_renderer():
		return DeviceTier.LOW
	var memory_mb := get_physical_memory_mb()
	if memory_mb <= 0:
		return DeviceTier.MEDIUM
	if memory_mb < _LOW_TIER_MEMORY_MB or OS.get_processor_count() <= _LOW_TIER_MAX_CORES:
		return DeviceTier.LOW
	if memory_mb < _MEDIUM_TIER_MEMORY_MB:
		return DeviceTier.MEDIUM
	return DeviceTier.HIGH


## Id do preset gráfico recomendado para este aparelho.
static func get_recommended_preset_id() -> StringName:
	match get_device_tier():
		DeviceTier.LOW:
			return &"low"
		DeviceTier.MEDIUM:
			return &"medium"
	return &"high"


## Resumo do ambiente de execução (para logs e telas de diagnóstico).
static func get_summary() -> Dictionary:
	return {
		"engine": str(Engine.get_version_info().get("string", "?")),
		"os": "%s %s" % [OS.get_name(), OS.get_version()],
		"model": OS.get_model_name(),
		"cpu": OS.get_processor_name(),
		"cpu_cores": OS.get_processor_count(),
		"memory_mb": get_physical_memory_mb(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"graphics_api": RenderingServer.get_video_adapter_api_version(),
		"rendering_method": RenderCapabilities.get_rendering_method(),
		"refresh_rate": DisplayServer.screen_get_refresh_rate(),
		"device_tier": str(DeviceTier.find_key(get_device_tier())),
	}
