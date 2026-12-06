extends SceneTree

const ORION := "res://world/hub/hub_orion.tscn"
const EARTH := "res://world/earth/earth_frontier.tscn"
const ZENITH := "res://world/missions/assault_zenith_core.tscn"
const VIEW_SIZE := Vector2i(720, 405)

var _settings: Node
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_settings = root.get_node(^"GameSettings")
	_settings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	await _verify_world(ORION, ^"WorldEnvironment", ^"SurfaceQuality", "orion")
	await _verify_world(EARTH, ^"Environment", ^"EnvironmentQuality", "terra")
	await _verify_world(ZENITH, ^"WorldEnvironment", ^"SurfaceQuality", "zenite")
	quit(1 if _failed else 0)


func _verify_world(path: String, env_path: NodePath, config_path: NodePath, name: String) -> void:
	_settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, false)
	var authored := (load(path) as PackedScene).instantiate()
	var env := authored.get_node(env_path) as WorldEnvironment
	var adapter := authored.get_node(config_path)
	authored.remove_child(adapter)
	authored.remove_child(env)
	authored.free()
	var vp := SubViewport.new()
	vp.size = VIEW_SIZE
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(env)
	vp.add_child(adapter)
	var cam := Camera3D.new()
	cam.fov = 55
	vp.add_child(cam)
	root.add_child(vp)
	var up_dir := Vector3(0.0, 0.95, -0.55)
	var down_dir := Vector3(0.0, -0.95, -0.32)
	var original := await _frame(vp, cam, up_dir)
	var below := await _frame(vp, cam, down_dir) if name == "orion" else null
	_settings.set_value(SettingKeys.GRAPHICS_SKY_PHOTO, true)
	var photo := await _frame(vp, cam, up_dir)
	var mean_diff := _diff(original, photo)
	var span := _contrast(photo)
	print("PHOTO_SKY_RENDER ", name, " diff=", mean_diff, " contrast=", span)
	if mean_diff < 0.028 or span < 0.12:
		printerr("FAIL photo must be visibly different and have contrast: ", name)
		_failed = true
	if name == "orion":
		var after := await _frame(vp, cam, down_dir)
		var below_diff := _diff(below, after)
		print("PHOTO_SKY_LANDSCAPE_DIFF ", below_diff)
		if below_diff > 0.006:
			printerr("FAIL landscape below Orion changed")
			_failed = true
		after.save_jpg("/tmp/nova_sky_landscape.jpg", 0.83)
	photo.save_jpg("/tmp/nova_sky_%s.jpg" % name, 0.85)
	original.save_jpg("/tmp/nova_sky_%s_old.jpg" % name, 0.83)
	vp.queue_free()
	await process_frame


func _frame(vp: SubViewport, cam: Camera3D, dir: Vector3) -> Image:
	cam.look_at(dir, Vector3.UP)
	cam.make_current()
	for _i in 5:
		await process_frame
		await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


func _diff(a: Image, b: Image) -> float:
	if a == null or b == null or a.get_size() != b.get_size():
		return -1.0
	var amount := 0.0
	var count := 0
	for y in range(12, a.get_height() - 12, 13):
		for x in range(12, a.get_width() - 12, 13):
			var l := a.get_pixel(x, y)
			var r := b.get_pixel(x, y)
			amount += (absf(l.r - r.r) + absf(l.g - r.g) + absf(l.b - r.b)) / 3.0
			count += 1
	return amount / maxf(count, 1.0)


func _contrast(a: Image) -> float:
	var minimum := 1.0
	var maximum := 0.0
	for y in range(12, a.get_height() - 12, 13):
		for x in range(12, a.get_width() - 12, 13):
			var l := a.get_pixel(x, y).get_luminance()
			minimum = minf(minimum, l)
			maximum = maxf(maximum, l)
	return maximum - minimum
