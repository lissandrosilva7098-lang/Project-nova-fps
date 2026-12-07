class_name PlayerKatana
extends Node
## Portador de lâminas do espaço GLAIVE. Compartilha golpe, colisão,
## som e saque sem envolver o controlador de armas de fogo.

const ID := WeaponDefinition.CRIMSON_KATANA_ID
const MODEL_PATH := WeaponDefinition.CRIMSON_KATANA_MODEL
const DAGGER_ID := &"vestigio_ion"
const ECLIPSE_ID := &"eclipse_glaive"
const DAGGER_DAMAGE_FRAME := 0.15
const DAGGER_FINISH_FRAME := 0.38
const DAGGER_SWEEP_DEGREES := [-16.0, -10.0, -5.0, 0.0, 5.0, 10.0, 16.0]
const DAMAGE_FRAME := 0.26
const FINISH_FRAME := 0.58
const TARGET_SWEEP_DEGREES := [-32.0, -24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0, 32.0]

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
var _rendered_id := &""
var _elapsed := -1.0
var _drawn := false
var _strike_applied := false
var _third_person := false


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


func is_swinging() -> bool:
	return _elapsed >= 0.0


func is_drawn() -> bool:
	return _drawn


func is_blade_active() -> bool:
	return _drawn or is_swinging()


## Só saca quando uma lâmina jogável está equipada. O mesmo comando guarda.
func toggle_drawn() -> bool:
	if _drawn:
		cancel()
		return false
	if is_swinging() or _gun.is_swapping():
		return false
	var definition := _equipped_blade()
	if definition == null or not _make_views(definition):
		return false
	_drawn = true
	_prepare_blade_view()
	_update_blades()
	AudioManager.play_weapon_cue(definition, WeaponSoundSet.EQUIP)
	return true


func _on_firearm_swap(_from: StringName, _to: StringName, _duration: float) -> void:
	cancel()


func _on_firearm_equipped(_definition: WeaponDefinition) -> void:
	cancel()


func _on_slot_equipped(slot: StringName, _item: StringName) -> void:
	if slot == LoadoutSlots.GLAIVE and PlayerData.get_equipped_weapon_id(LoadoutSlots.GLAIVE) != _rendered_id:
		cancel()


## Duração mínima até o próximo comando aceito. Zero: usa o golpe desarmado.
func try_swing() -> float:
	if is_swinging() or _gun.is_swapping():
		return 0.0
	var definition := _equipped_blade()
	if definition == null or not _make_views(definition):
		return 0.0
	_blade_definition = definition
	_elapsed = 0.0
	_strike_applied = false
	_prepare_blade_view()
	_update_blades()
	return maxf(_finish_frame(), definition.get_fire_interval())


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
	var sound_frame := 0.05 if is_dagger_active() else 0.08
	var damage_frame := DAGGER_DAMAGE_FRAME if is_dagger_active() else DAMAGE_FRAME
	if before < sound_frame and _elapsed >= sound_frame:
		AudioManager.play_weapon_cue(_blade_definition, WeaponSoundSet.FIRE)
	if not _strike_applied and _elapsed >= damage_frame:
		_strike_applied = true
		_sweep()
	if _elapsed >= _finish_frame():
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
	return clampf(_elapsed / _finish_frame(), 0.0, 1.0)


func is_dagger_active() -> bool:
	return is_blade_active() and _rendered_id == DAGGER_ID


func _finish_frame() -> float:
	return DAGGER_FINISH_FRAME if is_dagger_active() else FINISH_FRAME


func get_fps_blade() -> Node3D:
	return _view_blade if is_blade_active() else null


func set_third_person(third_person: bool) -> void:
	_third_person = third_person
	_update_blades()


func _equipped_blade() -> WeaponDefinition:
	var equipped := PlayerData.get_equipped_weapon_id(LoadoutSlots.GLAIVE)
	var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, equipped) as WeaponDefinition
	return definition if definition != null and definition.is_melee() else null


func _make_views(definition: WeaponDefinition) -> bool:
	if is_instance_valid(_view_blade) and _rendered_id == definition.id:
		return true
	var path := MODEL_PATH if definition.id == ID else definition.model_scene_path
	var scene := model_override if definition.id == ID and model_override != null else (
		load(path) as PackedScene if not path.is_empty() and ResourceLoader.exists(path, "PackedScene") else null)
	if scene == null:
		return false
	for blade: Node3D in [_view_blade, _hand_blade]:
		if is_instance_valid(blade):
			blade.get_parent().remove_child(blade)
			blade.queue_free()
	_rendered_id = definition.id
	var label := "CrimsonKatana" if _rendered_id == ID else (
		"VestigioDagger" if _rendered_id == DAGGER_ID else String(_rendered_id).to_pascal_case())
	_view_blade = _make_blade(scene, _view_socket, StringName(label + "View"), true)
	_hand_blade = _make_blade(scene, _hand_socket, StringName(label + "Hand"), false) if _hand_socket != null else null
	if _view_blade != null and _rendered_id != ID and _rendered_id != DAGGER_ID:
		_view_blade.set_meta(&"ribbon_tint", definition.tracer_color)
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
	if is_dagger_active():
		_update_dagger_pose(use_hand)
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
	if _rendered_id == ECLIPSE_ID:
		# A lâmina é muito mais longa que a katana. O ângulo próprio
		# mantém a cabeça visível desde a guarda, sem mexer no golpe
		# físico nem no posicionamento em terceira pessoa.
		var close := 1.0 - cut
		_view_blade.position += Vector3(-0.062, 0.041, -0.037) * draw * close
		_view_blade.rotation_degrees += Vector3(17.0, 32.0, 11.0) * draw * close
	if _hand_blade != null and use_hand:
		var aim := Basis.from_euler(Vector3(deg_to_rad(-13.0 + 39.0 * cut + 26.0 * recover),
			deg_to_rad(-69.0 + 143.0 * cut), deg_to_rad(16.0 - 31.0 * cut)))
		_hand_blade.basis = _hand_socket.global_basis.orthonormalized().inverse() * _player.global_basis.orthonormalized() * aim


## Vestígio usa um avanço curto e recuperação no mesmo plano, não o arco da Katana.
func get_dagger_extension() -> float:
	if not is_swinging():
		return 0.0
	return smoothstep(0.05, 0.16, _elapsed) * (1.0 - smoothstep(0.18, DAGGER_FINISH_FRAME, _elapsed))


func _update_dagger_pose(use_hand: bool) -> void:
	var extension := get_dagger_extension()
	var wind := sin(PI * clampf(_elapsed / 0.10, 0.0, 1.0)) if is_swinging() else 0.0
	_view_blade.position = Vector3(0.22, -0.30, -0.38) + Vector3(-0.12, 0.08, -0.22) * extension + Vector3(0.08, -0.04, 0.09) * wind
	_view_blade.rotation_degrees = Vector3(27.0, -24.0, 31.0).lerp(Vector3(4.0, -7.0, 12.0), extension)
	_view_blade.scale = Vector3.ONE
	if use_hand:
		var swing := Vector3(deg_to_rad(16.0 - 9.0 * extension), deg_to_rad(-20.0 + 20.0 * extension), deg_to_rad(21.0))
		_hand_blade.basis = _hand_socket.global_basis.orthonormalized().inverse() * _player.global_basis.orthonormalized() * Basis.from_euler(swing)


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
	if is_dagger_active():
		desired = Vector3(0.34, 1.12, -0.18).lerp(Vector3(0.18, 1.25, -0.62), get_dagger_extension())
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
	var surface_point: Variant = null
	var space := _player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * max_range,
		PhysicsLayers.WORLD | PhysicsLayers.ENEMIES, [_player.get_rid()])
	var sweep := DAGGER_SWEEP_DEGREES if is_dagger_active() else TARGET_SWEEP_DEGREES
	for pitch: float in [-0.08, 0.0, 0.09]:
		for yaw: float in sweep:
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
				if surface_point == null:
					surface_point = hit["position"]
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
		AudioManager.play_weapon_cue(_blade_definition, WeaponSoundSet.IMPACT_ENEMY, chosen["position"])
	elif surface_point != null:
		AudioManager.play_weapon_cue(_blade_definition, WeaponSoundSet.IMPACT_SURFACE, surface_point)
