class_name RenderCapabilities
extends RefCounted
## Consulta o renderizador realmente em uso e o que ele suporta.
##
## O projeto usa o renderizador Mobile (Vulkan). Em aparelhos sem Vulkan
## utilizável o Godot cai automaticamente para o Compatibility (OpenGL ES 3),
## que não oferece todos os recursos. Os sistemas gráficos consultam esta
## classe em vez de presumir o renderizador.

const METHOD_FORWARD_PLUS := "forward_plus"
const METHOD_MOBILE := "mobile"
const METHOD_COMPATIBILITY := "gl_compatibility"


## Método de renderização ativo: "mobile", "gl_compatibility" ou "forward_plus".
static func get_rendering_method() -> String:
	# Disponível a partir do Godot 4.4; chamada dinâmica para não quebrar a
	# compilação em versões que não tenham o método.
	if RenderingServer.has_method(&"get_current_rendering_method"):
		var method: Variant = RenderingServer.call(&"get_current_rendering_method")
		var method_name := str(method)
		if not method_name.is_empty():
			return method_name
	# Sem RenderingDevice significa OpenGL (Compatibility).
	if RenderingServer.get_rendering_device() == null:
		return METHOD_COMPATIBILITY
	return str(ProjectSettings.get_setting("rendering/renderer/rendering_method", METHOD_MOBILE))


## Verdadeiro quando o jogo está rodando no fallback OpenGL ES 3.
static func is_compatibility_renderer() -> bool:
	return get_rendering_method() == METHOD_COMPATIBILITY


## FSR 1.0 só existe nos renderizadores baseados em RenderingDevice.
static func supports_fsr1() -> bool:
	return not is_compatibility_renderer()


## No fallback OpenGL mantemos o MSAA desligado (aparelhos mais fracos).
static func supports_msaa_3d() -> bool:
	return not is_compatibility_renderer()
