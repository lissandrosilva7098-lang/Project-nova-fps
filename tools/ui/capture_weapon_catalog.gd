extends SceneTree
## Captura a mesma cena 3D que a vitrine do Bastião usa. Requer renderizador.
## godot --path . --script res://tools/ui/capture_weapon_catalog.gd -- <pasta> [ids separados por vírgula]
## Arquivo de prova 896×504; ícone 448×252 para as armas definidas no jogo.


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		printerr("Forneça um diretório de saída.")
		quit(1)
		return
	var output := args[0]
	var filter := args[1].split(",") if args.size() > 1 else PackedStringArray()
	var data := root.get_node("PlayerData")
	root.get_node("GameSettings").set_value(&"graphics/ultra_textures", true)
	var settings := root.get_node("GameSettings")
	settings.set_value(&"debug/performance_overlay", false)
	var view: Control = load("res://ui/lobby/weapon_workbench_preview.gd").new()
	view.set(&"studio_mode", true)
	view.size = Vector2(896, 504)
	root.add_child(view)
	await process_frame
	var render := view.get(&"_viewport") as SubViewport
	var found := PackedStringArray()
	for id in data.catalog.get_item_ids():
		var item: Resource = data.catalog.get_item(id)
		if not item.call("is_weapon") or (not filter.is_empty() and not str(id) in filter):
			continue
		var weapon: Resource = root.get_node("DataRegistry").call("get_definition", &"weapon", item.get(&"weapon_id"))
		view.call("show_weapon", weapon, item)
		# Os pictogramas do HUD seguem voltados à esquerda. Usar o outro
		# lado da câmera mantém logotipos corretos, em vez de espelhar os pixels.
		var camera := view.get(&"_camera") as Camera3D
		camera.look_at_from_position(Vector3(-3.1, 0.80, 0.72), Vector3.ZERO)
		view.call("_redraw")
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := render.get_texture().get_image()
		if image == null or image.get_used_rect().size.x < 10 or image.get_used_rect().size.y < 10:
			printerr("NOVA_CATALOGO: sem render para ", id)
			quit(2)
			return
		var proof := output.path_join("proof_" + str(id) + ".png")
		if image.save_png(proof) != OK:
			quit(3)
			return
		# Para o HUD, recorta a transparência excedente e preserva a proporção.
		image = image.get_region(image.get_used_rect())
		var aspect_scale := minf(398.0 / image.get_width(), 218.0 / image.get_height())
		image.resize(int(image.get_width() * aspect_scale), int(image.get_height() * aspect_scale), Image.INTERPOLATE_LANCZOS)
		var icon := Image.create_empty(448, 252, false, Image.FORMAT_RGBA8)
		icon.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), (icon.get_size() - image.get_size()) / 2)
		if weapon != null and icon.save_png(output.path_join("weapon_" + str(id) + ".png")) != OK:
			quit(3)
			return
		found.append(str(id))
		print("NOVA_CATALOGO ", id, " ", render.size)
	print("NOVA_CATALOGO_TOTAL ", found.size())
	quit(0 if found.size() > 0 and (filter.is_empty() or filter.size() == found.size()) else 4)
