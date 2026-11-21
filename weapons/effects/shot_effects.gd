class_name ShotEffects
extends Node3D
## Efeitos visuais baratos de disparo: rastro, impacto e clarão no cano.
##
## Usa pools de nós criados uma vez (nenhuma alocação por disparo), apropriado
## para o celular. Fica em espaço global (`top_level`) para não herdar o
## movimento do personagem.

const TRACER_POOL_SIZE := 10
const IMPACT_POOL_SIZE := 10
const TRACER_LIFETIME_SECONDS := 0.07
const IMPACT_LIFETIME_SECONDS := 0.16
const MUZZLE_FLASH_SECONDS := 0.045
const TRACER_THICKNESS := 0.025
const IMPACT_RADIUS := 0.09
const MIN_TRACER_LENGTH := 0.05
const TARGET_IMPACT_COLOR := Color(1.0, 0.62, 0.25, 1.0)
## Faíscas de impacto: pool de emissores de uma vez só (nenhuma alocação por tiro).
const SPARK_POOL_SIZE := 6
const SPARK_COUNT_WORLD := 10
const SPARK_COUNT_TARGET := 16
const SPARK_LIFETIME_SECONDS := 0.38
const SPARK_BRIGHTNESS := 2.6

var _tracers: Array[MeshInstance3D] = []
var _tracer_time_left: Array[float] = []
var _impacts: Array[MeshInstance3D] = []
var _impact_time_left: Array[float] = []
var _next_tracer: int = 0
var _next_impact: int = 0
var _sparks: Array[CPUParticles3D] = []
var _next_spark: int = 0
var _flash: Node3D = null
var _flash_time_left: float = 0.0


func _ready() -> void:
	top_level = true
	# Parado enquanto não há efeito na tela: nada é processado fora do combate.
	set_process(false)
	for _i in TRACER_POOL_SIZE:
		var tracer := _make_unshaded_mesh(_make_tracer_mesh())
		_tracers.append(tracer)
		_tracer_time_left.append(0.0)
	for _i in IMPACT_POOL_SIZE:
		var impact := _make_unshaded_mesh(_make_impact_mesh())
		_impacts.append(impact)
		_impact_time_left.append(0.0)
	var spark_mesh := _make_spark_mesh()
	for _i in SPARK_POOL_SIZE:
		_sparks.append(_make_spark_emitter(spark_mesh))


func _process(delta: float) -> void:
	for index in _tracers.size():
		if _tracer_time_left[index] > 0.0:
			_tracer_time_left[index] -= delta
			if _tracer_time_left[index] <= 0.0:
				_tracers[index].visible = false
	for index in _impacts.size():
		if _impact_time_left[index] > 0.0:
			_impact_time_left[index] -= delta
			var life := clampf(_impact_time_left[index] / IMPACT_LIFETIME_SECONDS, 0.0, 1.0)
			_impacts[index].scale = Vector3.ONE * (0.3 + 0.7 * life)
			if _impact_time_left[index] <= 0.0:
				_impacts[index].visible = false
	if _flash_time_left > 0.0:
		_flash_time_left -= delta
		if _flash_time_left <= 0.0 and is_instance_valid(_flash):
			_flash.visible = false
	if _flash_time_left <= 0.0 and get_active_counts() == Vector2i.ZERO:
		set_process(false)


## Mostra um rastro luminoso entre dois pontos.
func show_tracer(from: Vector3, to: Vector3, color: Color) -> void:
	var offset := to - from
	var length := offset.length()
	if length < MIN_TRACER_LENGTH or _tracers.is_empty():
		return
	var direction := offset / length
	var up := Vector3.RIGHT if absf(direction.y) > 0.99 else Vector3.UP
	var tracer := _tracers[_next_tracer]
	tracer.transform = Transform3D(Basis.looking_at(direction, up).scaled(Vector3(1.0, 1.0, length)), from + offset * 0.5)
	(tracer.material_override as StandardMaterial3D).albedo_color = color
	tracer.visible = true
	set_process(true)
	_tracer_time_left[_next_tracer] = TRACER_LIFETIME_SECONDS
	_next_tracer = (_next_tracer + 1) % _tracers.size()


## Mostra um clarão no ponto de impacto (laranja em alvos, ciano no cenário).
func show_impact(point: Vector3, normal: Vector3, hit_a_target: bool, world_color: Color) -> void:
	if _impacts.is_empty():
		return
	var impact := _impacts[_next_impact]
	impact.position = point + normal * 0.03
	impact.scale = Vector3.ONE
	(impact.material_override as StandardMaterial3D).albedo_color = TARGET_IMPACT_COLOR if hit_a_target else world_color
	impact.visible = true
	set_process(true)
	_impact_time_left[_next_impact] = IMPACT_LIFETIME_SECONDS
	_next_impact = (_next_impact + 1) % _impacts.size()
	_burst_sparks(point + normal * 0.04, normal, hit_a_target, TARGET_IMPACT_COLOR if hit_a_target else world_color)


## Faíscas que saltam da superfície atingida (mais numerosas em alvos).
func _burst_sparks(point: Vector3, normal: Vector3, hit_a_target: bool, color: Color) -> void:
	if _sparks.is_empty():
		return
	var emitter := _sparks[_next_spark]
	_next_spark = (_next_spark + 1) % _sparks.size()
	emitter.amount = SPARK_COUNT_TARGET if hit_a_target else SPARK_COUNT_WORLD
	emitter.global_position = point
	emitter.direction = normal if normal.length_squared() > 0.001 else Vector3.UP
	emitter.color = Color(color.r * SPARK_BRIGHTNESS, color.g * SPARK_BRIGHTNESS, color.b * SPARK_BRIGHTNESS, 1.0)
	emitter.restart()
	emitter.emitting = true


## Quantas faíscas foram emitidas recentemente (para testes).
func get_spark_emitters() -> Array[CPUParticles3D]:
	return _sparks


## Acende por um instante o clarão do cano (nó do modelo da arma).
func flash_muzzle(flash: Node3D) -> void:
	if flash == null or not is_instance_valid(flash):
		return
	_flash = flash
	_flash.visible = true
	set_process(true)
	_flash_time_left = MUZZLE_FLASH_SECONDS


## Quantos rastros e impactos estão visíveis agora (para testes).
func get_active_counts() -> Vector2i:
	var tracer_count := 0
	for tracer: MeshInstance3D in _tracers:
		if tracer.visible:
			tracer_count += 1
	var impact_count := 0
	for impact: MeshInstance3D in _impacts:
		if impact.visible:
			impact_count += 1
	return Vector2i(tracer_count, impact_count)


func _make_tracer_mesh() -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(TRACER_THICKNESS, TRACER_THICKNESS, 1.0)
	return mesh


func _make_impact_mesh() -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = IMPACT_RADIUS
	mesh.height = IMPACT_RADIUS * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh


func _make_unshaded_mesh(mesh: Mesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.WHITE
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visible = false
	add_child(instance)
	return instance


func _make_spark_mesh() -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.022, 0.022, 0.07)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	mesh.material = material
	return mesh


func _make_spark_emitter(mesh: Mesh) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.mesh = mesh
	emitter.emitting = false
	emitter.one_shot = true
	emitter.amount = SPARK_COUNT_WORLD
	emitter.lifetime = SPARK_LIFETIME_SECONDS
	emitter.explosiveness = 1.0
	emitter.local_coords = false
	emitter.direction = Vector3.UP
	emitter.spread = 55.0
	emitter.initial_velocity_min = 1.6
	emitter.initial_velocity_max = 4.2
	emitter.gravity = Vector3(0.0, -7.0, 0.0)
	emitter.scale_amount_min = 0.6
	emitter.scale_amount_max = 1.3
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emitter)
	return emitter
