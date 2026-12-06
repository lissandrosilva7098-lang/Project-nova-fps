extends SceneTree
## Regera as duas miniaturas pelo Godot Mobile, a partir das cenas equipadas
## reais. Precisa de um renderizador, não --headless. Não salva o jogo.
##
## godot --path . --rendering-method mobile --script res://tools/ui/render_field_forge_icons.gd -- /tmp/icons
## Copie os PNG resultantes para assets/ui/icons após conferir o contraste.

const ICON_W := 448
const ICON_H := 252
const IDS: Array[StringName] = [&"lumen", &"nemesis_vortex"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Indique uma pasta de saída para os PNGs.")
		quit(1)
		return
	var output := args[0]
	DirAccess.make_dir_recursive_absolute(output)
	for id in IDS:
		if not await _icon(id, output):
			quit(2)
			return
	quit(0)


func _icon(id: StringName, output: String) -> bool:
	var registry := root.get_node("DataRegistry")
	var weapon := registry.call("get_definition", WeaponDefinition.CATEGORY, id) as WeaponDefinition
	var scene := load(weapon.model_scene_path) as PackedScene if weapon != null else null
	if scene == null:
		push_error("Não há cena inspecionável: %s" % id)
		return false
	var view := SubViewport.new()
	view.size = Vector2i(ICON_W * 2, ICON_H * 2)
	view.world_3d = World3D.new()
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	var model := scene.instantiate() as Node3D
	view.add_child(model)
	var corners: Array[Vector3] = []
	var complete_aabb := AABB()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or not part.is_visible_in_tree():
			continue
		part.layers = 1
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var aabb := part.get_aabb()
		for i in 8:
			var pt := part.global_transform * aabb.get_endpoint(i)
			if corners.is_empty():
				complete_aabb = AABB(pt, Vector3.ZERO)
			else:
				complete_aabb = complete_aabb.expand(pt)
			corners.append(pt)
	if corners.is_empty():
		view.queue_free()
		push_error("A cena não contém malhas visíveis: %s" % id)
		return false
	var ambient := Environment.new()
	ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color = Color(0.72, 0.78, 0.89)
	ambient.ambient_light_energy = 0.62
	var env := WorldEnvironment.new()
	env.environment = ambient
	view.add_child(env)
	_light(view, Vector3(-38, -75, 9), Color(0.91, 0.95, 1), 1.13)
	_light(view, Vector3(-52, 110, 0), Color(1, 0.85, 0.72), 0.84)
	_light(view, Vector3(32, -102, 11), Color(0.78, 0.90, 1), 0.44)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.01
	camera.far = 10.0
	view.add_child(camera)
	camera.make_current()
	var center := complete_aabb.get_center()
	# Same collection angle for both silhouettes: the bevels read at a glance.
	camera.look_at_from_position(center + Vector3(-1.80, 0.58, 0.45), center)
	var camera_axes := camera.global_basis.transposed()
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for corner in corners:
		var projection := camera_axes * (corner - center)
		lo = lo.min(projection)
		hi = hi.max(projection)
	var size := hi - lo
	camera.global_position += camera.global_basis * Vector3((hi.x + lo.x)*0.5, (hi.y + lo.y)*0.5, 0.0)
	camera.size = maxf(size.y, size.x / (float(ICON_W)/ICON_H)) * 1.16
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	view.queue_free()
	if image == null or image.is_empty():
		push_error("O renderizador não produziu a miniatura: %s" % id)
		return false
	image.convert(Image.FORMAT_RGBA8)
	image.resize(ICON_W, ICON_H, Image.INTERPOLATE_LANCZOS)
	var path := output.path_join("weapon_%s.png" % id)
	var result := image.save_png(path)
	if result == OK:
		print("Ícone renderizado da cena ", weapon.model_scene_path, ": ", path)
	return result == OK


func _light(view: SubViewport, angles: Vector3, tint: Color, intensity: float) -> void:
	var source := DirectionalLight3D.new()
	source.rotation_degrees = angles
	source.light_color = tint
	source.light_energy = intensity
	view.add_child(source)
