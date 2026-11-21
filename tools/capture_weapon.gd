extends SceneTree
## Capturas REAIS de um modelo de arma renderizado pelo Godot (não são renders do Blender).
##
## Uso (precisa de renderizador de verdade, não --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
##       --resolution 1280x720 --script res://tools/capture_weapon.gd -- <pasta_saida> [cena_da_arma] [prefixo]
##
## Enquadramentos fixos (lateral, 3/4, 1ª pessoa aproximada e comparação com a
## Pulso Zéfiro), com luz de estúdio neutra e céu procedural, para comparar versões
## nas mesmas condições. A vista de 1ª pessoa usa o mesmo deslocamento do
## ViewSocket do perfil de 1ª pessoa (resources/definitions/camera_profiles/first_person.tres).

const DEFAULT_WEAPON := "res://weapons/models/nemesis_vortex_model.tscn"
const REFERENCE_WEAPON := "res://weapons/models/zephyr_pulse_model.tscn"
const FIRST_PERSON_PROFILE := "res://resources/definitions/camera_profiles/first_person.tres"
const SETTLE_FRAMES := 20


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://captures"
	var weapon_path: String = args[1] if args.size() > 1 else DEFAULT_WEAPON
	var prefix: String = args[2] if args.size() > 2 else "arma_"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var stage := Node3D.new()
	root.add_child(stage)
	_build_studio(stage)
	var camera := Camera3D.new()
	camera.fov = 65.0
	camera.near = 0.02
	stage.add_child(camera)
	camera.make_current()

	var weapon := (load(weapon_path) as PackedScene).instantiate() as Node3D
	stage.add_child(weapon)

	# 1) Lateral (lado direito da arma, câmera em +X olhando para -X).
	camera.fov = 30.0
	_place(camera, Vector3(1.9, 0.02, -0.08), Vector3(0.0, -0.01, -0.08))
	await _shot(out_dir, prefix + "lateral")
	# 2) 3/4 frontal-superior pela esquerda.
	_place(camera, Vector3(-1.05, 0.55, -1.35), Vector3(0.0, -0.02, -0.06))
	await _shot(out_dir, prefix + "tres_quartos")
	# 3) 3/4 traseiro pela direita (o que o jogador vê de cima do ombro).
	_place(camera, Vector3(1.1, 0.5, 1.0), Vector3(0.0, -0.02, -0.06))
	await _shot(out_dir, prefix + "tres_quartos_traseira")
	# 4) Primeira pessoa aproximada: arma no ViewSocket do perfil de 1ª pessoa.
	camera.fov = 65.0
	_place(camera, Vector3.ZERO, Vector3(0.0, 0.0, -10.0))
	var offset := Vector3(0.22, -0.2, -0.5)
	var profile := load(FIRST_PERSON_PROFILE)
	if profile != null and profile.get("view_socket_offset") != null:
		offset = profile.get("view_socket_offset")
	weapon.position = offset
	await _shot(out_dir, prefix + "primeira_pessoa")
	# 5) Comparação lado a lado com a arma de referência (mesma escala).
	weapon.position = Vector3(0.0, 0.0, 0.0)
	var reference := (load(REFERENCE_WEAPON) as PackedScene).instantiate() as Node3D
	reference.position = Vector3(0.0, -0.42, 0.0)
	stage.add_child(reference)
	camera.fov = 30.0
	_place(camera, Vector3(2.6, -0.2, -0.08), Vector3(0.0, -0.21, -0.08))
	await _shot(out_dir, prefix + "comparacao_zefiro")
	quit(0)


func _place(camera: Camera3D, from: Vector3, target: Vector3) -> void:
	camera.global_transform = Transform3D(Basis.IDENTITY, from).looking_at(target, Vector3.UP)


func _shot(out_dir: String, file_name: String) -> void:
	for _i in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(file_name + ".jpg")
	image.save_jpg(path, 0.9)
	print("CAPTURA ", path, " ", image.get_size())


func _build_studio(stage: Node3D) -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.09, 0.11, 0.18)
	sky_material.sky_horizon_color = Color(0.32, 0.34, 0.42)
	sky_material.ground_bottom_color = Color(0.05, 0.05, 0.07)
	sky_material.ground_horizon_color = Color(0.22, 0.22, 0.27)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.9
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	var world := WorldEnvironment.new()
	world.environment = environment
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.6
	key.rotation_degrees = Vector3(-38.0, 35.0, 0.0)
	stage.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.45
	fill.light_color = Color(0.7, 0.8, 1.0)
	fill.rotation_degrees = Vector3(-15.0, -140.0, 0.0)
	stage.add_child(fill)
