extends SceneTree
## Captura diagnóstica de Godot: modelos do NOVA + efeitos em razão e pose fixas.
## Não é uma captura do mapa nem mede FPS no Android.
## xvfb-run godot --path . --rendering-method gl_compatibility --resolution 768x432 \
##   --fixed-fps 60 --script res://tools/qa_capture_shot_fx.gd -- /tmp/nova-vfx-caps


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Captura requer um renderizador gráfico real.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else "/tmp/nova-vfx-caps"
	DirAccess.make_dir_recursive_absolute(path)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#263444")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#a2b9dc")
	env.environment.ambient_light_energy = 0.62
	world.add_child(env)
	var light := DirectionalLight3D.new()
	light.light_color = Color("#ffe5ba")
	light.light_energy = 1.29
	light.rotation_degrees = Vector3(-45.0, 42.0, 0.0)
	world.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 58.0
	camera.near = 0.03
	world.add_child(camera)
	camera.current = true
	_block(world, Vector3(0.0, -1.25, -4.0), Vector3(12.0, 0.12, 9.0), Color("#344153"))
	_block(world, Vector3(0.0, 0.0, -4.15), Vector3(13.0, 6.0, 0.15), Color("#303942"))
	for x in range(-8, 9):
		_block(world, Vector3(x * 0.65, -0.25, -4.06), Vector3(0.60, 2.4, 0.055),
			Color("#404b59") if x % 2 == 0 else Color("#383e49"))
		_block(world, Vector3(x * 0.65, 0.35, -4.025), Vector3(0.50, 0.027, 0.009), Color("#5c737c"))
	var effects := ShotEffects.new()
	world.add_child(effects)
	effects._rng.seed = 8193
	var rows := [
		["lumen", Color("#fa8a33"), Color("#ffab50"), Color("#ffa34c")],
		["nemesis_vortex", Color("#b16cff"), Color("#7cc9ef"), Color("#61e5ec")],
	]
	for row: Array in rows:
		var id: String = row[0]
		var model := (load("res://weapons/models/%s_model.tscn" % id) as PackedScene).instantiate() as Node3D
		world.add_child(model)
		model.position = Vector3(0.18, -0.24, -0.50)
		model.rotation_degrees.y = 9.0
		var muzzle := model.get_node(^"Muzzle") as Node3D
		var flash := muzzle.get_node(^"MuzzleFlash") as MeshInstance3D
		ShotEffects.add_muzzle_layers(flash, row[1], 0.2)
		for _i in 12:
			await process_frame
		var hit := Vector3(-0.34, 0.14, -3.99)
		# The visual-baseline branch does not have this method.
		if effects.has_method(&"prepare_shot_profile"):
			effects.call(&"prepare_shot_profile", flash)
		effects.show_tracer(muzzle.global_position, hit, row[2])
		effects.show_impact(hit, Vector3.BACK, false, row[3], row[2])
		effects.flash_muzzle(flash)
		await RenderingServer.frame_post_draw
		if _capture(path.path_join(id + "_01.jpg")) != OK:
			quit(3)
			return
		for _i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		if _capture(path.path_join(id + "_06.jpg")) != OK:
			quit(3)
			return
		model.queue_free()
		for _i in 26:
			await process_frame
	quit(0)


func _capture(path: String) -> Error:
	var image := root.get_texture().get_image()
	image.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	return image.save_jpg(path, 0.80)


func _block(world: Node3D, point: Vector3, size: Vector3, color: Color) -> void:
	var block := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	block.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.66
	block.material_override = material
	world.add_child(block)
	block.position = point
