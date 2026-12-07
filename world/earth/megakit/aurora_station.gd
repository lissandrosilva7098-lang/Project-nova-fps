class_name AuroraStation
extends WorldRoot
## Standalone station: authoritative player spawn and stable anchors. Mission
## and return UI logic live separately from the original modular architecture.

const OBJECTIVES := "res://world/earth/megakit/sector_objectives.gd"
const RETURN_GATE := "res://world/earth/megakit/aurora_passage.gd"
const SCORE := preload("res://audio/mission_score.gd")
const ROOM_ROOT := ^"Architecture"

@export var batch_static_modules := true
var _local_environment: Environment


func get_anchor(anchor: StringName) -> Node3D:
	return get_node_or_null(NodePath("Anchors/%s" % anchor)) as Node3D


func _ready() -> void:
	_add_activity_insertion()
	super._ready()
	var backdrop := get_node_or_null(^"WorldEnvironment") as WorldEnvironment
	if backdrop != null and backdrop.environment != null:
		_local_environment = backdrop.environment.duplicate() as Environment
		backdrop.environment = _local_environment
	if batch_static_modules:
		for child: Node in get_node(ROOM_ROOT).get_children():
			_batch_room(child as Node3D)
	var exit := get_anchor(&"Exit")
	if exit != null and ResourceLoader.exists(RETURN_GATE):
		var passage := load(RETURN_GATE) as GDScript
		if passage != null:
			passage.mount(self, exit.global_transform, true)
	if ResourceLoader.exists(OBJECTIVES):
		var objectives := load(OBJECTIVES) as Script
		if objectives != null:
			var controller := Node3D.new()
			controller.name = "SectorObjectives"
			controller.set_script(objectives)
			add_child(controller)
			SCORE.mount(self, controller, &"aurora_reactor_recovery")
			if controller.has_signal(&"reactor_power_changed"):
				controller.connect(&"reactor_power_changed", _on_reactor_power_changed)
				if controller.has_method(&"is_reactor_powered"):
					_on_reactor_power_changed(bool(controller.call(&"is_reactor_powered")))


func _add_activity_insertion() -> void:
	var mission_id := ActivityLaunch.selected_id()
	if mission_id not in [ActivityLaunch.COLD_LINES, ActivityLaunch.REACTOR_RECOVERY]:
		return
	var diagnostic := mission_id == ActivityLaunch.COLD_LINES
	var target := get_anchor(&"ColdReadoutA" if diagnostic else &"ReactorConsole")
	if target == null:
		return
	var spawn := SpawnPoint.new()
	spawn.name = "ActivityInsertion"
	spawn.spawn_id = ActivityLaunch.INSERTION
	spawn.position = Vector3(-2.2, 0.18, -24.25) if diagnostic else Vector3(0.45, 0.18, -8.75)
	add_child(spawn)
	var face := target.global_position
	face.y = spawn.global_position.y
	spawn.look_at(face)


## A energia do cenário responde à conclusão da primeira etapa real, sem
## exigir passes extras de sombra nem apagar a iluminação de emergência.
func _on_reactor_power_changed(powered: bool) -> void:
	if _local_environment != null:
		_local_environment.ambient_light_energy = 0.83 if powered else 0.69
	var floor_task := get_node_or_null(^"Lighting/QuarantineFloor") as OmniLight3D
	if floor_task != null:
		floor_task.light_energy = 1.08 if powered else 0.61


## Repeated glTF geometry shares mesh resources. Group per room (rather than
## across the map) so the GPU can still cull the other end of the station.
## Single mesh/purposeful props stay as authored. Nothing modifies collision.
func _batch_room(room: Node3D) -> void:
	var groups: Dictionary = {}
	for candidate: Node in room.find_children("*", "MeshInstance3D", true, false):
		var part := candidate as MeshInstance3D
		if part.mesh == null or not part.visible or part.material_override != null or part.skin != null:
			continue
		var id := part.mesh.get_instance_id()
		if not groups.has(id):
			groups[id] = []
		(groups[id] as Array).append(part)
	var inverse := room.global_transform.affine_inverse()
	for value: Variant in groups.values():
		var instances: Array = value
		if instances.size() < 2:
			continue
		var original := instances[0] as MeshInstance3D
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = original.mesh
		mesh.instance_count = instances.size()
		for i: int in instances.size():
			var item := instances[i] as MeshInstance3D
			mesh.set_instance_transform(i, inverse * item.global_transform)
			item.hide()
		var shared := MultiMeshInstance3D.new()
		shared.multimesh = mesh
		shared.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shared.layers = original.layers
		room.add_child(shared)
