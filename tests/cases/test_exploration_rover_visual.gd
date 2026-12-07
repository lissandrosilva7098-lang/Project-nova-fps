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
	check_near(left_spring.basis.y.length(), rest_spring, 0.010, "mola oposta permanece sem carga adicional")
	patch.queue_free()
	await wait_physics_frames(38)
	check_near(right.position.y, rest_height, 0.012, "roda retorna suavemente ao repouso")
	check_near(right_spring.basis.y.length(), rest_spring, 0.012, "mola retorna à extensão original")
