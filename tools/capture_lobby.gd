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
	scene_manager.call("change_scene", &"hub_orion")
	# Chegada: espera o travelling começar e fotografa no meio dele.
	var hub: Node = null
	for _i in 1200:
		await process_frame
		hub = current_scene
		if hub != null and hub.has_method("get_arrival") and hub.call("get_arrival") != null and hub.call("get_arrival").call("is_active"):
			break
	input_service.call("_set_scheme", scheme)
	var arrival: Node = hub.call("get_arrival")
	while float(arrival.get("_elapsed")) < 2.6 and bool(arrival.call("is_active")):
		await process_frame
	await _save(out_dir, prefix + "chegada")
	arrival.call("skip")
	for _i in 30:
		await process_frame
	var player: Node3D = hub.get("player")
	var hud: Node = get_first_node_in_group(&"lobby_hud")
	# Praça em 3ª pessoa, de costas, olhando a esfera e a torre.
	_place(player, Vector3(0.6, 0.1, 9.0), 0.0, 4.0)
	await _settle()
	await _save(out_dir, prefix + "praca")
	# Estrategista com marcador e aviso de interação.
	_place(player, Vector3(-3.6, 0.1, -7.0), 39.0, 4.0)
	await _settle()
	await _save(out_dir, prefix + "npc")
	# Posto do Intendente (luz quente).
	_place(player, Vector3(6.5, 0.1, 5.5), -52.0, 3.0)
	await _settle()
	await _save(out_dir, prefix + "intendente")
	# Terraço: esfera holográfica de perto.
	_place(player, Vector3(4.0, 2.5, -17.5), 12.0, 10.0)
	await _settle()
	await _save(out_dir, prefix + "terraco")
	# Menu do lobby e configurações.
	_place(player, Vector3(0.6, 0.1, 9.0), 0.0, 4.0)
	await _settle()
	hud.call("open_menu")
	await _settle(12)
	await _save(out_dir, prefix + "menu")
	hud.call("get_menu").call("open_settings")
	await _settle(12)
	await _save(out_dir, prefix + "configuracoes")
	hud.call("get_menu").get("_settings_screen").call("close")
	hud.call("close_menu")
	await _settle(8)
	hud.call("open_panel", &"arsenal")
	await _settle(12)
	await _save(out_dir, prefix + "painel_arsenal")
	hud.call("close_panel")
	await _settle(8)
	hud.call("open_panel", &"map")
	await _settle(12)
	await _save(out_dir, prefix + "painel_mapa")
	hud.call("close_panel")
	await _settle(4)
	quit(0)


func _place(player: Node3D, position: Vector3, yaw_degrees: float, pitch_degrees: float) -> void:
	player.call("place_at_spawn", Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), position))
	var rig: Node = player.call("get_camera_rig")
	var pivot := rig.get_node("Pivot") as Node3D
	rig.call("add_pitch", -pivot.rotation_degrees.x)
	rig.call("add_pitch", pitch_degrees)


func _settle(frames: int = SETTLE_FRAMES) -> void:
	for _i in frames:
		await process_frame


func _save(folder: String, file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := folder.path_join(file_name + ".jpg")
	image.save_jpg(path, JPG_QUALITY)
	print("CAPTURA ", path, " ", image.get_size())
