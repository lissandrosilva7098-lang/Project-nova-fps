extends TestCase
## Testes da evolução visual (Fase 02.3): materiais PBR com texturas da Godot TPS
## Demo (CC-BY 3.0), emissão corrigida, peças modeladas no Blender (arma e
## arquitetura), personagens animados e faíscas de impacto.
##
## Valida que os recursos existem, carregam, têm o formato esperado e cabem no
## orçamento do Android. NÃO julga a beleza da imagem: as capturas reais ficam em
## docs/capturas/ (tools/capture_arena.gd) e a palavra final é do aparelho.

const ARENA_SCENE := preload("res://world/arena/nova_arena.tscn")
const WEAPON_SCENE := preload("res://weapons/models/zephyr_pulse_model.tscn")
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SURFACE_SETS: Array[String] = [
	"tile_simple_floor", "tile_scifi_floor_panel", "floor_grate_wholes", "tile_tech_panels", "tile_rivet_panels",
	"tile_painted_gun_metal", "tile_steel", "tile_metal_pillars", "trim_misc_1", "trim_misc_2",
]
const PBR_MATERIALS: Array[String] = [
	"arena_floor", "arena_floor_panel", "arena_grate", "arena_wall", "arena_wall_rivet", "arena_platform",
	"arch_dark_metal", "arch_steel", "arch_rivet", "arch_trim", "weapon_metal", "weapon_steel",
	"enemy_red_robot", "player_robot",
]
const MAX_TEXTURE_SIZE := 1024
const WEAPON_ASSEMBLIES: Array[String] = ["Core", "Magazine"]
## Novo modelo do Zéfiro em conjuntos GLB, incluindo célula animada (14.928 tris medidos).
const MAX_WEAPON_TRIANGLES := 16000
const MAX_ENEMY_TRIANGLES := 9000
const MAX_PLAYER_TRIANGLES := 23500  # Herói com armadura curva completo; limites de inimigos e FP não mudam.
const MAX_ARENA_TRIANGLES := 60000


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


func test_third_party_textures_exist_with_license_and_mobile_size() -> void:
	check(FileAccess.file_exists("res://assets/thirdparty/tps_demo/LICENSE_tps-demo.md"), "a licença da TPS Demo acompanha as texturas")
	var credits := FileAccess.get_file_as_string("res://ASSET_CREDITS.md")
	check(credits.contains("CC-BY 3.0") and credits.contains("tps-demo"), "ASSET_CREDITS.md registra a origem e a licença")
	for set_name in SURFACE_SETS:
		for kind in ["albedo", "normal", "orm"]:
			var path := "res://assets/thirdparty/tps_demo/surfaces/%s_%s.png" % [set_name, kind]
			var texture := load(path) as Texture2D
			check(texture != null, "%s carrega" % path)
			if texture != null:
				check(texture.get_width() <= MAX_TEXTURE_SIZE, "%s cabe no orçamento (%d px)" % [path, texture.get_width()])
			var import_text := FileAccess.get_file_as_string(path + ".import")
			check(import_text.contains("compress/mode=2"), "%s usa compressão VRAM" % path)
			if kind == "normal":
				check(import_text.contains("compress/normal_map=1"), "%s é tratada como mapa normal" % path)


func test_pbr_materials_are_complete() -> void:
	for material_name in PBR_MATERIALS:
		var material := load("res://assets/materials/%s.tres" % material_name) as StandardMaterial3D
		check(material != null, "%s carrega" % material_name)
		if material == null:
			continue
		check(material.albedo_texture != null, "%s: albedo" % material_name)
		check(material.normal_enabled and material.normal_texture != null, "%s: normal" % material_name)
		check(material.roughness_texture != null and material.metallic_texture != null, "%s: rugosidade e metal" % material_name)
		check(material.ao_enabled and material.ao_texture != null, "%s: oclusão" % material_name)
		check_eq(material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC, "%s: filtro anisotrópico" % material_name)


func test_emission_never_washes_the_whole_surface_white() -> void:
	# Causa do "cenário branco" da Fase 02.2: com o operador padrão (somar), a cor de
	# emissão é somada à textura. Com textura, a cor tem de ser preta.
	for file_name in DirAccess.get_files_at("res://assets/materials"):
		if not file_name.ends_with(".tres"):
			continue
		var material := load("res://assets/materials/" + file_name) as StandardMaterial3D
		if material == null or not material.emission_enabled:
			continue
		if material.emission_texture != null and material.emission_operator == BaseMaterial3D.EMISSION_OP_ADD:
			check(material.emission.get_luminance() < 0.01, "%s: emissão por textura com cor preta" % file_name)
		elif material.emission_texture == null:
			check(material.emission_energy_multiplier <= 4.0, "%s: brilho de detalhe, não dominante" % file_name)


func test_weapon_is_the_blender_model_with_all_parts() -> void:
	var model := WEAPON_SCENE.instantiate()
	add_node(model)
	var triangles := 0
	var bounds := AABB()
	var first := true
	# A nova arte é composta de dois conjuntos GLB, não sete OBJs soltos.
	# Percorra as superfícies reais e não conte o clarão invisível na silhueta.
	for assembly_name: String in WEAPON_ASSEMBLIES:
		var assembly := model.get_node_or_null(NodePath(assembly_name)) as Node3D
		check(assembly != null, "o modelo tem conjunto '%s'" % assembly_name)
		if assembly == null:
			continue
		var pieces := assembly.find_children("*", "MeshInstance3D", true, false)
		if assembly is MeshInstance3D:
			pieces.push_front(assembly)
		check(not pieces.is_empty(), "'%s' contém geometria importada" % assembly_name)
		for node: Node in pieces:
			var part := node as MeshInstance3D
			check(part.mesh is ArrayMesh, "'%s' é malha modelada" % part.name)
			if part.mesh == null:
				continue
			for surface: int in part.mesh.get_surface_count():
				check(part.get_active_material(surface) != null, "'%s' superfície %d tem material" % [part.name, surface])
			triangles += _triangles(part.mesh)
			var box: AABB = model.global_transform.affine_inverse() * part.global_transform * part.mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
	for anchor: String in ["GripLeft", "GripRight", "SightAnchor"]:
		check(model.get_node_or_null(NodePath(anchor)) is Marker3D, "marcador de primeira pessoa %s preservado" % anchor)
	check(triangles > 4000, "a arma tem detalhe de verdade: chanfros, cortes e aletas (%d triângulos)" % triangles)
	check(triangles <= MAX_WEAPON_TRIANGLES, "e cabe no orçamento (%d)" % triangles)
	check(bounds.size.z > 0.65 and bounds.size.z < 0.95, "comprimento de fuzil compacto (%.2f m)" % bounds.size.z)
	var muzzle := model.get_node_or_null("Muzzle") as Node3D
	check(muzzle != null and muzzle.position.z < -0.45, "o cano termina à frente")
	check(muzzle != null and absf(muzzle.position.z - bounds.position.z) < 0.03, "o ponto do tiro fica na boca do cano")
	check(model.find_child("MuzzleFlash", true, false) != null, "o clarão existe")


func test_weapon_controller_finds_the_nested_muzzle_flash() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(15)
	var flash := player.get_weapon().get_model().find_child("MuzzleFlash", true, false) as Node3D
	check(flash != null and not flash.visible, "clarão escondido antes do tiro")
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(2)
	Input.action_release(InputActions.FIRE)
	check(flash.visible, "o clarão do cano aparece no disparo (antes não era encontrado)")
	await wait_physics_frames(15)
	check(not flash.visible, "e some")


func test_enemy_is_the_animated_robot_with_its_own_material() -> void:
	var first := ENEMY_SCENE.instantiate() as Enemy
	var second := ENEMY_SCENE.instantiate() as Enemy
	add_node(first)
	add_node(second)
	await wait_frames(2)
	var visual_a := first.get_node("%Model") as CharacterVisual
	var visual_b := second.get_node("%Model") as CharacterVisual
	check(visual_a != null and not visual_a.get_meshes().is_empty(), "o inimigo usa o modelo do robô")
	check(visual_a.get_animation_player() != null, "com animações")
	for animation_name in [&"idle", &"walk", &"attack", &"hurt_heavy"]:
		check(visual_a.has_animation(animation_name), "animação '%s'" % animation_name)
	check(visual_a.get_triangle_count() > 2000 and visual_a.get_triangle_count() <= MAX_ENEMY_TRIANGLES,
		"malha reduzida para o celular (%d triângulos)" % visual_a.get_triangle_count())
	check(visual_a.get_material() != visual_b.get_material(), "cada inimigo tem a própria cópia do material")
	var material := visual_a.get_material()
	check(material.albedo_texture != null and material.normal_texture != null, "material PBR do robô")
	check(first.get_node_or_null("CollisionShape") is CollisionShape3D, "a colisão em cápsula continua")
	first.get_health().apply_damage(DamageInfo.create(5.0))
	await wait_frames(1)
	check(visual_a.get_flash_strength() > 0.2, "o atingido pisca")
	check_eq(visual_b.get_flash_strength(), 0.0, "os outros não")


func test_enemy_animation_follows_the_ai_state() -> void:
	add_node(make_floor())
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	add_node(enemy)
	await wait_physics_frames(5)
	var visual := enemy.get_node("%Model") as CharacterVisual
	check([&"idle", &"walk"].has(visual.get_current_animation()), "parado ou patrulhando (%s)" % visual.get_current_animation())
	enemy.call("_set_state", Enemy.State.CHASE)
	check_eq(visual.get_current_animation(), &"walk", "perseguindo: anda")
	enemy.call("_set_state", Enemy.State.ATTACK)
	check_eq(visual.get_current_animation(), &"attack", "atacando: animação de ataque")


func test_player_body_is_the_animated_robot_in_third_person() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(30)
	var body := player.get_node("%BodyMesh") as CharacterVisual
	check(body != null and not body.get_meshes().is_empty(), "o jogador tem corpo modelado (não uma cápsula)")
	check(body.get_triangle_count() <= MAX_PLAYER_TRIANGLES, "orçamento do personagem (%d triângulos)" % body.get_triangle_count())
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(60)
	check(player.is_body_visible(), "visível em terceira pessoa")
	check([&"idle", &"idle_combat"].has(body.get_current_animation()), "parado: animação de espera (%s)" % body.get_current_animation())
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(30)
	check_eq(body.get_current_animation(), &"walk", "andando: ciclo de caminhada")
	Input.action_press(InputActions.SPRINT)
	await wait_physics_frames(30)
	check_eq(body.get_current_animation(), &"run", "correndo: ciclo de corrida")
	Input.action_release(InputActions.SPRINT)
	Input.action_release(InputActions.MOVE_FORWARD)


func test_arena_uses_pbr_materials_and_blender_models() -> void:
	var arena := ARENA_SCENE.instantiate() as WorldRoot
	arena.get_node("Enemies").free()
	(arena.get_node("StaticMeshBatcher") as StaticMeshBatcher).enabled = false
	add_node(arena)
	await wait_physics_frames(5)
	var floor_material := (arena.get_node("Props/Floor/Mesh") as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	var wall_material := (arena.get_node("Props/WallNorth/Mesh") as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	check(floor_material != null and floor_material.normal_texture != null, "piso PBR")
	check(wall_material != null and wall_material.normal_texture != null, "paredes PBR")
	check(floor_material != wall_material, "piso e paredes com materiais diferentes")
	var materials := {}
	var modeled := 0
	var triangles := 0
	for node: Node in arena.get_node("Props").find_children("*", "MeshInstance3D", true, false) + arena.get_node("Decor").find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		triangles += _triangles(instance.mesh)
		materials[instance.get_active_material(0)] = true
		if instance.mesh is ArrayMesh:
			modeled += 1
	check(modeled >= 30, "peças modeladas no Blender em uso (%d)" % modeled)
	check(materials.size() >= 10, "variedade de materiais, não um só em tudo (%d)" % materials.size())
	check(triangles <= MAX_ARENA_TRIANGLES, "orçamento de triângulos da arena (%d)" % triangles)
	check(arena.get_node_or_null("ReflectionProbe") is ReflectionProbe, "sonda de reflexo para os metais")
	var env := (arena.get_node("WorldEnvironment") as WorldEnvironment).environment
	check(env.glow_bloom < 0.05, "sem bloom de tela inteira (estourava a imagem)")
	check(env.ambient_light_energy <= 1.5, "luz ambiente moderada")


func test_impact_sparks_burst_from_the_surface_and_are_pooled() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	await wait_frames(2)
	var emitters := effects.get_spark_emitters()
	check_eq(emitters.size(), ShotEffects.SPARK_POOL_SIZE, "pool de faíscas criado de uma vez")
	var nodes_before := tree.get_node_count()
	effects.show_impact(Vector3(2.0, 1.0, -3.0), Vector3.UP, false, Color.CYAN)
	check(emitters[0].emitting, "o impacto solta faíscas")
	effects.show_impact(Vector3(0.0, 1.0, -8.0), Vector3(0.0, 0.0, 1.0), true, Color.CYAN)
	check_eq(emitters[1].amount, ShotEffects.SPARK_COUNT_TARGET, "mais faíscas ao atingir um alvo")
	for _i in 20:
		effects.show_impact(Vector3.ZERO, Vector3.UP, false, Color.CYAN)
	check_eq(tree.get_node_count(), nodes_before, "muitos impactos não criam nós novos")
