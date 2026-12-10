extends SceneTree
## Preview 463: interior da Guilda da capital mais rico (mobilia real
## KayKit Dungeon/Fantasy Props CC0, vida sentada, estandartes/tochas),
## base completa do salao (chao/paredes/vigas/tapete/lareira/balcao).
## Usa helpers REAIS _build_guild_interior() + _capital_interior_rich().
## Ceu DaySky HDRI (padrao de dia) no ambiente; interior fechado quente.
## Uso: godot --path . --resolution 1920x1080 --script tools/preview_463.gd

func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var g: Node = load("res://scripts/main.gd").new()
	g.rng.seed = 20261209
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/skies_hdri/DaySkyHDRI054A_4K_HDR.exr") as Texture2D
	sky.sky_material = pano
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 0.55
	e.tonemap_exposure = 1.05
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.94
	e.adjustment_contrast = 1.06
	env.environment = e
	world.add_child(env)
	# salao real da guilda + enriquecimento 463, recentrados na origem
	g._build_guild_interior()
	g._capital_interior_rich()
	var center: Vector3 = g._wpos(Vector3(0, -60.0, -97))
	for c in g.get_children():
		g.remove_child(c)
		world.add_child(c)
		if c is Node3D:
			(c as Node3D).position -= center
	# apresentacao limpa: sem rotulos/baloes gigantes na camera
	var stack: Array = [world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label3D:
			(n as Label3D).visible = false
		for c in n.get_children():
			stack.append(c)
	# personagem 1,8 m como referencia de escala no salao
	g._prop_local(world, "res://assets/models/kaykit/Knight.glb", Vector3(2.6, 0, 3.6), 1.8, PI)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 200.0
	world.add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0, 4.3, 7.0), Vector3(0, 1.4, -5.0), Vector3.UP)
	for i in 10:
		await process_frame
	var img := root.get_texture().get_image()
	var out := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/463-interior-guilda-capital-rico.png"
	var err := img.save_png(out)
	print("PREVIEW 463 err=", err, " ", img.get_width(), "x", img.get_height(), " -> ", out)
	quit(0 if err == OK else 1)
