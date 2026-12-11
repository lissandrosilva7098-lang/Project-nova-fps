extends SceneTree
const CONTACT := preload("res://characters/vortice_contact.gd")
const PLAYER_PATH := "res://player/player.tscn"
const OUT := "/tmp/nova_vortice_game"
var light_target := Vector3(0.0, 1.32, -.55)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var tps: bool = args.has("tps")

	var preview: bool = args.has("preview")
	var prefix := "TPS" if tps else "FPS"
	DirAccess.make_dir_recursive_absolute(OUT)
	root.msaa_3d = Viewport.MSAA_DISABLED
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#393f4a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e6eeff")
	env.environment.ambient_light_energy = .85
	root.add_child(env)
	_light(Vector3(2.2,4,-3),1.25)
	_light(Vector3(-2,1.9,-1.8),.85)
	_light(Vector3(-1,3,2),1.04)
	_light(Vector3(2,-1,-1.8),.77)
	var floor := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30,.2,30)
	col.shape=box
	floor.position.y = -.1
	floor.add_child(col)
	root.add_child(floor)
	var player = (load(PLAYER_PATH) as PackedScene).instantiate()
	root.add_child(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY,Vector3(0,.04,0)))
	var weapon = player.get_weapon()
	var rig = player.get_camera_rig()
	rig.set_preview_perspective(1 if tps else 0)
	var guns: Array[StringName] = [&"nemesis_vortex",&"zephyr_pulse",&"caldera",&"vesper",&"relay",&"meridian",&"lumen"]
	weapon.set_loadout(guns)
	var body = player.get_node("BodyMesh")
	if preview:
		guns = [&"nemesis_vortex"]
		var ground := MeshInstance3D.new()
		var tile := BoxMesh.new()
		tile.size = Vector3(30,0.12,30)
		ground.mesh = tile
		ground.position.y = -0.06
		var matte := StandardMaterial3D.new()
		matte.albedo_color = Color(0.28,0.31,0.36)
		ground.material_override = matte
		root.add_child(ground)
	if tps:
		var external := Camera3D.new()
		root.add_child(external)
		external.position = Vector3(1.6,1.64,-2.2)
		external.look_at(Vector3(0.0,1.32,-0.25))
		external.fov = 40
		external.make_current()
	var failures := 0
	for id in guns:
		if not weapon.equip_by_id(id):
			print("FAILED equip ",id)
			failures += 1
			continue
		for i in 40:
			await process_frame
		var model = weapon.get_body_model() if tps else weapon.get_view_model()
		if model == null or not model.is_visible_in_tree():
			failures += 1
			continue
		var sk: Skeleton3D = body.get_skeleton() if tps else rig.find_child("FpsArmRig",true,false).find_children("*","Skeleton3D",true,false)[0]
		var grip: Node3D = model.get_node_or_null("R216_LeftSupport") if id == &"nemesis_vortex" else model.get_node_or_null("GripLeft")
		var err := -1.0
		if grip != null:
			var palm := CONTACT.TPS_PALM if tps else (CONTACT.FPS_PALM if id == &"nemesis_vortex" else Vector3(0, 0.05, -0.026))
			err = sk.to_global(sk.get_bone_global_pose(sk.find_bone("hand.L"))*palm).distance_to(grip.global_position)*1000
		if preview and id == &"nemesis_vortex":
			await _shot(prefix+"-repouso")
		var before: int = weapon.magazine
		Input.action_press("fire")
		for i in 5:
			await process_frame
		Input.action_release("fire")
		for i in 40:
			await process_frame
		var shot_ok: bool = weapon.magazine < before
		if not shot_ok: failures += 1
		var reloaded: bool = weapon.request_reload()
		var observed := false
		var shot_index := 0
		for i in range(260):
			await process_frame
			if preview:
				await _shot(prefix+"-%03d"%shot_index)
				shot_index += 1
			if weapon.is_reloading() and weapon.get_reload_progress() > 0.44 and not observed:
				observed = true
				if preview and id == &"nemesis_vortex":
					await _shot(prefix+"-recarga")
			if not weapon.is_reloading(): break
		print("R217_CHECK ",prefix," ",id," shot=",shot_ok," reload=",reloaded and observed," loaded=",weapon.magazine," palm_mm=",snappedf(err,0.1))
		if not reloaded or not observed or weapon.is_reloading() or err < 0.0 or err > 2.0:
			failures += 1
	if not preview:
		var kit = root.get_node("PlayerData")
		var blade_ctrl = player.get_node("Katana")
		var previous = kit.loadout.get_equipped(&"glaive")
		for id in [&"vestigio_ion", &"crimson_katana"]:
			kit.loadout.set_slot_unchecked(&"glaive", id)
			var drew: bool = blade_ctrl.toggle_drawn()
			var duration: float = blade_ctrl.try_swing()
			for i in 55:
				await process_frame
			var ok: bool = drew and duration > 0 and not blade_ctrl.is_swinging()
			print("R217_BLADE ",prefix," ",id," ok=",ok)
			if not ok: failures += 1
			blade_ctrl.cancel()
		kit.loadout.set_slot_unchecked(&"glaive", previous)
	for type_name in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
		for audio_node in root.find_children("*",type_name,true,false):
			audio_node.stop()
	player.queue_free()
	for i in 45:
		OS.delay_msec(8)
		await process_frame
	print("R217_RESULT ",prefix," failures=",failures)
	quit(1 if failures else 0)

func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OUT.path_join(label+".jpg"),0.94)

func _light(loc: Vector3, energy: float) -> void:
	var l := DirectionalLight3D.new()
	root.add_child(l)
	l.position = loc
	l.look_at(light_target)
	l.light_energy = energy
	if energy > 1.2:
		l.shadow_enabled = true
		l.directional_shadow_max_distance = 9.0
		l.shadow_bias = 0.035
