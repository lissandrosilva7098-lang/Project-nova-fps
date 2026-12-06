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
	check_eq(_visible_haze(effects), 0, "haze não é emitido à distância ou em personagens")

	for index in 10:
		effects.show_impact(Vector3(0.02 * index, 0.0, -5.0), Vector3.BACK, false, Color.CYAN)
	check_eq(_visible_haze(effects), 1, "projéteis agrupados não empilham opacidade")
	for index in 10:
		effects.show_impact(Vector3(1.1 * index, 0.0, -5.0), Vector3.BACK, false, Color.CYAN)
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
