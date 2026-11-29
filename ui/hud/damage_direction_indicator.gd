class_name DamageDirectionIndicator
extends Control
## Indicador de direção do dano: arcos vermelhos num anel em volta da mira, do
## lado de onde veio o golpe (em cima = à frente, embaixo = atrás).
##
## O anel fica longe do centro (`RING_RADIUS`), então nunca cobre a mira. O ângulo
## é calculado no espaço da câmera, a cada quadro, enquanto o arco está visível:
## girar a câmera move o arco para continuar apontando para a origem.

const RING_RADIUS := 150.0
const ARC_HALF_DEGREES := 22.0
const ARC_WIDTH := 7.0
const SHOW_SECONDS := 1.1
const MAX_MARKS := 4
const COLOR := Color(1.0, 0.25, 0.3)

## Cada marca: {"position": Vector3, "time": float}.
var _marks: Array[Dictionary] = []
var _camera: Camera3D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Câmera usada para converter a posição do golpe em ângulo na tela.
func set_camera(camera: Camera3D) -> void:
	_camera = camera


## Registra um golpe vindo de `world_position`.
func add_hit(world_position: Vector3) -> void:
	if _marks.size() >= MAX_MARKS:
		_marks.pop_front()
	_marks.append({"position": world_position, "time": SHOW_SECONDS})
	set_process(true)
	queue_redraw()


func get_mark_count() -> int:
	return _marks.size()


## Ângulo na tela (radianos, 0 = em cima, positivo = sentido horário) de um ponto
## do mundo visto pela câmera. `NAN` sem câmera.
func screen_angle_of(world_position: Vector3) -> float:
	if _camera == null or not is_instance_valid(_camera):
		return NAN
	var local := _camera.global_basis.inverse() * (world_position - _camera.global_position)
	return atan2(local.x, -local.z)


func _process(delta: float) -> void:
	for mark: Dictionary in _marks:
		mark["time"] = float(mark["time"]) - delta
	_marks = _marks.filter(func(mark: Dictionary) -> bool: return float(mark["time"]) > 0.0)
	if _marks.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	for mark: Dictionary in _marks:
		var angle := screen_angle_of(mark["position"])
		if is_nan(angle):
			continue
		var alpha := clampf(float(mark["time"]) / SHOW_SECONDS, 0.0, 1.0)
		# 0 rad = em cima: na convenção do `draw_arc` o topo é -PI/2.
		var base := angle - PI * 0.5
		var half := deg_to_rad(ARC_HALF_DEGREES)
		draw_arc(center, RING_RADIUS, base - half, base + half, 20, Color(COLOR, 0.85 * alpha), ARC_WIDTH, true)
		var tip := center + Vector2(cos(base), sin(base)) * (RING_RADIUS + ARC_WIDTH + 6.0)
		var side := Vector2(cos(base + PI * 0.5), sin(base + PI * 0.5)) * 8.0
		var back := center + Vector2(cos(base), sin(base)) * (RING_RADIUS + ARC_WIDTH * 0.5)
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(COLOR, 0.9 * alpha))
