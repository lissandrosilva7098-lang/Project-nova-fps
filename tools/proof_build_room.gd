extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	await process_frame
	var out := OS.get_cmdline_user_args()[0]
	var manager := root.get_node("GameManager")
	manager.call("prepare_lobby_save")
	root.get_node("InputService").call("_set_scheme", 2)
	root.get_node("SceneManager").call("change_scene", &"hub_orion", {&"skip_arrival": true})
	var hud: Node
	for i in 600:
		await process_frame
		hud = get_first_node_in_group(&"lobby_hud")
		if hud != null and current_scene != null and bool(current_scene.call("has_arrived")):
			break
	if hud == null or not bool(hud.call("open_panel", &"arsenal")):
		push_error("Não abriu o Arsenal real")
		quit(1)
		return
	var data := root.get_node("PlayerData")
	data.call("grant_xp", 2200)
	var armor := &"starwolf_chest"
	var weapon := &"lumen"
	data.call("grant_item", armor)
	data.call("grant_item", weapon)
	data.call("equip_item", armor)
	data.call("equip_item", weapon)
	var panel := hud.call("get_open_panel") as Control
	var tab := panel.find_child("OpenArsenalBuilds", true, false) as Button
	tab.pressed.emit()
	for i in 7:
		await process_frame
	await shot(out.path_join("arsenal-builds-nova.png"))
	var armor_card := panel.find_child("InspectSlot_chest", true, false) as Button
	armor_card.pressed.emit()
	var scroll := panel.find_child("Scroll", true, false) as ScrollContainer
	scroll.scroll_vertical = 327
	for i in 5:
		await process_frame
	await shot(out.path_join("inspecao-armadura-nova.png"))
	quit()


func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(path) != OK:
		push_error("Falha ao salvar " + path)
	else:
		print("CAPTURA ", path, " ", image.get_size())
