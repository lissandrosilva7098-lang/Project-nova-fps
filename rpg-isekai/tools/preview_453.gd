extends SceneTree
## Preview comparavel a referencia (base de qualidade, sem copiar design):
## grama em laminas com gradiente, cumulus rosadas volumosas, luz dourada
## de fim de tarde, relevo suave, lagoa refletindo, densidade.
## Composicao isolada (captura in-world estoura a RAM deste ambiente).
## Uso: godot --path . --resolution 1920x1080 --script tools/preview_odyron.gd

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
	if path.contains("kaykit_medieval"):
		var bm := ShaderMaterial.new()
		bm.shader = load("res://assets/buildings/kaykit_detail.gdshader")
		bm.set_shader_parameter("atlas_tex", load("res://assets/models/kaykit_medieval/hexagons_medieval.png"))
		bm.set_shader_parameter("bricks_tex", load("res://assets/textures_hires/bricks097_diff_4k.jpg"))
		bm.set_shader_parameter("roof_tex", load("res://assets/textures_hires/roofingtiles013a_diff_4k.jpg"))
		bm.set_shader_parameter("planks_tex", load("res://assets/textures_hires/planks037a_diff_4k.jpg"))
		bm.set_shader_parameter("stone_tex", load("res://assets/textures_hires/rock058_diff_4k.jpg"))
		var st2: Array = [inst]
		while not st2.is_empty():
			var nn: Node = st2.pop_back()
			if nn is MeshInstance3D and (nn as MeshInstance3D).mesh != null:
				for si2 in (nn as MeshInstance3D).mesh.get_surface_count():
					(nn as MeshInstance3D).set_surface_override_material(si2, bm)
			for cc in nn.get_children():
				st2.append(cc)
	var stack: Array = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi := n as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(si)
				if m is StandardMaterial3D and (m as StandardMaterial3D).resource_name.contains("Leaves"):
					var dup := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.detail_enabled = true
					dup.albedo_color = dup.albedo_color * Color(1.55, 1.55, 1.55)
					dup.detail_albedo = load("res://assets/textures_hires/leafy_grass_diff_4k.jpg") as Texture2D
					dup.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
					dup.uv2_scale = Vector3(3, 3, 3)
					dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					dup.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					mi.set_surface_override_material(si, dup)
		for c in n.get_children():
			stack.append(c)
	var box := _aabb(inst, Transform3D.IDENTITY)
	var s := target_h / maxf(box.size.y, 0.001)
	inst.scale = Vector3.ONE * s
	inst.rotation.y = rot_y
	inst.position = pos + Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)

func _box(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	m.material = mat
	mi.mesh = m
	mi.position = pos
	parent.add_child(mi)
	return mi

func _tex_mat(path: String, tint: Color, uv: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(path) as Texture2D
	m.uv1_scale = Vector3(uv, uv, 1)
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	# ceu anime do jogo em modo por do sol (cumulus rosadas no shader)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	# HDRI diurno real DaySkyHDRI054A 4K (ambientCG CC0, importado pelo Lissandro)
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/skies_hdri/DaySkyHDRI054A_4K_HDR.exr") as Texture2D
	pano.energy_multiplier = 1.0
	sky.sky_material = pano
	e.sky_rotation = Vector3(0, deg_to_rad(35.0), 0)
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 1.15
	e.background_energy_multiplier = 1.25
	e.tonemap_exposure = 1.12
	e.fog_enabled = true
	e.fog_light_color = Color(0.78, 0.84, 0.92)
	e.fog_density = 0.0009
	e.fog_sky_affect = 0.25
	e.glow_enabled = true
	e.glow_intensity = 0.25
	e.glow_strength = 0.9
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.94
	e.adjustment_contrast = 1.06
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, -58, 0)
	sun.light_color = Color(1.0, 0.74, 0.50)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	world.add_child(sun)
	# solo com textura de grama 4K (ambientCG CC0 ja integrada)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(340, 340)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.74, 0.44)
	gm.albedo_texture = load("res://assets/textures_hires/grass004_diff_4k.jpg")
	gm.uv1_scale = Vector3(42, 42, 1)
	gm.roughness = 1.0
	plane.material = gm
	ground.mesh = plane
	world.add_child(ground)
	var r := RandomNumberGenerator.new()
	r.seed = 20261210
	# relevo suave: colinas achatadas ao fundo/laterais
	for spec in [[Vector3(-52, -3.4, 42), 32.0], [Vector3(50, -4.0, 48), 36.0], [Vector3(-34, -2.8, 86), 28.0], [Vector3(40, -3.0, 92), 30.0], [Vector3(0, -5.0, 128), 48.0], [Vector3(-70, -3.2, 2), 28.0], [Vector3(68, -3.6, 6), 30.0]]:
		var hill := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = float(spec[1])
		sph.height = float(spec[1]) * 2.0
		sph.radial_segments = 36
		sph.rings = 18
		sph.material = gm
		hill.mesh = sph
		hill.position = spec[0]
		hill.scale = Vector3(1.25, 0.24, 1.0)
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(hill)
	# caminho de terra curvo
	for i in 16:
		var t := float(i) / 15.0
		var seg := _box(world, Vector3(sin(t * 2.4) * 7.0, 0.14, lerpf(-20.0, 52.0, t)), Vector3(4.4, 0.1, 5.6), Color(0.62, 0.50, 0.34))
		seg.rotation.y = cos(t * 2.4) * 0.35
	# lagoa refletindo (shader de agua do jogo)
	var pond := MeshInstance3D.new()
	var pond_mesh := CylinderMesh.new()
	pond_mesh.top_radius = 9.0
	pond_mesh.bottom_radius = 9.0
	pond_mesh.height = 0.22
	pond_mesh.radial_segments = 36
	var water := ShaderMaterial.new()
	water.shader = load("res://assets/water_anime/anime_water.gdshader")
	pond_mesh.material = water
	pond.mesh = pond_mesh
	pond.position = Vector3(20, 0.12, 20)
	pond.scale = Vector3(1.35, 1.0, 0.8)
	world.add_child(pond)
	# grama em laminas: cruz de quads, gradiente raiz->ponta + vento
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	for rot in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
		var d := Vector3(cos(rot), 0, sin(rot)) * 0.62
		var quad := [Vector3(-d.x, 0, -d.z), Vector3(d.x, 0, d.z), Vector3(d.x, 0.95, d.z), Vector3(-d.x, 0, -d.z), Vector3(d.x, 0.95, d.z), Vector3(-d.x, 0.95, -d.z)]
		var quv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in 6:
			verts.append(quad[i])
			uvs.append(quv[i])
			normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	var gmesh := ArrayMesh.new()
	gmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_disabled, diffuse_lambert;\nuniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;\nuniform vec3 root_color = vec3(0.16, 0.34, 0.14);\nuniform vec3 tip_color = vec3(0.44, 0.70, 0.30);\nvarying float hgt;\nvarying float hue_v;\nvoid vertex() { hgt = 1.0 - UV.y; hue_v = fract(float(INSTANCE_ID) * 0.61803); vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float gust = sin(wp.x * 0.16 + wp.z * 0.11 - TIME * 1.9) * 0.5 + 0.5; float sway = (sin(TIME * 1.7 + float(INSTANCE_ID) * 1.37) * 0.05 + gust * 0.13) * hgt * hgt; VERTEX.x += sway; VERTEX.z += sway * 0.55; }\nvoid fragment() { vec4 c = texture(albedo_tex, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5; vec3 grad = mix(root_color, tip_color, pow(hgt, 1.35)); grad *= 0.88 + hue_v * 0.28; grad = mix(grad, grad * vec3(1.12, 1.02, 0.62), hue_v * 0.35); ALBEDO = c.rgb * grad * 1.18; ROUGHNESS = 0.95; }"
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("albedo_tex", load("res://addons/simplegrasstextured/textures/grassbushcc008.png"))
	gmesh.surface_set_material(0, sm)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = gmesh
	mm.instance_count = 7000
	for k in 7000:
		var pp := Vector3(r.randf_range(-38.0, 38.0), 0, r.randf_range(-16.0, 44.0))
		if absf(pp.x) < 6.5:
			pp.x += 9.0 if pp.x >= 0.0 else -9.0
		var sc := r.randf_range(0.9, 1.6)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, r.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc), pp))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-44, 0, -20), Vector3(88, 3, 70))
	world.add_child(mmi)
	# pinheiros + densidade (arbustos/flores/rochas)
	var pines := [[Vector3(-15, 0, 10), 16.0], [Vector3(14, 0, 8), 18.0], [Vector3(-25, 0, 24), 13.0], [Vector3(24, 0, 26), 14.0], [Vector3(-10, 0, 36), 12.0], [Vector3(11, 0, 40), 11.0], [Vector3(-32, 0, 44), 15.0], [Vector3(30, 0, 48), 13.0]]
	for i in pines.size():
		_place(world, "res://assets/models/quaternius_nature/Pine_%d.gltf" % (1 + i % 5), pines[i][0], float(pines[i][1]), float(i) * 0.9)
	for i in 40:
		var dp := Vector3(r.randf_range(-36.0, 36.0), 0, r.randf_range(-8.0, 44.0))
		match i % 3:
			0: _place(world, "res://assets/models/quaternius_nature/Bush_Common_Flowers.gltf", dp, r.randf_range(1.1, 1.9), r.randf_range(0.0, TAU))
			1: _place(world, "res://assets/models/quaternius_nature/Flower_3_Group.gltf", dp, r.randf_range(0.7, 1.2), r.randf_range(0.0, TAU))
			_: _place(world, "res://assets/models/quaternius_nature/Rock_Medium_1.gltf", dp, r.randf_range(0.8, 1.8), r.randf_range(0.0, TAU))
	# cerca de madeira
	for i in 12:
		var fx := -30.0 + float(i) * 2.6
		_box(world, Vector3(fx, 0.55, 4.0 + sin(float(i) * 0.5) * 1.2), Vector3(0.22, 1.1, 0.22), Color(0.48, 0.36, 0.24))
		var rail := _box(world, Vector3(fx + 1.3, 0.82, 4.0 + sin((float(i) + 0.5) * 0.5) * 1.2), Vector3(2.7, 0.16, 0.14), Color(0.55, 0.42, 0.28))
		rail.rotation.y = sin(float(i) * 0.5) * 0.1
	# cranio de dragao gigante ao fundo (modelo ja integrado/creditado)
	_place(world, "res://assets/models/sketchfab/red_dragon_bust.glb", Vector3(40, -1.0, 66), 20.0, -0.9)
	# moinho ao fundo
	var mill := Node3D.new()
	mill.position = Vector3(-30, 0, 66)
	world.add_child(mill)
	var tower := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.6
	cyl.bottom_radius = 3.4
	cyl.height = 14.0
	cyl.radial_segments = 24
	cyl.material = _tex_mat("res://assets/textures_hires/bricks097_diff_4k.jpg", Color(0.92, 0.87, 0.80), 3.0)
	tower.mesh = cyl
	tower.position = Vector3(0, 7, 0)
	mill.add_child(tower)
	var roof := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 3.2
	cone.height = 3.4
	cone.radial_segments = 28
	cone.material = _tex_mat("res://assets/textures_hires/roofingtiles013a_diff_4k.jpg", Color(0.58, 0.64, 0.90), 3.0)
	roof.mesh = cone
	roof.position = Vector3(0, 15.5, 0)
	mill.add_child(roof)
	var hub := _box(mill, Vector3(0, 12.9, -3.6), Vector3(0.8, 0.8, 0.8), Color(0.45, 0.32, 0.18))
	(hub.mesh as BoxMesh).material = _tex_mat("res://assets/textures_hires/planks037a_diff_4k.jpg", Color(0.72, 0.58, 0.44), 1.5)
	for k in 4:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, 12.9, -3.6)
		pivot.rotation.z = float(k) * PI / 2.0 + 0.4
		mill.add_child(pivot)
		var spar := _box(pivot, Vector3(0, 3.8, 0), Vector3(0.32, 7.6, 0.22), Color(0.5, 0.36, 0.22))
		(spar.mesh as BoxMesh).material = _tex_mat("res://assets/textures_hires/planks037a_diff_4k.jpg", Color(0.78, 0.64, 0.50), 1.5)
		var sail := _box(pivot, Vector3(1.35, 4.7, 0.06), Vector3(2.2, 5.2, 0.07), Color(0.94, 0.89, 0.78))
		(sail.mesh as BoxMesh).material = _tex_mat("res://assets/textures_hires/planks037a_diff_4k.jpg", Color(1.65, 1.55, 1.38), 1.6)
		var rail := _box(pivot, Vector3(2.5, 4.7, 0), Vector3(0.24, 5.5, 0.2), Color(0.5, 0.36, 0.22))
		(rail.mesh as BoxMesh).material = _tex_mat("res://assets/textures_hires/planks037a_diff_4k.jpg", Color(0.78, 0.64, 0.50), 1.5)
		for j in 3:
			var bar := _box(pivot, Vector3(1.28, 2.6 + float(j) * 2.1, 0), Vector3(2.6, 0.22, 0.2), Color(0.5, 0.36, 0.22))
			(bar.mesh as BoxMesh).material = _tex_mat("res://assets/textures_hires/planks037a_diff_4k.jpg", Color(0.78, 0.64, 0.50), 1.5)
	# etapa3: castelo KayKit real + praca/fonte/lanternas
	_place(world, "res://assets/models/kaykit_medieval/building_castle_blue.gltf", Vector3(0, 0, 88), 36.0, PI)
	var plaza := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 16.0
	pm.bottom_radius = 16.0
	pm.height = 0.24
	pm.radial_segments = 48
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = load("res://assets/textures_hires/pavingstones153_diff_4k.jpg") as Texture2D
	pmat.uv1_scale = Vector3(6, 6, 1)
	pmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	pm.material = pmat
	plaza.mesh = pm
	plaza.position = Vector3(0, 0.12, 56)
	world.add_child(plaza)
	var basin := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 4.6
	bm.bottom_radius = 5.2
	bm.height = 1.6
	bm.radial_segments = 36
	bm.material = pmat
	basin.mesh = bm
	basin.position = Vector3(0, 0.8, 56)
	world.add_child(basin)
	var fw := MeshInstance3D.new()
	var fwm := CylinderMesh.new()
	fwm.top_radius = 4.1
	fwm.bottom_radius = 4.1
	fwm.height = 0.18
	fwm.radial_segments = 36
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://assets/water_anime/anime_water.gdshader")
	fwm.material = wmat
	fw.mesh = fwm
	fw.position = Vector3(0, 1.62, 56)
	world.add_child(fw)
	_box(world, Vector3(0, 2.8, 56), Vector3(0.8, 2.8, 0.8), Color(0.84, 0.82, 0.80))
	for k in 4:
		var la := float(k) * TAU / 4.0 + 0.4
		_place(world, "res://assets/models/kenney_fantasy/lantern.glb", Vector3(cos(la) * 12.0, 0, 56 + sin(la) * 12.0), 3.4, la)

	# etapa4 capital: avenida pavimentada, muralha/portao emoldurando,
	# distrito (mercado/igreja/casas), ruas ramificadas e fonte com jatos
	var av := _box(world, Vector3(0, 0.10, 30), Vector3(9.0, 0.2, 96.0), Color(0.84, 0.80, 0.74))
	var avm := StandardMaterial3D.new()
	avm.albedo_texture = load("res://assets/textures_hires/pavingstones153_diff_4k.jpg") as Texture2D
	avm.uv1_scale = Vector3(3, 14, 1)
	avm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	(av.mesh as BoxMesh).material = avm
	for spec in [[Vector3(-13, 0, 42), 0.6], [Vector3(13, 0, 42), -0.6], [Vector3(-15, 0, 68), 1.1], [Vector3(15, 0, 68), -1.1]]:
		var br := _box(world, spec[0] + Vector3(0, 0.08, 0), Vector3(4.4, 0.16, 24.0), Color(0.82, 0.78, 0.72))
		(br.mesh as BoxMesh).material = avm
		br.rotation.y = float(spec[1])
	_place(world, "res://assets/models/kaykit_medieval/building_market_green.gltf", Vector3(-24, 0, 52), 13.0, 1.57)
	_place(world, "res://assets/models/kaykit_medieval/building_church_blue.gltf", Vector3(24, 0, 54), 14.0, -1.57)
	_place(world, "res://assets/models/kaykit_medieval/building_home_A_red.gltf", Vector3(-25, 0, 30), 11.0, 1.57)
	_place(world, "res://assets/models/kaykit_medieval/building_home_B_blue.gltf", Vector3(25, 0, 30), 11.0, -1.57)
	_place(world, "res://assets/models/kaykit_medieval/building_barracks_yellow.gltf", Vector3(-26, 0, 74), 12.0, 1.57)
	_place(world, "res://assets/models/kaykit_medieval/building_home_B_blue.gltf", Vector3(26, 0, 74), 11.0, -1.57)
	# torres do portao sul em primeiro plano (moldura) + arco
	for gx in [-11.0, 11.0]:
		var gt := MeshInstance3D.new()
		var gc := CylinderMesh.new()
		gc.top_radius = 2.8
		gc.bottom_radius = 3.5
		gc.height = 14.0
		gc.radial_segments = 20
		var gtm := StandardMaterial3D.new()
		gtm.albedo_texture = load("res://assets/textures_hires/bricks097_diff_4k.jpg") as Texture2D
		gtm.uv1_scale = Vector3(3, 3, 1)
		gtm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		gc.material = gtm
		gt.mesh = gc
		gt.position = Vector3(gx, 7, -2)
		world.add_child(gt)
		var gr := MeshInstance3D.new()
		var grc := CylinderMesh.new()
		grc.top_radius = 0.2
		grc.bottom_radius = 3.9
		grc.height = 4.6
		grc.radial_segments = 20
		grc.radial_segments = 28
		grc.material = _tex_mat("res://assets/textures_hires/roofingtiles013a_diff_4k.jpg", Color(0.58, 0.64, 0.90), 3.0)
		gr.mesh = grc
		gr.position = Vector3(gx, 16.2, -2)
		world.add_child(gr)
		_place(world, "res://assets/models/kenney_castle/flag-banner-long.glb", Vector3(gx * 0.55, 8.5, -3.5), 6.0, 0.0)
	var arch := _box(world, Vector3(0, 13.4, -2), Vector3(25.0, 3.0, 3.0), Color(0.86, 0.82, 0.76))
	(arch.mesh as BoxMesh).material = avm
	# muralha lateral recuando
	for side in [-1.0, 1.0]:
		for i in 5:
			var seg := _box(world, Vector3(side * (15.0 + float(i) * 3.2), 3.5, 6.0 + float(i) * 13.0), Vector3(2.2, 7.0, 13.5), Color(0.86, 0.82, 0.76))
			(seg.mesh as BoxMesh).material = avm
	# fonte: coluna alta, bacia superior e jatos
	_box(world, Vector3(0, 4.6, 56), Vector3(4.4, 0.55, 4.4), Color(0.84, 0.82, 0.80))
	var orb := MeshInstance3D.new()
	var osph := SphereMesh.new()
	osph.radius = 0.62
	osph.height = 1.24
	var om := StandardMaterial3D.new()
	om.albedo_color = Color(0.72, 0.86, 1.0)
	om.emission_enabled = true
	om.emission = Color(0.72, 0.86, 1.0)
	om.emission_energy_multiplier = 0.6
	osph.material = om
	orb.mesh = osph
	orb.position = Vector3(0, 6.0, 56)
	orb.scale = Vector3(1, 1.5, 1)
	world.add_child(orb)
	for k in 12:
		var ja := float(k) * TAU / 12.0
		var jet := _box(world, Vector3(cos(ja) * 3.2, 3.6, 56 + sin(ja) * 3.2), Vector3(0.14, 3.0, 0.14), Color(0.78, 0.90, 1.0))
		jet.rotation.z = cos(ja) * 0.55
		jet.rotation.x = -sin(ja) * 0.55
	# cerejeiras da praca
	for spec in [[Vector3(-14, 0, 44), 8.5], [Vector3(14, 0, 44), 9.0], [Vector3(-14, 0, 68), 8.0], [Vector3(14, 0, 68), 8.5]]:
		_place(world, "res://assets/models/quaternius_nature/CommonTree_1.gltf", spec[0], float(spec[1]), 0.7)
	# cumulus rosadas agrupadas (shader de borda suave do jogo)
	for k in 0: # HDRI ja tem nuvem real
		var cloud := Node3D.new()
		cloud.position = Vector3(r.randf_range(-170.0, 170.0), r.randf_range(66.0, 102.0), r.randf_range(120.0, 210.0))
		world.add_child(cloud)
		var puffs := r.randi_range(10, 15)
		for j in puffs:
			var pr := r.randf_range(8.0, 17.0) * (1.0 - absf(float(j) / float(puffs) - 0.5) * 0.7)
			var puff := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = pr
			sph.height = pr * 1.5
			sph.radial_segments = 24
			sph.rings = 14
			var cm := ShaderMaterial.new()
			cm.shader = load("res://assets/skies_anime/cumulus_puff.gdshader")
			cm.set_shader_parameter("lit_color", Color(1.0, 0.84, 0.72, 0.97))
			cm.set_shader_parameter("shadow_color", Color(0.56, 0.48, 0.74, 0.97))
			sph.material = cm
			puff.mesh = sph
			puff.position = Vector3(r.randf_range(-20.0, 20.0), r.randf_range(-3.0, 7.0), r.randf_range(-6.0, 6.0))
			puff.scale = Vector3(1.35, 0.88, 1.0)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud.add_child(puff)
	var cam := Camera3D.new()
	cam.position = Vector3(11, 4.5, 30)
	world.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(-1, 7.0, 72), Vector3.UP)
	cam.current = true
	for i in 16:
		await process_frame
	var img := root.get_texture().get_image()
	var out := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/453-capital-hdri-daysky.png"
	var err := img.save_png(out)
	print("PREVIEW 453 err=", err, " ", img.get_width(), "x", img.get_height(), " -> ", out)
	quit(0 if err == OK else 1)
