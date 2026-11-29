class_name HubFlyer
extends Node3D
## Nave ao fundo do hub em um circuito elíptico lento (vida na paisagem). A frente
## da malha (-Z) acompanha a direção do voo, com uma leve inclinação nas curvas.

@export var orbit_center: Vector3 = Vector3(0.0, 40.0, -60.0)
@export var orbit_radii: Vector2 = Vector2(60.0, 40.0)
## Voltas por segundo × 2π (radianos por segundo). Negativo = sentido contrário.
@export var speed: float = 0.05
@export var phase: float = 0.0
@export var bank_degrees: float = 12.0

var _angle: float = 0.0


func _ready() -> void:
	# Casco, luzes e rastro viram um objeto só (uma superfície por material).
	HubMeshMerge.merge_children(self, "Ship")
	_angle = phase
	_place(0.0)


func _process(delta: float) -> void:
	_place(delta)


func _place(delta: float) -> void:
	_angle += speed * delta
	var p := _point(_angle)
	var ahead := _point(_angle + signf(speed) * 0.02)
	position = p
	var direction := ahead - p
	if direction.length_squared() > 1e-6:
		look_at(global_position + direction, Vector3.UP)
		rotate_object_local(Vector3.BACK, deg_to_rad(bank_degrees) * signf(speed))


func _point(angle: float) -> Vector3:
	return orbit_center + Vector3(cos(angle) * orbit_radii.x, sin(angle * 2.0) * 3.0, sin(angle) * orbit_radii.y)
