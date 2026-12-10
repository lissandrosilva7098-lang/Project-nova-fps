extends SceneTree
## Preview 457: mesma cena da 456, mas com o ceu padrao de dia
## decidido pelo Lissandro: DaySky HDRI (nuvem real do panorama),
## SEM nuvens esfera/cumulus 3D por cima. As 455/456 forcavam o ceu
## anime p/ testar as cumulus — por isso "voltaram ao normal".
## Uso: godot --path . --resolution 1920x1080 --script tools/preview_457.gd

func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var g: Node = load("res://scripts/main.gd").new()
	# DaySky HDRI: ceu padrao de dia (ambientCG CC0, importado pelo Lissandro)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/skies_hdri/DaySkyHDRI054A_4K_HDR.exr") as Texture2D
	sky.sky_material = pano
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_exposure = 1.05
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.94 # cinematografico contido
	e.adjustment_contrast = 1.06
	e.fog_enabled = true
	e.fog_light_color = Color(0.80, 0.84, 0.92)
	e.fog_density = 0.0012
	e.fog_sky_affect = 0.35
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -30, 0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.3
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
	# picos irregulares mais perto que na 455 (leitura da silhueta)
	g._irregular_peak(world, Vector3(-52, 0, 92), 26.0, 34.0, 7)
	g._irregular_peak(world, Vector3(-8, 0, 108), 32.0, 44.0, 12)
	g._irregular_peak(world, Vector3(42, 0, 96), 28.0, 38.0, 19)
	g._irregular_peak(world, Vector3(88, 0, 84), 22.0, 30.0, 4)
	# rochas facetadas em primeiro plano/meio
	var r := RandomNumberGenerator.new()
	r.seed = 457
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
	# sem cumulus 3D: com DaySky ativo elas ficam ocultas no jogo
	var cam := Camera3D.new()
	cam.position = Vector3(0, 6.0, -12)
	cam.fov = 58.0
	world.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 24, 130), Vector3.UP)
	cam.current = true
	for i in 20:
		await process_frame
	var img := root.get_texture().get_image()
	var out := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/457-daysky-ceu-padrao-dia.png"
	var err := img.save_png(out)
	print("PREVIEW 457 err=", err, " ", img.get_width(), "x", img.get_height(), " -> ", out)
	quit(0 if err == OK else 1)
