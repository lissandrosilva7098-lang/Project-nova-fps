class_name TestCase
extends RefCounted
## Base dos casos de teste automatizados do Projeto NOVA.
##
## Cada arquivo em `res://tests/cases/test_*.gd` estende esta classe e declara
## métodos `test_*`. O executor (`res://tests/test_runner.gd`) cria uma
## instância por arquivo, chama cada método (que pode usar `await`) e coleta
## as falhas. Nós criados com `add_node()` são removidos ao fim de cada teste.
##
## Executar:  godot --headless --path . --script res://tests/test_runner.gd

## Preenchido pelo executor.
var tree: SceneTree
var checks_passed: int = 0
var failures: PackedStringArray = PackedStringArray()
## Nome do teste em execução (preenchido pelo executor).
var current_test: String = ""

var _tracked_nodes: Array[Node] = []


# --- Asserções ---------------------------------------------------------------

func check(condition: bool, message: String) -> void:
	if condition:
		checks_passed += 1
	else:
		failures.append("%s: %s" % [current_test, message])


func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (obtido %s, esperado %s)" % [message, str(actual), str(expected)])


func check_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance,
		"%s (obtido %.3f, esperado %.3f ±%.3f)" % [message, actual, expected, tolerance])


# --- Cena e tempo --------------------------------------------------------------

## Adiciona o nó à raiz da árvore e o remove automaticamente ao fim do teste.
func add_node(node: Node) -> Node:
	tree.root.add_child(node)
	_tracked_nodes.append(node)
	return node


func wait_physics_frames(count: int) -> void:
	for _i in count:
		await tree.physics_frame


func wait_frames(count: int) -> void:
	for _i in count:
		await tree.process_frame


## Espera até `predicate` devolver verdadeiro ou até `timeout_frames` quadros
## de física. Devolve se a condição foi atingida.
func wait_until(predicate: Callable, timeout_frames: int) -> bool:
	for _i in timeout_frames:
		if predicate.call():
			return true
		await tree.physics_frame
	return predicate.call()


## Chão plano de teste (topo em y = 0), na camada de mundo.
func make_floor(size: Vector2 = Vector2(80.0, 80.0)) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	body.position = Vector3(0.0, -0.5, 0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 1.0, size.y)
	shape.shape = box
	body.add_child(shape)
	return body


## Bloco sólido de teste centrado em `center`.
func make_block(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	return body


# --- Limpeza -------------------------------------------------------------------

## Solta todas as ações de entrada (nenhum teste pode deixar botão preso).
func release_all_input() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)


## Remove os nós criados pelo teste e solta a entrada.
func cleanup() -> void:
	release_all_input()
	for node: Node in _tracked_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_tracked_nodes.clear()
