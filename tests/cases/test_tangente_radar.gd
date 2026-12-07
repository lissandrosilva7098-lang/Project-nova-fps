extends TestCase

const MODEL := preload("res://assets/thirdparty/quaternius_space/roof_radar.glb")


func test_roof_radar_is_one_lightweight_model_with_its_real_atlas() -> void:
	var source := MODEL.instantiate()
	var model := source.find_child("Roof_Radar", true, false) as MeshInstance3D
	check(model != null and model.mesh != null, "a malha original do radar foi importada")
	if model != null and model.mesh != null:
		var material := model.get_active_material(0) as StandardMaterial3D
		check(material != null and material.albedo_texture != null, "atlas de pintura embutido no modelo")
		check_eq(model.mesh.surface_get_array_index_len(0) / 3, 972, "uma única malha de baixo custo")
	source.free()


func test_tangente_radar_is_seated_on_its_plinth_away_from_the_mission_path() -> void:
	var world := (load("res://world/earth/earth_frontier.tscn") as PackedScene).instantiate() as Node3D
	add_node(world)
	var support := world.get_node_or_null(^"Instalacoes/ReceptorAuxiliarTangente/Plinto") as MeshInstance3D
	var antenna := world.get_node_or_null(^"Instalacoes/ReceptorAuxiliarTangente/Radar") as MeshInstance3D
	var site := world.get_node_or_null(^"Instalacoes/ReceptorAuxiliarTangente") as Node3D
	check(support != null and antenna != null and site != null, "equipamento na cena de produção da Terra")
	if support == null or antenna == null or site == null:
		return
	var local_bounds: AABB = antenna.transform * antenna.mesh.get_aabb()
	check_near(local_bounds.position.y, support.position.y + support.get_aabb().size.y * 0.5, 0.01,
		"antena repousa sobre o plinto sem flutuar")
	check(local_bounds.size.y > 2.2 and local_bounds.size.y < 2.5, "pivô alto original normalizado para escala humana")
	var relay: Marker3D = world.call(&"get_anchor", &"relay")
	var defense: Marker3D = world.call(&"get_anchor", &"defense_zone")
	check(site.position.distance_to(relay.position) > 5.0 and site.position.distance_to(defense.position) > 9.0,
		"não ocupa o marcador do Relé nem a zona de defesa")
	check_eq(support.find_children("*", "CollisionShape3D", true, false).size(), 1, "só o plinto tem colisão simples")
	check_eq(antenna.find_children("*", "CollisionShape3D", true, false).size(), 0, "não cria outra barreira sobre o convés")

