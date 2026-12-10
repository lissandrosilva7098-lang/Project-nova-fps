extends SceneTree
## Preview 454: auditoria mundial fora da capital — construcoes/props
## procedurais grandes e modelos Kenney/KayKit Dungeon chapados agora com
## detalhe 4K triplanar (model_detail.gdshader), como no jogo.
## Uso: godot --path . --resolution 1920x1080 --script tools/preview_454.gd

func _detail(color: Color, atlas: Texture2D = null) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/buildings/model_detail.gdshader")
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("use_atlas", 1.0 if atlas != null else 0.0)
	if atlas != null:
		m.set_shader_parameter("atlas_tex", atlas)
	m.set_shader_parameter("bricks_tex", load("res://assets/textures_hires/bricks097_diff_4k.jpg"))
	m.set_shader_parameter("planks_tex", load("res://assets/textures_hires/planks037a_diff_4k.jpg"))
	m.set_shader_parameter("stone_tex", load("res://assets/textures_hires/rock058_diff_4k.jpg"))
	m.set_shader_parameter("grass_tex", load("res://assets/textures_hires/grass004_diff_4k.jpg"))
	return m

func _box(parent: Node, pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _detail(color)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _cyl(parent: Node, pos: Vector3, r_top: float, r_bot: float, h: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = 24
	mesh.material = _detail(color)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi

func _aabb(n: Node, xf: Transform3D) -> AABB:
	var box := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		box = xf * (n as MeshInstance3D).get_aabb()
		first = false
	for c in n.get_children():
		var t := xf
		if c is Node3D:
			t = xf * (c as Node3D).transform
		var b := _aabb(c, t)
		if b.size != Vector3.ZERO:
			box = b if first else box.merge(b)
			first = false
	return box

func _place(world: Node3D, path: String, pos: Vector3, target_h: float, rot_y: float) -> void:
	var ps := load(path) as PackedScene
	if ps == null:
		printerr("sem modelo: ", path)
		return
	var inst := ps.instantiate() as Node3D
	world.add_child(inst)
	var stack: Array = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi := n as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var orig := mi.mesh.surface_get_material(si)
				if orig is StandardMaterial3D:
					var sm := orig as StandardMaterial3D
					mi.set_surface_override_material(si, _detail(sm.albedo_color, sm.albedo_texture))
		for c in n.get_children():
			stack.append(c)
	var box := _aabb(inst, Transform3D.IDENTITY)
	var s := target_h / maxf(box.size.y, 0.001)
	inst.scale = Vector3.ONE * s
	inst.rotation.y = rot_y
	inst.position = pos + Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)

func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/skies_hdri/DaySkyHDRI054A_4K_HDR.exr") as Texture2D
	sky.sky_material = pano
	e.sky = sky
	e.sky_rotation = Vector3(0, deg_to_rad(35.0), 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 1.35
	e.background_energy_multiplier = 1.45
	e.tonemap_exposure = 1.1
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.94
	e.adjustment_contrast = 1.06
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -50, 0)
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	world.add_child(sun)
	# solo grama 4K + praca de pedra
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.74, 0.44)
	gm.albedo_texture = load("res://assets/textures_hires/grass004_diff_4k.jpg")
	gm.uv1_scale = Vector3(36, 36, 1)
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plane.material = gm
	ground.mesh = plane
	world.add_child(ground)
	_box(world, Vector3(0, 0.08, 9), Vector3(34, 0.16, 22), Color(0.58, 0.57, 0.55))
	# casa procedural da vila: parede clara (tijolo), vigas (tabuas), telhado
	_box(world, Vector3(-9, 2.2, 16), Vector3(9, 4.4, 7), Color(0.88, 0.82, 0.72))
	_box(world, Vector3(-9, 5.4, 14.2), Vector3(10, 0.35, 5.2), Color(0.62, 0.30, 0.20), Vector3(-0.62, 0, 0))
	_box(world, Vector3(-9, 5.4, 17.8), Vector3(10, 0.35, 5.2), Color(0.62, 0.30, 0.20), Vector3(0.62, 0, 0))
	for dx in [-4.2, 0.0, 4.2]:
		_box(world, Vector3(-9 + dx, 2.2, 12.4), Vector3(0.45, 4.4, 0.3), Color(0.42, 0.30, 0.18))
	_box(world, Vector3(-9, 1.5, 12.35), Vector3(1.4, 3.0, 0.25), Color(0.38, 0.26, 0.15))
	# torre de pedra procedural + telhado conico
	_cyl(world, Vector3(10, 4.5, 17), 2.4, 3.0, 9.0, Color(0.62, 0.64, 0.68))
	_cyl(world, Vector3(10, 10.6, 17), 0.2, 3.4, 3.4, Color(0.36, 0.42, 0.66))
	# muralha baixa + ponte de madeira
	_box(world, Vector3(2, 1.4, 20), Vector3(12, 2.8, 1.2), Color(0.70, 0.68, 0.64))
	for i in 7:
		_box(world, Vector3(-3.5 + float(i) * 1.7, 0.45, 2.0), Vector3(1.5, 0.25, 4.2), Color(0.52, 0.38, 0.24))
	# modelos chapados texturizados: mercado/carroca/portao/tenda/cerca
	_place(world, "res://assets/models/kenney_fantasy/stall-red.glb", Vector3(-6.5, 0, 6), 3.4, 0.5)
	_place(world, "res://assets/models/kenney_fantasy/cart.glb", Vector3(5.5, 0, 5), 2.6, -0.7)
	_place(world, "res://assets/models/kenney_props/tent_detailedOpen.glb", Vector3(11, 0, 8), 3.2, -0.4)
	_place(world, "res://assets/models/kenney_props/fence_planksDouble.glb", Vector3(-12, 0, 7), 1.6, 0.3)
	_place(world, "res://assets/models/kaykit_dungeon/barrel_large.gltf.glb", Vector3(-3.2, 0, 9.5), 1.5, 0.4)
	_place(world, "res://assets/models/kaykit_dungeon/crates_stacked.gltf.glb", Vector3(2.8, 0, 9.8), 1.7, -0.3)
	_place(world, "res://assets/models/kaykit_dungeon/pillar_decorated.gltf.glb", Vector3(14.5, 0, 13), 5.5, 0.2)
	_place(world, "res://assets/models/kenney_castle/gate.glb", Vector3(0, 0, 27), 11.0, 1.57)
	_place(world, "res://assets/models/quaternius_nature/Pine_1.gltf", Vector3(-17, 0, 18), 13.0, 0.7)
	_place(world, "res://assets/models/quaternius_nature/CommonTree_1.gltf", Vector3(18, 0, 20), 11.0, 1.4)
	var cam := Camera3D.new()
	cam.position = Vector3(-3, 4.2, -9)
	world.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(1, 3.4, 17), Vector3.UP)
	cam.current = true
	for i in 16:
		await process_frame
	var img := root.get_texture().get_image()
	var out := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/454-auditoria-texturas-mundo.png"
	var err := img.save_png(out)
	print("PREVIEW 454 err=", err, " ", img.get_width(), "x", img.get_height(), " -> ", out)
	quit(0 if err == OK else 1)
