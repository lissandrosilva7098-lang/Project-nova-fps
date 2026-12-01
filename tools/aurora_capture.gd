extends SceneTree
## Capturas REAIS do lobby "Bastião Órion" renderizado pelo Godot (não são mockups).
##
## Uso (renderizador de verdade, não --headless; confira "Forward Mobile" no log):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 2400x1080x24" \
##       godot --path . --rendering-method mobile --resolution 2400x1080 \
##       --script res://tools/capture_lobby.gd -- <pasta_saida> [prefixo] [touch|gamepad|keyboard]
##
## Passa pelo fluxo real: prepara o save como o ENTRAR (`GameManager.prepare_lobby_save`),
## troca de cena pelo `SceneManager` (tela de carregamento) e fotografa: chegada
## (travelling), praça em 3ª pessoa, NPC com marcador, Intendente, menu com as
## configurações, painel (Arsenal) e mapa. Usa o save do usuário desta máquina.

const JPG_QUALITY := 0.9
const SETTLE_FRAMES := 40


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://captures"
	var prefix: String = args[1] if args.size() > 1 else "lobby_"
	var scheme_name: String = args[2] if args.size() > 2 else "touch"
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("CAPTURA renderizador: ", RenderingServer.get_current_rendering_method(), " ", RenderingServer.get_video_adapter_name())
	var settings := root.get_node("GameSettings")
	settings.set_value(&"debug/performance_overlay", false)
	settings.set_value(&"debug/input_diagnostics", false)
	var input_service := root.get_node("InputService")
	# InputService.Scheme: KEYBOARD_MOUSE = 0, GAMEPAD = 1, TOUCH = 2.
	var scheme: int = {"keyboard": 0, "gamepad": 1, "touch": 2}.get(scheme_name, 2)
	input_service.call("_set_scheme", scheme)
	var game_manager := root.get_node("GameManager")
	var scene_manager := root.get_node("SceneManager")
	game_manager.call("prepare_lobby_save")
	scene_manager.call("change_scene", &"hub_orion", {&"skip_arrival": true})
	var hub: Node = null
	for _i in 1200:
		await process_frame
		hub = current_scene
		if hub != null and hub.has_method("has_arrived") and hub.call("has_arrived") and not scene_manager.call("is_changing_scene"):
			break
	input_service.call("_set_scheme", scheme)
	# Mesma posição de entrada, câmera normal após o travelling.
	await _settle(12)
	await _save(out_dir, "orion_padrao")
	settings.set_value(&"graphics/ultra_textures", true)
	await _settle(16)
	await _save(out_dir, "orion_ultra")
	var vista := Camera3D.new()
	current_scene.add_child(vista)
	vista.fov = 65
	vista.global_position = Vector3(0, 4.5, 26)
	vista.look_at(Vector3(0, 3.0, 140))
	vista.make_current()
	await _settle(6)
	await _save(out_dir, "horizonte_natural")
	vista.queue_free()
	await _settle(3)
	var hud := get_first_node_in_group(&"lobby_hud")
	hud.call("open_panel",&"character")
	await _settle(12)
	await _save(out_dir,"personagem")
	hud.call("close_panel")
	await _settle(6)
	for scene_id: StringName in [&"nova_arena",&"assault_zenith_core"]:
		scene_manager.call("change_scene",scene_id)
		for _i in 1800:
			await process_frame
			if scene_manager.call("get_current_scene_id") == scene_id and not scene_manager.call("is_changing_scene"):
				break
		var player := get_first_node_in_group(&"player")
		player.call("get_camera_rig").call("add_pitch",18.0)
		input_service.call("_set_scheme",scheme)
		await _settle(12)
		await _save(out_dir, String(scene_id))
		if scene_id == &"nova_arena":
			player.call("get_weapon").call("equip_by_id",&"meridian")
			Input.action_press(&"aim")
			await _settle(25)
			await _save(out_dir,"colimador")
			Input.action_release(&"aim")
			await _settle(8)
			for hostile: Node3D in get_nodes_in_group(&"radar_hostiles"):
				if hostile.get("enemy_id") != &"wolf":
					continue
				var observer := Camera3D.new()
				current_scene.add_child(observer)
				observer.fov = 48
				observer.global_position = hostile.global_position + Vector3(3.5, 1.65, 3.0)
				observer.look_at(hostile.global_position + Vector3.UP * 0.72)
				observer.make_current()
				await _settle(2)
				await _save(out_dir,"lobo_ceifador")
				observer.queue_free()
				break
	quit(0)


func _settle(frames: int = SETTLE_FRAMES) -> void:
	for _i in frames:
		await process_frame


func _save(folder: String, file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := folder.path_join(file_name + ".jpg")
	image.save_jpg(path, JPG_QUALITY)
	print("CAPTURA ", path, " ", image.get_size())
