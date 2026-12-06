extends TestCase
## Fase 02.4 (tarefa 1B): protagonista original com elmo de lobo e capa.
## (Fase 3: vale também para o v2 e o v3 — mesmo contrato; ver test_fase3_protagonist_v3.gd.)
##
## Confere o contrato do modelo (docs/FASE02_4_PLANO.md): malhas e materiais por peça,
## esqueleto (mãos, weapon.R, cadeias da capa), as 10 animações e seus ciclos,
## orçamento de triângulos e texturas, dimensões, capa com molas (SpringBoneSimulator3D),
## brilho de dano e o jogador usando o modelo novo sem escala negativa.
## NÃO julga a beleza: as capturas reais ficam em docs/capturas/fase02_4/.

const MODEL_PATH := "res://assets/models/characters/nova_protagonist.glb"
const MODEL := preload("res://assets/models/characters/nova_protagonist.glb")
const PLAYER_SCENE := preload("res://player/player.tscn")
const MATERIAL_DIR := "res://assets/materials"
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const PARTS: Array[StringName] = [&"Helmet", &"Torso", &"Pauldron_L", &"Pauldron_R", &"Arms", &"Legs", &"Cape", &"Core"]
const ANIMATIONS: Array[StringName] = [&"idle", &"idle_combat", &"walk", &"run", &"jump", &"air", &"fall", &"aim", &"shoot", &"reload"]
const LOOPS: Array[StringName] = [&"idle", &"idle_combat", &"walk", &"run", &"air", &"fall", &"aim"]
const ONE_SHOTS: Array[StringName] = [&"jump", &"shoot", &"reload"]
const MAX_TRIANGLES := 23500  # Herói com armadura curva: corpo inteiro com capacete opcional, ≤ 23,5 mil triângulos
const MAX_TEXTURE_SIZE := 1024
const CAPE_COLUMNS: Array[String] = ["L", "C", "R"]


func _visual() -> CharacterVisual:
	var visual := CharacterVisual.new()
	visual.model_scene = MODEL
	add_node(visual)
	return visual


func _skeleton_of(node: Node) -> Skeleton3D:
	var found := node.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


func test_model_has_the_named_parts_with_own_materials() -> void:
	check(ResourceLoader.exists(MODEL_PATH), "o GLB do protagonista existe")
	check(ResourceLoader.exists("res://assets/models/characters/player_robot.glb"), "o robô antigo continua no repositório (para reverter)")
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var meshes := {}
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		meshes[StringName(node.name)] = node
	for part in PARTS:
		check(meshes.has(part), "malha '%s'" % part)
	check(not model.find_children("*", "SoftBody3D", true, false).size(), "sem SoftBody3D (caro no Android)")
	var materials := {}
	for part: StringName in meshes:
		var mesh := meshes[part] as MeshInstance3D
		check(mesh.skin != null, "'%s' é pele do esqueleto (anima junto, sem peça solta)" % part)
		var material := mesh.get_active_material(0) as StandardMaterial3D
		check(material != null, "'%s' tem material" % part)
		if material != null:
			materials[material.resource_path] = true
			var own := material.resource_path.get_base_dir() == MATERIAL_DIR and material.resource_path.get_file().begins_with("protagonist_")
			check(own, "'%s' usa material próprio do protagonista (%s)" % [part, material.resource_path])
	check(materials.size() >= 8, "materiais por peça (%d diferentes)" % materials.size())
	var core := (meshes[&"Core"] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	check(core.emission_enabled and core.emission_energy_multiplier >= 1.0, "núcleo do peito emissivo")
	var helmet := (meshes[&"Helmet"] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	# Fase 3 (v2): a armadura da ref. 2/3 é tinta branca fosca, não metal nu; o PBR
	# continua completo (normal + rugosidade + oclusão), só o metálico deixou de ser 1.
	check(helmet.normal_texture != null and helmet.roughness_texture != null and helmet.ao_texture != null,
		"armadura PBR com mapa normal, rugosidade e oclusão")
	var cape := (meshes[&"Cape"] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	check(cape.cull_mode == BaseMaterial3D.CULL_DISABLED and cape.metallic < 0.1, "capa de tecido visível dos dois lados")


func test_textures_fit_the_mobile_budget() -> void:
	for name in ["armor_albedo", "armor_normal", "armor_orm", "fabric_normal", "fabric_orm"]:
		var path := "res://assets/textures/protagonist/%s.png" % name
		var texture := load(path) as Texture2D
		check(texture != null, "%s carrega" % path)
		if texture != null:
			check(texture.get_width() <= MAX_TEXTURE_SIZE and texture.get_height() <= MAX_TEXTURE_SIZE, "%s ≤ 1024 px (%d)" % [path, texture.get_width()])
		var import_text := FileAccess.get_file_as_string(path + ".import")
		check(import_text.contains("compress/mode=2"), "%s com compressão VRAM" % path)
		if name.ends_with("normal"):
			check(import_text.contains("compress/normal_map=1"), "%s tratada como mapa normal" % path)


func test_skeleton_follows_the_contract() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var skeleton := _skeleton_of(model)
	check(skeleton != null, "tem Skeleton3D")
	if skeleton == null:
		return
	for bone in ["hips", "spine", "chest", "neck", "head", "hand.R", "hand.L", "weapon.R", "thigh.L", "thigh.R", "foot.L", "foot.R"]:
		check(skeleton.find_bone(bone) >= 0, "osso '%s'" % bone)
	var weapon := skeleton.find_bone("weapon.R")
	check_eq(skeleton.get_bone_name(skeleton.get_bone_parent(weapon)), "hand.R", "weapon.R é filho de hand.R")
	for column in CAPE_COLUMNS:
		var parent := ""
		for n in range(1, 5):
			var bone := skeleton.find_bone("cape.%s.%d" % [column, n])
			check(bone >= 0, "osso da capa cape.%s.%d" % [column, n])
			if bone >= 0 and n > 1:
				check_eq(skeleton.get_bone_name(skeleton.get_bone_parent(bone)), parent, "cadeia da capa encadeada (cape.%s.%d)" % [column, n])
			parent = "cape.%s.%d" % [column, n]


func test_weapon_bone_points_the_gun_forward_when_aiming() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var skeleton := _skeleton_of(model)
	var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.play(&"aim")
	player.seek(0.0, true)
	var pose := skeleton.get_bone_global_pose(skeleton.find_bone("weapon.R"))
	var barrel := -pose.basis.z.normalized()
	var up := pose.basis.y.normalized()
	check(barrel.dot(Vector3.FORWARD) > 0.95, "mirando: -Z do weapon.R (cano) aponta para a frente do modelo (%s)" % barrel)
	check(up.dot(Vector3.UP) > 0.95, "mirando: +Y do weapon.R aponta para cima (%s)" % up)
	check(pose.origin.y > 1.15 and pose.origin.y < 1.45 and pose.origin.z < -0.15, "a arma fica na altura do ombro, à frente do corpo (%s)" % pose.origin)


func test_ten_animations_with_the_right_cycles() -> void:
	var visual := _visual()
	await wait_frames(1)
	var player := visual.get_animation_player()
	check(player != null, "tem AnimationPlayer")
	if player == null:
		return
	for animation_name in ANIMATIONS:
		check(player.has_animation(animation_name), "animação '%s'" % animation_name)
	for animation_name in LOOPS:
		var animation := player.get_animation(animation_name)
		check_eq(animation.loop_mode, Animation.LOOP_LINEAR, "'%s' é ciclo" % animation_name)
		check(_cycle_closes(animation), "o ciclo '%s' fecha (primeira chave = última)" % animation_name)
	for animation_name in ONE_SHOTS:
		check_eq(player.get_animation(animation_name).loop_mode, Animation.LOOP_NONE, "'%s' não repete" % animation_name)
	for animation_name in [&"shoot", &"reload"]:
		var bones := _animated_bones(player.get_animation(animation_name))
		check(bones.has("hand.R") and bones.has("chest"), "'%s' anima tronco e braços" % animation_name)
		check(not bones.has("thigh.L") and not bones.has("hips"), "'%s' é só da parte superior (%s)" % [animation_name, bones])
	var run_bones := _animated_bones(player.get_animation(&"run"))
	check(run_bones.has("thigh.L") and run_bones.has("cape.C.1"), "a corrida anima pernas e capa")


func _animated_bones(animation: Animation) -> PackedStringArray:
	var bones := PackedStringArray()
	for track in animation.get_track_count():
		var path := animation.track_get_path(track)
		if path.get_subname_count() > 0:
			bones.append(String(path.get_subname(0)))
	return bones


func _cycle_closes(animation: Animation) -> bool:
	for track in animation.get_track_count():
		var keys := animation.track_get_key_count(track)
		if keys < 2:
			continue
		var first: Variant = animation.track_get_key_value(track, 0)
		var last: Variant = animation.track_get_key_value(track, keys - 1)
		if first is Quaternion:
			if absf((first as Quaternion).dot(last as Quaternion)) < 0.999:
				return false
		elif first is Vector3:
			if (first as Vector3).distance_to(last as Vector3) > 0.003:
				return false
	return true


func test_triangles_and_proportions() -> void:
	var visual := _visual()
	await wait_frames(1)
	var triangles := visual.get_triangle_count()
	check(triangles > 8000 and triangles <= MAX_TRIANGLES, "orçamento do jogador (%d triângulos ≤ %d)" % [triangles, MAX_TRIANGLES])
	var bounds := AABB()
	var first := true
	var armor_bounds := AABB()
	var first_armor := true
	for mesh: MeshInstance3D in visual.get_meshes():
		var box := visual.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
		if mesh.name != &"Cape":
			armor_bounds = box if first_armor else armor_bounds.merge(box)
			first_armor = false
	check_near(bounds.position.y, 0.0, 0.02, "pés na origem")
	check_near(bounds.end.y, 1.85, 0.07, "altura ~1,85 m (com o cabelo)")
	check(armor_bounds.size.x <= 0.85, "largura da armadura sem a capa cabe (%.2f m)" % armor_bounds.size.x)
	check(bounds.size.x <= 1.02, "envelope completo com a capa aberta (%.2f m)" % bounds.size.x)
	var helmet := visual.find_child("Helmet", true, false) as MeshInstance3D
	var cape := visual.find_child("Cape", true, false) as MeshInstance3D
	var helmet_box := helmet.get_aabb()
	var cape_box := cape.get_aabb()
	# Fase 3 (v3): cabeça humana à mostra (malha Helmet = espaço do capacete); o rosto (nariz
	# e a barba) continua para -Z e mais saliente que a nuca.
	check(helmet_box.position.z < -0.12 and -helmet_box.position.z > helmet_box.end.z + 0.03,
		"o rosto aponta para -Z (frente %.2f, nuca %.2f)" % [helmet_box.position.z, helmet_box.end.z])
	check(cape_box.get_center().z > 0.15, "a capa fica atrás (+Z)")


func test_cape_swings_with_springs_when_moving() -> void:
	var still := _visual()
	var moving := _visual()
	await wait_frames(2)
	var springs := moving.get_cape_simulator()
	check(springs != null, "a capa tem SpringBoneSimulator3D")
	if springs == null:
		return
	check_eq(springs.setting_count, 3, "três cadeias de molas (L, C, R)")
	check(springs.get_child_count() >= 3, "cápsulas de colisão no quadril e nas pernas (%d)" % springs.get_child_count())
	still.play(&"idle", 0.0)
	moving.play(&"idle", 0.0)
	# O resultado dos SkeletonModifier3D (molas) só vale dentro de `skeleton_updated`.
	var bone := moving.get_skeleton().find_bone("cape.C.4")
	var poses := {}
	moving.get_skeleton().skeleton_updated.connect(func() -> void:
		poses[&"moving"] = moving.get_skeleton().get_bone_global_pose(bone).origin)
	still.get_skeleton().skeleton_updated.connect(func() -> void:
		poses[&"still"] = still.get_skeleton().get_bone_global_pose(bone).origin)
	# Corre para a frente (-Z) a 6 m/s: a barra da capa deve ficar para trás (+Z).
	var largest := 0.0
	for _i in 45:
		moving.position.z -= 6.0 * maxf(moving.get_process_delta_time(), 1.0 / 120.0)
		await tree.process_frame
		if poses.has(&"moving") and poses.has(&"still"):
			largest = maxf(largest, (poses[&"moving"] as Vector3).z - (poses[&"still"] as Vector3).z)
	check(largest > 0.02, "em movimento a capa balança para trás (até %.3f m)" % largest)
	for _i in 240:
		await tree.process_frame
	var settled := (poses[&"moving"] as Vector3).distance_to(poses[&"still"] as Vector3)
	check(settled < 0.05, "parado de novo, a capa volta a cair (%.3f m da pose sem movimento)" % settled)


func test_part_materials_are_per_character_and_flash_still_works() -> void:
	var first := _visual()
	var second := _visual()
	await wait_frames(1)
	for part in PARTS:
		check(first.get_part_material(part) != null, "material da peça '%s'" % part)
	check(first.get_part_material(&"Helmet") != first.get_part_material(&"Torso"), "elmo e torso com materiais diferentes")
	check(first.get_part_material(&"Helmet") != second.get_part_material(&"Helmet"), "cada personagem tem a própria cópia")
	var helmet_a := first.get_part_material(&"Helmet") as StandardMaterial3D
	var helmet_b := second.get_part_material(&"Helmet") as StandardMaterial3D
	helmet_a.albedo_color = Color(1.0, 0.2, 0.2)
	check(helmet_b.albedo_color != helmet_a.albedo_color, "pintar o elmo de um não pinta o do outro")
	check(first.get_material() != null, "get_material() continua devolvendo um material (o do torso)")
	first.flash(0.6, 0.2)
	await wait_frames(1)
	check(first.get_flash_strength() > 0.2, "o brilho de dano aparece")
	check(first.get_meshes()[0].material_overlay != null, "por cima dos materiais por peça")
	check_eq(second.get_flash_strength(), 0.0, "e só no atingido")


func test_enemy_keeps_the_single_material_mode() -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	add_node(enemy)
	await wait_frames(2)
	var visual := enemy.get_node("%Model") as CharacterVisual
	check(visual.get_material() != null, "o inimigo continua com o material único")
	for mesh: MeshInstance3D in visual.get_meshes():
		check(mesh.material_override == visual.get_material(), "todas as malhas do robô usam o mesmo material copiado")
	check(visual.get_cape_simulator() == null, "o robô não tem capa: nenhuma mola criada")


func test_player_uses_the_protagonist_without_negative_scale() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(10)
	var body := player.get_node("%BodyMesh") as CharacterVisual
	check(body.model_scene != null and body.model_scene.resource_path == MODEL_PATH, "o jogador usa o protagonista novo")
	check(body.transform.basis.determinant() > 0.0, "sem escala negativa no BodyMesh")
	check(body.transform.basis.get_scale().is_equal_approx(Vector3.ONE), "escala 1")
	var shape := (player.get_node("CollisionShape") as CollisionShape3D).shape as CapsuleShape3D
	check(shape != null and is_equal_approx(shape.radius, 0.35) and is_equal_approx(shape.height, 1.8), "a cápsula de colisão não mudou")
	check(body.get_part_material(&"Helmet") != null, "materiais por peça no jogador")
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	await wait_physics_frames(60)
	check(not player.is_body_visible(), "em primeira pessoa o corpo some (não atrapalha a câmera)")
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(60)
	check(player.is_body_visible(), "em terceira pessoa aparece")
	# O modelo olha para -Z (contrato); o corpo precisa olhar para onde o jogador anda (-Z dele).
	var body_forward := body.global_basis * Vector3.FORWARD
	var player_forward := -player.global_basis.z
	check(body_forward.dot(player_forward) > 0.9,
		"o corpo olha para a frente do jogador (produto %.2f; se -1: player.gd ainda gira o BodyMesh 180°)" % body_forward.dot(player_forward))
