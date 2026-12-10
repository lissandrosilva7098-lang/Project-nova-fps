extends SceneTree
## Preview 455: cumulus em torre (shader v2 c/ deslocamento/erosao) +
## picos/rochas irregulares facetados texturizados, usando os helpers
## REAIS de scripts/main.gd (instancia fora da arvore, sem build do
## mundo — captura in-world estoura a RAM neste ambiente).
## Uso: godot --path . --resolution 1920x1080 --script tools/preview_455.gd

func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var g: Node = load("res://scripts/main.gd").new()
	# ceu anime fim de tarde: base malva/azulada, topo creme-rosado
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://assets/skies_anime/anime_sky.gdshader")
	sky_mat.set_shader_parameter("day_factor", 0.88)
	sky_mat.set_shader_parameter("sunset_factor", 0.22)
	sky_mat.set_shader_parameter("night_factor", 0.0)
	sky_mat.set_shader_parameter("cloud_cover", 0.42)
	sky.sky_material = sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.85
	e.tonemap_exposure = 1.05
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.94 # cinematografico contido
	e.adjustment_contrast = 1.06
	e.fog_enabled = true
	e.fog_light_color = Color(0.82, 0.72, 0.78)
	e.fog_density = 0.0016
	e.fog_sky_affect = 0.35
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 148, 0)
	sun.light_color = Color(1.0, 0.80, 0.62)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	world.add_child(sun)
	# solo grama 4K
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 320)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.58, 0.72, 0.46)
	gm.albedo_texture = load("res://assets/textures_hires/grass004_diff_4k.jpg")
	gm.normal_enabled = true
	gm.normal_texture = load("res://assets/textures_hires/grass004_nor_gl_4k.jpg")
	gm.uv1_scale = Vector3(48, 48, 1)
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plane.material = gm
	ground.mesh = plane
	ground.position = Vector3(0, 0, 60)
	world.add_child(ground)
	# picos irregulares ao fundo (helper real, pedra 4K + neve 4K)
	g._irregular_peak(world, Vector3(-72, 0, 150), 34.0, 42.0, 7)
	g._irregular_peak(world, Vector3(-18, 0, 168), 42.0, 54.0, 12)
	g._irregular_peak(world, Vector3(46, 0, 156), 36.0, 46.0, 19)
	g._irregular_peak(world, Vector3(96, 0, 142), 28.0, 36.0, 4)
	g._irregular_peak(world, Vector3(-44, 0, 128), 24.0, 26.0, 23)
	g._irregular_peak(world, Vector3(18, 0, 132), 26.0, 30.0, 29)
	g._irregular_peak(world, Vector3(72, 0, 124), 22.0, 24.0, 31)
	# rochas facetadas em primeiro plano/meio
	var r := RandomNumberGenerator.new()
	r.seed = 455
	for spec in [[Vector3(-13, 0.7, 16), 2.6], [Vector3(-9.5, 0.45, 19), 1.5], [Vector3(14, 0.8, 22), 3.0], [Vector3(19, 0.5, 27), 1.8], [Vector3(3, 0.4, 34), 1.6], [Vector3(-22, 0.6, 38), 2.2]]:
		g._irregular_rock(world, spec[0], float(spec[1]), Vector3(1.15, 0.78, 1.0), r.randi_range(1, 90))
	# pinheiros reais p/ escala (Quaternius CC0 ja creditado)
	for spec in [[Vector3(-26, 0, 30), 15.0], [Vector3(27, 0, 36), 17.0], [Vector3(-34, 0, 52), 19.0], [Vector3(36, 0, 58), 20.0]]:
		var ps := load("res://assets/models/quaternius_nature/Pine_1.gltf") as PackedScene
		if ps != null:
			var inst := ps.instantiate() as Node3D
			inst.position = spec[0]
			inst.scale = Vector3.ONE * (float(spec[1]) / 10.0)
			inst.rotation.y = r.randf_range(0.0, TAU)
			world.add_child(inst)
	# cumulus em torre (helper real): grandes, base plana, coroa no centro
	var lit := Color(1.03, 0.97, 0.92, 0.98)
	var shadow := Color(0.60, 0.64, 0.84, 0.98)
	g._cumulus_cluster(world, Vector3(-58, 66, 185), 0.78, lit, shadow, r, 10)
	g._cumulus_cluster(world, Vector3(30, 80, 210), 0.92, lit, shadow, r, 11)
	g._cumulus_cluster(world, Vector3(-8, 100, 245), 0.72, lit, shadow, r, 9)
	g._cumulus_cluster(world, Vector3(96, 60, 170), 0.62, lit, shadow, r, 8)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 7.5, -14)
	cam.fov = 58.0
	world.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 30, 170), Vector3.UP)
	cam.current = true
	for i in 20:
		await process_frame
	var img := root.get_texture().get_image()
	var out := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/455-cumulus-torres-props-irregulares.png"
	var err := img.save_png(out)
	print("PREVIEW 455 err=", err, " ", img.get_width(), "x", img.get_height(), " -> ", out)
	quit(0 if err == OK else 1)
