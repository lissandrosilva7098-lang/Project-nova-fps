extends TestCase
## Testes da evolução visual da Fase 02.2: texturas PBR, materiais, modelos 3D
## originais (arma, inimigo, coberturas), faíscas de impacto e orçamentos.
##
## Valida que os recursos existem, carregam, têm o formato esperado e cabem no
## orçamento do Android. NÃO julga a beleza da imagem: isso é com os seus olhos
## no aparelho. Os ganhos de desempenho só o painel de desempenho mede.

const ARENA_SCENE := preload("res://world/arena/nova_arena.tscn")
const WEAPON_SCENE := preload("res://weapons/models/zephyr_pulse_model.tscn")
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const TEXTURE_SETS: Array[String] = ["nova_floor", "nova_wall", "nova_crate", "nova_metal"]
const TEXTURE_KINDS: Array[String] = ["albedo", "normal", "orm", "emit"]
const TEXTURE_SIZE := 512
## Orçamento de memória de textura (mapas x pixels), antes de compressão.
const MAX_TEXTURE_PIXELS := 24 * 512 * 512
const WEAPON_PARTS: Array[String] = ["zephyr_body", "zephyr_barrel", "zephyr_stock", "zephyr_grip", "zephyr_magazine", "zephyr_sight", "zephyr_accent"]
const MAX_WEAPON_TRIANGLES := 2500
const MAX_ENEMY_TRIANGLES := 1500
const MAX_ARENA_TRIANGLES := 9000


func _triangles(mesh: Mesh) -> int:
	var total := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		if indices != null and (indices as PackedInt32Array).size() > 0:
			total += (indices as PackedInt32Array).size() / 3
		else:
			total += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


func _all_finite(mesh: Mesh) -> bool:
	for surface in mesh.get_surface_count():
		for vertex: Vector3 in (mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if not (is_finite(vertex.x) and is_finite(vertex.y) and is_finite(vertex.z)):
				return false
	return true


func test_every_pbr_texture_exists_and_has_the_expected_size() -> void:
	var pixels := 0
	for set_name in TEXTURE_SETS:
		for kind in TEXTURE_KINDS:
			var path := "res://assets/textures/pbr/%s_%s.png" % [set_name, kind]
			var texture := load(path) as Texture2D
			check(texture != null, "%s carrega" % path)
			if texture == null:
				continue
			check_eq(texture.get_width(), TEXTURE_SIZE, "%s: largura" % path)
			check_eq(texture.get_height(), TEXTURE_SIZE, "%s: altura" % path)
			pixels += texture.get_width() * texture.get_height()
	check(pixels <= MAX_TEXTURE_PIXELS, "memória de textura dentro do orçamento (%d megapixels)" % (pixels / 1000000))


func test_textures_are_imported_with_vram_compression_for_android() -> void:
	for set_name in TEXTURE_SETS:
		for kind in TEXTURE_KINDS:
			var import_path := "res://assets/textures/pbr/%s_%s.png.import" % [set_name, kind]
			check(FileAccess.file_exists(import_path), "%s existe" % import_path)
			var text := FileAccess.get_file_as_string(import_path)
			check(text.contains("compress/mode=2"), "%s_%s usa compressão VRAM" % [set_name, kind])
			check(text.contains("mipmaps/generate=true"), "%s_%s gera mipmaps" % [set_name, kind])
			if kind == "normal":
				check(text.contains("compress/normal_map=1"), "%s_normal é tratada como mapa normal" % set_name)


func test_materials_are_full_pbr_and_triplanar() -> void:
	for material_name in ["nova_floor", "nova_wall", "nova_crate", "nova_metal"]:
		var material := load("res://assets/materials/%s.tres" % material_name) as StandardMaterial3D
		check(material != null, "%s carrega" % material_name)
		if material == null:
			continue
		check(material.albedo_texture != null, "%s: albedo" % material_name)
		check(material.normal_enabled and material.normal_texture != null, "%s: mapa normal" % material_name)
		check(material.roughness_texture != null and material.metallic_texture != null, "%s: rugosidade e metal" % material_name)
		check_eq(material.roughness_texture_channel, BaseMaterial3D.TEXTURE_CHANNEL_GREEN, "%s: rugosidade no canal verde" % material_name)
		check_eq(material.metallic_texture_channel, BaseMaterial3D.TEXTURE_CHANNEL_BLUE, "%s: metal no canal azul" % material_name)
		check(material.uv1_triplanar, "%s: triplanar (sem depender de UV)" % material_name)
		check_eq(material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC, "%s: filtro anisotrópico" % material_name)
	for material_name in ["nova_floor", "nova_wall", "nova_crate"]:
		var glowing := load("res://assets/materials/%s.tres" % material_name) as StandardMaterial3D
		check(glowing.emission_enabled and glowing.emission_texture != null, "%s: emissão (linhas de energia)" % material_name)
	for glow_name in ["nova_glow_cyan", "nova_glow_violet", "nova_glow_red"]:
		var glow := load("res://assets/materials/%s.tres" % glow_name) as StandardMaterial3D
		check(glow != null and glow.emission_enabled, "%s brilha" % glow_name)


func test_weapon_model_is_a_real_mesh_with_a_muzzle_and_fits_the_budget() -> void:
	var model := WEAPON_SCENE.instantiate()
	add_node(model)
	var triangles := 0
	var bounds := AABB()
	var first := true
	for part_name in ["Body", "Barrel", "Stock", "Grip", "Magazine", "Sight", "Accent"]:
		var part := model.get_node_or_null(part_name) as MeshInstance3D
		check(part != null, "o modelo tem '%s'" % part_name)
		if part == null:
			continue
		check(part.mesh is ArrayMesh, "'%s' é uma malha modelada (não uma caixa primitiva)" % part_name)
		check(part.material_override != null, "'%s' tem material" % part_name)
		check(_all_finite(part.mesh), "'%s' sem valores inválidos" % part_name)
		triangles += _triangles(part.mesh)
		var box := part.transform * part.mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	check(triangles > 600, "a arma tem detalhe de verdade (%d triângulos)" % triangles)
	check(triangles <= MAX_WEAPON_TRIANGLES, "e cabe no orçamento do celular (%d <= %d)" % [triangles, MAX_WEAPON_TRIANGLES])
	check(bounds.size.z > 0.6 and bounds.size.z < 1.0, "comprimento plausível de fuzil compacto (%.2f m)" % bounds.size.z)
	check(bounds.size.y < 0.4 and bounds.size.x < 0.2, "e proporções corretas (%.2f x %.2f)" % [bounds.size.x, bounds.size.y])
	var muzzle := model.find_child("Muzzle", true, false) as Node3D
	check(muzzle != null and muzzle.position.z < -0.45, "o cano termina à frente, onde nasce o tiro")
	check(muzzle.get_node_or_null("MuzzleFlash") != null, "o clarão do cano continua ligado")
	for part_file in WEAPON_PARTS:
		check(load("res://assets/models/weapons/%s.obj" % part_file) is Mesh, "%s.obj é uma malha" % part_file)


func test_weapon_definition_points_at_the_new_model_and_loads_in_the_real_weapon() -> void:
	var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, &"zephyr_pulse") as WeaponDefinition
	check_eq(definition.model_scene_path, "res://weapons/models/zephyr_pulse_model.tscn", "a definição usa o modelo novo")
	check(ResourceLoader.exists(definition.model_scene_path), "o arquivo existe")
	check_eq(definition.validate().size(), 0, "a definição continua válida")
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(20)
	var model := player.get_weapon().get_model()
	check(model != null and model.get_node_or_null("Barrel") != null, "a arma equipada usa o modelo novo")
	check(model != null and model.find_child("Muzzle", true, false) != null, "o cano é encontrado para o disparo")


func test_enemy_model_is_a_real_mesh_and_every_enemy_has_its_own_materials() -> void:
	var first := ENEMY_SCENE.instantiate() as Enemy
	var second := ENEMY_SCENE.instantiate() as Enemy
	add_node(first)
	add_node(second)
	var definition := DataRegistry.get_definition(EnemyDefinition.CATEGORY, &"crawler") as EnemyDefinition
	first.apply_definition(definition)
	second.apply_definition(definition)
	var body_a := first.get_node("%BodyMesh") as MeshInstance3D
	var body_b := second.get_node("%BodyMesh") as MeshInstance3D
	check(body_a.mesh is ArrayMesh, "o corpo é uma malha modelada (não uma cápsula)")
	var triangles := _triangles(body_a.mesh) + _triangles((first.get_node("%EyeMesh") as MeshInstance3D).mesh)
	check(triangles > 500 and triangles <= MAX_ENEMY_TRIANGLES, "detalhe e orçamento (%d triângulos)" % triangles)
	var bounds := body_a.mesh.get_aabb()
	check(bounds.size.y > 1.4 and bounds.size.y < 2.0, "altura de predador (%.2f m)" % bounds.size.y)
	check(bounds.size.x < 1.3, "largura contida (%.2f m)" % bounds.size.x)
	check(body_a.material_override != body_b.material_override, "cada inimigo tem a própria cópia do material")
	var material_a := body_a.material_override as StandardMaterial3D
	check(material_a.albedo_texture != null and material_a.normal_texture != null, "e ela continua texturizada (PBR)")
	var original := load("res://assets/materials/nova_metal.tres") as StandardMaterial3D
	first.get_health().apply_damage(DamageInfo.create(5.0))
	await wait_frames(2)
	check(material_a.emission_energy_multiplier > 0.3, "o inimigo atingido brilha")
	var material_b := body_b.material_override as StandardMaterial3D
	check_eq(material_b.emission_energy_multiplier, 0.0, "os outros inimigos não")
	check(not original.emission_enabled, "o material compartilhado do projeto não é alterado")


func test_enemy_keeps_its_collision_and_behaviour_nodes() -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	add_node(enemy)
	check(enemy.get_node_or_null("CollisionShape") is CollisionShape3D, "colisão em cápsula preservada")
	check(HealthComponent.find_on(enemy) != null, "vida preservada")
	check_eq(enemy.collision_layer, PhysicsLayers.ENEMIES, "camada de inimigo preservada")


func test_arena_uses_pbr_materials_and_modeled_cover_with_a_sane_triangle_budget() -> void:
	var arena := ARENA_SCENE.instantiate() as WorldRoot
	arena.get_node("Enemies").free()
	(arena.get_node("StaticMeshBatcher") as StaticMeshBatcher).enabled = false
	add_node(arena)
	await wait_physics_frames(5)
	var floor_mesh := arena.get_node("Props/Floor/Mesh") as MeshInstance3D
	var floor_material := floor_mesh.get_active_material(0) as StandardMaterial3D
	check(floor_material != null and floor_material.normal_texture != null and floor_material.roughness_texture != null, "o piso é PBR (albedo, normal e ORM)")
	var wall_material := (arena.get_node("Props/WallNorth/Mesh") as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	check(wall_material != null and wall_material.normal_texture != null, "as paredes são PBR")
	check(wall_material != floor_material, "piso e paredes têm materiais próprios")
	var modeled := 0
	var triangles := 0
	for node: Node in arena.get_node("Props").find_children("*", "MeshInstance3D", true, false) + arena.get_node("Decor").find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		triangles += _triangles(instance.mesh)
		if instance.mesh is ArrayMesh:
			modeled += 1
			var cover_material := instance.get_active_material(0) as StandardMaterial3D
			check(cover_material != null and cover_material.albedo_texture != null, "%s (modelada) tem textura" % instance.get_parent().name)
	check(modeled >= 30, "coberturas, pilares, portal e contrafortes são malhas chanfradas (%d)" % modeled)
	check(triangles <= MAX_ARENA_TRIANGLES, "a arena inteira cabe no orçamento (%d <= %d triângulos)" % [triangles, MAX_ARENA_TRIANGLES])
	for name in ["ButtressN0", "ButtressS1", "ButtressW2", "ButtressE0"]:
		check(arena.get_node_or_null("Props/%s" % name) != null, "contraforte %s" % name)


func test_arena_models_are_closed_chamfered_meshes() -> void:
	var dir := DirAccess.get_files_at("res://assets/models/arena")
	var count := 0
	for file_name in dir:
		if not file_name.ends_with(".obj"):
			continue
		count += 1
		var mesh := load("res://assets/models/arena/" + file_name) as Mesh
		check(mesh != null, "%s carrega" % file_name)
		if mesh == null:
			continue
		check_eq(mesh.get_surface_count(), 1, "%s tem uma superfície" % file_name)
		check_eq(_triangles(mesh), 44, "%s: caixa chanfrada (44 triângulos)" % file_name)
		var arrays := mesh.surface_get_arrays(0)
		check(arrays[Mesh.ARRAY_NORMAL] != null and arrays[Mesh.ARRAY_TEX_UV] != null, "%s tem normais e UV" % file_name)
	check(count >= 10, "há ao menos 10 peças de cobertura (%d)" % count)


func test_impact_sparks_burst_from_the_surface_and_are_pooled() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	await wait_frames(2)
	var emitters := effects.get_spark_emitters()
	check_eq(emitters.size(), ShotEffects.SPARK_POOL_SIZE, "pool de faíscas criado de uma vez")
	var nodes_before := tree.get_node_count()
	effects.show_impact(Vector3(2.0, 1.0, -3.0), Vector3.UP, false, Color.CYAN)
	var world_emitter := emitters[0]
	check(world_emitter.emitting, "o impacto no cenário solta faíscas")
	check_eq(world_emitter.amount, ShotEffects.SPARK_COUNT_WORLD, "quantidade menor no cenário")
	check(world_emitter.global_position.is_equal_approx(Vector3(2.0, 1.04, -3.0)), "saem do ponto de impacto, levemente afastadas da superfície")
	check_eq(world_emitter.direction, Vector3.UP, "na direção da normal")
	effects.show_impact(Vector3(0.0, 1.0, -8.0), Vector3(0.0, 0.0, 1.0), true, Color.CYAN)
	check_eq(emitters[1].amount, ShotEffects.SPARK_COUNT_TARGET, "mais faíscas ao atingir um alvo")
	check(emitters[1].color.r > 1.0, "brilho acima de 1 (o brilho do ambiente realça)")
	for _i in 20:
		effects.show_impact(Vector3.ZERO, Vector3.UP, false, Color.CYAN)
	check_eq(tree.get_node_count(), nodes_before, "muitos impactos não criam nós novos")
