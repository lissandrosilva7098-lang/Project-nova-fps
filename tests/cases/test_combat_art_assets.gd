extends TestCase


func test_sourced_flash_has_three_real_translucent_variants_and_no_lights() -> void:
	for effect: Texture2D in ShotEffects.MUZZLE_STYLES:
		var mask := effect.get_image()
		check_eq(mask.get_size(), Vector2i(256, 256), "máscara de disparo otimizada")
		check(mask.detect_alpha() != Image.ALPHA_NONE, "fundo transparente em cada variante")
	var marker := MeshInstance3D.new()
	add_node(marker)
	ShotEffects.add_muzzle_layers(marker, Color.CYAN, 0.20)
	var jet := marker.get_node_or_null(^"MuzzleJet") as MeshInstance3D
	var blade := marker.get_node_or_null(^"MuzzleBlade") as MeshInstance3D
	check(marker.mesh is QuadMesh and jet != null and blade != null, "coroa e cartões cruzados reais")
	if jet == null or blade == null:
		return
	check(jet.position.z < 0.0 and blade.position.z < 0.0, "clarões à frente do marcador")
	check_near(jet.basis.z.dot(blade.basis.z), 0.0, 0.001, "cartões perpendiculares")
	check(jet.material_override == blade.material_override, "duas faces usam um material compartilhado")
	check(marker.find_children("*", "Light3D", true, false).is_empty(), "sem luz dinâmica")


func test_adapted_reload_pose_has_distinct_insert_motion_and_rest() -> void:
	check_eq(ViewmodelFeedback.reload_rotation(0.0, true), Vector3.ZERO, "começa no repouso")
	check_eq(ViewmodelFeedback.reload_rotation(1.0, true), Vector3.ZERO, "termina no repouso")
	var open := ViewmodelFeedback.reload_rotation(0.33, true)
	var insert := ViewmodelFeedback.reload_rotation(0.68, true)
	check(open.distance_to(insert) > 5.0, "o punho muda de posição entre abertura e encaixe")
	check(insert.distance_to(ViewmodelFeedback.reload_rotation(0.68, false)) > 1.0, "porte muda a amplitude")
	for step in 21:
		check(ViewmodelFeedback.reload_rotation(float(step) / 20.0, true).length() < 27.0, "movimento dentro do quadro")
