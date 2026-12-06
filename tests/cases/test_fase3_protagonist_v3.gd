extends TestCase
## Fase 3 (tarefa A3b): protagonista v3 (ref. 4 do dono: rosto humano à mostra) e braços
## em 1ª pessoa. Substitui o teste do v2 (capacete com orelhas e viseira azul saíram a
## pedido do dono); o contrato que o jogo usa continua o mesmo.
##
## Prova, no Godot headless: o contrato da Fase 02.4 (32 ossos com os mesmos nomes, as 10
## animações + `idle_lobby`), orçamento, peças nomeadas com material próprio, paleta da
## ref. 4 (placas brancas, as DUAS ombreiras vermelhas, traje preto, cinto de couro, capuz
## escuro, frisos vermelhos com emissão baixa), cabeça humana (pele PBR, olhos com íris nos
## dois lados, cabelo cobrindo o alto da cabeça, barba abaixo da boca), capa longa rasgada
## com barra vermelha e molas, texturas ≤ 1024 px com a variante HD 2048 fora do APK, a
## palma esquerda na GripLeft da Vórtice Nêmesis e os braços em 1ª pessoa.
## NÃO julga a fidelidade visual: ver docs/capturas/fase3/protagonista_v3_*.jpg.

const MODEL := preload("res://assets/models/characters/nova_protagonist.glb")
const FP_ARMS_PATH := "res://assets/models/characters/nova_fp_arms.glb"
const FP_PREVIEW := "res://characters/preview/fp_arms_preview.tscn"
const WEAPON := preload("res://weapons/models/nemesis_vortex_model.tscn")
const MESHES: Array[StringName] = [&"Helmet", &"Hair", &"Hood", &"Torso", &"Core", &"Pauldron_L", &"Pauldron_R",
	&"Arms", &"Legs", &"Belt", &"Undersuit", &"Cape"]
const BONES: Array[String] = ["hips", "spine", "chest", "neck", "head",
	"shoulder.R", "upper_arm.R", "forearm.R", "hand.R", "thigh.R", "shin.R", "foot.R",
	"shoulder.L", "upper_arm.L", "forearm.L", "hand.L", "thigh.L", "shin.L", "foot.L", "weapon.R",
	"cape.L.1", "cape.L.2", "cape.L.3", "cape.L.4", "cape.C.1", "cape.C.2", "cape.C.3", "cape.C.4",
	"cape.R.1", "cape.R.2", "cape.R.3", "cape.R.4"]
const ANIMATIONS: Array[StringName] = [&"idle", &"idle_combat", &"walk", &"run", &"jump", &"air", &"fall", &"aim", &"shoot", &"reload", &"idle_lobby"]
const MAX_TRIANGLES := 23500  # Herói com armadura curva: corpo inteiro com capacete opcional, ≤ 23,5 mil triângulos
const MAX_FP_TRIANGLES := 6000
## Quadrado da íris no atlas da pele (build_protagonist.py: EYE_UV, já no UV do Godot).
const EYE_UV_MIN := Vector2(0.875, 0.0)
const EYE_UV_MAX := Vector2(1.0, 0.125)
## Pasta HD é opcional (gerada pelo script, fora do git): o caminho é montado a partir
## da pasta-mãe para o validador estático não exigir que ela exista numa cópia limpa.
const HD_DIR := "res://assets/textures/protagonist" + "/hd"
const BUILD_SCRIPT := "res://tools/blender/build_protagonist.py"
## Palma esquerda a partir do osso hand.L (convenção do script e do teste da 3ª pessoa).
const PALM_ALONG_BONE := 0.055
const PALM_LIFT := 0.03
const MAX_LEFT_GRIP := 0.05
const FP_BONES: Array[String] = ["fp_root", "upperarm.L", "upperarm.R", "forearm.L", "forearm.R", "hand.L", "hand.R", "fp_weapon"]
const FINGERS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
const FP_ANIMATIONS: Array[StringName] = [&"fp_idle", &"fp_fire", &"fp_reload", &"fp_equip", &"fp_sprint", &"fp_melee"]
## Palma esquerda dos braços FP no espaço do osso hand.L (build_fp_arms.py: PALM_L).
const FP_PALM_L := Vector3(0.0, 0.05, -0.026)
const MAG_GRAB := Vector3(0.0, -0.125, -0.01)


func _skeleton_of(node: Node) -> Skeleton3D:
	var found := node.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


func _player_of(node: Node) -> AnimationPlayer:
	var found := node.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null


func _meshes(node: Node) -> Dictionary:
	var out := {}
	for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
		out[StringName(mesh.name)] = mesh
	return out


func _triangles(node: Node) -> int:
	var total := 0
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh: MeshInstance3D in meshes:
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			total += indices.size() / 3 if not indices.is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


## Fração dos vértices da malha cuja cor satisfaz `predicate`. A cor de vértice já é o
## valor sRGB (os materiais usam vertex_color_is_srgb = true).
func _color_share(mesh: MeshInstance3D, predicate: Callable) -> float:
	var colors: PackedColorArray = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	if colors.is_empty():
		return 0.0
	var hits := 0
	for color in colors:
		if predicate.call(color):
			hits += 1
	return float(hits) / colors.size()


## Fração da ÁREA da malha (triângulos com os três vértices na cor) — mede o que se vê.
func _area_share(mesh: MeshInstance3D, predicate: Callable, front_projection := false) -> float:
	var arrays := mesh.mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var total := 0.0
	var hit := 0.0
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i + 1]
		var c := indices[i + 2]
		var area := (verts[b] - verts[a]).cross(verts[c] - verts[a]).length() * 0.5
		if front_projection:
			# Measure the ceramic coverage seen from the front, not back fabric or edge-on casing.
			var normal := (normals[a] + normals[b] + normals[c]) / 3.0
			area *= maxf(0.0, normal.dot(Vector3.FORWARD))
		total += area
		if predicate.call(colors[a]) and predicate.call(colors[b]) and predicate.call(colors[c]):
			hit += area
	return hit / maxf(total, 1e-9)


func _is_white(c: Color) -> bool:
	return c.r > 0.7 and c.g > 0.7 and c.b > 0.7


func _is_red(c: Color) -> bool:
	return c.r > 0.55 and c.g < 0.2 and c.b < 0.2


func _is_dark(c: Color) -> bool:
	return c.get_luminance() < 0.25


func _is_leather(c: Color) -> bool:
	return c.r > c.g and c.g > c.b and c.get_luminance() < 0.4 and c.r - c.b > 0.06


# --- Protagonista v3 ----------------------------------------------------------------

func test_same_contract_as_phase_02_4() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var skeleton := _skeleton_of(model)
	check(skeleton != null, "tem Skeleton3D")
	if skeleton == null:
		return
	check_eq(skeleton.get_bone_count(), BONES.size(), "32 ossos (mesmo esqueleto da Fase 02.4)")
	for bone in BONES:
		check(skeleton.find_bone(bone) >= 0, "osso '%s' com o mesmo nome" % bone)
	var meshes := _meshes(model)
	for part in MESHES:
		check(meshes.has(part), "malha '%s'" % part)
	var player := _player_of(model)
	for animation_name in ANIMATIONS:
		check(player.has_animation(animation_name), "animação '%s'" % animation_name)
	var triangles := _triangles(model)
	print("PROTAGONISTA_V3 triângulos=%d" % triangles)
	check(triangles > 10000 and triangles <= MAX_TRIANGLES, "orçamento do personagem (%d ≤ %d)" % [triangles, MAX_TRIANGLES])


func test_palette_follows_reference_4() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var meshes := _meshes(model)
	for part: StringName in [&"Torso", &"Arms", &"Legs"]:
		var white := _area_share(meshes[part], _is_white, true)
		# O desenho atual mantém o peito claro, mas deixa o tecido e as
		# articulações escuros entre as placas menores dos membros.
		var minimum_plate_area := 0.19 if part == &"Torso" else 0.13
		check(white > minimum_plate_area, "placas prateadas em '%s' (%.0f%% da área)" % [part, white * 100.0])
		check(_color_share(meshes[part], _is_dark) > 0.35,
			"contraste mínimo com os vãos e a camada escura em '%s'" % part)
	for part: StringName in [&"Pauldron_L", &"Pauldron_R"]:
		var red := _area_share(meshes[part], _is_red)
		print("OMBREIRA %s área vermelha %.2f" % [part, red])
		check(red > 0.45, "'%s' vermelha como na ref. 4 (%.0f%% da área)" % [part, red * 100.0])
	check(_color_share(meshes[&"Undersuit"], _is_dark) > 0.95, "traje preto")
	check(_color_share(meshes[&"Hood"], _is_dark) > 0.9, "capuz/cachecol escuro")
	check(_area_share(meshes[&"Belt"], _is_leather) > 0.5, "cinto e bolsas de couro marrom")
	for part: StringName in [&"Legs", &"Arms", &"Torso"]:
		check(_color_share(meshes[part], _is_red) > 0.01, "detalhes vermelhos em '%s' (joelhos/canelas, punhos, peito)" % part)
	for part: StringName in [&"Torso", &"Legs", &"Pauldron_R"]:
		var mesh := meshes[part] as MeshInstance3D
		var colors: PackedColorArray = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var tones := {}
		for color in colors:
			tones[color.to_html(false)] = true
		check(tones.size() >= 5, "'%s' com desgaste nas bordas (cores de borda/vão além da base: %d tons)" % [part, tones.size()])


func test_part_materials_and_low_red_emission() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	for part: StringName in MESHES:
		var mesh := _meshes(model)[part] as MeshInstance3D
		var material := mesh.get_active_material(0) as StandardMaterial3D
		check(material != null and material.resource_path.get_file().begins_with("protagonist_"), "'%s' com material do protagonista" % part)
		if material == null:
			continue
		if part == &"Core":
			check(material.emission_enabled, "'Core' (frisos) é luz")
			check(material.emission.s > 0.5 and material.emission.r > material.emission.b, "frisos vermelhos, não brancos (%s)" % material.emission)
			check(material.emission_energy_multiplier <= 2.5, "emissão baixa (%.1f)" % material.emission_energy_multiplier)
		else:
			check(not material.emission_enabled, "'%s' não emite luz" % part)


func test_head_is_human_with_eyes_hair_and_beard() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var meshes := _meshes(model)
	var head := meshes[&"Helmet"] as MeshInstance3D
	var skin := head.get_active_material(0) as StandardMaterial3D
	check(skin.resource_path.get_file() == "protagonist_skin.tres", "a cabeça usa a pele (sem capacete)")
	check(skin.albedo_texture != null and skin.normal_texture != null and skin.roughness_texture != null, "pele PBR: albedo, normal (poros) e rugosidade")
	if skin.albedo_texture != null:
		var image := skin.albedo_texture.get_image()
		image.decompress()
		var tone := image.get_pixel(image.get_width() / 3, image.get_height() / 2)
		var avg := Color(0, 0, 0)
		var samples := 0
		for y in range(0, image.get_height(), 16):
			for x in range(0, int(image.get_width() * 0.85), 16):
				var c := image.get_pixel(x, y)
				if c.r > 0.35:
					avg += c
					samples += 1
		avg /= maxf(samples, 1.0)
		check(samples > 100 and avg.r > avg.g and avg.g > avg.b, "tom de pele (r > g > b) no atlas: %s (amostra %s)" % [avg, tone])
	var box := head.get_aabb()
	check(box.end.y > 1.76 and box.end.y < 1.84, "alto da cabeça humana a %.2f m" % box.end.y)
	check(box.position.z < -0.14, "rosto (nariz) para a frente, -Z (%.2f)" % box.position.z)
	# Olhos: vértices com UV no quadrado da íris, um de cada lado, na altura dos olhos.
	var arrays := head.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var right := 0
	var left := 0
	for i in verts.size():
		var uv := uvs[i]
		if uv.x >= EYE_UV_MIN.x and uv.y <= EYE_UV_MAX.y and verts[i].y > 1.66 and verts[i].y < 1.74 and verts[i].z < -0.09:
			if verts[i].x > 0.01:
				right += 1
			elif verts[i].x < -0.01:
				left += 1
	check(right > 10 and left > 10, "dois olhos com íris (vértices D=%d E=%d)" % [right, left])
	var hair := meshes[&"Hair"] as MeshInstance3D
	var hair_box := hair.get_aabb()
	check(hair_box.end.y > box.end.y + 0.01, "cabelo com volume acima do couro (%.3f > %.3f)" % [hair_box.end.y, box.end.y])
	var hair_mat := hair.get_active_material(0) as StandardMaterial3D
	check(hair_mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and hair_mat.cull_mode == BaseMaterial3D.CULL_DISABLED, "mechas em cartões com alfa, dos dois lados")
	var beard := 0
	for v in (hair.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		if v.y < 1.62 and v.z < -0.1:
			beard += 1
	check(beard > 20, "barba curta abaixo da boca (%d vértices)" % beard)


func test_cape_is_long_torn_red_edged_and_springy() -> void:
	var visual := CharacterVisual.new()
	visual.model_scene = MODEL
	add_node(visual)
	await wait_frames(1)
	var cape := visual.find_child("Cape", true, false) as MeshInstance3D
	var box := cape.get_aabb()
	check(box.position.y < 0.3, "capa longa, até a canela (barra em %.2f m)" % box.position.y)
	check(box.get_center().z > 0.15, "atrás do corpo")
	check(_triangles(cape) >= 400, "mais segmentos que a v1 (%d triângulos)" % _triangles(cape))
	var material := cape.get_active_material(0) as StandardMaterial3D
	check(material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED, "bordas rasgadas por alfa")
	check(material.cull_mode == BaseMaterial3D.CULL_DISABLED, "visível dos dois lados")
	var albedo := material.albedo_texture
	check(albedo != null and albedo.get_width() <= 1024, "textura própria ≤ 1024 px")
	if albedo != null:
		var image := albedo.get_image()
		image.decompress()
		check(image.detect_alpha() != Image.ALPHA_NONE, "a textura da capa tem alfa (rasgos)")
		var red := 0
		var torn := 0
		for x in range(0, image.get_width(), 8):
			for y in range(int(image.get_height() * 0.7), image.get_height(), 8):
				var c := image.get_pixel(x, y)
				if c.a > 0.5 and c.r > c.g * 2.5 and c.r > 0.2:
					red += 1
				if c.a < 0.1:
					torn += 1
		check(red > 40, "barra vermelha na parte de baixo (%d amostras)" % red)
		check(torn > 40, "barra irregular recortada (%d amostras transparentes)" % torn)
	var springs := visual.get_cape_simulator()
	check(springs != null and springs.setting_count == 3, "molas nas três cadeias cape.L/C/R")


func test_textures_fit_and_hd_versions_stay_out_of_the_build() -> void:
	var dir := "res://assets/textures/protagonist"
	var hd_present := DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(HD_DIR))
	for file_name in DirAccess.get_files_at(dir):
		if not file_name.ends_with(".png"):
			continue
		var texture := load(dir.path_join(file_name)) as Texture2D
		check(texture != null and texture.get_width() <= 1024 and texture.get_height() <= 1024, "%s ≤ 1024 px" % file_name)
		check(FileAccess.get_file_as_string(dir.path_join(file_name) + ".import").contains("compress/mode=2"), "%s com compressão VRAM" % file_name)
		if hd_present:  # cópia de trabalho que rodou o script: cada textura tem a HD
			check(FileAccess.file_exists(HD_DIR.path_join(file_name)), "versão HD de %s" % file_name)
	# As HD (2048 px) não vão para o git nem para o APK (.gitignore). Numa cópia limpa (CI)
	# a pasta não existe: então prova-se que o script as GERA em 2048 e as tira da
	# importação, e que o .gitignore as mantém fora do versionamento.
	var script := FileAccess.get_file_as_string(BUILD_SCRIPT)
	check(script.contains("HD_SIZE = 2048") and script.contains("TEXTURES_HD / \".gdignore\""), "o script gera as HD em 2048 px com .gdignore")
	check(FileAccess.get_file_as_string("res://.gitignore").contains("assets/textures/protagonist/hd/"), "HD fora do git (.gitignore)")
	if hd_present:
		check(FileAccess.file_exists(HD_DIR.path_join(".gdignore")), "hd/ fora da importação e do APK (.gdignore)")
		var hd := Image.load_from_file(ProjectSettings.globalize_path(HD_DIR.path_join("skin_albedo.png")))
		check(hd != null and hd.get_width() == 2048, "HD em 2048 px")
	for file_name in DirAccess.get_files_at("res://assets/materials"):
		if file_name.begins_with("protagonist_"):
			check(not FileAccess.get_file_as_string("res://assets/materials/" + file_name).contains("/hd/"), "%s não usa as texturas HD" % file_name)


func test_left_palm_is_on_the_grip_left_when_holding_the_gun() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var skeleton := _skeleton_of(model)
	var player := _player_of(model)
	var weapon := WEAPON.instantiate() as Node3D
	add_node(weapon)
	var offset := (weapon.get_node("GripLeft") as Node3D).position - (weapon.get_node("GripRight") as Node3D).position
	for animation_name: StringName in [&"aim", &"idle_combat", &"walk"]:
		player.play(animation_name)
		player.seek(0.2, true)
		var gun := skeleton.get_bone_global_pose(skeleton.find_bone("weapon.R"))
		var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand.L"))
		var palm := hand.origin + hand.basis.y.normalized() * PALM_ALONG_BONE + gun.basis.y.normalized() * PALM_LIFT
		var grip_left := gun * offset
		var distance := palm.distance_to(grip_left)
		print("MAO_ESQUERDA_V3 %s: palma → GripLeft = %.3f m" % [animation_name, distance])
		check(distance < MAX_LEFT_GRIP, "'%s': palma esquerda na GripLeft (%.1f cm < 5 cm)" % [animation_name, distance * 100.0])
	weapon.queue_free()


# --- Braços em 1ª pessoa -------------------------------------------------------------

func _fp_arms() -> Node3D:
	var scene := load(FP_ARMS_PATH) as PackedScene
	var arms := scene.instantiate() as Node3D
	add_node(arms)
	return arms


func test_fp_arms_rig_animations_and_budget() -> void:
	check(ResourceLoader.exists(FP_ARMS_PATH), "o GLB dos braços existe")
	var arms := _fp_arms()
	var skeleton := _skeleton_of(arms)
	check(skeleton != null, "tem esqueleto próprio")
	if skeleton == null:
		return
	for bone in FP_BONES:
		check(skeleton.find_bone(bone) >= 0, "osso '%s'" % bone)
	check_eq(skeleton.get_bone_name(skeleton.get_bone_parent(skeleton.find_bone("fp_weapon"))), "hand.R", "fp_weapon é filho de hand.R")
	for side in ["L", "R"]:
		for finger in FINGERS:
			var first := skeleton.find_bone("%s.01.%s" % [finger, side])
			var second := skeleton.find_bone("%s.02.%s" % [finger, side])
			check(first >= 0 and second >= 0, "dedo %s.%s com duas falanges" % [finger, side])
			if second >= 0:
				check_eq(skeleton.get_bone_parent(second), first, "%s.02.%s encadeado" % [finger, side])
	var player := _player_of(arms)
	for animation_name in FP_ANIMATIONS:
		check(player.has_animation(animation_name), "animação '%s'" % animation_name)
	check_near(player.get_animation(&"fp_reload").length, 1.8, 0.05, "fp_reload dura 1,8 s (recarga da Nêmesis)")
	var triangles := _triangles(arms)
	check(triangles > 3000 and triangles <= MAX_FP_TRIANGLES, "orçamento dos braços (%d ≤ %d)" % [triangles, MAX_FP_TRIANGLES])
	for mesh: MeshInstance3D in arms.find_children("*", "MeshInstance3D", true, false):
		var material := mesh.get_active_material(0)
		check(material != null and material.resource_path.get_file().begins_with("protagonist_"), "'%s' com material do protagonista" % mesh.name)
		check(mesh.skin != null, "'%s' é pele do esqueleto" % mesh.name)


func test_fp_weapon_bone_points_forward_and_both_hands_hold_the_gun() -> void:
	var arms := _fp_arms()
	var skeleton := _skeleton_of(arms)
	var player := _player_of(arms)
	var weapon := WEAPON.instantiate() as Node3D
	add_node(weapon)
	var offset := (weapon.get_node("GripLeft") as Node3D).position - (weapon.get_node("GripRight") as Node3D).position
	player.play(&"fp_idle")
	player.seek(0.3, true)
	var gun := skeleton.get_bone_global_pose(skeleton.find_bone("fp_weapon"))
	check((-gun.basis.z.normalized()).dot(Vector3.FORWARD) > 0.98, "fp_weapon: -Z (cano) para a frente da câmera")
	check(gun.basis.y.normalized().dot(Vector3.UP) > 0.98, "fp_weapon: +Y para cima")
	check(gun.origin.z < -0.25 and gun.origin.x > 0.05 and gun.origin.y < -0.1, "arma à frente, à direita e abaixo do olho (%s)" % gun.origin)
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand.L"))
	var palm := hand * FP_PALM_L
	var distance := palm.distance_to(gun * offset)
	check(distance < 0.03, "mão esquerda na GripLeft em fp_idle (%.1f cm)" % (distance * 100.0))
	# Recarga: no encaixe (68%) a palma esquerda está sob o carregador, na curva da arma.
	var reload_length := player.get_animation(&"fp_reload").length
	for fraction: float in [0.2, 0.6, 0.68]:
		player.play(&"fp_reload")
		player.seek(fraction * reload_length, true)
		gun = skeleton.get_bone_global_pose(skeleton.find_bone("fp_weapon"))
		hand = skeleton.get_bone_global_pose(skeleton.find_bone("hand.L"))
		var pose := WeaponModelAnimator.magazine_pose(fraction, 0.68)
		var magazine := weapon.get_node("Magazine") as Node3D
		var local := Basis(Vector3.RIGHT, deg_to_rad(pose.y)) * MAG_GRAB + Vector3(0.0, -pose.x, 0.0)
		var grab := gun * (magazine.position + local - (weapon.get_node("GripRight") as Node3D).position)
		var gap := (hand * FP_PALM_L).distance_to(grab)
		check(gap < 0.04, "fp_reload em %d%%: a mão esquerda segura o carregador (%.1f cm)" % [int(fraction * 100.0), gap * 100.0])
	weapon.queue_free()


func test_fp_fingers_articulate_and_cycles_close() -> void:
	var arms := _fp_arms()
	var skeleton := _skeleton_of(arms)
	var player := _player_of(arms)
	var middle := skeleton.find_bone(&"index.02.L")
	var distal := skeleton.find_bone(&"index.03.L")
	check(middle >= 0 and distal >= 0, "indicador com falanges média e distal independentes")
	if mini(middle, distal) < 0:
		return
	player.play(&"fp_idle")
	player.seek(0.0, true)
	var mid_holding := skeleton.get_bone_pose_rotation(middle)
	var tip_holding := skeleton.get_bone_pose_rotation(distal)
	player.play(&"fp_equip")
	player.seek(0.0, true)
	var mid_fold := mid_holding.angle_to(skeleton.get_bone_pose_rotation(middle))
	var tip_fold := tip_holding.angle_to(skeleton.get_bone_pose_rotation(distal))
	check(mid_fold > deg_to_rad(10.0) and tip_fold > deg_to_rad(5.0),
		"dobras separadas, em vez de deformar o dedo inteiro numa única peça")
	check(mid_fold + tip_fold > deg_to_rad(20.0),
		"articulação total do indicador entre pega e troca: %.0f°" % rad_to_deg(mid_fold + tip_fold))
	for animation_name: StringName in [&"fp_idle", &"fp_sprint"]:
		var animation := player.get_animation(animation_name)
		var closes := true
		for track in animation.get_track_count():
			var keys := animation.track_get_key_count(track)
			if keys > 1 and animation.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				if absf((animation.track_get_key_value(track, 0) as Quaternion).dot(animation.track_get_key_value(track, keys - 1) as Quaternion)) < 0.999:
					closes = false
		check(closes, "o ciclo '%s' fecha (primeira chave = última)" % animation_name)


func test_fp_preview_holds_the_nemesis_on_the_weapon_bone() -> void:
	var preview := (load(FP_PREVIEW) as PackedScene).instantiate() as Node3D
	add_node(preview)
	await wait_frames(2)
	var socket := preview.find_child("WeaponSocket", true, false) as BoneAttachment3D
	check(socket != null and socket.bone_name == "fp_weapon", "BoneAttachment3D no fp_weapon")
	check(socket != null and socket.get_child_count() == 1 and socket.get_child(0).name == "NemesisVortexModel", "com a Vórtice Nêmesis")
	var player := preview.get("animation_player") as AnimationPlayer
	check(player != null and player.get_animation(&"fp_idle").loop_mode == Animation.LOOP_LINEAR, "fp_idle em ciclo na prévia")
