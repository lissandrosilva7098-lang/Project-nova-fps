extends SceneTree
## Local diagnostic only: renderer draw counts in identical empty stages.
## This synthetic load does not measure Android FPS.
const SAMPLES := 38

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	var background := WorldEnvironment.new()
	background.environment = Environment.new()
	background.environment.background_mode = Environment.BG_COLOR
	background.environment.background_color = Color("#253143")
	stage.add_child(background)
	var flash := MeshInstance3D.new()
	flash.visible = false
	stage.add_child(flash)
	flash.position = Vector3(0.16, -0.22, -0.95)
	var effects := ShotEffects.new()
	stage.add_child(effects)
	ShotEffects.add_muzzle_layers(flash, Color("#ffbc7a"), 0.2)
	var report := {}
	for pattern: String in ["idle", "rapid", "clustered"]:
		var samples: Array[int] = []
		for _i in 29:
			await process_frame
		for index in SAMPLES:
			if pattern != "idle" and index % 4 == 0:
				if effects.has_method(&"prepare_shot_profile"):
					effects.call(&"prepare_shot_profile", flash)
				var pellets := 8 if pattern == "clustered" else 1
				for p in pellets:
					var point := Vector3(-0.35 + 0.015 * p, 0.15, -4.25)
					effects.show_tracer(flash.global_position, point, Color("#ffbc7a"))
					effects.show_impact(point, Vector3.BACK, false, Color("#ffbc7a"))
				effects.flash_muzzle(flash)
			await RenderingServer.frame_post_draw
			var v := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			samples.append(v)
			await process_frame
		report[pattern] = {"draw_mean": snappedf(float(samples.reduce(func(a, b): return a + b, 0)) / samples.size(), 0.01),
			"draw_max": samples.max(), "samples": samples}
	print("FX_DRAW_COUNTS ", JSON.stringify(report))
	quit()
