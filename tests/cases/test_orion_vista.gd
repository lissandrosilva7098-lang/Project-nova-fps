extends TestCase

const HUB := "res://world/hub/hub_orion.tscn"
const PANORAMA := "res://assets/thirdparty/orion/horizon/orion_terra_observatorio.jpg"


func test_orion_vista_depth_reuses_the_approved_landscape() -> void:
	var hub := (load(HUB) as PackedScene).instantiate()
	var dome := hub.get_node_or_null("OrionVistaDepth") as MeshInstance3D
	var world := hub.get_node("WorldEnvironment") as WorldEnvironment
	var sky := world.environment.sky.sky_material as ShaderMaterial
	check(dome != null, "primeiro plano tem profundidade e não acompanha a câmera")
	var source := sky.get_shader_parameter(&"natural_horizon") as Texture2D
	check(source != null and source.resource_path == PANORAMA, "a arte aprovada do Observatório continua sendo a fonte")
	if dome != null:
		var foreground := dome.material_override as ShaderMaterial
		check_eq(foreground.get_shader_parameter(&"natural_horizon"), source, "o fundo e a camada de profundidade compartilham uma textura")
		check(dome.get_parent() == hub and dome.mesh is SphereMesh, "a cúpula é ancorada no mundo")
		check_eq(dome.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "não altera sombras")
		check_eq(dome.gi_mode, GeometryInstance3D.GI_MODE_DISABLED, "sem participação na iluminação global")
		check(dome.find_children("*", "CollisionObject3D", true, false).is_empty(), "a vista não muda a colisão")
		check(foreground.render_priority < 0, "profundidade composta atrás de vidro e efeitos")
		check_eq(foreground.shader.resource_path, "res://world/hub/shaders/orion_vista_depth.gdshader", "o material de produção aplica paralaxe")
	if source != null:
		var pixels := source.get_image()
		check(pixels != null and pixels.has_mipmaps(), "mipmaps reais mantêm o panorama estável em ângulos oblíquos")
	hub.free()
