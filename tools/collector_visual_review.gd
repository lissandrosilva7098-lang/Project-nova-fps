extends SceneTree

func _initialize() -> void:
	call_deferred("_shoot")

func _shoot() -> void:
	var scene := load("res://world/earth/varzea/collector/varzea_collector.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	var room := scene.instantiate() as Node3D
	root.add_child(room)
	var camera := Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.06
	camera.far = 140.0
	room.add_child(camera)
	for shot: Array in [
		["galeria", Vector3(2.2, -2.30, -22.7), Vector3(-2.4, -1.1, -32.8)],
		["maquinas", Vector3(-3.35, -4.18, -51.5), Vector3(2.9, -3.9, -61.5)],
		["arquivo", Vector3(1.7, -6.31, -78.6), Vector3(-0.8, -4.45, -91.4)],
	]:
		camera.position = shot[1]
		camera.look_at(shot[2], Vector3.UP)
		camera.make_current()
		for n in range(12):
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if picture == null or picture.is_empty():
			push_error("A câmera não gerou um quadro.")
			quit(2)
			return
		picture.resize(720, 405, Image.INTERPOLATE_LANCZOS)
		if picture.save_jpg("/tmp/nova_visual_" + String(shot[0]) + ".jpg", 0.80) != OK:
			quit(3)
			return
	print("NOVA_VISUAL_OK ")
	quit(0)
