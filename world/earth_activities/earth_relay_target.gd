class_name EarthRelayTarget
extends StaticBody3D
## Repetidores usam os mesmos raios e componente de vida que alvos de combate.

signal destroyed

var _core: MeshInstance3D = null
var _shape: CollisionShape3D = null
var _health: HealthComponent = null
var _on_material: StandardMaterial3D
var _off_material: StandardMaterial3D


func _ready() -> void:
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color("#293742")
	shell.metallic = 0.72
	shell.roughness = 0.48
	_off_material = shell
	_on_material = shell.duplicate() as StandardMaterial3D
	_on_material.emission_enabled = true
	_on_material.emission = Color("#ff8a42")
	_on_material.emission_energy_multiplier = 1.35
	_mesh(Vector3(0.96, 0.25, 0.96), Vector3(0, 0.125, 0), shell)
	_mesh(Vector3(0.50, 1.30, 0.56), Vector3(0, 0.80, 0), shell)
	_core = _mesh(Vector3(0.55, 0.52, 0.59), Vector3(0, 1.02, 0), _on_material)
	_mesh(Vector3(0.12, 0.55, 0.12), Vector3(0, 1.65, 0), shell)
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.96, 1.90, 0.96)
	_shape.shape = box
	_shape.position.y = 0.95
	add_child(_shape)
	_health = HealthComponent.new()
	_health.max_health = 90.0
	_health.invulnerable = true
	_health.died.connect(_on_destroyed)
	add_child(_health)
	set_armed(false)


func set_armed(armed: bool) -> void:
	if _health == null:
		return
	if armed:
		_health.revive()
	_health.invulnerable = not armed
	_core.material_override = _on_material if armed else _off_material


func get_display_name() -> String:
	return "Repetidor hostil"


func _on_destroyed(_hit: DamageInfo) -> void:
	_core.material_override = _off_material
	destroyed.emit()


func _mesh(size: Vector3, offset: Vector3, material: Material) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	result.mesh = box
	result.position = offset
	result.material_override = material
	add_child(result)
	return result
