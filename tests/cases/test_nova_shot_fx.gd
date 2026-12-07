extends TestCase
## Contratos do polimento visual: materiais carregados, expiração e orçamento.


func test_nova_tracer_packet_moves_without_new_nodes() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	effects.show_tracer(Vector3.ZERO, Vector3.FORWARD * 100.0, Color.CYAN)
	var tracer := _visible_tracer(effects)
	check(tracer != null, "rastro visível imediatamente")
	if tracer == null:
		return
	var material := tracer.material_override as ShaderMaterial
	check(material != null and material.shader != null, "rastro tem shader carregado")
	if material == null:
		return
	var start: float = material.get_shader_parameter(&"head")
	var packet: float = material.get_shader_parameter(&"packet")
	check(packet <= 0.10, "rastro distante não vira linha de ponta a ponta")
	effects._process(0.02)
	check(material.get_shader_parameter(&"head") > start, "impulso visual progride")
	effects._process(0.1)
	check(not tracer.visible and not effects.is_processing(), "rastro expira e volta a dormir")


func test_nova_muzzle_shares_one_animated_profile_and_cleans_up() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	var flash := MeshInstance3D.new()
	add_node(flash)
	ShotEffects.add_muzzle_layers(flash, Color(0.50, 0.21, 0.95), 0.20)
	var jet := flash.get_node_or_null(^"MuzzleJet") as MeshInstance3D
	var blade := flash.get_node_or_null(^"MuzzleBlade") as MeshInstance3D
	check(jet != null and blade != null, "duas silhuetas se cruzam após equipar")
	if jet == null or blade == null:
		return
	var material := jet.material_override as ShaderMaterial
	check(material != null and material == blade.material_override, "os cartões dividem um único material")
	if material == null:
		return
	effects.flash_muzzle(flash)
	var initial: float = material.get_shader_parameter(&"brightness")
	effects._process(0.015)
	var dimmed: float = material.get_shader_parameter(&"brightness")
	check(flash.visible and dimmed < initial and dimmed > 0.0, "o clarão decai sem cortar o primeiro quadro")
	effects._process(0.15)
	check(not flash.visible and not effects.is_processing(), "o clarão some e não continua em processo")


func test_nova_haze_merges_hits_culls_far_and_bounds_nodes() -> void:
	var camera := Camera3D.new()
	add_node(camera)
	camera.current = true
	var effects := ShotEffects.new()
	add_node(effects)
	var initial_node_count := tree.get_node_count()

	effects.show_impact(Vector3.FORWARD * 100.0, Vector3.BACK, false, Color.CYAN)
	effects.show_impact(Vector3.FORWARD * 8.0, Vector3.BACK, true, Color.CYAN)
	effects.show_impact(Vector3.FORWARD * 0.8, Vector3.BACK, false, Color.CYAN)
	effects._process(0.080)
	check_eq(_visible_haze(effects), 0, "haze não é emitido perto da mira, à distância ou em personagens")

	for index in 10:
		effects.show_impact(Vector3(0.02 * index, 0.0, -5.0), Vector3.BACK, false, Color.CYAN)
	effects._process(0.080)
	check_eq(_visible_haze(effects), 1, "projéteis agrupados não empilham opacidade")
	for index in 10:
		effects.show_impact(Vector3(1.1 * index, 0.0, -5.0), Vector3.BACK, false, Color.CYAN)
	effects._process(0.080)
	check_eq(_visible_haze(effects), ShotEffects.IMPACT_HAZE_POOL_SIZE, "número máximo de cartões visíveis")
	check_eq(tree.get_node_count(), initial_node_count, "rajada não aloca nós")

	effects._process(0.36)
	check_eq(_visible_haze(effects), 0, "haze expira por completo")
	check(not effects.is_processing(), "o efeito para de processar sem resíduos após a rajada")


func _visible_haze(effects: ShotEffects) -> int:
	var count := 0
	for child in effects.get_children():
		if str(child.name).begins_with("ImpactHaze") and child.visible:
			count += 1
	return count


func _visible_tracer(effects: ShotEffects) -> MeshInstance3D:
	for child in effects.get_children():
		if child is MeshInstance3D and child.visible and child.mesh is BoxMesh:
			return child
	return null


func test_nova_particle_capacity_stays_constant_during_mixed_bursts() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	var emitters := effects.get_spark_emitters()
	var capacities: Array[int] = []
	for emitter in emitters:
		capacities.append(emitter.amount)
	check_eq(capacities.size(), ShotEffects.SPARK_POOL_SIZE, "pool total é fixo")
	check_eq(capacities[0], ShotEffects.SPARK_COUNT_WORLD, "primeira faixa é cenário")
	check_eq(capacities[1], ShotEffects.SPARK_COUNT_TARGET, "segunda faixa é alvo")
	for index in 20:
		effects.show_impact(Vector3(0.2 * index, 0.0, -4.0), Vector3.BACK, index % 3 == 0, Color.CYAN)
	for index in capacities.size():
		check_eq(emitters[index].amount, capacities[index], "sem redimensionar o buffer %d" % index)


func test_nova_haze_source_preserves_transparent_silhouette() -> void:
	for variant in ["07", "14"]:
		var sprite := Image.new()
		var bytes := FileAccess.get_file_as_bytes("res://assets/vfx/kenney_smoke_particles/white_puff_%s.png" % variant)
		var result := sprite.load_png_from_buffer(bytes)
		check(result == OK and not sprite.is_empty(), "textura CC0 %s existe" % variant)
		if sprite.is_empty():
			continue
		check_eq(sprite.get_size(), Vector2i(128, 128), "resolução do cartão cabe no orçamento")
		check(sprite.get_pixel(0, 0).a == 0.0 and sprite.get_pixel(127, 127).a == 0.0,
			"cantos transparentes para não desenhar retângulo maciço")
		check(sprite.get_pixel(64, 64).a > 0.6, "centro ainda visível")


func test_nova_profiles_keep_flash_in_front_and_separate_their_decay() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	var warm := MeshInstance3D.new()
	add_node(warm)
	ShotEffects.add_muzzle_layers(warm, Color.WHITE, 0.2)
	var cold := MeshInstance3D.new()
	add_node(cold)
	ShotEffects.add_muzzle_layers(cold, Color(0.52, 0.25, 1.0), 0.2)
	for flash in [warm, cold]:
		for child in flash.get_children():
			var jet := child as MeshInstance3D
			var size: Vector2 = (jet.mesh as QuadMesh).size
			for corner in [Vector3(-0.5 * size.x, -0.5 * size.y, 0.0), Vector3(0.5 * size.x, 0.5 * size.y, 0.0)]:
				check((jet.transform * corner).z <= -ShotEffects.MUZZLE_FRONT_CLEARANCE + 0.001,
					"cartão não passa para trás do cano")
	var warm_tint: Color = (warm.material_override as ShaderMaterial).get_shader_parameter(&"tint")
	check(warm_tint.r > warm_tint.b + 0.2, "modelo branco ganha flash âmbar, sem parecer raio")
	effects.prepare_shot_profile(warm)
	effects.show_impact(Vector3.FORWARD * 3.0, Vector3.BACK, false, Color.CYAN)
	effects._process(0.075)
	check_eq(_visible_haze(effects), 1, "projétil material levanta uma névoa")
	effects.prepare_shot_profile(cold)
	effects.show_impact(Vector3.FORWARD * 5.0, Vector3.BACK, false, Color.CYAN)
	check_eq(_visible_haze(effects), 1, "pulso não deixa segundo cartão de poeira")
	effects.flash_muzzle(warm)
	effects._process(0.049)
	check(not warm.visible, "clarão balístico termina primeiro")
	effects.flash_muzzle(cold)
	effects._process(0.049)
	check(cold.visible, "coroa de energia tem cauda curta")
	effects._process(0.018)
	check(not cold.visible, "coroa não insiste sobre o alvo")


func test_nova_overlapping_bursts_do_not_stack_additive_cards() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	var point := Vector3.FORWARD * 5.0
	for index in 50:
		effects.show_impact(point + Vector3.RIGHT * (float(index % 4) * 0.04), Vector3.BACK, false, Color.CYAN)
	check_eq(effects.get_active_counts().y, 1, "50 projéteis próximos no mesmo frame usam um cartão de impacto")
	var emitting := 0
	for emitter in effects.get_spark_emitters():
		if emitter.emitting:
			emitting += 1
	check_eq(emitting, 1, "e usam somente um emissor de faíscas")
	effects._process(0.052)
	effects.show_impact(point, Vector3.BACK, false, Color.CYAN)
	check_eq(effects.get_active_counts().y, 2, "um tiro posterior não perde seu feedback visual")


func test_nova_emitters_hide_after_their_residual_sparks() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	var emitters := effects.get_spark_emitters()
	for emitter in emitters:
		check(not emitter.visible, "pool vazio não envia draws")
	effects.show_impact(Vector3.FORWARD * 4.0, Vector3.BACK, false, Color.CYAN)
	check(emitters[0].emitting and emitters[0].visible, "o primeiro emissor acorda")
	await tree.create_timer(ShotEffects.SPARK_LIFETIME_SECONDS * 2.0 + 0.2).timeout
	check(not emitters[0].emitting and not emitters[0].visible, "depois das partículas o emissor some")
	check(not effects.is_processing(), "a lógica também fica em repouso")

	

func test_nova_contact_sparks_then_soft_dust_are_time_separated() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	effects.show_impact(Vector3.FORWARD * 4.0, Vector3.BACK, false, Color.CORAL)
	check_eq(effects.get_active_counts().y, 1, "primeiro frame mostra contato")
	check(effects.get_spark_emitters()[0].emitting, "faíscas já nascem no contato")
	check_eq(_visible_haze(effects), 0, "poeira inicial não soma draw à luz de contato")
	effects._process(0.113)
	check_eq(effects.get_active_counts().y, 0, "luz de contato já terminou")
	check_eq(_visible_haze(effects), 1, "poeira curta é lida separadamente")
	effects._process(0.2)
	check_eq(_visible_haze(effects), 0, "poeira ausente após o seu tempo de vida")
	check(not effects.is_processing(), "sem trabalho de efeito em repouso")


func test_nova_energy_wave_reuses_contact_pool_and_has_a_distinct_burst() -> void:
	var effects := ShotEffects.new()
	add_node(effects)
	var flash := MeshInstance3D.new()
	add_node(flash)
	ShotEffects.add_muzzle_layers(flash, Color("#ab64ff"), 0.20)
	effects.prepare_shot_profile(flash)
	effects.show_impact(Vector3.FORWARD * 5.0, Vector3.BACK, false, Color.CORNFLOWER_BLUE)
	var contact := effects._impacts[0].material_override as ShaderMaterial
	check(contact != null, "o contato usa um shader no próprio quad já reservado")
	check(bool(contact.get_shader_parameter(&"energy_profile")), "pulso acompanha perfil energético")
	check(not bool(contact.get_shader_parameter(&"living_target")), "pulso radial não mascara o contorno de um inimigo")
	check_eq(effects.get_active_counts().y, 1, "onda + núcleo não exigem segundo cartão")
	check_eq(_visible_haze(effects), 0, "energia não lança poeira balística")
	var energy_spark := effects.get_spark_emitters()[0]
	check(absf(energy_spark.gravity.y) < 2.0 and energy_spark.spread > 65.0, "energia paira e se dispersa")
	effects._process(0.06)
	check(float(contact.get_shader_parameter(&"phase")) > 0.45, "shader usa a duração do contato, não tempo global")
	effects._process(0.06)
	check_eq(effects.get_active_counts().y, 0, "o quadro do pulso não permanece depois do contato")
	effects.prepare_shot_profile(null)
	effects.show_impact(Vector3.FORWARD * 6.0, Vector3.BACK, false, Color.ORANGE)
	var ballistic_spark := effects.get_spark_emitters()[2]
	check(ballistic_spark.gravity.y < -6.0 and ballistic_spark.spread < 65.0, "metal cai e mantém cone menor")


func test_nova_weapon_flashes_have_distinct_silhouettes() -> void:
	var silhouettes := {}
	for id in ShotEffects.MOTION_PROFILES:
		var flash := MeshInstance3D.new()
		add_node(flash)
		ShotEffects.add_muzzle_layers(flash, Color.WHITE, 0.20, id)
		var jet := flash.get_node(^"MuzzleJet") as MeshInstance3D
		var size := (jet.mesh as QuadMesh).size
		check(not silhouettes.has(size), "%s tem silhueta própria" % id)
		silhouettes[size] = true
		var cold: bool = id == &"zephyr_pulse" or id == &"nemesis_vortex"
		check_eq(flash.get_meta(ShotEffects.META_ENERGY_PROFILE), cold,
			"cor de material não troca energia por balística na definição conhecida")
