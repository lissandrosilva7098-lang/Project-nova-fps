class_name VeilStatusFX
extends Node3D
## Apresentação do Véu. Não lê nem escreve o relógio da habilidade: recebe
## somente os eventos de início, fim natural e cancelamento do jogador.

enum Transition { OFF, ENTER, EXIT }

const WORLD_SHADER := preload("res://assets/vfx/binbun_status_fx/veil_floor_ring.gdshader")
const EDGE_SHADER := preload("res://assets/vfx/binbun_status_fx/veil_peripheral.gdshader")
const ENTER_SECONDS := 0.50
const EXIT_SECONDS := 0.36
const EDGE_WIDTH := 0.078

var transition: Transition = Transition.OFF
var _elapsed := 0.0
var _duration := 0.0
var _ring: MeshInstance3D
var _ring_material: ShaderMaterial
var _edges: CanvasLayer
var _edge_materials: Array[ShaderMaterial] = []


func _ready() -> void:
	_ring = MeshInstance3D.new()
	_ring.name = &"AnelEspectral"
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.2, 2.2)
	_ring.mesh = plane
	_ring_material = ShaderMaterial.new()
	_ring_material.shader = WORLD_SHADER
	_ring.material_override = _ring_material
	add_child(_ring)
	_edges = CanvasLayer.new()
	_edges.name = &"LateraisDoVeu"
	add_child(_edges)
	_make_edge(false)
	_make_edge(true)
	cancel()


func _make_edge(right: bool) -> void:
	var strip := ColorRect.new()
	strip.name = &"Direita" if right else &"Esquerda"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.anchor_left = 1.0 - EDGE_WIDTH if right else 0.0
	strip.anchor_right = 1.0 if right else EDGE_WIDTH
	strip.anchor_bottom = 1.0
	var material := ShaderMaterial.new()
	material.shader = EDGE_SHADER
	material.set_shader_parameter(&"right_edge", right)
	strip.material = material
	_edge_materials.append(material)
	_edges.add_child(strip)


func start(entering: bool) -> void:
	_elapsed = 0.0
	_duration = ENTER_SECONDS if entering else EXIT_SECONDS
	transition = Transition.ENTER if entering else Transition.EXIT
	_ring.show()
	_edges.show()
	_update_appearance(0.0)
	set_process(true)


func cancel() -> void:
	_elapsed = 0.0
	_duration = 0.0
	transition = Transition.OFF
	_ring.hide()
	_edges.hide()
	set_process(false)


func _process(delta: float) -> void:
	if transition == Transition.OFF:
		return
	_elapsed += maxf(delta, 0.0)
	if _elapsed >= _duration:
		cancel()
		return
	_update_appearance(_elapsed / _duration)


func _update_appearance(progress: float) -> void:
	var entering := transition == Transition.ENTER
	var strength := smoothstep(0.0, 0.23, progress) * (1.0 - smoothstep(0.24, 1.0, progress))
	var phase := progress * (8.5 if entering else -6.2)
	var radius := lerpf(0.55, 1.12, progress) if entering else lerpf(1.02, 0.66, progress)
	_ring.scale = Vector3(radius, 1.0, radius)
	_ring.position.y = lerpf(0.16, 0.29, progress) if entering else lerpf(0.28, 0.12, progress)
	_ring_material.set_shader_parameter(&"energy", strength * (0.77 if entering else 0.54))
	_ring_material.set_shader_parameter(&"phase", phase)
	for material in _edge_materials:
		material.set_shader_parameter(&"energy", strength * (0.73 if entering else 0.52))
		material.set_shader_parameter(&"phase", phase)
