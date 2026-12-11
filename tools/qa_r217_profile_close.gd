extends SceneTree

const PLAYER := "res://player/player.tscn"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var old := false
	var chosen := &"challenger"
	for arg in args:
		if arg.begins_with("weapon="):
			chosen = StringName(arg.trim_prefix("weapon="))
	DirAccess.make_dir_recursive_absolute(folder)
	var scene := Node3D.new()
	root.add_child(scene)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#455363")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_energy = 0.75
	env.environment.ambient_light_color = Color("#e2efff")
	scene.add_child(env)
	for i in 2:
		var l := DirectionalLight3D.new()
		scene.add_child(l)
		l.rotation_degrees = Vector3(-45.0 if i==0 else -20.0, -32.0 if i==0 else 130.0, 0.0)
		l.light_energy = 1.05 if i==0 else 0.68
	var floor_body := StaticBody3D.new()
	scene.add_child(floor_body)
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position.y = -0.5
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = box.size
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#3c4857")
	floor_box.material = floor_mat
	floor_mesh.mesh = floor_box
	floor_body.add_child(floor_mesh)
	var player := (load(PLAYER) as PackedScene).instantiate()
	scene.add_child(player)
	for i in 15:
		await process_frame
	var rig = player.call("get_camera_rig")
	rig.call("set_preview_perspective", 0)
	var weapon = player.call("get_weapon")
	var setup: Array[StringName] = [chosen]
	weapon.call("set_loadout", setup)
	weapon.call("equip_by_id", chosen)
	for i in 22:
		await process_frame
	var pose_rig: Node = player.find_child("FpsArmRig", true, false)
	if pose_rig == null or weapon.definition.id != chosen:
		printerr("Invalid test loadout")
		quit(2)
		return
	if old:
		pose_rig.call("_show_r217_viewmodel", false)
	var sk: Skeleton3D = pose_rig.get("_skeleton")
	var target: Skeleton3D = pose_rig.get("_r217_skeleton")
	var visual: Node3D = pose_rig.get("_r217_visual")
	var inspection_view := SubViewport.new()
	inspection_view.size = Vector2i(1000, 620)
	inspection_view.world_3d = root.world_3d
	inspection_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(inspection_view)
	var inspection := Camera3D.new()
	inspection.near = 0.015
	inspection.fov = 49.0
	inspection.cull_mask = root.get_camera_3d().cull_mask
	inspection_view.add_child(inspection)
	inspection.make_current()
	var started := false
	var max_wrist_error := 0.0
	var max_angle := 0.0
	var frames := 0
	for i in 100:
		if i == 14:
			weapon.magazine = 4
			weapon.request_reload()
		await RenderingServer.frame_post_draw
		started = started or weapon.is_reloading()
		var model: Node3D = weapon.get_view_model()
		var cam := root.get_camera_3d()
		print("TRACK ", i, " ", cam.global_transform, " ", cam.fov, " ", model.global_transform, " ",
			sk.get_bone_global_pose(sk.find_bone("hand.L")), " ", sk.get_bone_global_pose(sk.find_bone("hand.R")),
			" ", weapon.get_reload_progress())
		if not old:
			for side: String in ["L", "R"]:
				var a := sk.get_bone_global_pose(sk.find_bone("hand." + side))
				var b := target.get_bone_global_pose(target.find_bone("hand." + side))
				max_wrist_error = maxf(max_wrist_error, (sk.global_transform * a.origin).distance_to(target.global_transform * b.origin))
				max_angle = maxf(max_angle, a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion()))
		if i in [8, 28, 35, 47]:
			var probes := {}
			for each: Skeleton3D in [sk, target]:
				var bones := {}
				for j in each.get_bone_count():
					var b := each.global_transform * each.get_bone_global_pose(j)
					bones[each.get_bone_name(j)] = [[b.origin.x,b.origin.y,b.origin.z], [b.basis.x.x,b.basis.x.y,b.basis.x.z], [b.basis.y.x,b.basis.y.y,b.basis.y.z], [b.basis.z.x,b.basis.z.y,b.basis.z.z]]
				probes[each.name if each == sk else "R217"] = bones
			var f := FileAccess.open(folder.path_join("pose-%03d.json" % i), FileAccess.WRITE)
			f.store_string(JSON.stringify(probes))
		var g1 := model.get_node("GripRight") as Node3D
		var g2 := model.get_node("GripLeft") as Node3D
		var midpoint := g1.global_position.lerp(g2.global_position, 0.52)
		var axes := model.global_basis.orthonormalized()
		var side := 1.0 if args.has("right") else -1.0
		inspection.global_position = midpoint + axes * Vector3(side * 0.69, -0.130, 0.095)
		inspection.look_at(midpoint + axes * Vector3(0, -0.112, 0.055))
		if args.has("sparse") and i not in [8, 26, 34, 45, 53, 67]:
			frames += 1
			continue
		var result := inspection_view.get_texture().get_image().save_jpg(folder.path_join("frame-%03d.jpg" % i), .94)
		if result == OK: frames += 1
	print("AUDIT reload=", started, " magazine=", weapon.magazine, " visual=", visual.visible,
		" legacy=", pose_rig.get("_r217_driver").visible, " frames=", frames,
		" max_wrist_error_m=", max_wrist_error, " max_wrist_angle_rad=", max_angle)
	quit(0 if started and weapon.magazine == weapon.definition.magazine_size and frames == 100 and max_wrist_error < 0.0001 and visual.visible != old else 3)
