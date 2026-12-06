extends TestCase

const MODEL := preload("res://assets/models/characters/nova_protagonist.glb")

func test_combat_helmet_has_visor_skin_and_retains_the_human_head() -> void:
	var visual := CharacterVisual.new()
	visual.model_scene = MODEL
	add_node(visual)
	var parts: Dictionary = {}
	for mesh: MeshInstance3D in visual.get_meshes():
		parts[mesh.name] = mesh
	var helmet := parts.get(&"CombatHelmet") as MeshInstance3D
	var face := parts.get(&"Helmet") as MeshInstance3D
	var hair := parts.get(&"Hair") as MeshInstance3D
	check(helmet != null and face != null and hair != null, "capacete separado da pele e do cabelo")
	if helmet == null or face == null or hair == null:
		return
	check(not helmet.visible and face.visible and hair.visible, "personagem sem capacete preservado")
	check(visual.set_combat_helmet_visible(true), "capacete pode ser equipado")
	check(helmet.visible and not face.visible and not hair.visible, "troca só as peças da cabeça")
	check(helmet.mesh.get_surface_count() >= 4 and helmet.mesh.get_surface_count() <= 10, "casco, juntas e visor com subdivisão limitada")
	check(helmet.skin != null and helmet.skin.get_bind_count() == 32, "reusa o esqueleto de 32 ossos")
	check(visual.get_triangle_count() <= 23500, "permanece no orçamento móvel")
	var blue_emissive := false
	for slot in helmet.mesh.get_surface_count():
		var surface := helmet.get_active_material(slot) as StandardMaterial3D
		if surface != null and surface.emission_enabled and surface.emission.b > 0.8 and surface.emission.b > surface.emission.r:
			blue_emissive = true
	check(blue_emissive, "ao menos uma superfície do visor tem emissão azul real")
	for animation: StringName in [&"idle_lobby", &"walk", &"run", &"aim", &"reload"]:
		check(visual.get_animation_player().has_animation(animation), "clip anterior preservado")
	check(visual.set_combat_helmet_visible(false) and not helmet.visible and face.visible and hair.visible,
		"remover o capacete restaura o rosto")


func test_armadura_ajustada_preserva_silhueta_e_articulacoes_humanas() -> void:
	var visual := CharacterVisual.new()
	visual.model_scene = MODEL
	add_node(visual)
	var parts: Dictionary = {}
	for mesh: MeshInstance3D in visual.get_meshes():
		parts[mesh.name] = mesh
	var shoulder_r := parts.get(&"Pauldron_R") as MeshInstance3D
	var shoulder_l := parts.get(&"Pauldron_L") as MeshInstance3D
	var suit := parts.get(&"Undersuit") as MeshInstance3D
	check(shoulder_l != null and shoulder_r != null and suit != null, "armadura modular sobre o traje humano")
	if shoulder_l == null or shoulder_r == null or suit == null:
		return
	var bounds_l := shoulder_l.get_aabb()
	var bounds_r := shoulder_r.get_aabb()
	check(bounds_r.end.x < 0.365 and bounds_l.position.x > -0.365, "as ombreiras se ajustam ao tronco sem capa rígida larga")
	check(bounds_r.end.x > 0.34 and bounds_l.position.x < -0.34, "as próprias placas continuam visíveis, não foram removidas")
	var skeleton := visual.get_skeleton()
	check(skeleton != null and skeleton.get_bone_count() == 32, "articulações do traje humano permanecem")
	var animations := visual.get_animation_player()
	check(animations.has_animation(&"run") and animations.has_animation(&"reload") and animations.has_animation(&"idle_lobby"), "clipes mantidos no traje ajustado")
