extends SceneTree

func _initialize() -> void:
	call_deferred("_shoot")

func _shoot() -> void:
	var scene := load("res://world/earth/earth_frontier.tscn") as PackedScene
	var world := scene.instantiate() as Node3D
	root.add_child(world)
	var ambience := world.get_node(^"Instalacoes/VestigiosDoTerrapleno") as Node3D
	var hud := world.find_children("*", "CanvasLayer", true, false)
	for layer: CanvasLayer in hud:
		layer.hide()
	var camera := Camera3D.new()
	camera.fov = 69.0
	camera.near = 0.06
	camera.far = 480.0
	world.add_child(camera)
	for shot: Array in [
		["antes", Vector2(100, 23.5), Vector2(110.6, 29.9), 0.9],
		["depois", Vector2(100, 23.5), Vector2(110.6, 29.9), 0.9],
		["anteparo", Vector2(109, 27.05), Vector2(104.3, 32.1), 1.1],
	]:
		ambience.visible = String(shot[0]) != "antes"
		camera.position = world.call(&"surface_point", shot[1], 1.70)
		var aim: Vector3 = world.call(&"surface_point", shot[2], shot[3])
		camera.look_at(aim, Vector3.UP)
		camera.make_current()
		for n: int in range(5):
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if picture == null or picture.is_empty():
			quit(2)
			return
		picture.resize(720, 405, Image.INTERPOLATE_LANCZOS)
		if picture.save_jpg("/tmp/nova_visual_" + String(shot[0]) + ".jpg", 0.80) != OK:
			quit(3)
			return
	print("NOVA_COBALTO_VISUAL_OK")
	quit(0)
