extends Node3D
## Apresentação da descarga: um flash, uma única malha instanciada e dois
## billboards. Sem sombras dinâmicas, simulação por GPU ou decalque permanente.

const SPARK_COUNT := 28
const PUFF := preload("res://assets/vfx/kenney_smoke_particles/white_puff_07.png")
const BURST_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/kenney/explosionCrunch_000.ogg"),
	preload("res://assets/audio/kenney/explosionCrunch_001.ogg"),
	preload("res://assets/audio/kenney/explosionCrunch_002.ogg"),
]

var _velocities := PackedVector3Array()
var _sparks: MultiMesh
var _flash: MeshInstance3D
var _light: OmniLight3D
var _puffs: Array[Sprite3D] = []


func _ready() -> void:
	var streak := BoxMesh.new()
	streak.size = Vector3(0.034, 0.034, 0.22)
	streak.material = _emitter(Color(1.0, 0.63, 0.28), 2.1)
	_sparks = MultiMesh.new()
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.mesh = streak
	_sparks.instance_count = SPARK_COUNT
	_sparks.custom_aabb = AABB(Vector3.ONE * -5.0, Vector3.ONE * 10.0)
	var cloud := MultiMeshInstance3D.new()
	cloud.name = "Fagulhas"
	cloud.multimesh = _sparks
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2067
	for index in SPARK_COUNT:
		var angle := TAU * float(index) / SPARK_COUNT
		var lift := rng.randf_range(0.17, 0.86)
		var heading := Vector3(cos(angle), lift, sin(angle)).normalized()
		_velocities.append(heading * rng.randf_range(4.7, 9.2))
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.26
	flash_mesh.height = 0.52
	flash_mesh.radial_segments = 12
	flash_mesh.rings = 6
	flash_mesh.material = _emitter(Color(0.78, 0.93, 1.0), 3.0)
	_flash = MeshInstance3D.new()
	_flash.name = "Clarão"
	_flash.mesh = flash_mesh
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash)
	_light = OmniLight3D.new()
	_light.name = "LuzDaDescarga"
	_light.position.y = 0.25
	_light.light_color = Color(0.48, 0.70, 1.0)
	_light.omni_range = 5.8
	_light.shadow_enabled = false
	add_child(_light)

	for index in 2:
		var sprite := Sprite3D.new()
		sprite.name = "Poeira%d" % index
		sprite.texture = PUFF
		sprite.pixel_size = 0.0033
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.position = Vector3(-0.31 if index == 0 else 0.37, 0.34, 0.0)
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sprite)
		_puffs.append(sprite)

	var audio := AudioStreamPlayer3D.new()
	audio.name = "ImpactoIonico"
	audio.stream = BURST_SOUNDS[randi_range(0, BURST_SOUNDS.size() - 1)]
	audio.bus = &"SFX"
	audio.unit_size = 4.2
	audio.max_distance = 36.0
	audio.volume_db = -5.0
	add_child(audio)
	audio.play()
	animate(0.0)


func animate(seconds: float) -> void:
	if seconds >= 0.90:
		if visible:
			hide()
		return
	var spark_fade := clampf(1.0 - seconds / 0.51, 0.0, 1.0)
	var spark_time := minf(seconds, 0.51)
	_sparks.visible_instance_count = SPARK_COUNT if spark_fade > 0.0 else 0
	if spark_fade > 0.0:
		for index in SPARK_COUNT:
			var drift := _velocities[index]
			var center := drift * spark_time + Vector3.UP * (0.10 - 4.4 * spark_time * spark_time)
			center.y = maxf(center.y, 0.04)
			var size := Vector3(spark_fade, spark_fade, maxf(spark_fade * 1.4, 0.05))
			var facing := Basis.looking_at(-drift.normalized()).scaled_local(size)
			_sparks.set_instance_transform(index, Transform3D(facing, center))
	_flash.visible = seconds < 0.093
	_flash.scale = Vector3.ONE * lerpf(0.7, 2.5, clampf(seconds / 0.093, 0.0, 1.0))
	_light.light_energy = 4.3 * pow(maxf(0.0, 1.0 - seconds / 0.29), 2.0)
	_light.visible = _light.light_energy > 0.015
	for index in _puffs.size():
		var sprite := _puffs[index]
		var life := clampf(seconds / 0.90, 0.0, 1.0)
		var opacity := smoothstep(0.0, 0.14, seconds) * (1.0 - life)
		sprite.modulate = Color(0.37, 0.36, 0.43, opacity * 0.76)
		sprite.position.y = 0.28 + life * (0.52 + index * 0.16)
		sprite.scale = Vector3.ONE * (0.82 + life * 2.8)


static func _emitter(tint: Color, intensity: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = intensity
	return material
