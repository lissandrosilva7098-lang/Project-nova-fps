extends SceneTree
## Audita o rig real do jogador; imprime amostras JSON por arma e captura
## repouso e recarga/golpe quando executado com um renderizador gráfico.
## godot --fixed-fps 60 --script res://tools/qa_release_arsenal.gd -- <pasta> [id,id]

var _output: String
var _visual := false
var _count := 0
var _errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_output = args[0] if not args.is_empty() else "user://arsenal_qa"
	DirAccess.make_dir_recursive_absolute(_output)
	_visual = DisplayServer.get_name() != "headless"
	RenderingServer.render_loop_enabled = false
	var registry := root.get_node("DataRegistry")
	var settings := root.get_node("GameSettings")
	var data := root.get_node("PlayerData")
	settings.set_value(&"camera/field_of_view", 65.0)
	settings.set_value(&"camera/perspective", "first_person")
	var stage := _build_stage()
	var player = (load("res://player/player.tscn") as PackedScene).instantiate()
	stage.add_child(player)
	var rig = player.get_camera_rig()
	rig.set_preview_perspective(0)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 3.0)))
	var gun = player.get_weapon()
	var blade := player.get_node("Katana") as Node
	var arms := (rig as Node).find_child("FpsArmRig", true, false) as Node3D
	var sk := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ids: Array[StringName] = []
	var blades: Array[StringName] = []
	for def in registry.get_all(&"weapon"):
		if def.is_melee():
			blades.append(def.id)
		else:
			ids.append(def.id)
	gun.set_loadout(ids)
	for id in ids:
		if args.size() > 1 and not args[1].is_empty() and not args[1].split(",").has(str(id)):
			continue
		if not gun.equip_by_id(id):
			_errors += 1
			continue
		await _frames(40)
		var model := gun.get_view_model() as Node3D
		_report(id, "ready", rig.get_camera(), arms, sk, model)
		await _frame(id, "ready")
		var rounds: int = gun.magazine
		gun.set_trigger(true)
		await _frames(2)
		gun.set_trigger(false)
		_report(id, "shot", rig.get_camera(), arms, sk, model)
		await _frames(18)
		if gun.magazine != rounds - 1 or not gun.request_reload():
			_errors += 1
			push_warning("Falha no disparo/recarga real de %s" % id)
			continue
		for phase: float in [0.34, 0.59, 0.69, 0.90]:
			while gun.is_reloading() and gun.get_reload_progress() < phase:
				await process_frame
			var label := "reload_%d" % roundi(100 * phase)
			_report(id, label, rig.get_camera(), arms, sk, model)
			if phase == 0.69:
				await _frame(id, label)
		for k in 70:
			if not gun.is_reloading():
				break
			await process_frame
		if gun.is_reloading() or gun.magazine != rounds:
			_errors += 1
		Input.action_press(&"aim")
		await _frames(28)
		_report(id, "ads", rig.get_camera(), arms, sk, model)
		Input.action_release(&"aim")
		await _frames(5)
		_count += 1
	for id in blades:
		if args.size() > 1 and not args[1].is_empty() and not args[1].split(",").has(str(id)):
			continue
		data.loadout.set_slot_unchecked(&"glaive", id)
		await _frames(35)
		if not blade.toggle_drawn():
			push_warning("Lâmina não foi sacada: %s" % id)
			_errors += 1
			continue
		await _frames(15)
		var model := blade.get_fps_blade() as Node3D
		_report(id, "ready", rig.get_camera(), arms, sk, model)
		await _frame(id, "ready")
		if blade.try_swing() <= 0.0:
			_errors += 1
		await _frames(9)
		_report(id, "swing", rig.get_camera(), arms, sk, model)
		await _frame(id, "swing")
		await _frames(45)
		blade.cancel()
		_count += 1
	print("ARSENAL_DONE weapons=", _count, " failures=", _errors)
	stage.queue_free()
	await process_frame
	quit(0 if _errors == 0 and _count > 0 else 5)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _frame(id: StringName, pose: String) -> void:
	if not _visual:
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_output.path_join("%s__%s.jpg" % [id, pose]), 0.91)
	RenderingServer.render_loop_enabled = false

func _report(id: StringName, tag: String, cam: Camera3D, arm: Node3D, sk: Skeleton3D, model: Node3D) -> void:
	if model == null or not model.is_visible_in_tree() or not arm.is_visible_in_tree():
		_errors += 1
		print("AUDIT_MISSING ", id, " ", tag)
		return
	var row := {"id":str(id),"mode":tag}
	for bone: String in ["hand.L", "thumb.02.L", "index.03.L", "middle.03.L", "hand.R", "thumb.02.R", "index.03.R", "fp_weapon"]:
		var pose := sk.get_bone_global_pose(sk.find_bone(bone))
		var p := model.to_local(sk.to_global(pose * Vector3(0, 0.016 if bone.begins_with("index") or bone.begins_with("thumb") else 0.0, 0)))
		var view := cam.to_local(sk.to_global(pose.origin))
		var f := -view.z * tan(deg_to_rad(cam.fov * 0.5))
		row[bone] = [p.x,p.y,p.z,0.5+view.x/(f*16.0/9.0)*0.5,0.5-view.y/f*0.5,view.z]
	if id == &"eclipse_glaive":
		var geometry := []
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var bb := mesh.get_aabb()
			var center := cam.to_local(mesh.to_global(bb.get_center()))
			geometry.append([str(mesh.name),mesh.layers,cam.cull_mask,str(center),str(bb),mesh.is_visible_in_tree()])
		row["geometry"] = geometry
		row["camera_basis"] = str(cam.global_basis.inverse() * model.global_basis)
	print("AUDIT ", JSON.stringify(row))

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
