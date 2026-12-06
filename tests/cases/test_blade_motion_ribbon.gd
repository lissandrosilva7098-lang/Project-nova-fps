extends TestCase


func test_ribbon_has_a_short_bounded_life_and_never_runs_at_rest() -> void:
	var blade := Node3D.new()
	var ribbon := BladeMotionRibbon.new()
	add_node(blade)
	add_node(ribbon)
	ribbon.sample(blade, 0.0, false, 1.0 / 60.0)
	check_eq(ribbon.get_sample_count(), 0, "não gasta amostras com a lâmina sacada em repouso")
	check(not ribbon.visible, "sem desenho ocioso")
	for i in 10:
		blade.position.x += 0.027
		ribbon.sample(blade, 0.36, false, 1.0 / 120.0)
	check(ribbon.get_sample_count() <= BladeMotionRibbon.LIMIT, "não cria geometria sem limite")
	check(ribbon.visible and ribbon.get_sample_count() >= 2, "corte gera uma faixa visível")
	check_eq(ribbon.mesh.get_surface_count(), 1, "só uma superfície de desenho para a faixa")
	ribbon.sample(blade, 0.99, false, 0.120)
	check(not ribbon.visible and ribbon.get_sample_count() == 0, "a faixa some sem efeito residual")


func test_ribbon_never_bridges_a_model_swap_or_teleport() -> void:
	var blade := Node3D.new()
	var ribbon := BladeMotionRibbon.new()
	add_node(blade)
	add_node(ribbon)
	ribbon.sample(blade, 0.38, false, 1.0 / 60.0)
	blade.position.x += 0.05
	ribbon.sample(blade, 0.38, false, 1.0 / 60.0)
	check(ribbon.visible, "trajetória contínua da katana é visível")
	blade.position.x += 2.0
	ribbon.sample(blade, 0.40, false, 1.0 / 60.0)
	check(not ribbon.visible, "pulo da posição não desenha linha pela tela")
	ribbon.sample(blade, 0.37, true, 1.0 / 60.0)
	check_eq(ribbon.get_sample_count(), 1, "a adaga inicia uma faixa independente")
	ribbon.clear_trail()
	check(not ribbon.visible and ribbon.get_sample_count() == 0, "saque ou troca limpa o rastro")
