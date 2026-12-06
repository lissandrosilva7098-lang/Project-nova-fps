extends SceneTree
## Real NOVA player rig and first-person visuals on Godot Mobile, in a small test stage.
## Diagnostic viewport proof (software driver valid for image, not Android FPS).
## Run with an active graphical display and automatic fixed timing:
## godot --path . --rendering-method mobile --resolution 960x540 --fixed-fps 60
##   --script res://tools/qa_capture_live_grip_fx.gd -- /tmp/nova-fx-grip

const PLAYER := "res://player/player.tscn"
const IDS: Array[StringName] = [&"lumen", &"nemesis_vortex"]
const MODES: Array[String] = ["hip", "ads", "sprint"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else "/tmp/nova-grip-fx"
	DirAccess.make_dir_recursive_absolute(out)
	var stage := _build_stage()
	var player = (load(PLAYER) as PackedScene).instantiate()
	stage.add_child(player)
	for _i in 10:
		await physics_frame
	for hud in player.find_children("*", "CanvasLayer", true, false):
		hud.visible = false
	var rig = player.get_camera_rig()
	var weapon = player.get_weapon()
	weapon.set_loadout(IDS)
	for id in IDS:
		weapon.equip_by_id(id)
		for _i in 14:
			await physics_frame
		for mode in MODES:
			player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.10, 3.0)))
			if mode == "ads":
				Input.action_press(InputActions.AIM)
			elif mode == "sprint":
				Input.action_press(InputActions.MOVE_FORWARD)
				Input.action_press(InputActions.SPRINT)
			for _i in 17:
				await physics_frame
			await process_frame
			var flash := weapon.get_muzzle_flash() as Node3D
			var muzzle_transform := flash.global_transform
			var camera := rig.get_camera() as Camera3D
			var key := "%s_%s" % [id, mode]
			var effects = weapon.get_effects()
			if not is_instance_valid(flash):
				push_error("Clarão inexistente para %s." % key)
				quit(3)
				return

			var aiming: bool = rig.is_aiming()
			var sprinting: bool = rig.is_ground_sprinting()
			# Freeze this production viewmodel after its actual camera/arm pose
			# has settled. Compare first frame of the FX at identical geometry.
			var previous: Node.ProcessMode = player.process_mode
			player.process_mode = Node.PROCESS_MODE_DISABLED
			# A câmera usa interpolação. Deixe-a assentar nos transforms
			# já congelados antes de comparar imagens durante a corrida.
			for _i in 3:
				await RenderingServer.frame_post_draw
			var off := root.get_texture().get_image()
			effects._rng.seed = 111
			effects.flash_muzzle(flash)
			await RenderingServer.frame_post_draw
			var on := root.get_texture().get_image()
			off.save_png(out.path_join(key + "_off.png"))
			on.save_png(out.path_join(key + "_on.png"))
			_report(out, key, camera, muzzle_transform, flash, aiming, sprinting)
			flash.visible = false
			player.process_mode = previous
			Input.action_release(InputActions.AIM)
			Input.action_release(InputActions.SPRINT)
			Input.action_release(InputActions.MOVE_FORWARD)
			for _i in 7:
				await physics_frame
	quit(0)


func _report(out: String, key: String, camera: Camera3D, muzzle_transform: Transform3D, flash: Node3D,
		aiming: bool, sprinting: bool) -> void:
	var hand_data := {}
	var hand_rig := camera.get_tree().root.find_child("FpsArmRig", true, false)
	if hand_rig != null:
		var skeletons := hand_rig.find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			var sk := skeletons[0] as Skeleton3D
			for side in ["L", "R"]:
				var bones: Array[String] = ["hand." + side]
				for idx in sk.get_bone_count():
					var name := sk.get_bone_name(idx)
					if name.ends_with("." + side) and ("thumb" in name or "index" in name or "middle" in name):
						bones.append(name)
				var screen: Array = []
				for bone in bones:
					var j := sk.find_bone(bone)
					if j < 0:
						continue
					var point := sk.to_global(sk.get_bone_global_pose(j).origin)
					if not camera.is_position_behind(point):
						var pixel := camera.unproject_position(point)
						screen.append([pixel.x, pixel.y])
				hand_data[side] = screen
	var tip := camera.unproject_position(muzzle_transform.origin)
	var flash_bounds: Array = []
	for card in [flash] + flash.get_children():
		if not card is MeshInstance3D:
			continue
		var bounds := (card as MeshInstance3D).get_aabb()
		for point in 8:
			var global := (card as MeshInstance3D).to_global(bounds.get_endpoint(point))
			if not camera.is_position_behind(global):
				var pixel := camera.unproject_position(global)
				flash_bounds.append([pixel.x, pixel.y])
	var projection_size := root.content_scale_size
	if projection_size.x <= 0 or projection_size.y <= 0:
		projection_size = Vector2i(root.get_visible_rect().size)
	var report := {
		"projection_size": [projection_size.x, projection_size.y],
		"source": "Godot real first-person player and weapon rig in test stage; same frozen pose on/off",
		"aiming": aiming, "sprinting": sprinting, "muzzle": [tip.x, tip.y],
		"hands_screen": hand_data, "quads_screen": flash_bounds,
	}
	var f := FileAccess.open(out.path_join(key + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(report))
	print("FX_GRIP ", key, " ", JSON.stringify(report))


func _build_stage() -> Node3D:
	var stage := Node3D.new()
	stage.name = "FXGripDiagnostic"
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#334458")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#d5e6ff")
	env.environment.ambient_light_energy = 0.84
	stage.add_child(env)
	var light := DirectionalLight3D.new()
	light.light_color = Color("#fff1df")
	light.light_energy = 1.55
	light.rotation_degrees = Vector3(-42.0, -48.0, 0.0)
	stage.add_child(light)
	_block(stage, Vector3(0.0, -0.15, 0.0), Vector3(22.0, 0.3, 30.0), Color("#526271"), true)
	for x in range(-7, 8):
		_block(stage, Vector3(x * 1.35, 1.7, -5.0), Vector3(1.32, 3.45, 0.15),
			Color("#435968") if x % 2 == 0 else Color("#3b4d5b"), false)
		_block(stage, Vector3(x * 1.35, 2.45, -4.92), Vector3(1.18, 0.031, 0.009),
			Color("#718e9b"), false)
	return stage


func _block(stage: Node3D, center: Vector3, size: Vector3, color: Color, collide: bool) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.68
	mesh.material_override = material
	stage.add_child(mesh)
	mesh.position = center
	if collide:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		var shape := CollisionShape3D.new()
		var volume := BoxShape3D.new()
		volume.size = size
		shape.shape = volume
		body.add_child(shape)
