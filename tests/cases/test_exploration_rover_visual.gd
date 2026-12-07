extends TestCase

const ROVER := preload("res://world/vehicle/exploration_rover.tscn")


func test_independent_sabia_coilovers_react_to_real_wheel_contact() -> void:
	add_node(make_floor())
	var rover := add_node(ROVER.instantiate()) as ExplorationRover
	rover.position = Vector3(0.0, 0.053, 0.0)
	await wait_physics_frames(38)
	var monocoque := rover.get_node("Visual/SuspendedMonocoque") as Node3D
	var right := monocoque.get_node("RF") as Node3D
	var left := monocoque.get_node("LF") as Node3D
	var rear := monocoque.get_node("RR") as Node3D
	var right_spring := monocoque.get_node("CoiloverRF") as Node3D
	var left_spring := monocoque.get_node("CoiloverLF") as Node3D
	var rest_height := right.position.y
	var rest_spring := right_spring.basis.y.length()
	check_near(right.position.y, left.position.y, 0.006, "rodas pousam na mesma altura sobre piso plano")
	check_near(right_spring.basis.y.length(), left_spring.basis.y.length(), 0.006, "molas têm curso neutro equivalente")

	# Uma elevação fisicamente sólida só sob a roda dianteira direita. Está
	# fora do volume do chassi: não pode simular a compressão elevando o rover.
	var patch := make_block(Vector3(0.779, 0.054, -0.965), Vector3(0.23, 0.108, 0.28))
	add_node(patch)
	await wait_physics_frames(38)
	check(right.position.y > rest_height + 0.055, "pneu acompanha relevo em um canto")
	check_near(left.position.y, rest_height, 0.015, "roda oposta não recebe a mesma compressão")
	check_near(rear.position.y, rest_height, 0.015, "eixo traseiro também se mantém independente")
	check(right_spring.basis.y.length() < rest_spring - 0.047, "mola de verdade encurta visualmente")
	var opposite := left_spring.basis.y.length()
	# Uma pequena extensão do lado descarregado é esperada quando a
	# carroceria acompanha o plano dos quatro pontos; ele não deve comprimir.
	check(opposite >= rest_spring - 0.010 and opposite <= rest_spring + 0.025,
		"mola oposta não recebe a compressão do canto elevado")
	patch.queue_free()
	await wait_physics_frames(38)
	check_near(right.position.y, rest_height, 0.012, "roda retorna suavemente ao repouso")
	check_near(right_spring.basis.y.length(), rest_spring, 0.012, "mola retorna à extensão original")


func test_sabia_finished_armor_is_batched_and_dashboard_reads_speed() -> void:
	add_node(make_floor())
	var rover := add_node(ROVER.instantiate()) as ExplorationRover
	await wait_physics_frames(6)
	var visual := rover.get_node("Visual") as Node3D
	var chassis := visual.get_node("SuspendedMonocoque") as Node3D
	var variations := {}
	for node: Node in chassis.get_children():
		if not node is MeshInstance3D:
			continue
		var material := (node as MeshInstance3D).material_override as ShaderMaterial
		if material != null and material.shader.resource_path.ends_with("sabia_field_coating.gdshader"):
			variations[material.get_shader_parameter("powder")] = true
			check(material.get_shader_parameter("paint_grain") is Texture2D, "revestimento possui textura de desgaste")
	check_eq(variations.size(), 3, "tampa, placas e para-lamas têm acabamento próprio em poucos lotes")
	var gauge := chassis.get_node(^"Speedometer") as Node3D
	var display := gauge.get_node(^"SpeedReadout") as Label3D
	var gear := gauge.get_node(^"DriveMode") as Label3D
	var unit := gauge.get_node(^"Unit") as Label3D
	check(gauge.get_node_or_null(^"GraphiteHousing") is MeshInstance3D and gauge.get_node_or_null(^"SmokedGlass") is MeshInstance3D,
		"mostrador instalado com gabinete chanfrado e lente")
	check_eq(unit.text, "km/h", "unidade indicada no painel montado")
	check_eq(display.text, "000", "painel parado inicia em zero")
	visual.call(&"update_drive", 1.0 / 60.0, 12.0, 0.0, Vector3.UP)
	check_eq(display.text, "043", "painel acompanha a velocidade de condução em km/h")
	visual.call(&"update_drive", 1.0 / 60.0, 12.0, 0.0, Vector3.UP, 0.0)
	check_eq(display.text, "000", "parede impede que o giro do motor seja confundido com velocidade real")
	visual.call(&"update_drive", 1.0 / 60.0, -4.0, 0.0, Vector3.UP, -4.0)
	check_eq(display.text, "014", "ré indica o módulo da velocidade, sem número negativo")
	check_eq(gear.text, "R", "painel distingue ré de condução para frente")


func test_sabia_steering_wheel_turns_with_front_axle_and_releases_to_center() -> void:
	add_node(make_floor())
	var rover := add_node(ROVER.instantiate()) as ExplorationRover
	await wait_physics_frames(5)
	var visual := rover.get_node("Visual") as Node3D
	var chassis := visual.get_node("SuspendedMonocoque") as Node3D
	var column := chassis.get_node("SteeringColumn") as Node3D
	var rim := column.get_node("SteeringWheel") as Node3D
	var fixed_column := column.transform
	var left_front := chassis.get_node("LF") as Node3D
	var right_front := chassis.get_node("RF") as Node3D
	var stationary_rear := chassis.get_node("RR") as Node3D
	for i: int in 31:
		visual.call(&"update_drive", 1.0 / 60.0, 9.0, 1.0, Vector3.UP)
	check(rim.rotation.z < -0.85, "direita gira o volante visivelmente no sentido horário na cabine")
	check(left_front.rotation.y < -0.31 and right_front.rotation.y < -0.40, "eixo dianteiro aponta à direita junto")
	check_near(stationary_rear.rotation.y, 0.0, 0.001, "eixo traseiro não esterça")
	for i: int in 35:
		visual.call(&"update_drive", 1.0 / 60.0, 9.0, -1.0, Vector3.UP)
	check(rim.rotation.z > 0.85, "esquerda espelha a rotação do volante")
	check(left_front.rotation.y > 0.40 and right_front.rotation.y > 0.31, "eixo dianteiro troca sentido")
	check_eq(column.transform, fixed_column, "coluna fixa, só o aro e os raios giram")
	for i: int in 45:
		visual.call(&"update_drive", 1.0 / 60.0, 9.0, 0.0, Vector3.UP)
	check_near(rim.rotation.z, 0.0, 0.004, "soltar o comando volta ao centro suavemente")
	check_near(right_front.rotation.y, 0.0, 0.004, "roda dianteira acompanha o centro")


func test_sabia_bucket_seat_has_supported_cushion_and_fitted_back() -> void:
	var rover := add_node(ROVER.instantiate()) as ExplorationRover
	var seat := rover.get_node("Visual/SuspendedMonocoque/BucketSeat") as Node3D
	var cushion := seat.get_node("SeatCushion") as MeshInstance3D
	var back := seat.get_node("SculptedBucketBack") as MeshInstance3D
	var pad := seat.get_node("LumbarCushion") as MeshInstance3D
	var neck := seat.get_node("HeadrestCushion") as MeshInstance3D
	var shell_box := back.mesh.get_aabb()
	var base_box := cushion.mesh.get_aabb()
	check(base_box.intersects(shell_box), "encosto apoiado de forma contínua na parte traseira da almofada")
	check(base_box.position.z < 0.0 and base_box.end.z > 0.65, "assento moldado ocupa a baia sem se deslocar")
	check(shell_box.size.x > 0.46 and shell_box.size.x < 0.52, "largura proporcional do encosto")
	check(not pad.mesh.get_aabb().intersects(neck.mesh.get_aabb()), "almofada lombar não invade o apoio de cabeça")
	check(pad.material_override != neck.material_override, "diferentes acabamentos nos apoios, sem pôr uma malha sobre a outra")


func test_sabia_pilot_contact_points_are_inside_cockpit_and_follow_wheel() -> void:
	var rover := add_node(ROVER.instantiate()) as ExplorationRover
	var visual := rover.get_node("Visual") as Node3D
	var chassis := visual.get_node("SuspendedMonocoque") as Node3D
	var dash := chassis.get_node("DashReference") as Node3D
	var column := chassis.get_node("SteeringColumn") as Node3D
	var wheel := column.get_node("SteeringWheel") as Node3D
	var hip := visual.call(&"get_seat_hip") as Node3D
	var left := visual.call(&"get_steering_grip", true) as Node3D
	var right := visual.call(&"get_steering_grip", false) as Node3D
	var pedal_left := chassis.get_node("PedalLeft") as Node3D
	var pedal_right := chassis.get_node("PedalRight") as Node3D
	check(hip != null and hip.name == &"SeatHip", "referência fixa de quadril no banco")
	check(dash.position.z < column.position.z and column.position.z < hip.position.z,
		"volante fica entre painel e assento, não sobre o capô")
	check_near(hip.position.z - column.position.z, 0.50, 0.025, "alcance de aproximadamente meio metro do quadril ao volante")
	var mount := column.position - column.basis.z * 0.302
	check(mount.y < dash.position.y and absf(mount.y - 0.909) < 0.022,
		"coluna entra no centro da face do painel em vez de apoiar no topo")
	check(column.position.y < 1.10, "cubo da direção rebaixado na cabine")
	check_eq(left, wheel.get_node("GripLeft"), "alvo esquerdo preso ao aro real")
	check_eq(right, wheel.get_node("GripRight"), "alvo direito preso ao aro real")
	check_near(left.position.x, -right.position.x, 0.0001, "pegadas espelhadas naturalmente")
	check_near(left.position.z, 0.058, 0.003, "palma apoia na face do aro voltada ao piloto")
	for grip: Node3D in [left, right]:
		check(grip.position.y < -0.035 and grip.basis.y.y > 0.43 and grip.basis.y.z < -0.60,
			"a mão pega no aro de baixo e de trás para cima e para frente")
	var footwell := chassis.get_node("FootwellCenter") as Node3D
	var metal_pedal := pedal_right.get_node("PedalSurface") as Node3D
	check(pedal_left.position.z < column.position.z and pedal_right.position.y < hip.position.y - 0.25,
		"tornozelos ficam adiante e bem abaixo do quadril no espaço de pedais")
	check_near(pedal_right.position.y + metal_pedal.position.y - footwell.position.y, 0.029, 0.013,
		"pedal físico baixo no fundo do rebaixo, separado do alvo de tornozelo")
	var left_rest := left.global_position
	var right_rest := right.global_position
	for step: int in 26:
		visual.call(&"update_drive", 1.0 / 60.0, 8.0, 1.0, Vector3.UP)
	check(left.global_position.y > left_rest.y + 0.09 and right.global_position.y < right_rest.y - 0.09,
		"pegadas fazem o mesmo giro horário do volante")
	check_near(left.global_position.distance_to(right.global_position), left_rest.distance_to(right_rest), 0.001,
		"alvos nunca escorregam ou mudam o afastamento")


func test_sabia_round_black_leather_wheel_and_crimson_field_trim() -> void:
	var rover := add_node(ROVER.instantiate()) as ExplorationRover
	var visual := rover.get_node(^"Visual")
	var body := visual.get_node(^"SuspendedMonocoque") as Node3D
	var wheel := body.get_node(^"SteeringColumn/SteeringWheel") as Node3D
	var rim := wheel.get_node(^"RimLeather") as MeshInstance3D
	var arc := rim.mesh as TorusMesh
	check(arc != null, "aro contínuo e circular, sem base achatada")
	if arc != null:
		check_near((arc.inner_radius + arc.outer_radius) * 0.5, 0.185, 0.001, "mesmo raio em todas as direções")
		check_near((arc.outer_radius - arc.inner_radius) * 0.5, 0.022, 0.001, "seção redonda estofada no aro")
		var size := arc.get_aabb().size
		check_near(size.x, size.z, 0.001, "malha do aro tem diâmetros simétricos")
		check_near(rim.position.z, 0.018, 0.001, "aro alinha ao eixo e à posição do motorista")
		var grip := wheel.get_node(^"GripRight") as Node3D
		var centerline := grip.position - Vector3(0.0, -0.019, 0.039)
		check_near(Vector2(centerline.x, centerline.y).length(), 0.185, 0.001, "pegada segue o novo raio do aro")
	var leather := rim.material_override as StandardMaterial3D
	check(leather != null and leather.albedo_color.get_luminance() < 0.15 and leather.normal_texture != null,
		"couro preto fosco com relevo, não plástico brilhante")
	var spokes := (wheel.get_node(^"ForgedSpokes") as MeshInstance3D).mesh
	check(spokes.get_aabb().end.z < rim.position.z, "raios finos rebaixados, atrás da face das mãos")
	var chrome_red := (wheel.get_node(^"CenterMark") as MeshInstance3D).material_override as StandardMaterial3D
	check(chrome_red != null and chrome_red.albedo_color.r > chrome_red.albedo_color.g * 2.5, "marca de centro vermelha")
	var saw_black := false
	var saw_red := false
	for child: Node in body.get_children():
		if child is MeshInstance3D:
			var mat := (child as MeshInstance3D).material_override as StandardMaterial3D
			if mat != null and mat.resource_name == "SabiaSatinBlack":
				saw_black = mat.albedo_color.get_luminance() < 0.12 and mat.normal_texture != null
			if mat != null and mat.resource_name == "SabiaCrimsonEnamel":
				saw_red = mat.albedo_color.r > mat.albedo_color.g * 3.0
	check(saw_black and saw_red, "carroceria usa pintura preta acetinada com detalhes vermelhos reais")
