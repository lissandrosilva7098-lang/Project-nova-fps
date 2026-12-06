class_name PlayerKatana
extends Node
## A lâmina ocupa GLAIVE no loadout existente. É sacada só para o golpe,
## sem usar WeaponController para dano, munição ou projéteis.

const ID := WeaponDefinition.CRIMSON_KATANA_ID
const MODEL_PATH := WeaponDefinition.CRIMSON_KATANA_MODEL
const DAMAGE_FRAME := 0.26
const FINISH_FRAME := 0.58
const TARGET_SWEEP_DEGREES := [-32.0, -24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0, 32.0]
const SWING_SOUNDS := ["res://assets/audio/sfx/katana/swing_a.wav", "res://assets/audio/sfx/katana/swing_b.wav"]
const IMPACT_SOUNDS := ["res://assets/audio/sfx/katana/impact_a.wav", "res://assets/audio/sfx/katana/impact_b.wav"]

## A cena importada em produção vem do pack original, não de uma malha genérica.
## Permite que os testes exercitem o componente com uma cena mínima.
var model_override: PackedScene

var _player: CharacterBody3D
var _gun: WeaponController
var _rig: CameraRig
var _view_socket: Node3D
var _hand_socket: Node3D
var _skeleton: Skeleton3D
var _upper_arm := -1
var _forearm := -1
var _hand := -1
var _view_blade: Node3D
var _hand_blade: Node3D
var _blade_definition: WeaponDefinition
var _elapsed := -1.0
var _drawn := false
var _strike_applied := false
var _third_person := false
var _rng := RandomNumberGenerator.new()


static func model_is_available() -> bool:
	return WeaponDefinition.crimson_katana_is_available()


func bind(player: CharacterBody3D, gun: WeaponController, rig: CameraRig, body: CharacterVisual, hand_socket: Node3D) -> void:
	_player = player
	_gun = gun
	_rig = rig
	_view_socket = rig.get_view_socket()
	_hand_socket = hand_socket
	_skeleton = body.get_skeleton()
	if _skeleton != null:
		_upper_arm = _skeleton.find_bone("upper_arm.R")
		_forearm = _skeleton.find_bone("forearm.R")
		_hand = _skeleton.find_bone("hand.R")
	var tree := body.get_animation_tree()
	if tree != null:
		tree.mixer_applied.connect(_pose_hand)
	_gun.swap_started.connect(_on_firearm_swap)
	_gun.weapon_equipped.connect(_on_firearm_equipped)
	PlayerData.loadout.equipped_changed.connect(_on_slot_equipped)
	_rng.randomize()


func is_swinging() -> bool:
	return _elapsed >= 0.0


func is_drawn() -> bool:
	return _drawn


func is_blade_active() -> bool:
	return _drawn or is_swinging()


## Só saca se a katana estiver equipada no loadout. O mesmo comando guarda.
func toggle_drawn() -> bool:
	if _drawn:
		cancel()
		return false
	if is_swinging() or _gun.is_swapping() or PlayerData.get_equipped_weapon_id(LoadoutSlots.GLAIVE) != ID or not _make_views():
		return false
	_drawn = true
	_prepare_blade_view()
	_update_blades()
	return true


func _on_firearm_swap(_from: StringName, _to: StringName, _duration: float) -> void:
	cancel()


func _on_firearm_equipped(_definition: WeaponDefinition) -> void:
	cancel()


func _on_slot_equipped(slot: StringName, _item: StringName) -> void:
	if slot == LoadoutSlots.GLAIVE and PlayerData.get_equipped_weapon_id(LoadoutSlots.GLAIVE) != ID:
		cancel()


## Duração mínima até o próximo comando aceito. Zero: usa o golpe desarmado.
func try_swing() -> float:
	if is_swinging() or _gun.is_swapping() or PlayerData.get_equipped_weapon_id(LoadoutSlots.GLAIVE) != ID:
		return 0.0
	var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, ID) as WeaponDefinition
	if definition == null or not definition.is_melee() or not _make_views():
		return 0.0
	_blade_definition = definition
	_elapsed = 0.0
	_strike_applied = false
	_prepare_blade_view()
	_update_blades()
	return maxf(FINISH_FRAME, definition.get_fire_interval())


func _prepare_blade_view() -> void:
	_gun.clear_trigger_intent()
	_gun.cancel_reload()
	_gun.set_models_visible(false)
	_rig.set_aiming(false)


func advance(delta: float) -> void:
	if not is_swinging():
		return
	var before := _elapsed
	_elapsed += delta
	if before < 0.08 and _elapsed >= 0.08:
		_play_sample(SWING_SOUNDS, -2.0)
	if not _strike_applied and _elapsed >= DAMAGE_FRAME:
		_strike_applied = true
		_sweep()
	if _elapsed >= FINISH_FRAME:
		_finish_swing()
		return
	_update_blades()


func cancel() -> void:
	_drawn = false
	_finish_swing()


func _finish_swing() -> void:
	_elapsed = -1.0
	_strike_applied = false
	_blade_definition = null
	_update_blades()


func get_swing_progress() -> float:
	return clampf(_elapsed / FINISH_FRAME, 0.0, 1.0)


func get_fps_blade() -> Node3D:
	return _view_blade if is_blade_active() else null


func set_third_person(third_person: bool) -> void:
	_third_person = third_person
	_update_blades()


func _make_views() -> bool:
	if is_instance_valid(_view_blade):
		return true
	var scene := model_override if model_override != null else (load(MODEL_PATH) as PackedScene if model_is_available() else null)
	if scene == null:
		return false
	_view_blade = _make_blade(scene, _view_socket, &"CrimsonKatanaView", true)
	if _hand_socket != null:
		_hand_blade = _make_blade(scene, _hand_socket, &"CrimsonKatanaHand", false)
	return _view_blade != null


func _make_blade(scene: PackedScene, parent: Node3D, label: StringName, no_shadow: bool) -> Node3D:
	var model := scene.instantiate() as Node3D
	if model == null:
		return null
	var wrapper := Node3D.new()
	wrapper.name = label
	wrapper.visible = false
	parent.add_child(wrapper)
	wrapper.add_child(model)
	if no_shadow:
		for part: Node in wrapper.find_children("*", "GeometryInstance3D", true, false):
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return wrapper


func _update_blades() -> void:
	if _view_blade == null:
		return
	var active := is_blade_active()
	var use_hand := _third_person and _hand_blade != null
	_view_blade.visible = active and not use_hand
	if _hand_blade != null:
		_hand_blade.visible = active and use_hand
	if not active:
		return
	var draw := smoothstep(0.0, 0.15, _elapsed) if is_swinging() else 1.0
	var cut := smoothstep(0.14, 0.36, _elapsed)
	var recover := smoothstep(0.36, FINISH_FRAME, _elapsed)
	_view_blade.position = Vector3(0.20, -0.55, -0.21).lerp(Vector3(0.30, -0.23, -0.44), draw)
	_view_blade.position += Vector3(-0.39, -0.035, -0.04) * cut + Vector3(0.29, -0.34, 0.21) * recover
	# O braço anima em espaço de câmera; esta é só a trajetória-alvo do punho.
	# FpsArmRig fixa a origem visível na palma alcançável, sem copiar a
	# orientação da lâmina para todo o esqueleto.
	_view_blade.rotation_degrees = Vector3(-32.0, -61.0, -31.0).lerp(Vector3(9.0, -47.0, -15.0), draw)
	_view_blade.rotation_degrees += Vector3(20.0, 105.0, 31.0) * cut + Vector3(-57.0, -18.0, 29.0) * recover
	_view_blade.scale = Vector3.ONE * 0.83
	if _hand_blade != null and use_hand:
		var aim := Basis.from_euler(Vector3(deg_to_rad(-13.0 + 39.0 * cut + 26.0 * recover),
			deg_to_rad(-69.0 + 143.0 * cut), deg_to_rad(16.0 - 31.0 * cut)))
		_hand_blade.basis = _hand_socket.global_basis.orthonormalized().inverse() * _player.global_basis.orthonormalized() * aim


## Faz a mão direita acompanhar o corte no corpo em terceira pessoa. Os dois
## segmentos mantêm seus comprimentos; as pernas continuam na locomoção.
func _pose_hand() -> void:
	if not is_blade_active() or not _third_person or _upper_arm < 0 or _forearm < 0 or _hand < 0:
		return
	var draw := smoothstep(0.0, 0.15, _elapsed) if is_swinging() else 1.0
	var cut := smoothstep(0.14, 0.36, _elapsed)
	var recovery := smoothstep(0.36, FINISH_FRAME, _elapsed)
	var desired := Vector3(0.32, 0.88, -0.08).lerp(Vector3(0.54, 1.40, -0.08), draw)
	desired += Vector3(-0.94, -0.18, -0.39) * cut + Vector3(0.57, -0.31, 0.19) * recovery
	desired.z -= 0.15 * sin(PI * cut)
	var target := _skeleton.to_local(_player.to_global(desired))
	var pole := _skeleton.to_local(_player.to_global(Vector3(0.68, 0.90, -0.02)))
	_solve_arm(target, pole)


func _solve_arm(target: Vector3, pole: Vector3) -> void:
	var upper := _skeleton.get_bone_global_pose(_upper_arm)
	var lower := _skeleton.get_bone_global_pose(_forearm)
	var palm := _skeleton.get_bone_global_pose(_hand)
	var to_target := target - upper.origin
	var upper_axis := lower.origin - upper.origin
	var forearm_axis := palm.origin - lower.origin
	var a := upper_axis.length()
	var b := forearm_axis.length()
	if a < 0.01 or b < 0.01 or to_target.length_squared() < 0.0001:
		return
	var direction := to_target.normalized()
	var elbow_dir := (pole - upper.origin).slide(direction).normalized()
	if elbow_dir.is_zero_approx():
		return
	var reach := clampf(to_target.length(), absf(a - b) + 0.001, a + b - 0.001)
	var bend := clampf((a * a + reach * reach - b * b) / (2.0 * a * reach), -1.0, 1.0)
	var into_elbow := direction * bend + elbow_dir * sqrt(maxf(0.0, 1.0 - bend * bend))
	upper.basis = Basis(Quaternion(upper_axis.normalized(), into_elbow.normalized())) * upper.basis
	_skeleton.set_bone_global_pose(_upper_arm, upper)
	lower = _skeleton.get_bone_global_pose(_forearm)
	palm = _skeleton.get_bone_global_pose(_hand)
	var new_axis := upper.origin + direction * reach - lower.origin
	if new_axis.length_squared() > 0.0001:
		var current_axis := (palm.origin - lower.origin).normalized()
		lower.basis = Basis(Quaternion(current_axis, new_axis.normalized())) * lower.basis
		_skeleton.set_bone_global_pose(_forearm, lower)


func _sweep() -> void:
	var origin := _player.global_position + Vector3.UP * 1.19
	var forward := -_rig.get_camera().global_basis.z
	var max_range := _blade_definition.melee_reach_meters
	var chosen: Dictionary = {}
	var closest := max_range + 0.01
	var struck_surface := false
	var space := _player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * max_range,
		PhysicsLayers.WORLD | PhysicsLayers.ENEMIES, [_player.get_rid()])
	for pitch: float in [-0.08, 0.0, 0.09]:
		for yaw: float in TARGET_SWEEP_DEGREES:
			var ray := (forward.rotated(Vector3.UP, deg_to_rad(yaw)) + Vector3.UP * pitch).normalized()
			query.to = origin + ray * max_range
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				continue
			var collider := hit.get("collider") as Node
			if collider == null:
				continue
			var health := HealthComponent.find_on(collider)
			if health == null or health.is_dead:
				struck_surface = true
				continue
			var point: Vector3 = hit["position"]
			var distance := origin.distance_to(point)
			if distance < closest:
				closest = distance
				chosen = hit
	if not chosen.is_empty():
		var target := HealthComponent.find_on(chosen["collider"] as Node)
		var power := _blade_definition.damage * PlayerData.get_stat_modifier(EquipmentStats.STRENGTH)
		var info := DamageInfo.create(power, _player, chosen["position"])
		info.hit_normal = chosen["normal"]
		target.apply_damage(info)
		_play_sample(IMPACT_SOUNDS, -5.0)
	elif struck_surface:
		_play_sample(IMPACT_SOUNDS, -8.0)


func _play_sample(samples: Array, gain: float) -> void:
	var sample := load(samples[_rng.randi_range(0, samples.size() - 1)]) as AudioStream
	if sample != null:
		AudioManager.play_sfx(sample, gain, _rng.randf_range(0.92, 1.08))
