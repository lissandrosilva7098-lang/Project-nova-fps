class_name ShotEffects
extends Node3D
## Efeitos visuais de disparo: impulso, calor no cano e reações de superfície.
##
## Usa pools de nós criados uma vez (nenhuma alocação por disparo), apropriado
## para o celular. Fica em espaço global (`top_level`) para não herdar o
## movimento do personagem.

const TRACER_POOL_SIZE := 10
const IMPACT_POOL_SIZE := 10
const TRACER_LIFETIME_SECONDS := 0.059
const ENERGY_TRACER_LIFETIME_SECONDS := 0.087
const IMPACT_LIFETIME_SECONDS := 0.16
const BALLISTIC_CONTACT_SECONDS := 0.092
const ENERGY_CONTACT_SECONDS := 0.117
const IMPACT_CLUSTER_SECONDS := 0.047
const IMPACT_CLUSTER_RADIUS_SQUARED := 0.20 * 0.20
const MUZZLE_FLASH_SECONDS := 0.044
const ENERGY_FLASH_SECONDS := 0.063
const MUZZLE_FRONT_CLEARANCE := 0.018
const TRACER_THICKNESS := 0.016
const IMPACT_RADIUS := 0.09
const MIN_TRACER_LENGTH := 0.05
const IMPACT_HAZE_POOL_SIZE := 4
const IMPACT_HAZE_SECONDS := 0.29
const IMPACT_HAZE_DELAY := 0.041
const IMPACT_HAZE_PEAK := 0.112
const IMPACT_HAZE_CLUSTER_RADIUS_SQUARED := 0.80 * 0.80
const IMPACT_HAZE_MIN_VIEW_DISTANCE_SQUARED := 1.35 * 1.35
const IMPACT_HAZE_MAX_VIEW_DISTANCE_SQUARED := 38.0 * 38.0
const IMPACT_HAZE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/vfx/kenney_smoke_particles/white_puff_07.png"),
	preload("res://assets/vfx/kenney_smoke_particles/white_puff_14.png"),
]
const TRACER_SHADER := preload("res://weapons/effects/nova_tracer.gdshader")
const CONTACT_SHADER := preload("res://weapons/effects/nova_contact.gdshader")
const TARGET_IMPACT_COLOR := Color(1.0, 0.62, 0.25, 1.0)
## Faíscas de impacto: pool de emissores de uma vez só (nenhuma alocação por tiro).
const SPARK_POOL_SIZE := 6
const SPARK_COUNT_WORLD := 8
const SPARK_COUNT_TARGET := 14
const SPARK_LIFETIME_SECONDS := 0.38
const SPARK_BRIGHTNESS := 1.85
## As faíscas terminam a vida nesta fração do brilho inicial.
const SPARK_END_BRIGHTNESS := 0.18
## Variação do tamanho do clarão a cada tiro (não parece um carimbo).
const FLASH_SCALE_MIN := 0.86
const FLASH_SCALE_MAX := 1.14
const META_ENERGY_PROFILE: StringName = &"nova_fx_energy"
const META_MOTION_PROFILE: StringName = &"nova_fx_motion"
# Width, axial length, flash lifetime, tracer packet length. Cosmetic only.
const MOTION_PROFILES := {
	&"lumen": Vector4(0.79, 0.76, 0.87, 0.75),
	&"vesper": Vector4(0.84, 0.99, 0.94, 0.80),
	&"relay": Vector4(0.91, 1.06, 0.98, 0.92),
	&"meridian": Vector4(0.75, 1.34, 1.02, 1.22),
	&"caldera": Vector4(1.27, 0.91, 1.15, 0.79),
	&"zephyr_pulse": Vector4(0.93, 1.11, 0.95, 1.06),
	&"nemesis_vortex": Vector4(1.12, 1.28, 1.16, 1.26),
}
const BALLISTIC_TINT := Color(1.0, 0.67, 0.32, 1.0)
const BALLISTIC_CORE := preload("res://assets/vfx/kenney_shot_profiles/circle_05.png")
const BALLISTIC_FLARE := preload("res://assets/vfx/kenney_shot_profiles/flare_01.png")
const ENERGY_RING := preload("res://assets/vfx/kenney_shot_profiles/circle_02.png")
const MUZZLE_STYLES: Array[Texture2D] = [
	preload("res://assets/vfx/kenney_particle_pack/muzzle_01.png"),
	preload("res://assets/vfx/kenney_particle_pack/muzzle_03.png"),
	preload("res://assets/vfx/kenney_particle_pack/muzzle_05.png"),
]
const SPARK_CARD := preload("res://assets/vfx/kenney_particle_pack/spark_02.png")

var _tracers: Array[MeshInstance3D] = []
var _tracer_time_left: Array[float] = []
var _tracer_packets: Array[float] = []
var _tracer_durations: Array[float] = []
var _tracer_first_head: Array[float] = []
var _impacts: Array[MeshInstance3D] = []
var _impact_time_left: Array[float] = []
var _impact_profiles: Array[int] = []
var _next_tracer: int = 0
var _next_impact: int = 0
var _haze: Array[MeshInstance3D] = []
var _haze_time_left: Array[float] = []
var _haze_origin: Array[Vector3] = []
var _haze_normal: Array[Vector3] = []
var _haze_tint: Array[Color] = []
var _next_haze: int = 0
var _active_haze: int = 0
var _sparks: Array[CPUParticles3D] = []
## Uma rampa de cor por emissor, criada uma vez (cor muda por impacto).
var _spark_ramps: Array[Gradient] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
# Índices pares e ímpares para cenário e alvo. A alteração de 'amount' num
# emissor já no mapa redimensionaria buffers precisamente durante o disparo.
var _next_world_spark: int = 0
var _next_target_spark: int = 1
var _flash: Node3D = null
var _flash_time_left: float = 0.0
var _flash_duration: float = MUZZLE_FLASH_SECONDS
var _shot_energy: bool = false
var _shot_motion := Vector4.ONE
var _flash_profile: ShaderMaterial = null
var _flash_corona: ShaderMaterial = null


func _ready() -> void:
	top_level = true
	# Parado enquanto não há efeito na tela: nada é processado fora do combate.
	set_process(false)
	var tracer_mesh := _make_tracer_mesh()
	for _i in TRACER_POOL_SIZE:
		var tracer := _make_unshaded_mesh(tracer_mesh)
		var material := ShaderMaterial.new()
		material.shader = TRACER_SHADER
		tracer.material_override = material
		_tracers.append(tracer)
		_tracer_time_left.append(0.0)
		_tracer_packets.append(0.5)
		_tracer_durations.append(TRACER_LIFETIME_SECONDS)
		_tracer_first_head.append(0.24)
	var impact_mesh := _make_impact_mesh()
	for _i in IMPACT_POOL_SIZE:
		var impact := _make_unshaded_mesh(impact_mesh)
		var material := ShaderMaterial.new()
		material.shader = CONTACT_SHADER
		impact.material_override = material
		_impacts.append(impact)
		_impact_time_left.append(0.0)
		_impact_profiles.append(-1)
	var haze_mesh := QuadMesh.new()
	haze_mesh.size = Vector2.ONE * 0.44
	for index in IMPACT_HAZE_POOL_SIZE:
		var haze := _make_unshaded_mesh(haze_mesh)
		# Movimento de renderização, não de física. Não espere o tick para
		# mostrar a deriva curta do cartão, sobretudo em telas de alto Hz.
		haze.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		haze.name = "ImpactHaze%d" % index
		var material := _particle_card(IMPACT_HAZE_TEXTURES[index % IMPACT_HAZE_TEXTURES.size()], Color.WHITE)
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		haze.material_override = material
		_haze.append(haze)
		_haze_time_left.append(0.0)
		_haze_origin.append(Vector3.ZERO)
		_haze_normal.append(Vector3.UP)
		_haze_tint.append(Color.WHITE)
	var spark_mesh := _make_spark_mesh()
	for index in SPARK_POOL_SIZE:
		var emitter := _make_spark_emitter(spark_mesh, index % 2 == 1)
		var ramp := Gradient.new()
		ramp.set_color(0, Color.WHITE)
		ramp.set_color(1, Color.WHITE)
		ramp.add_point(0.33, Color.WHITE)
		emitter.color_ramp = ramp
		_sparks.append(emitter)
		_spark_ramps.append(ramp)


func _process(delta: float) -> void:
	for index in _tracers.size():
		if _tracer_time_left[index] > 0.0:
			_tracer_time_left[index] -= delta
			if _tracer_time_left[index] <= 0.0:
				_tracers[index].visible = false
			else:
				var progress := 1.0 - _tracer_time_left[index] / _tracer_durations[index]
				var material := _tracers[index].material_override as ShaderMaterial
				material.set_shader_parameter(&"head", lerpf(_tracer_first_head[index], 1.0 + _tracer_packets[index] * 0.5, progress))
				material.set_shader_parameter(&"power", 1.0 - smoothstep(0.55, 1.0, progress))
	for index in _impacts.size():
		if _impact_time_left[index] > 0.0:
			_impact_time_left[index] -= delta
			var elapsed := IMPACT_LIFETIME_SECONDS - _impact_time_left[index]
			var contact := ENERGY_CONTACT_SECONDS if _impact_profiles[index] >= 2 else BALLISTIC_CONTACT_SECONDS
			if elapsed >= contact:
				_impacts[index].visible = false
			else:
				var phase := elapsed / contact
				_impacts[index].scale = Vector3.ONE * (0.75 + 0.54 * phase)
				var material := _impacts[index].material_override as ShaderMaterial
				material.set_shader_parameter(&"phase", phase)
	if _active_haze > 0:
		_animate_haze(delta)
	if _flash_time_left > 0.0:
		_flash_time_left -= delta
		if _flash_time_left <= 0.0:
			if is_instance_valid(_flash):
				_flash.visible = false
			_flash_profile = null
			_flash_corona = null
		else:
			var life := clampf(_flash_time_left / _flash_duration, 0.0, 1.0)
			if _flash_profile != null:
				_flash_profile.set_shader_parameter(&"brightness", pow(life, 2.1) * 0.92)
			if _flash_corona != null:
				# O anel de energia sobrevive ao núcleo, sem ampliar a silhueta.
				var residual := sqrt(life) * 0.47 if _shot_energy else pow(life, 1.80) * 0.68
				_flash_corona.set_shader_parameter(&"brightness", residual)
	if _flash_time_left <= 0.0 and _active_haze == 0 and get_active_counts() == Vector2i.ZERO:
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
	var packet := clampf((8.0 if _shot_energy else 5.4) * _shot_motion.w / length, 0.055, 0.73)
	var duration := ENERGY_TRACER_LIFETIME_SECONDS if _shot_energy else TRACER_LIFETIME_SECONDS
	var start := 0.22 if _shot_energy else 0.32
	_tracer_packets[_next_tracer] = packet
	_tracer_durations[_next_tracer] = duration
	_tracer_first_head[_next_tracer] = start
	var material := tracer.material_override as ShaderMaterial
	material.set_shader_parameter(&"tint", color)
	material.set_shader_parameter(&"head", start)
	material.set_shader_parameter(&"energy_profile", _shot_energy)
	material.set_shader_parameter(&"packet", packet)
	material.set_shader_parameter(&"power", 1.0)
	tracer.visible = true
	set_process(true)
	_tracer_time_left[_next_tracer] = duration
	_next_tracer = (_next_tracer + 1) % _tracers.size()


## Mostra um clarão no ponto de impacto (laranja em alvos, a cor da arma no
## cenário). `fade_color` (opcional) é a cor em que as faíscas terminam; alfa 0
## = a mesma cor do impacto.
func show_impact(point: Vector3, normal: Vector3, hit_a_target: bool, world_color: Color,
		fade_color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	if _impacts.is_empty():
		return
	# Pelotas que acertam juntas contam normalmente no combate, mas exibem
	# somente um clarão local. Evita somar cartões/partículas no mesmo pixel.
	var profile := (2 if _shot_energy else 0) + (1 if hit_a_target else 0)
	for index in _impacts.size():
		if _impact_profiles[index] == profile and _impact_time_left[index] >= IMPACT_LIFETIME_SECONDS - IMPACT_CLUSTER_SECONDS:
			if _impacts[index].position.distance_squared_to(point) <= IMPACT_CLUSTER_RADIUS_SQUARED:
				return
	var impact := _impacts[_next_impact]
	_impact_profiles[_next_impact] = profile
	var outward := normal.normalized() if normal.length_squared() > 0.001 else Vector3.UP
	var up := Vector3.RIGHT if absf(outward.y) > 0.99 else Vector3.UP
	impact.transform = Transform3D(Basis.looking_at(-outward, up)
		* Basis(Vector3.FORWARD, _rng.randf() * TAU), point + outward * 0.03)
	impact.reset_physics_interpolation()
	var impact_color := TARGET_IMPACT_COLOR if hit_a_target else world_color
	var flash_material := impact.material_override as ShaderMaterial
	flash_material.set_shader_parameter(&"contact_shape", SPARK_CARD if _shot_energy else BALLISTIC_FLARE)
	flash_material.set_shader_parameter(&"tint", impact_color.lerp(Color.WHITE, 0.16))
	flash_material.set_shader_parameter(&"phase", 0.0)
	flash_material.set_shader_parameter(&"energy_profile", _shot_energy)
	flash_material.set_shader_parameter(&"living_target", hit_a_target)
	impact.scale = Vector3.ONE * 0.75
	impact.visible = true
	set_process(true)
	_impact_time_left[_next_impact] = IMPACT_LIFETIME_SECONDS
	_next_impact = (_next_impact + 1) % _impacts.size()
	var start_color := TARGET_IMPACT_COLOR if hit_a_target else world_color
	var end_color := start_color if hit_a_target or fade_color.a <= 0.0 else fade_color
	_burst_sparks(point + outward * 0.04, outward, hit_a_target, start_color, end_color)
	if not hit_a_target and not _shot_energy:
		_burst_haze(point, outward, world_color)


## Um cartão suave por aglomerado de impactos próximos; não empilha fumaça
## opaca no mesmo ponto a cada projétil. Não é emitido longe nem para corpos.
func _burst_haze(point: Vector3, normal: Vector3, tint: Color) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var camera_distance := camera.global_position.distance_squared_to(point)
		# Nem a poeira fora da leitura, nem um cartão cobrindo a mira à queima-roupa.
		if camera_distance < IMPACT_HAZE_MIN_VIEW_DISTANCE_SQUARED or camera_distance > IMPACT_HAZE_MAX_VIEW_DISTANCE_SQUARED:
			return
	for index in _haze.size():
		if _haze_time_left[index] > 0.0 and _haze_origin[index].distance_squared_to(point) < IMPACT_HAZE_CLUSTER_RADIUS_SQUARED:
			return
	var index := _next_haze
	_next_haze = (_next_haze + 1) % _haze.size()
	if _haze_time_left[index] <= 0.0:
		_active_haze += 1
	_haze_origin[index] = point
	_haze_normal[index] = normal
	_haze_time_left[index] = IMPACT_HAZE_SECONDS
	var dust := Color(0.53, 0.48, 0.43).lerp(tint, 0.08)
	_haze_tint[index] = Color(dust.r, dust.g, dust.b, 0.22)
	var card := _haze[index]
	card.position = point + normal * 0.06
	card.scale = Vector3.ONE * 0.60
	(card.material_override as StandardMaterial3D).albedo_color = _haze_tint[index]
	card.reset_physics_interpolation()
	# A poeira deslocada entra depois do contato; enquanto espera, não desenha.
	card.visible = false


func _animate_haze(delta: float) -> void:
	for index in _haze.size():
		if _haze_time_left[index] <= 0.0:
			continue
		_haze_time_left[index] = maxf(0.0, _haze_time_left[index] - delta)
		var card := _haze[index]
		if _haze_time_left[index] <= 0.0:
			card.visible = false
			_active_haze -= 1
			continue
		var elapsed := IMPACT_HAZE_SECONDS - _haze_time_left[index]
		if elapsed <= IMPACT_HAZE_DELAY:
			continue
		var reveal := smoothstep(IMPACT_HAZE_DELAY, IMPACT_HAZE_PEAK, elapsed)
		var fade := 1.0 - smoothstep(IMPACT_HAZE_PEAK, IMPACT_HAZE_SECONDS, elapsed)
		var progress := (elapsed - IMPACT_HAZE_DELAY) / (IMPACT_HAZE_SECONDS - IMPACT_HAZE_DELAY)
		card.position = _haze_origin[index] + _haze_normal[index] * (0.08 + progress * 0.11) + Vector3.UP * progress * 0.18
		card.scale = Vector3.ONE * (0.70 + progress * 1.16)
		var tint := _haze_tint[index]
		tint.a *= reveal * fade
		(card.material_override as StandardMaterial3D).albedo_color = tint
		card.visible = true


## Faíscas que saltam da superfície atingida (mais numerosas em alvos); a cor
## vai de `color` a `end_color` ao longo da vida.
func _burst_sparks(point: Vector3, normal: Vector3, hit_a_target: bool, color: Color, end_color: Color) -> void:
	if _sparks.is_empty():
		return
	var index := _next_target_spark if hit_a_target else _next_world_spark
	var emitter := _sparks[index]
	if hit_a_target:
		_next_target_spark = (_next_target_spark + 2) % SPARK_POOL_SIZE
	else:
		_next_world_spark = (_next_world_spark + 2) % SPARK_POOL_SIZE
	emitter.global_position = point
	emitter.reset_physics_interpolation()
	emitter.direction = normal if normal.length_squared() > 0.001 else Vector3.UP
	# Energia se dispersa lateralmente e paira; metal produz fragmentos que caem.
	# Somente parâmetros do emissor existente: nenhum nó ou partícula a mais.
	emitter.gravity = Vector3.DOWN * (1.8 if _shot_energy else 7.0)
	emitter.spread = 76.0 if _shot_energy else (55.0 if hit_a_target else 61.0)
	emitter.damping_min = 1.6 if _shot_energy else 0.38
	emitter.damping_max = 3.4 if _shot_energy else 1.05
	emitter.color = Color(SPARK_BRIGHTNESS, SPARK_BRIGHTNESS, SPARK_BRIGHTNESS, 1.0)
	var ramp := _spark_ramps[index]
	ramp.set_color(0, Color(color.r, color.g, color.b, 1.0))
	var ember_tint := color.lerp(end_color, 0.52)
	ramp.set_color(1, Color(ember_tint.r * 0.83, ember_tint.g * 0.83, ember_tint.b * 0.83, 0.76))
	ramp.set_color(2, Color(end_color.r * SPARK_END_BRIGHTNESS, end_color.g * SPARK_END_BRIGHTNESS,
		end_color.b * SPARK_END_BRIGHTNESS, 0.0))
	emitter.visible = true
	emitter.restart()
	emitter.emitting = true


func _hide_finished_spark(emitter: CPUParticles3D) -> void:
	if not emitter.emitting:
		emitter.visible = false


## Cores inicial e final das faíscas do emissor (para testes).
func get_spark_colors(index: int) -> PackedColorArray:
	var colors := _spark_ramps[index].colors
	return PackedColorArray([colors[0], colors[colors.size() - 1]])


## Quantas faíscas foram emitidas recentemente (para testes).
func get_spark_emitters() -> Array[CPUParticles3D]:
	return _sparks


## Monta o clarão ao equipar: dois cartões cruzados ao longo do cano
## mais a corona frontal. Nada é criado na hora do disparo.
static func add_muzzle_layers(flash: MeshInstance3D, color: Color, length: float, weapon_id: StringName = &"") -> void:
	# Perfis conhecidos não trocam de estilo ao pintar o modelo. Armas ainda
	# não catalogadas preservam a convenção do clarão cromático frio.
	var energy := weapon_id == &"zephyr_pulse" or weapon_id == &"nemesis_vortex"
	if not MOTION_PROFILES.has(weapon_id):
		energy = color.b > color.r + 0.075 and color.s > 0.15
	var motion: Vector4 = MOTION_PROFILES.get(weapon_id, Vector4.ONE)
	var tint := BALLISTIC_TINT if not energy and color.s < 0.12 else color
	flash.set_meta(META_ENERGY_PROFILE, energy)
	flash.set_meta(META_MOTION_PROFILE, motion)
	var corona := QuadMesh.new()
	corona.size = Vector2.ONE * length * (0.68 if energy else 0.57) * motion.x
	corona.center_offset.z = -MUZZLE_FRONT_CLEARANCE
	flash.mesh = corona
	var corona_tex := ENERGY_RING if energy else BALLISTIC_CORE
	flash.material_override = _muzzle_jet_material(tint.lerp(Color.WHITE, 0.20), corona_tex)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var jet_mesh := QuadMesh.new()
	jet_mesh.size = Vector2(length * (0.57 if energy else 0.46) * motion.x, length * (1.12 if energy else 0.96) * motion.y)
	var jet_material := _muzzle_jet_material(tint)
	jet_material.set_shader_parameter(&"jet", true)
	jet_material.set_shader_parameter(&"energy_profile", energy)
	for orientation in 2:
		var card := MeshInstance3D.new()
		card.name = "MuzzleJet" if orientation == 0 else "MuzzleBlade"
		card.mesh = jet_mesh
		card.material_override = jet_material
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var basis := Basis(Vector3.FORWARD, orientation * PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5)
		# Todo o clarão começa adiante da boca, sem o cartão se
		# prolongar para trás por cima da mão ao mirar.
		card.transform = Transform3D(basis, Vector3.FORWARD * (jet_mesh.size.y * 0.5 + MUZZLE_FRONT_CLEARANCE))
		flash.add_child(card)


static func _muzzle_jet_material(color: Color, shape: Texture2D = null) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://weapons/effects/nova_muzzle.gdshader")
	material.set_shader_parameter(&"flame_shape", shape if shape != null else MUZZLE_STYLES[0])
	material.set_shader_parameter(&"tint", color)
	return material


static func _particle_card(texture: Texture2D, tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = tint
	material.albedo_texture = texture
	return material


## Chamado uma vez antes dos projéteis. A leitura é apenas visual; não
## muda munição, dano, disparo ou qualquer estado da arma.
func prepare_shot_profile(flash: Node3D) -> void:
	_shot_energy = is_instance_valid(flash) and bool(flash.get_meta(META_ENERGY_PROFILE, false))
	_shot_motion = flash.get_meta(META_MOTION_PROFILE, Vector4.ONE) if is_instance_valid(flash) else Vector4.ONE


## Acende por um instante o clarão do cano (nó do modelo da arma).
func flash_muzzle(flash: Node3D) -> void:
	if flash == null or not is_instance_valid(flash):
		return
	if _flash != null and _flash != flash and is_instance_valid(_flash):
		_flash.visible = false
	_flash = flash
	prepare_shot_profile(_flash)
	_flash_duration = (ENERGY_FLASH_SECONDS if _shot_energy else MUZZLE_FLASH_SECONDS) * _shot_motion.z
	_flash.scale = Vector3.ONE * _rng.randf_range(FLASH_SCALE_MIN, FLASH_SCALE_MAX)
	_flash.rotation.z = _rng.randf() * TAU
	var jet := _flash.get_node_or_null(^"MuzzleJet") as MeshInstance3D
	_flash_profile = jet.material_override as ShaderMaterial if jet != null else null
	_flash_corona = (_flash as MeshInstance3D).material_override as ShaderMaterial if _flash is MeshInstance3D else null
	if _flash_corona != null:
		_flash_corona.set_shader_parameter(&"brightness", 0.43 if _shot_energy else 0.68)
	if _flash_profile != null:
		var shape := MUZZLE_STYLES[2] if _shot_energy else MUZZLE_STYLES[_rng.randi_range(0, 1)]
		_flash_profile.set_shader_parameter(&"flame_shape", shape)
		_flash_profile.set_shader_parameter(&"brightness", 0.86 if _shot_energy else 0.92)
	_flash.visible = true
	set_process(true)
	_flash_time_left = _flash_duration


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
	# Perfil afilado e rotacionado pela velocidade. Dois triângulos por plano,
	# cruzados para manter a silhueta sem seis faces achatadas de um cubo.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(0, -0.055, 0), Vector3(-0.008, 0.012, 0), Vector3(0, 0.026, 0),
		Vector3(0.008, 0.012, 0), Vector3(0, 0.012, -0.008), Vector3(0, 0.012, 0.008),
	])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 4, 2, 0, 2, 5])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mesh.surface_set_material(0, material)
	return mesh


func _make_spark_emitter(mesh: Mesh, hit_a_target: bool) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.mesh = mesh
	emitter.emitting = false
	emitter.one_shot = true
	emitter.amount = SPARK_COUNT_TARGET if hit_a_target else SPARK_COUNT_WORLD
	emitter.lifetime = SPARK_LIFETIME_SECONDS
	emitter.explosiveness = 1.0
	# O emissor fica no ponto de impacto até reiniciar. Assim as
	# partículas locais são equivalentes às globais e não dependem de
	# esperar a notificação de transformação depois de reposicionar/reusar.
	emitter.local_coords = true
	emitter.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	emitter.visibility_aabb = AABB(Vector3(-2.0, -2.30, -2.0), Vector3(4.0, 4.35, 4.0))
	emitter.direction = Vector3.UP
	emitter.spread = 61.0
	emitter.initial_velocity_min = 1.5 if hit_a_target else 0.9
	emitter.initial_velocity_max = 4.6 if hit_a_target else 3.75
	emitter.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	emitter.gravity = Vector3(0.0, -7.0, 0.0)
	emitter.scale_amount_min = 0.6
	emitter.scale_amount_max = 1.3
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A AABB explícita protege o efeito de sumir no meio da rajada.
	# Um MultiMesh vazio ainda pode aparecer na lista de draws do Vulkan.
	# Deixe-o escondido até a próxima emissão e depois de acabar.
	emitter.visible = false
	emitter.finished.connect(_hide_finished_spark.bind(emitter))
	add_child(emitter)
	return emitter
