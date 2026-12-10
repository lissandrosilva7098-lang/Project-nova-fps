extends SceneTree
## Preview 501 portoes palacio/muralhas refino recantos descanso anel clusters layout anel quintais/jardins de bolso segunda muralha + anel casas/instalacoes entráveis dimensoes ruas ponta a ponta + nuvens + ceu azul vibrante: DaySky azul vivo/ciano + praca cerimonial (sem
## copiar design) com BASE COMPLETA: chao de grama 4K, jardins em
## laminas, arvores/cerejeiras, distrito, muralhas — nada de preview
## pelado. Ceu = DaySky HDRI (padrao de dia), sem nuvem de esfera.
## Usa o helper REAL _build_imperial_capital() de scripts/main.gd.
## Uso: godot --path . --resolution 1920x1080 --script tools/preview_485.gd

func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var g: Node = load("res://scripts/main.gd").new()
	# DaySky HDRI: ceu padrao de dia (ambientCG CC0)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pano := ShaderMaterial.new()
	pano.shader = load("res://assets/skies_hdri/daysky_vivid.gdshader")
	pano.set_shader_parameter("panorama", load("res://assets/skies_hdri/DaySkyHDRI054A_4K_HDR.exr") as Texture2D)
	pano.set_shader_parameter("energy_multiplier", 1.0)
	sky.sky_material = pano
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR # igual ao jogo (ACES escurecia p/ marinho)
	e.tonemap_exposure = 1.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.94
	e.adjustment_contrast = 1.06
	e.fog_enabled = true
	e.fog_light_color = Color(0.184, 0.553, 0.792) # #2f8dca referencia solida
	e.fog_density = 0.0003
	e.fog_sky_affect = 0.12
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 340.0
	world.add_child(sun)
	# base completa: chao de grama 4K ate o horizonte
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1400, 1400)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.72, 0.44)
	gm.albedo_texture = load("res://assets/textures_hires/grass004_diff_4k.jpg")
	gm.normal_enabled = true
	gm.normal_texture = load("res://assets/textures_hires/grass004_nor_gl_4k.jpg")
	gm.uv1_scale = Vector3(150, 150, 1)
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plane.material = gm
	ground.mesh = plane
	ground.position = Vector3(0, -0.03, 0)
	world.add_child(ground)
	# capital real do jogo (helper), recentrada na origem
	g._build_imperial_capital()
	for c in g.get_children():
		g.remove_child(c)
		world.add_child(c)
		if c is Node3D:
			(c as Node3D).position.z += 449.0
	# densidade fora da muralha: anel de arvores/pinheiros + jardins
	var r := RandomNumberGenerator.new()
	r.seed = 458
	for i in 42:
		var a := float(i) * TAU / 42.0 + r.randf_range(-0.05, 0.05)
		var rad := r.randf_range(136.0, 178.0)
		var pos := Vector3(cos(a) * rad, 0, sin(a) * rad)
		if absf(pos.x) < 20.0 and pos.z > 60.0:
			continue # estrada do portao sul livre
		var path := "res://assets/models/quaternius_nature/Pine_%d.gltf" % (1 + i % 5) if i % 2 == 0 else "res://assets/models/quaternius_nature/CommonTree_%d.gltf" % (1 + i % 5)
		g._prop_local(world, path, pos, r.randf_range(12.0, 19.0), r.randf_range(0.0, TAU))
	# personagem 1,8 m como referencia de escala na avenida
	g._prop_local(world, "res://assets/models/kaykit/Knight.glb", Vector3(5.0, 0, 142.0), 1.8, PI)
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 900.0
	world.add_child(cam)
	cam.current = true
	# 501 portao externo sul visto de fora: entrada da capital
	cam.look_at_from_position(Vector3(30, 15.0, 176), Vector3(0, 13, 118), Vector3.UP)
	sky.sky_material = pano
	for i in 10:
		await process_frame
	var img := root.get_texture().get_image()
	var out := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/501-capital-portao-externo-sul.png"
	var err := img.save_png(out)
	print("PREVIEW 501 err=", err, " ", img.get_width(), "x", img.get_height(), " -> ", out)
	# 501 portao do palacio imperial pela avenida norte
	cam.look_at_from_position(Vector3(31, 19.0, 4), Vector3(0, 12, -58), Vector3.UP)
	for i in 10:
		await process_frame
	var img2 := root.get_texture().get_image()
	var out2 := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/501-capital-portao-palacio-imperial.png"
	var err2 := img2.save_png(out2)
	print("PREVIEW 501b err=", err2, " ", img2.get_width(), "x", img2.get_height(), " -> ", out2)
	quit(0 if err == OK and err2 == OK else 1)
