class_name HubSpinner
extends Node3D
## Movimento ambiente simples do hub: giro contínuo (graus por segundo em cada eixo
## local) e flutuação vertical suave. Usado na esfera holográfica e nos anéis.
## Só mexe no próprio transform; nada de física.

@export var spin_degrees_per_second: Vector3 = Vector3(0.0, 10.0, 0.0)
@export var bob_amplitude: float = 0.0
@export var bob_speed: float = 1.0
## Une as malhas filhas num objeto só (anéis com peça + luz), ver HubMeshMerge.
@export var merge_meshes: bool = false

var _base_y: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_base_y = position.y
	if merge_meshes:
		HubMeshMerge.merge_children(self)


func _process(delta: float) -> void:
	_time += delta
	if not spin_degrees_per_second.is_zero_approx():
		rotate_object_local(Vector3.UP, deg_to_rad(spin_degrees_per_second.y) * delta)
		if not is_zero_approx(spin_degrees_per_second.x):
			rotate_object_local(Vector3.RIGHT, deg_to_rad(spin_degrees_per_second.x) * delta)
		if not is_zero_approx(spin_degrees_per_second.z):
			rotate_object_local(Vector3.BACK, deg_to_rad(spin_degrees_per_second.z) * delta)
	if bob_amplitude > 0.0:
		position.y = _base_y + sin(_time * bob_speed) * bob_amplitude
