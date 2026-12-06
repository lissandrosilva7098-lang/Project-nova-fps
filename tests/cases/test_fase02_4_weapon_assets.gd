extends TestCase
## Fase 02.4 (tarefa 1C): assets da arma Vórtice Nêmesis — modelo e pacote de áudio.
##
## Valida o CONTRATO com a integração (onda 2): nós da cena, posições coerentes de
## Muzzle e mãos, orçamento de triângulos, materiais sem emissão branca, tamanho
## comparável à Pulso Zéfiro (encaixa no ViewSocket atual) e os sons do conjunto
## da arma (todos importam como AudioStream, mono, curtos, comprimidos para Android).
## NÃO julga beleza nem som: capturas reais em docs/capturas/fase02_4/arma_*.jpg e
## a avaliação auditiva ficam com o dono, no aparelho.

const NEMESIS_SCENE := "res://weapons/models/nemesis_vortex_model.tscn"
const ZEPHYR_SCENE := "res://weapons/models/zephyr_pulse_model.tscn"
const SFX_DIR := "res://assets/audio/sfx/weapons/nemesis_vortex/"
const MATERIAL_DIR := "res://assets/materials/"
const MATERIAL_PREFIX := "weapon_nemesis_"
## Teto da Nêmesis reconstruída em peças, com uma única instância no viewmodel.
const MAX_TRIANGLES := 14000
const MESH_PARTS: Array[String] = ["Body", "Frame", "Barrel", "Stock", "Grip", "Sight", "Accent", "Core", "Magazine"]
const SOUNDS: Array[String] = [
	"fire_1", "fire_2", "fire_3", "fire_4", "fire_energy_1", "fire_energy_2",
	"impact_projectile_1", "impact_projectile_2", "impact_metal_1", "impact_metal_2", "impact_metal_3",
	"impact_enemy_1", "impact_enemy_2", "impact_enemy_3", "reload_start", "reload_mid", "reload_end",
	"equip", "dry_fire",
]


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


## AABB de todas as malhas do modelo, no espaço da raiz do modelo.
func _bounds(model: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or part.name == "MuzzleFlash":
			continue
		var box := (model.global_transform.affine_inverse() * part.global_transform) * part.mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


func _spawn(path: String) -> Node3D:
	var scene := load(path) as PackedScene
	check(scene != null, "%s carrega" % path)
	if scene == null:
		return null
	var model := scene.instantiate() as Node3D
	add_node(model)
	return model


func test_scene_has_every_node_of_the_contract() -> void:
	var model := _spawn(NEMESIS_SCENE)
	if model == null:
		return
	check(model.get_class() == "Node3D", "a raiz é Node3D")
	for marker_name in ["Muzzle", "GripRight", "GripLeft"]:
		check(model.get_node_or_null(marker_name) is Marker3D, "'%s' é Marker3D filho da raiz" % marker_name)
	check(model.get_node_or_null("Core") is MeshInstance3D, "'Core' é MeshInstance3D filho da raiz")
	check(model.get_node_or_null("Magazine") is MeshInstance3D, "'Magazine' é MeshInstance3D filho da raiz")
	check(model.get_node_or_null("Muzzle/MuzzleFlash") is MeshInstance3D, "o clarão fica sob o Muzzle, como na Zéfiro")
	var flash := model.get_node_or_null("Muzzle/MuzzleFlash") as Node3D
	check(flash != null and not flash.visible, "o clarão começa escondido")
	for part_name in MESH_PARTS:
		var part := model.get_node_or_null(part_name) as MeshInstance3D
		check(part != null and part.mesh is ArrayMesh, "'%s' é malha modelada" % part_name)
		if part != null:
			check(part.get_active_material(0) != null, "'%s' tem material próprio" % part_name)
			check(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "'%s' não projeta sombra (1ª pessoa)" % part_name)


func test_triangle_budget_for_first_person() -> void:
	var model := _spawn(NEMESIS_SCENE)
	if model == null:
		return
	var total := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.name != "MuzzleFlash" and part.mesh != null:
			total += _triangles(part.mesh)
	check(total > 4000, "detalhe real: chanfros, cortes, anéis (%d triângulos)" % total)
	check(total <= MAX_TRIANGLES, "cabe no orçamento de 1ª pessoa (%d ≤ %d)" % [total, MAX_TRIANGLES])


func test_muzzle_and_grips_are_where_the_hands_and_shot_expect() -> void:
	var model := _spawn(NEMESIS_SCENE)
	if model == null:
		return
	var bounds := _bounds(model)
	var muzzle := (model.get_node("Muzzle") as Node3D).position
	var right := (model.get_node("GripRight") as Node3D).position
	var left := (model.get_node("GripLeft") as Node3D).position
	check(muzzle.z < -0.45, "o cano termina à frente (-Z) (z = %.3f)" % muzzle.z)
	check(absf(muzzle.z - bounds.position.z) < 0.03, "o Muzzle fica na boca, na ponta da malha (%.3f × %.3f)" % [muzzle.z, bounds.position.z])
	var basis := (model.get_node("Muzzle") as Node3D).basis
	check(basis.z.normalized().dot(Vector3.BACK) > 0.999, "o Muzzle aponta -Z (direção do tiro)")
	# Alinhamento com o cano: o centro da fatia frontal do cano coincide com o Muzzle.
	var barrel := model.get_node("Barrel") as MeshInstance3D
	var arrays := barrel.mesh.surface_get_arrays(0)
	var front := Vector3.ZERO
	var count := 0
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		if v.z < muzzle.z + 0.05:
			front += v
			count += 1
	check(count > 0, "o cano tem vértices na boca")
	if count > 0:
		front /= count
		check(absf(front.x - muzzle.x) < 0.006 and absf(front.y - muzzle.y) < 0.008,
			"o Muzzle está no eixo do cano (centro da boca %s × %s)" % [front, muzzle])
	check(right.y < muzzle.y - 0.06, "a mão direita fica abaixo do cano")
	check(left.y < muzzle.y, "a mão esquerda fica sob o guarda-mão")
	check(right.z > left.z + 0.25, "a mão direita fica atrás da esquerda (%.3f × %.3f)" % [right.z, left.z])
	check(right.z > muzzle.z and left.z > muzzle.z, "as duas mãos ficam atrás da boca")
	check(bounds.has_point(right) and bounds.has_point(left), "as mãos ficam dentro do volume da arma")
	check(absf(right.x) < 0.01 and absf(left.x) < 0.01, "as mãos ficam no plano central da arma")


func test_size_matches_the_zephyr_so_the_view_socket_fits() -> void:
	var nemesis := _spawn(NEMESIS_SCENE)
	var zephyr := _spawn(ZEPHYR_SCENE)
	if nemesis == null or zephyr == null:
		return
	var a := _bounds(nemesis)
	var b := _bounds(zephyr)
	check(a.size.z / b.size.z > 0.85 and a.size.z / b.size.z < 1.2, "comprimento comparável (%.2f × %.2f m)" % [a.size.z, b.size.z])
	check(a.size.y / b.size.y > 0.7 and a.size.y / b.size.y < 1.4, "altura comparável (%.2f × %.2f m)" % [a.size.y, b.size.y])
	check(a.size.x / b.size.x > 0.6 and a.size.x / b.size.x < 1.6, "largura comparável (%.2f × %.2f m)" % [a.size.x, b.size.x])
	check(a.get_center().distance_to(b.get_center()) < 0.08, "mesma origem/encaixe (centros a %.3f m)" % a.get_center().distance_to(b.get_center()))
	var muzzle_a := (nemesis.get_node("Muzzle") as Node3D).position
	var muzzle_b := (zephyr.get_node("Muzzle") as Node3D).position
	check(muzzle_a.distance_to(muzzle_b) < 0.1, "boca do cano perto da posição da Zéfiro (o tiro sai do mesmo lugar)")


func test_materials_are_pbr_and_emission_is_never_white() -> void:
	var model := _spawn(NEMESIS_SCENE)
	if model == null:
		return
	var emissive := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.name == "MuzzleFlash":
			continue
		var material := part.get_active_material(0) as StandardMaterial3D
		check(material != null, "'%s' usa StandardMaterial3D" % part.name)
		if material == null:
			continue
		if part.name == &"MarcaAtelie":
			check(material.albedo_texture != null and material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,
				"a impressão de oficina é uma camada de tinta recortada, não uma chapa PBR")
			check(not material.emission_enabled, "a marca não emite luz")
			continue
		check(material.resource_path.begins_with(MATERIAL_DIR + MATERIAL_PREFIX), "'%s' usa material próprio da Nêmesis" % part.name)
		if material.emission_enabled:
			emissive += 1
			var c := material.emission
			var saturation := maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
			if material.emission_texture != null:
				check(c.get_luminance() < 0.01, "'%s': emissão por textura com cor preta" % part.name)
			else:
				check(saturation > 0.3, "'%s': emissão colorida, não branca (%s)" % [part.name, c])
				check(material.emission_energy_multiplier <= 4.0, "'%s': brilho de detalhe, não dominante" % part.name)
		else:
			check(material.albedo_texture != null and material.normal_texture != null, "'%s': PBR com albedo e normal" % part.name)
			check(material.roughness_texture != null and material.metallic_texture != null, "'%s': rugosidade e metal" % part.name)
	var core := (model.get_node("Core") as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	check(core != null and core.emission_enabled, "o núcleo é emissivo (pode pulsar no disparo)")
	check(emissive >= 3, "há detalhes de energia: filetes, núcleo e cartucho (%d)" % emissive)


func test_animated_parts_have_their_own_pivot() -> void:
	var model := _spawn(NEMESIS_SCENE)
	if model == null:
		return
	var core := model.get_node("Core") as MeshInstance3D
	var core_box := core.mesh.get_aabb()
	check(core_box.get_center().length() < 0.01, "o núcleo pulsa em torno do próprio centro")
	var magazine := model.get_node("Magazine") as MeshInstance3D
	var mag_box := magazine.mesh.get_aabb()
	check(mag_box.end.y < 0.02 and mag_box.end.y > -0.02, "o carregador tem pivô no topo (sai do poço para baixo)")
	check(magazine.position.y < 0.0, "o carregador fica sob o receptor")
	check(magazine.get_node_or_null("MagazineGlow") is MeshInstance3D, "a janela de energia acompanha o carregador")


func test_weapon_sound_set_imports_for_android() -> void:
	for sound_name in SOUNDS:
		var path := SFX_DIR + sound_name + ".wav"
		check(ResourceLoader.exists(path), "%s existe" % path)
		var stream := load(path) as AudioStream
		check(stream != null, "%s carrega como AudioStream" % sound_name)
		if stream == null:
			continue
		var wav := stream as AudioStreamWAV
		check(wav != null, "%s é AudioStreamWAV" % sound_name)
		if wav != null:
			check(not wav.stereo, "%s é mono" % sound_name)
			check(wav.mix_rate == 48000 or wav.mix_rate == 44100, "%s em 44,1/48 kHz (%d)" % [sound_name, wav.mix_rate])
			check(wav.format == AudioStreamWAV.FORMAT_QOA, "%s comprimido em QOA para Android" % sound_name)
			check(wav.loop_mode == AudioStreamWAV.LOOP_DISABLED, "%s não repete" % sound_name)
		var length := stream.get_length()
		var limit := 0.65 if sound_name.begins_with("fire") else (0.55 if sound_name.begins_with("impact") else 0.7)
		check(length > 0.03 and length <= limit, "%s dura %.3f s (≤ %.2f)" % [sound_name, length, limit])
	var credits := FileAccess.get_file_as_string("res://ASSET_CREDITS.md")
	check(credits.contains("Starter-Kit-FPS") and credits.contains("CC0"), "a fonte CC0 das amostras está nos créditos")
	check(credits.contains("tools/audio/build_weapon_sounds.py"), "o gerador do pacote está nos créditos")
	check(credits.contains("sfx/weapons/nemesis_vortex"), "o conjunto da arma está nos créditos")
