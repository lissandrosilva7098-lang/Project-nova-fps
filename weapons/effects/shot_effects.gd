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
## As faíscas terminam a vida nesta fração do brilho inicial.
const SPARK_END_BRIGHTNESS := 0.35
## Variação do tamanho do clarão a cada tiro (não parece um carimbo).
const FLASH_SCALE_MIN := 0.8
const FLASH_SCALE_MAX := 1.25
const MUZZLE_STYLES: Array[Texture2D] = [
	preload("res://assets/vfx/kenney_particle_pack/muzzle_01.png"),
	preload("res://assets/vfx/kenney_particle_pack/muzzle_03.png"),
	preload("res://assets/vfx/kenney_particle_pack/muzzle_05.png"),
]
const SPARK_CARD := preload("res://assets/vfx/kenney_particle_pack/spark_02.png")

var _tracers: Array[MeshInstance3D] = []
var _tracer_time_left: Array[float] = []
var _impacts: Array[MeshInstance3D] = []
var _impact_time_left: Array[float] = []
var _next_tracer: int = 0
var _next_impact: int = 0
var _sparks: Array[CPUParticles3D] = []
## Uma rampa de cor por emissor, criada uma vez (cor muda por impacto).
var _spark_ramps: Array[Gradient] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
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
		impact.material_override = _particle_card(SPARK_CARD, Color.WHITE)
		_impacts.append(impact)
		_impact_time_left.append(0.0)
	var spark_mesh := _make_spark_mesh()
	for _i in SPARK_POOL_SIZE:
		var emitter := _make_spark_emitter(spark_mesh)
		var ramp := Gradient.new()
		ramp.set_color(0, Color.WHITE)
		ramp.set_color(1, Color.WHITE)
		emitter.color_ramp = ramp
		_sparks.append(emitter)
		_spark_ramps.append(ramp)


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
	# Escala no eixo LOCAL do rastro (`Basis.scaled` escalaria o Z do mundo e
	# puxava a ponta de trás para o meio: o rastro não saía do cano).
	tracer.transform = Transform3D(Basis.looking_at(direction, up) * Basis.from_scale(Vector3(1.0, 1.0, length)), from + offset * 0.5)
	# Com a interpolação de física ligada, sem isto o primeiro quadro desenharia
	# o rastro "viajando" da posição anterior (visto na captura da Fase 02.4).
	tracer.reset_physics_interpolation()
	(tracer.material_override as StandardMaterial3D).albedo_color = color
	tracer.visible = true
	set_process(true)
	_tracer_time_left[_next_tracer] = TRACER_LIFETIME_SECONDS
	_next_tracer = (_next_tracer + 1) % _tracers.size()


## Mostra um clarão no ponto de impacto (laranja em alvos, a cor da arma no
## cenário). `fade_color` (opcional) é a cor em que as faíscas terminam; alfa 0
## = a mesma cor do impacto.
func show_impact(point: Vector3, normal: Vector3, hit_a_target: bool, world_color: Color,
		fade_color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	if _impacts.is_empty():
		return
	var impact := _impacts[_next_impact]
	var outward := normal.normalized() if normal.length_squared() > 0.001 else Vector3.UP
	var up := Vector3.RIGHT if absf(outward.y) > 0.99 else Vector3.UP
	impact.transform = Transform3D(Basis.looking_at(-outward, up)
		* Basis(Vector3.FORWARD, _rng.randf() * TAU), point + outward * 0.03)
	impact.reset_physics_interpolation()
	var impact_color := TARGET_IMPACT_COLOR if hit_a_target else world_color
	(impact.material_override as StandardMaterial3D).albedo_color = impact_color * Color(1.7, 1.7, 1.7, 1.0)
	impact.visible = true
	set_process(true)
	_impact_time_left[_next_impact] = IMPACT_LIFETIME_SECONDS
	_next_impact = (_next_impact + 1) % _impacts.size()
	var start_color := TARGET_IMPACT_COLOR if hit_a_target else world_color
	var end_color := start_color if hit_a_target or fade_color.a <= 0.0 else fade_color
	_burst_sparks(point + normal * 0.04, normal, hit_a_target, start_color, end_color)


## Faíscas que saltam da superfície atingida (mais numerosas em alvos); a cor
## vai de `color` a `end_color` ao longo da vida.
func _burst_sparks(point: Vector3, normal: Vector3, hit_a_target: bool, color: Color, end_color: Color) -> void:
	if _sparks.is_empty():
		return
	var index := _next_spark
	var emitter := _sparks[index]
	_next_spark = (_next_spark + 1) % _sparks.size()
	emitter.amount = SPARK_COUNT_TARGET if hit_a_target else SPARK_COUNT_WORLD
	emitter.global_position = point
	emitter.reset_physics_interpolation()
	emitter.direction = normal if normal.length_squared() > 0.001 else Vector3.UP
	emitter.color = Color(SPARK_BRIGHTNESS, SPARK_BRIGHTNESS, SPARK_BRIGHTNESS, 1.0)
	var ramp := _spark_ramps[index]
	ramp.set_color(0, Color(color.r, color.g, color.b, 1.0))
	ramp.set_color(1, Color(end_color.r * SPARK_END_BRIGHTNESS, end_color.g * SPARK_END_BRIGHTNESS,
		end_color.b * SPARK_END_BRIGHTNESS, 1.0))
	emitter.restart()
	emitter.emitting = true


## Cores inicial e final das faíscas do emissor (para testes).
func get_spark_colors(index: int) -> PackedColorArray:
	return _spark_ramps[index].colors


## Quantas faíscas foram emitidas recentemente (para testes).
func get_spark_emitters() -> Array[CPUParticles3D]:
	return _sparks


## Monta o clarão ao equipar: dois cartões cruzados ao longo do cano
## mais a corona frontal. Nada é criado na hora do disparo.
static func add_muzzle_layers(flash: MeshInstance3D, color: Color, length: float) -> void:
	var corona := QuadMesh.new()
	corona.size = Vector2.ONE * length * 0.65
	corona.center_offset.z = -0.018
	flash.mesh = corona
	flash.material_override = _particle_card(SPARK_CARD, color * Color(1.3, 1.3, 1.3, 1.0))
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var jet_mesh := QuadMesh.new()
	jet_mesh.size = Vector2(length * 0.85, length * 1.65)
	var jet_material := _particle_card(MUZZLE_STYLES[0], color * Color(1.8, 1.8, 1.8, 1.0))
	for orientation in 2:
		var card := MeshInstance3D.new()
		card.name = "MuzzleJet" if orientation == 0 else "MuzzleBlade"
		card.mesh = jet_mesh
		card.material_override = jet_material
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var basis := Basis(Vector3.FORWARD, orientation * PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5)
		card.transform = Transform3D(basis, Vector3.FORWARD * length * 0.53)
		flash.add_child(card)


static func _particle_card(texture: Texture2D, tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = tint
	material.albedo_texture = texture
	return material


## Acende por um instante o clarão do cano (nó do modelo da arma).
func flash_muzzle(flash: Node3D) -> void:
	if flash == null or not is_instance_valid(flash):
		return
	if _flash != null and _flash != flash and is_instance_valid(_flash):
		_flash.visible = false
	_flash = flash
	_flash.scale = Vector3.ONE * _rng.randf_range(FLASH_SCALE_MIN, FLASH_SCALE_MAX)
	_flash.rotation.z = _rng.randf() * TAU
	var jet := _flash.get_node_or_null(^"MuzzleJet") as MeshInstance3D
	if jet != null:
		(jet.material_override as StandardMaterial3D).albedo_texture = MUZZLE_STYLES[_rng.randi_range(0, MUZZLE_STYLES.size() - 1)]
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
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * IMPACT_RADIUS * 3.6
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
