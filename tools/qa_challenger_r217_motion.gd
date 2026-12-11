extends SceneTree

var _player: CharacterBody3D
var _rig
var _weapon
var _hands
var _folder := ""
var _shots := 0
var _rows: Array[String] = []
var _frame := 0
var _bad_visual := 0
var _worst_origin_delta := 0.0

func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	DirAccess.make_dir_recursive_absolute(_folder)
	root.get_node("GameSettings").call("set_value", &"controls/auto_fire", false)
	var arena := (load("res://world/arena/nova_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	for i in 10:
		await process_frame
	_player = arena.get("player") as CharacterBody3D
	if _player == null:
		printerr("No player")
		quit(3)
		return
	for e: Node in arena.find_children("*", "CharacterBody3D", true, false):
		if e != _player:
			e.set_physics_process(false)
	_rig = _player.call("get_camera_rig")
	_weapon = _player.call("get_weapon")
	_hands = _player.find_child("FpsArmRig", true, false)
	_weapon.fired.connect(func(_definition: Resource): _shots += 1)
	_rig.set_preview_perspective(0)
	_player.call("place_at_spawn", Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 12.0)))
	var aim_pivot := _rig.get_node("Pivot") as Node3D
	_rig.add_pitch(-aim_pivot.rotation_degrees.x - 2.0)
	var loadout: Array[StringName] = [&"challenger", &"vesper"]
	_weapon.set_loadout(loadout)
	_weapon.equip_by_id(&"challenger")
	for i in 26:
		await process_frame
	await _phase("idle", 24)
	Input.action_press(&"move_forward")
	await _phase("walk", 29)
	Input.action_press(&"sprint")
	await _phase("sprint", 32)
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await _phase("stop", 10)
	Input.action_press(&"aim")
	await _phase("ads", 30)
	var held_before := _shots
	Input.action_press(&"fire")
	await _phase("semi", 23)
	var semi := _shots - held_before
	Input.action_release(&"fire")
	Input.action_release(&"aim")
	await _phase("release", 8)
	_weapon.magazine = 4
	_weapon.ammo_changed.emit(_weapon.magazine, _weapon.reserve)
	var reload_started = _weapon.request_reload()
	await _phase("reload", 72)
	var reload_ammo = _weapon.magazine
	Input.action_press(&"jump")
	await _phase("jump", 1)
	Input.action_release(&"jump")
	await _phase("air_land", 35)
	var switched = _weapon.cycle_weapon(1)
	await _phase("swap", 32)
	var auto_before := _shots
	Input.action_press(&"fire")
	await _phase("auto", 26)
	var auto := _shots - auto_before
	Input.action_release(&"fire")
	var other = _weapon.definition.id
	_weapon.cycle_weapon(1)
	await _phase("return", 33)
	var restored = _weapon.definition.id
	var f := FileAccess.open(_folder.path_join("frames.csv"), FileAccess.WRITE)
	f.store_string("frame,state,weapon,clip,speed,floor,sprint,ads,reload,magazine,palma_error_m,left_before,left_after,right_before,right_after\n" + "\n".join(_rows))
	f.close()
	print("QA full: semi=", semi, " auto=", auto, " reload_started=", reload_started,
		" ammo=", reload_ammo, " switched=", switched, " other=", other, " returned=", restored,
		" overlap_models_frames=", _bad_visual, " max_wrist_drift_m=", _worst_origin_delta)
	quit(0 if semi == 1 and auto > 1 and reload_started and reload_ammo == 30 and switched and other == &"vesper" and restored == &"challenger" and _bad_visual == 0 else 4)


func _phase(label: String, count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw
		var before: Skeleton3D = _hands.get("_skeleton")
		var after: Skeleton3D = _hands.get("_challenger_skeleton")
		var skin: Node3D = _hands.get("_challenger_visual")
		var original: Node3D = _hands.get("_challenger_driver")
		if skin.visible == original.visible:
			_bad_visual += 1
		var offset := 0.0
		if skin.visible:
			for side in ["L", "R"]:
				var a := before.get_bone_global_pose(before.find_bone("hand." + side))
				var b := after.get_bone_global_pose(after.find_bone("hand." + side))
				offset = maxf(offset, a.origin.distance_to(b.origin))
		_worst_origin_delta = maxf(_worst_origin_delta, offset)
		var bend: Vector4 = _hands.get("_r217_wrist") if "_r217_wrist" in _hands else Vector4.ZERO
		_rows.append("%d,%s,%s,%s,%.3f,%d,%d,%d,%.6f,%d,%.8f,%.2f,%.2f,%.2f,%.2f" % [
			_frame, label, _weapon.definition.id, _hands.get_clip(), _player.velocity.length(),
			int(_player.is_on_floor()), int(_rig.is_ground_sprinting()), int(_rig.is_aiming()), _weapon.get_reload_progress(),
			_weapon.magazine, offset, bend.x, bend.y, bend.z, bend.w])
		if not OS.get_cmdline_user_args().has("audit"):
			root.get_texture().get_image().save_jpg(_folder.path_join("frame-%03d.jpg" % _frame), .91)
		_frame += 1
