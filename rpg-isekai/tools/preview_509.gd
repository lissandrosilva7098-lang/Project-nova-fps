extends SceneTree
## Preview 502 floresta segura + portoes portoes palacio/muralhas refino recantos descanso anel clusters layout anel quintais/jardins de bolso segunda muralha + anel casas/instalacoes entráveis dimensoes ruas ponta a ponta + nuvens + ceu azul vibrante: DaySky azul vivo/ciano + praca cerimonial (sem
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
	sun.directional_shadow_max_distance = 200.0
	world.add_child(sun)
	# base completa: chao de grama 4K ate o horizonte
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1700, 1700)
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
	# floresta segura real vem de _build_imperial_capital (502)
# personagem 1,8 m como referencia de escala na avenida
	g._prop_local(world, "res://assets/models/kaykit/Knight.glb", Vector3(2.0, 0, 392.0), 1.8, PI)
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 900.0
	world.add_child(cam)
	cam.current = true
	sky.sky_material = pano
	# 508: camera baixa (9 m, acima de rochas/grama) em CADA bioma, olhando p/
	# dentro do setor (arvores grandes 507 + densidade 506 no nivel
	# do jogador). Rotulos ocultos so p/ nao poluir a foto.
	var stack: Array = [world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if (n is Label3D or n is GPUParticles3D or n is CPUParticles3D) and (n as Node3D).visible:
			(n as Node3D).visible = false
		for c in n.get_children():
			stack.append(c)
	var spots: Array = [
		[-PI / 2.0, "tundra-aurora"],
		[-PI / 6.0, "selva-esmeralda"],
		[PI / 6.0, "pantano-negro"],
		[PI / 2.0, "floresta-ancestral"],
		[PI * 5.0 / 6.0, "cinza-e-brasa"],
		[-PI * 5.0 / 6.0, "deserto-sal-e-pedra"],
	]
	var base := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/"
	var err := OK
	for s in spots:
		var a := float(s[0])
		var dir := Vector3(cos(a), 0, sin(a))
		var tang := Vector3(-sin(a), 0, cos(a))
		# cima baixa: 115 m de altura, obliqua p/ dentro do setor
		cam.fov = 55.0
		cam.look_at_from_position(dir * 492.0 + Vector3(0, 118.0, 0), dir * 372.0, Vector3.UP)
		for i in 3:
			await process_frame
		var img := root.get_texture().get_image()
		var out := base + "509-cima-" + String(s[1]) + ".png"
		err = img.save_png(out)
		print("PREVIEW 509 cima err=", err, " ", img.get_width(), "x", img.get_height(), " -> ", out)
	quit(0 if err == OK else 1)
