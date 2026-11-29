extends TestCase
## Iluminação da Arena Zênite (Fase 02.4, tarefa 1D).
##
## Contexto (capturas reais, Vulkan Mobile por software): um objeto alcançado por
## 2 ou mais OmniLight3D (ou 2 ou mais SpotLight3D) perdia a luz do sol, e o piso,
## as paredes e os lotes do StaticMeshBatcher cobrem a arena inteira. A arena agora
## separa as luzes por zona (máscara de luz x camadas visuais) e cada superfície
## recebe no máximo uma luz pontual e um spot. Estes testes conferem as regras e os
## parâmetros de ambiente/luz por preset. Beleza da imagem e o comportamento da GPU
## Adreno só o aparelho confirma (capturas em docs/capturas/fase02_4/luz_*).

const ARENA_SCENE := preload("res://world/arena/nova_arena.tscn")
const ARENA_HALF := 34.0  # parede externa incluída
const MAX_OMNI_LIGHTS := 6

var _saved: Dictionary = {}


func _remember_graphics() -> void:
	for key: StringName in GraphicsPreset.get_managed_keys():
		_saved[key] = GameSettings.get_value(key)
	_saved[SettingKeys.GRAPHICS_PRESET] = GameSettings.get_value(SettingKeys.GRAPHICS_PRESET)


func _restore_graphics() -> void:
	for key: StringName in _saved:
		if key != SettingKeys.GRAPHICS_PRESET:
			GameSettings.set_value(key, _saved[key])
	# Por último: se era um preset nomeado, reaplica-o; se era "custom", mantém os valores acima.
	if _saved.has(SettingKeys.GRAPHICS_PRESET):
		GameSettings.set_value(SettingKeys.GRAPHICS_PRESET, _saved[SettingKeys.GRAPHICS_PRESET])
	_saved.clear()


func _arena_in_tree() -> WorldRoot:
	var arena := ARENA_SCENE.instantiate() as WorldRoot
	arena.get_node("Enemies").free()
	add_node(arena)
	return arena


func _world_aabb(instance: MeshInstance3D) -> AABB:
	return instance.global_transform * instance.get_aabb()


## Esfera do alcance da luz contra a caixa do objeto (conservador para spots).
func _light_reaches(light: Light3D, light_range: float, box: AABB) -> bool:
	var center := light.global_position
	var nearest := center.clamp(box.position, box.end)
	return nearest.distance_to(center) <= light_range


func test_environment_and_sun_parameters() -> void:
	var arena := ARENA_SCENE.instantiate() as WorldRoot
	add_node(arena)
	var env := (arena.get_node("WorldEnvironment") as WorldEnvironment).environment
	check_eq(env.ambient_light_source, Environment.AMBIENT_SOURCE_SKY, "luz ambiente do céu (com parte em cor)")
	check(env.ambient_light_sky_contribution >= 0.3 and env.ambient_light_sky_contribution <= 0.7,
		"metade do ambiente vem da cor fria, não do céu quase preto (%.2f)" % env.ambient_light_sky_contribution)
	var ambient := env.ambient_light_color
	check(ambient.b > ambient.r and ambient.get_luminance() > 0.3 and ambient.get_luminance() < 0.7,
		"cor ambiente fria e moderada (%s)" % ambient)
	check(env.ambient_light_energy >= 0.8 and env.ambient_light_energy <= 1.5, "energia ambiente moderada")
	check_eq(env.tonemap_mode, Environment.TONE_MAPPER_AGX, "tonemapping AgX")
	check(env.tonemap_exposure >= 0.9 and env.tonemap_exposure <= 1.3, "exposição sem estourar (%.2f)" % env.tonemap_exposure)
	check(env.glow_bloom < 0.05, "sem bloom de tela inteira")
	check(not env.ssr_enabled and not env.ssao_enabled and not env.sdfgi_enabled and not env.volumetric_fog_enabled,
		"nada que o renderizador Mobile não suporte (SSR/SSAO/SDFGI/névoa volumétrica)")
	var sun := arena.get_node("Sun") as DirectionalLight3D
	var forward := -sun.global_transform.basis.z
	check(forward.y < -0.6, "o sol vem de cima (direção %s)" % forward)
	check(sun.light_color.r > sun.light_color.b, "sol quente contra o ambiente frio")
	check(sun.light_energy >= 1.5 and sun.light_energy <= 2.4, "energia do sol (%.2f)" % sun.light_energy)
	check(sun.shadow_bias > 0.0 and sun.shadow_normal_bias > 0.0, "bias de sombra definidos")


func test_no_surface_receives_two_lights_of_the_same_kind() -> void:
	var arena := _arena_in_tree()
	await wait_frames(2)  # o StaticMeshBatcher une as malhas no _ready
	var lights := arena.get_node("Lights").find_children("*", "Light3D", true, false)
	var omnis: Array = lights.filter(func(n: Node) -> bool: return n is OmniLight3D)
	var spots: Array = lights.filter(func(n: Node) -> bool: return n is SpotLight3D)
	check(omnis.size() <= MAX_OMNI_LIGHTS, "orçamento de luzes pontuais (%d)" % omnis.size())
	check(spots.size() >= 1, "há luz de destaque (spot) no portal")
	var meshes: Array = []
	for root_name in ["Props", "Decor", "StaticMeshBatcher"]:
		meshes.append_array(arena.get_node(root_name).find_children("*", "MeshInstance3D", true, false).filter(
			func(n: Node) -> bool: return not n.is_queued_for_deletion()))
	check(meshes.size() > 10, "malhas da arena encontradas (%d)" % meshes.size())
	for instance: MeshInstance3D in meshes:
		var box := _world_aabb(instance)
		var omni_count := 0
		for light: OmniLight3D in omnis:
			if (light.light_cull_mask & instance.layers) != 0 and _light_reaches(light, light.omni_range, box):
				omni_count += 1
		var spot_count := 0
		for light: SpotLight3D in spots:  # as do preset Alto contam mesmo escondidas
			if (light.light_cull_mask & instance.layers) != 0 and _light_reaches(light, light.spot_range, box):
				spot_count += 1
		check(omni_count <= 1, "%s recebe no máximo 1 luz pontual (%d)" % [instance.get_path(), omni_count])
		check(spot_count <= 1, "%s recebe no máximo 1 spot (%d)" % [instance.get_path(), spot_count])


func test_decorative_lights_reach_their_zone_and_cast_no_shadow() -> void:
	var arena := _arena_in_tree()
	var floor_meshes := arena.get_node("Props/Floor").find_children("*", "MeshInstance3D", false, false)
	check_eq(floor_meshes.size(), 4, "piso em 4 placas (uma por canto)")
	for light: Light3D in arena.get_node("Lights").find_children("*", "Light3D", true, false):
		check(not light.shadow_enabled, "%s sem sombra (custo no celular)" % light.name)
		check(light.light_cull_mask != 0, "%s ilumina alguma coisa" % light.name)
		if light is OmniLight3D:
			check((light.light_cull_mask & 1) == 0, "%s não toca a camada 1 (lotes que cobrem a arena)" % light.name)
			var lit := 0
			for tile: MeshInstance3D in floor_meshes:
				if (light.light_cull_mask & tile.layers) != 0:
					lit += 1
			check_eq(lit, 1, "%s ilumina exatamente uma placa de piso" % light.name)
	var shape := (arena.get_node("Props/Floor/Shape") as CollisionShape3D).shape as BoxShape3D
	check_eq(shape.size, Vector3(64, 1, 64), "uma colisão única de piso, como antes")
	for tile: MeshInstance3D in floor_meshes:
		check_eq(tile.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "piso não entra nas passadas de sombra")


func test_lighting_tier_follows_the_graphics_preset() -> void:
	var tier := EnvironmentQualityAdapter.LightingTier
	check_eq(EnvironmentQualityAdapter.lighting_tier_for("low", "off"), tier.LOW, "Baixo")
	check_eq(EnvironmentQualityAdapter.lighting_tier_for("medium", "low"), tier.MEDIUM, "Médio")
	check_eq(EnvironmentQualityAdapter.lighting_tier_for("high", "high"), tier.HIGH, "Alto")
	check_eq(EnvironmentQualityAdapter.lighting_tier_for("ultra", "high"), tier.HIGH, "Ultra")
	check_eq(EnvironmentQualityAdapter.lighting_tier_for("custom", "off"), tier.LOW, "personalizado sem sombra")
	check_eq(EnvironmentQualityAdapter.lighting_tier_for("custom", "high"), tier.HIGH, "personalizado com sombra alta")


func test_adapter_is_wired_and_applies_each_preset() -> void:
	_remember_graphics()
	var expected := {
		"low": {"shadow": false, "extra": false, "glow": false},
		"medium": {"shadow": true, "extra": false, "glow": true},
		"high": {"shadow": true, "extra": true, "glow": true},
		"ultra": {"shadow": true, "extra": true, "glow": true},
	}
	for preset_id: String in expected:
		GameSettings.apply_graphics_preset(StringName(preset_id))
		var arena := _arena_in_tree()
		var adapter := arena.get_node("EnvironmentQualityAdapter") as EnvironmentQualityAdapter
		# Regressão: sem `node_paths` na cena, estes ficavam nulos e o adaptador não agia.
		check(adapter.sun != null and adapter.world_environment != null and adapter.high_quality_lights != null,
			"%s: adaptador ligado ao sol, ao ambiente e às luzes extras" % preset_id)
		var want: Dictionary = expected[preset_id]
		var sun := arena.get_node("Sun") as DirectionalLight3D
		check_eq(sun.shadow_enabled, want["shadow"], "%s: sombra do sol" % preset_id)
		check_eq((arena.get_node("Lights/HighQuality") as Node3D).visible, want["extra"], "%s: luzes de preenchimento" % preset_id)
		var env := (arena.get_node("WorldEnvironment") as WorldEnvironment).environment
		check_eq(env.glow_enabled, want["glow"], "%s: brilho (glow)" % preset_id)
		if sun.shadow_enabled:
			check(sun.directional_shadow_mode != DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
				"%s: no máximo 2 divisões de sombra (custo)" % preset_id)
			check(sun.directional_shadow_max_distance <= 60.0, "%s: alcance de sombra contido" % preset_id)
		arena.queue_free()
		await wait_frames(1)
	_restore_graphics()


func test_no_white_emission_in_the_arena() -> void:
	var arena := _arena_in_tree()
	var seen := {}
	for instance: MeshInstance3D in arena.find_children("*", "MeshInstance3D", true, false):
		var material := instance.get_active_material(0) as StandardMaterial3D
		if material == null or seen.has(material) or not material.emission_enabled:
			continue
		seen[material] = true
		var emission := material.emission
		if material.emission_texture != null:
			check(emission.get_luminance() < 0.01, "%s: emissão por textura com cor preta" % material.resource_name)
		else:
			var lowest := minf(emission.r, minf(emission.g, emission.b))
			check(lowest < 0.5, "%s: emissão colorida, não branca (%s)" % [material.resource_name, emission])
			check(material.emission_energy_multiplier <= 4.0, "%s: brilho de detalhe" % material.resource_name)
	check(seen.size() >= 3, "faixas de brilho presentes (%d materiais)" % seen.size())


func test_trim_stays_inside_the_arena() -> void:
	# A cornija leste/oeste tinha 153,6 m e passava 45 m para fora das paredes.
	var arena := _arena_in_tree()
	for name in ["CorniceNorth", "CorniceSouth", "CorniceWest", "CorniceEast"]:
		var box := _world_aabb(arena.get_node("Decor/" + name) as MeshInstance3D)
		check(absf(box.position.x) <= ARENA_HALF and absf(box.end.x) <= ARENA_HALF
			and absf(box.position.z) <= ARENA_HALF and absf(box.end.z) <= ARENA_HALF,
			"%s dentro da arena (%s)" % [name, box])
