extends CharacterBody3D
## Pulso inteiramente fictício. O orbe atravessa o espaço do jogo, reflete
## em superfícies e anuncia a área iluminada antes da descarga.

enum Phase { FLIGHT, CHARGING, DISCHARGED }
const THROW_SPEED := 15.0
const FLIGHT_PULL := 15.0
const MAX_FLIGHT_SECONDS := 1.25
const WINDUP_SECONDS := 0.72
const WAVE_SECONDS := 0.34
const DECAY_SECONDS := 1.40 # mantém até a última cauda do som espacial
const PulseBreakVfx := preload("res://combat/pulse_break_vfx.gd")
const PULSE_RADIUS := 3.35
const GAME_DAMAGE := 45.0
const MAX_REFLECTIONS := 2
const ORB_RADIUS := 0.105
const TARGET_OFFSET := Vector3.UP * 0.68

var phase: Phase = Phase.FLIGHT
var _elapsed := 0.0
var _reflections := 0
var _source: Node3D
var _orb: MeshInstance3D
var _halo: MeshInstance3D
var _sweep: MeshInstance3D
var _discharge_shell: MeshInstance3D
var _discharge_material: StandardMaterial3D
var _orb_material: StandardMaterial3D
var _halo_material: StandardMaterial3D
var _sweep_material: StandardMaterial3D
var _explosion_volume: SphereShape3D
var _normal := Vector3.UP
var _burst: PulseBreakVfx


func configure(source: Node3D, direction: Vector3) -> void:
	_source = source
	var heading := (direction.normalized() + Vector3.UP * 0.14).normalized()
	velocity = heading * THROW_SPEED


func _ready() -> void:
	add_to_group(&"nova_pulse_grenades")
	collision_layer = PhysicsLayers.PROJECTILES
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMIES
	var shape := SphereShape3D.new()
	shape.radius = ORB_RADIUS
	var hitbox := CollisionShape3D.new()
	hitbox.shape = shape
	add_child(hitbox)
	_explosion_volume = SphereShape3D.new()
	_explosion_volume.radius = PULSE_RADIUS
	_build_visuals()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	match phase:
		Phase.FLIGHT:
			velocity.y -= FLIGHT_PULL * delta
			_orb.rotation.x += delta * 10.8
			_orb.rotation.z += delta * 6.5
			var hit := move_and_collide(velocity * delta)
			if hit != null:
				var normal := hit.get_normal()
				var thing := hit.get_collider() as CollisionObject3D
				var hit_enemy := thing != null and (thing.collision_layer & PhysicsLayers.ENEMIES) != 0
				if normal.dot(Vector3.UP) >= 0.64 or hit_enemy or _reflections >= MAX_REFLECTIONS:
					_start_warning(Vector3.UP if hit_enemy else normal)
				else:
					velocity = velocity.bounce(normal) * 0.48
					_reflections += 1
			if phase == Phase.FLIGHT and _elapsed >= MAX_FLIGHT_SECONDS:
				_start_warning(Vector3.UP)
		Phase.CHARGING:
			var fraction := clampf(_elapsed / WINDUP_SECONDS, 0.0, 1.0)
			_sweep.scale = Vector3.ONE * lerpf(0.28, 1.0, fraction)
			_orb.scale = Vector3.ONE * lerpf(1.0, 1.38, fraction)
			_set_alpha(_halo_material, 0.34 + fraction * 0.40)
			if _elapsed >= WINDUP_SECONDS:
				_discharge()
		Phase.DISCHARGED:
			var fraction := clampf(_elapsed / WAVE_SECONDS, 0.0, 1.0)
			if fraction < 1.0:
				_sweep.scale = Vector3.ONE * lerpf(0.34, 1.10, fraction)
				_set_alpha(_sweep_material, (1.0 - fraction) * 0.85)
				_discharge_shell.scale = Vector3.ONE * lerpf(0.08, 1.0, ease(fraction, 0.5))
				_set_alpha(_discharge_material, 0.24 * (1.0 - fraction) * (1.0 - fraction))
			else:
				_sweep.hide()
				_discharge_shell.hide()
			_burst.animate(_elapsed)
			if _elapsed >= DECAY_SECONDS:
				queue_free()


func _start_warning(contact_normal: Vector3) -> void:
	phase = Phase.CHARGING
	_orb.rotation = Vector3.ZERO
	_elapsed = 0.0
	_normal = contact_normal.normalized()
	velocity = Vector3.ZERO
	# O círculo fica no plano do contato; em paredes, não corta a geometria.
	var flat := Quaternion(Vector3.UP, _normal)
	for ring: MeshInstance3D in [_halo, _sweep]:
		ring.position = -_normal * 0.064
		ring.basis = Basis(flat)
		ring.show()
	_sweep.scale = Vector3.ONE * 0.28


func _discharge() -> void:
	phase = Phase.DISCHARGED
	_elapsed = 0.0
	_orb.hide()
	_halo.hide()
	_sweep.scale = Vector3.ONE * 0.34
	_discharge_shell.scale = Vector3.ONE * 0.08
	_discharge_shell.show()
	_burst = PulseBreakVfx.new()
	_burst.name = "DescargaIonizada"
	_burst.position = _normal * 0.045
	_burst.basis = Basis(Quaternion(Vector3.UP, _normal))
	add_child(_burst)
	_sweep_material.emission = Color(0.44, 0.80, 1.0)
	_set_alpha(_sweep_material, 0.85)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _explosion_volume
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collision_mask = PhysicsLayers.ENEMIES
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var space := get_world_3d().direct_space_state
	var checked: Dictionary[int, bool] = {}
	var wave_origin := global_position + _normal * 0.035
	for entry: Dictionary in space.intersect_shape(query, 48):
		var body := entry["collider"] as Node3D
		if body == null or checked.has(body.get_instance_id()):
			continue
		checked[body.get_instance_id()] = true
		_apply_pulse_damage(body, space, wave_origin)
	# O arremessador é participante da mesma área, com a mesma cobertura
	# e atenuação. Não depende do limite de resultados da consulta de inimigos.
	if is_instance_valid(_source) and not checked.has(_source.get_instance_id()):
		_apply_pulse_damage(_source, space, wave_origin)


func _apply_pulse_damage(body: Node3D, space: PhysicsDirectSpaceState3D, wave_origin: Vector3) -> void:
	var health := HealthComponent.find_on(body)
	if health == null or health.is_dead:
		return
	var center := body.global_position + TARGET_OFFSET
	var distance := wave_origin.distance_to(center)
	if distance > PULSE_RADIUS:
		return
	var cover := PhysicsRayQueryParameters3D.create(wave_origin, center, PhysicsLayers.WORLD)
	if not space.intersect_ray(cover).is_empty():
		return
	var power := GAME_DAMAGE * lerpf(1.0, 0.32, distance / PULSE_RADIUS)
	var info := DamageInfo.create(power, _source if is_instance_valid(_source) else null, center)
	info.hit_normal = (wave_origin - center).normalized()
	health.apply_damage(info)


func _build_visuals() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = ORB_RADIUS
	sphere.height = ORB_RADIUS * 2.0
	sphere.radial_segments = 14
	sphere.rings = 6
	_orb_material = _glow_material(Color(0.32, 0.77, 1.0, 1.0), false)
	_orb = _instance("NucleoDePulso", sphere, _orb_material)
	_build_grenade_collar()
	var torus := TorusMesh.new()
	torus.inner_radius = PULSE_RADIUS * 0.966
	torus.outer_radius = PULSE_RADIUS
	torus.rings = 43
	torus.ring_segments = 6
	_halo_material = _glow_material(Color(0.98, 0.54, 0.12, 0.34), true)
	_halo = _instance("AvisoDeArea", torus, _halo_material)
	_halo.hide()
	_sweep_material = _glow_material(Color(0.63, 0.84, 1.0, 0.58), true)
	_sweep = _instance("OndaIonica", torus, _sweep_material)
	_sweep.hide()
	var volume := SphereMesh.new()
	volume.radius = PULSE_RADIUS
	volume.height = PULSE_RADIUS * 2.0
	volume.radial_segments = 24
	volume.rings = 10
	_discharge_material = _glow_material(Color(0.44, 0.80, 1.0, 0.24), true)
	_discharge_shell = _instance("FrenteDaOnda", volume, _discharge_material)
	_discharge_shell.hide()


func _build_grenade_collar() -> void:
	var housing := StandardMaterial3D.new()
	housing.albedo_color = Color(0.13, 0.17, 0.21)
	housing.metallic = 0.62
	housing.roughness = 0.41
	var drum := CylinderMesh.new()
	drum.top_radius = 0.115
	drum.bottom_radius = 0.115
	drum.height = 0.102
	drum.radial_segments = 10
	var collar := _instance("CarcacaGrafite", drum, housing)
	collar.reparent(_orb, false)
	var guard := BoxMesh.new()
	guard.size = Vector3(0.061, 0.145, 0.030)
	for side in 4:
		var angle := float(side) * PI * 0.5
		var mount := _instance("Trava%d" % side, guard, housing)
		mount.reparent(_orb, false)
		mount.rotation.y = angle
		mount.position = Vector3(sin(angle), 0.0, cos(angle)) * 0.109
	var rim := TorusMesh.new()
	rim.inner_radius = 0.102
	rim.outer_radius = 0.110
	rim.rings = 18
	rim.ring_segments = 4
	for side: float in [-1.0, 1.0]:
		var seam := _instance("CosturaLuminosa", rim, _orb_material)
		seam.reparent(_orb, false)
		seam.position.y = side * 0.052


func _instance(label: String, mesh: Mesh, material: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


static func _glow_material(color: Color, transparent: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.45
	material.albedo_color = color
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return material


static func _set_alpha(material: StandardMaterial3D, alpha: float) -> void:
	material.albedo_color = Color(material.albedo_color, alpha)
