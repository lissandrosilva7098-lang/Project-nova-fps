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
