extends RefCounted
## Habitat dressing only. Does not add a fake interaction or change the main route.

const CONSOLE := preload("res://assets/models/props/cc0_scifi/control_panel.glb")
const CONSOLE_NAME := &"HabitatPressureConsole"

static func mount(habitat: Node3D) -> Node3D:
	if habitat == null:
		return null
	var existing := habitat.get_node_or_null(NodePath(String(CONSOLE_NAME))) as Node3D
	if existing != null:
		return existing
	var console := CONSOLE.instantiate() as Node3D
	console.name = CONSOLE_NAME
	console.position = Vector3(1.98, 0.127, -1.8)
	console.rotation.y = -PI * 0.5
	habitat.add_child(console)
	return console
