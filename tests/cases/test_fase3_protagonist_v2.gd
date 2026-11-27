extends TestCase
## Fase 3 (tarefa A3): protagonista v2 (refs. 2/3 do dono) e braços em 1ª pessoa.
##
## Prova, no Godot headless: o mesmo contrato da Fase 02.4 (32 ossos com os mesmos
## nomes, 11 malhas, 10 animações), orçamento, paleta por peça (branco/preto/vermelho,
## luzes azuis e vermelhas sem emissão branca), capa longa com faixa/emblema/alfa e molas,
## texturas ≤ 1024 px com versões HD 2048 fora da importação, a palma esquerda na GripLeft
## da Vórtice Nêmesis nas poses com arma, e os braços em 1ª pessoa (ossos, dedos que
## articulam, animações, arma no fp_weapon, mão esquerda na arma e no carregador).
## NÃO julga a fidelidade visual: ver docs/capturas/fase3/protagonista_v2_*.jpg.

const MODEL := preload("res://assets/models/characters/nova_protagonist.glb")
const FP_ARMS_PATH := "res://assets/models/characters/nova_fp_arms.glb"
const FP_PREVIEW := "res://characters/preview/fp_arms_preview.tscn"
const WEAPON := preload("res://weapons/models/nemesis_vortex_model.tscn")
const MESHES: Array[StringName] = [&"Helmet", &"Visor", &"Torso", &"Core", &"Pauldron_L", &"Pauldron_R",
	&"Arms", &"Legs", &"Belt", &"Undersuit", &"Cape"]
const BONES: Array[String] = ["hips", "spine", "chest", "neck", "head",
	"shoulder.R", "upper_arm.R", "forearm.R", "hand.R", "thigh.R", "shin.R", "foot.R",
	"shoulder.L", "upper_arm.L", "forearm.L", "hand.L", "thigh.L", "shin.L", "foot.L", "weapon.R",
	"cape.L.1", "cape.L.2", "cape.L.3", "cape.L.4", "cape.C.1", "cape.C.2", "cape.C.3", "cape.C.4",
	"cape.R.1", "cape.R.2", "cape.R.3", "cape.R.4"]
const ANIMATIONS: Array[StringName] = [&"idle", &"idle_combat", &"walk", &"run", &"jump", &"air", &"fall", &"aim", &"shoot", &"reload"]
const MAX_TRIANGLES := 14000
const MAX_FP_TRIANGLES := 6000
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
func _area_share(mesh: MeshInstance3D, predicate: Callable) -> float:
	var arrays := mesh.mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var total := 0.0
	var hit := 0.0
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i + 1]
		var c := indices[i + 2]
		var area := (verts[b] - verts[a]).cross(verts[c] - verts[a]).length() * 0.5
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


# --- Protagonista v2 ----------------------------------------------------------------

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
	check(triangles > 10000 and triangles <= MAX_TRIANGLES, "orçamento do personagem (%d ≤ %d)" % [triangles, MAX_TRIANGLES])


func test_palette_follows_the_reference() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var meshes := _meshes(model)
	for part: StringName in [&"Helmet", &"Torso", &"Arms", &"Legs"]:
		var white := _color_share(meshes[part], _is_white)
		check(white > 0.25, "placas brancas em '%s' (%.0f%% dos vértices)" % [part, white * 100.0])
	check(_color_share(meshes[&"Helmet"], _is_dark) > 0.15, "capacete com partes pretas (viseira, casco)")
	check(_color_share(meshes[&"Undersuit"], _is_dark) > 0.95, "macacão preto")
	var left_red := _area_share(meshes[&"Pauldron_L"], _is_red)
	var right_red := _area_share(meshes[&"Pauldron_R"], _is_red)
	var right_white := _area_share(meshes[&"Pauldron_R"], _is_white)
	print("OMBREIRAS área vermelha E=%.2f D=%.2f, branca D=%.2f" % [left_red, right_red, right_white])
	check(left_red > 0.45, "ombreira ESQUERDA vermelha (%.0f%% da área)" % (left_red * 100.0))
	check(right_white > 0.45 and right_red < left_red * 0.5, "a direita é branca com detalhes vermelhos (%.0f%% branca, %.0f%% vermelha)" % [right_white * 100.0, right_red * 100.0])
	check(_color_share(meshes[&"Pauldron_L"], _is_dark) > 0.01, "emblema-estrela escuro na ombreira esquerda")
	for part: StringName in [&"Legs", &"Arms", &"Belt", &"Helmet"]:
		check(_color_share(meshes[part], _is_red) > 0.01, "detalhes vermelhos em '%s' (joelhos, antebraços, cintura, laterais do capacete)" % part)


func test_part_materials_without_white_emission() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	for part: StringName in MESHES:
		var mesh := _meshes(model)[part] as MeshInstance3D
		var material := mesh.get_active_material(0) as StandardMaterial3D
		check(material != null and material.resource_path.get_file().begins_with("protagonist_"), "'%s' com material do protagonista" % part)
		if material == null:
			continue
		if part == &"Visor" or part == &"Core":
			check(material.emission_enabled, "'%s' é luz (emissivo)" % part)
			check(material.emission.s > 0.5, "'%s' com emissão saturada, não branca (%s)" % [part, material.emission])
			check(material.emission_energy_multiplier <= 4.0, "'%s' com brilho de detalhe" % part)
		else:
			check(not material.emission_enabled, "'%s' não emite luz" % part)
	var visor := (_meshes(model)[&"Visor"] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	var core := (_meshes(model)[&"Core"] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	check(visor.emission.b > visor.emission.r, "viseira e LEDs azuis")
	check(core.emission.r > core.emission.b, "luzes do peito e da nuca vermelhas")


func test_helmet_has_wolf_ears_and_a_horizontal_visor() -> void:
	var model := MODEL.instantiate() as Node3D
	add_node(model)
	var helmet := (_meshes(model)[&"Helmet"] as MeshInstance3D).get_aabb()
	check(helmet.end.y > 1.84, "orelhas angulares acima do capacete (topo %.2f m)" % helmet.end.y)
	check(helmet.size.z < 0.36, "sem focinho longo (profundidade %.2f m)" % helmet.size.z)
	# A fenda da viseira: vértices do Visor na altura dos olhos, na frente, mais largos que altos.
	var visor: PackedVector3Array = (_meshes(model)[&"Visor"] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var slit := AABB()
	var first := true
	for v in visor:
		if v.y > 1.6 and v.z < -0.05:
			slit = AABB(v, Vector3.ZERO) if first else slit.expand(v)
			first = false
	check(not first and slit.size.x > 0.15 and slit.size.y < 0.05, "viseira horizontal (%s)" % slit.size)


func test_cape_is_long_torn_and_springy() -> void:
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
	check(albedo != null and albedo.get_width() <= 1024, "textura própria (faixa, emblema) ≤ 1024 px")
	if albedo != null:
		var image := albedo.get_image()
		image.decompress()
		check(image.detect_alpha() != Image.ALPHA_NONE, "a textura da capa tem alfa (rasgos)")
	var springs := visual.get_cape_simulator()
	check(springs != null and springs.setting_count == 3, "molas nas três cadeias cape.L/C/R")


func test_textures_fit_and_hd_versions_stay_out_of_the_build() -> void:
	var dir := "res://assets/textures/protagonist"
	for file_name in DirAccess.get_files_at(dir):
		if not file_name.ends_with(".png"):
			continue
		var texture := load(dir.path_join(file_name)) as Texture2D
		check(texture != null and texture.get_width() <= 1024 and texture.get_height() <= 1024, "%s ≤ 1024 px" % file_name)
		check(FileAccess.get_file_as_string(dir.path_join(file_name) + ".import").contains("compress/mode=2"), "%s com compressão VRAM" % file_name)
		check(FileAccess.file_exists(dir.path_join("hd").path_join(file_name)), "versão HD de %s" % file_name)
	check(FileAccess.file_exists(dir.path_join("hd/.gdignore")), "hd/ fora da importação e do APK (.gdignore)")
	var hd := Image.load_from_file(ProjectSettings.globalize_path(dir.path_join("hd/cape_albedo.png")))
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
		print("MAO_ESQUERDA_V2 %s: palma → GripLeft = %.3f m" % [animation_name, distance])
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
		check(material != null and material.resource_path.get_file().begins_with("protagonist_"), "'%s' com material do v2" % mesh.name)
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
	var bone := skeleton.find_bone("index.02.L")
	player.play(&"fp_idle")
	player.seek(0.0, true)
	var holding := skeleton.get_bone_pose_rotation(bone)
	player.play(&"fp_equip")
	player.seek(0.0, true)
	var open := skeleton.get_bone_pose_rotation(bone)
	check(holding.angle_to(open) > deg_to_rad(20.0), "os dedos dobram (index.02.L muda %.0f°)" % rad_to_deg(holding.angle_to(open)))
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
