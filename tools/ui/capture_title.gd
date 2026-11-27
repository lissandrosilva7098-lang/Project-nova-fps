extends SceneTree
## Capturas REAIS (renderizadas pelo Godot) da tela de entrada e do menu.
##
## Uso (Vulkan por software, renderizador Mobile):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 2400x1080x24" \
##     godot --path . --rendering-method mobile --resolution 2400x1080 \
##     --script res://tools/ui/capture_title.gd -- <pasta> <prefixo> [toque|botao]
##
## Grava <prefixo>_inicio.jpg (0,5 s), _logo.jpg (1,9 s: o logotipo surgindo),
## _final.jpg (6 s de tempo de jogo) e _menu.jpg (menu principal depois de "tocar"). Não altera
## as configurações do jogador (o user://settings.cfg é compartilhado).

const TITLE := "res://ui/title/title_screen.tscn"
const SHOTS := [[0.5, "inicio"], [1.9, "logo"], [6.0, "final"]]
const JPG_QUALITY := 0.92


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else "user://"
	var prefix: String = args[1] if args.size() > 1 else "titulo"
	var scheme_name: String = args[2] if args.size() > 2 else "toque"
	DirAccess.make_dir_recursive_absolute(folder)
	var input_service := root.get_node("InputService")
	var scheme: int = input_service.Scheme.TOUCH if scheme_name == "toque" else input_service.Scheme.GAMEPAD
	input_service.call("_set_scheme", scheme)
	print("CAPTURA renderizador: ", RenderingServer.get_current_rendering_method(),
		" ", RenderingServer.get_video_adapter_name())
	var title := (load(TITLE) as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	# Tempo de JOGO (o renderizador por software faz poucos quadros por segundo e
	# o motor limita o passo de cada quadro; o tempo real andaria na frente).
	for shot: Array in SHOTS:
		while float(title.call("get_elapsed")) < float(shot[0]):
			await process_frame
		await _save(folder, "%s_%s" % [prefix, shot[1]])
	title.call("proceed")
	var scene_manager := root.get_node("SceneManager")
	for _i in 600:
		await process_frame
		if scene_manager.call("get_current_scene_id") == &"hub_orion" and not scene_manager.call("is_changing_scene"):
			break
	for _i in 90:
		await process_frame
	await _save(folder, "%s_lobby" % prefix)
	quit(0)


func _save(folder: String, file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := folder.path_join(file_name + ".jpg")
	image.save_jpg(path, JPG_QUALITY)
	print("CAPTURA ", path, " ", image.get_size())
