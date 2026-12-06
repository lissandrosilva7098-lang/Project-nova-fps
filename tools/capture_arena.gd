extends SceneTree
## Capturas REAIS da Arena Zênite renderizada pelo Godot (não são mockups).
##
## Uso (precisa de um renderizador de verdade, não --headless):
##   xvfb-run -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
##       --resolution 1280x720 --script res://tools/capture_arena.gd -- <pasta_saida> [prefixo]
##
## Gera um PNG por enquadramento fixo (mesma posição, direção e perspectiva), para
## comparar versões "antes" e "depois" nas mesmas condições.

const ARENA := "res://world/arena/nova_arena.tscn"
const SETTLE_FRAMES := 45

## nome, posição, rumo em graus (0 = olhando para -Z), inclinação, primeira pessoa?
const VIEWS := [
	["01_entrada_3p", Vector3(0.0, 0.1, 26.0), 0.0, -4.0, false],
	["02_entrada_1p", Vector3(0.0, 0.1, 26.0), 0.0, -2.0, true],
	["03_coberturas_3p", Vector3(9.0, 0.1, 25.0), 25.0, -6.0, false],
	["04_parede_norte_1p", Vector3(-4.0, 0.1, -20.0), 0.0, 6.0, true],
	["05_inimigo_3p", Vector3(0.0, 0.1, -6.0), 0.0, -6.0, false],
	["06_plataforma_1p", Vector3(0.0, 1.3, 3.0), 0.0, -8.0, true],
	["07_lateral_oeste_3p", Vector3(-6.0, 0.1, 6.0), 90.0, -2.0, false],
	["08_canto_pilar_1p", Vector3(22.0, 0.1, -18.0), -35.0, 4.0, true],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://captures"
	var prefix: String = args[1] if args.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings := root.get_node("GameSettings")
	settings.set_value(&"debug/performance_overlay", false)
	settings.set_value(&"debug/input_diagnostics", false)
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for _i in SETTLE_FRAMES:
		await process_frame
	var player = arena.get("player")
	# Inimigos parados (a captura não pode depender da IA).
	for enemy: Node in arena.find_children("*", "CharacterBody3D", true, false):
		if enemy != player:
			enemy.set_physics_process(false)
	var rig = player.call("get_camera_rig")
	for view: Array in VIEWS:
		var basis := Basis(Vector3.UP, deg_to_rad(view[2]))
		player.call("place_at_spawn", Transform3D(basis, view[1]))
		rig.call("set_preview_perspective", 0 if view[4] else 1)
		_reset_pitch(rig, view[3])
		for _i in SETTLE_FRAMES:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := out_dir.path_join("%s%s.png" % [prefix, view[0]])
		image.save_png(path)
		print("CAPTURA ", path, " ", image.get_size())
	quit(0)


func _reset_pitch(rig: Object, degrees: float) -> void:
	# Volta a inclinação ao zero (meio da faixa) e aplica a pedida.
	var pivot := (rig as Node).get_node("Pivot") as Node3D
	rig.call("add_pitch", -pivot.rotation_degrees.x)
	rig.call("add_pitch", degrees)
