extends SceneTree
## Exige renderizador gráfico. Execute com -- <pasta_de_prova> e janela 1600×900.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0, 1.25, 4)
	camera.make_current()
	var bg := WorldEnvironment.new()
	bg.environment = Environment.new()
	bg.environment.background_mode = Environment.BG_COLOR
	bg.environment.background_color = Color("#213443")
	root.add_child(bg)
	var field := Node3D.new()
	root.add_child(field)
	for i in 17:
		var subject := MeshInstance3D.new()
		var shard := BoxMesh.new()
		shard.size = Vector3(0.04 + i * 0.009, 2.2, 0.11)
		subject.mesh = shard
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color("#bcdbf2") if i % 2 == 0 else Color("#c7a15b")
		subject.material_override = ink
		subject.position = Vector3((float(i) - 8.0) * 0.20, 1.23, -0.14)
		subject.rotation_degrees.z = 26
		field.add_child(subject)
	var face := Label.new()
	face.text = "NOVA · HUD NATIVO"
	face.position = Vector2(32, 20)
	face.add_theme_font_size_override(&"font_size", 27)
	root.add_child(face)
	var settings := root.get_node("GameSettings")
	settings.set_value(&"graphics/render_scale", 0.65)
	settings.set_value(&"graphics/upscaler", "bilinear")
	await _frames(5)
	var bilinear := root.get_texture().get_image()
	bilinear.save_png(out.path_join("bilinear.png"))
	settings.set_value(&"graphics/upscaler", "sgsr1")
	await _frames(8)
	var gsr := root.get_texture().get_image()
	gsr.save_png(out.path_join("gsr.png"))
	var target := root.find_child("GSRSource",true,false) as SubViewport
	var ratio_x := float(target.size.x) / root.size.x if target != null else 0.0
	var diff := bilinear.get_data() != gsr.get_data()
	print("NOVA GSR ativo=",root.disable_3d," camera_original=",root.get_camera_3d() == camera,
		" saída=",gsr.get_size()," fonte=",target.size if target != null else Vector2i.ZERO," pixels_diferentes=",diff)
	var valid := root.disable_3d and root.get_camera_3d() == camera and is_equal_approx(ratio_x,0.65) and diff
	camera.position.x += 0.22
	await _frames(5)
	valid = valid and root.get_texture().get_image().get_data() != gsr.get_data()
	settings.set_value(&"graphics/render_scale",1.0)
	await _frames(4)
	valid = valid and not root.disable_3d and root.get_camera_3d() == camera
	print("NOVA GSR escala nativa restaurada=",not root.disable_3d," prova=",valid)
	quit(0 if valid else 2)

func _frames(n: int) -> void:
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw
