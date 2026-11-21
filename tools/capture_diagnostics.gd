extends SceneTree
## Captura REAL (renderizada pelo Godot) da tela de diagnóstico de entrada com o
## desenho do controle, simulando um controle conectado e alguns botões
## pressionados. Mostra como a tela aparece; NÃO prova que um controle físico
## funciona (isso só o teste no aparelho confirma).
##
## Uso: xvfb-run -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
##        --resolution 1280x720 --script res://tools/capture_diagnostics.gd -- <arquivo.png>

const ARENA := "res://world/arena/nova_arena.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://diagnostico.png"
	var settings := root.get_node("GameSettings")
	settings.set_value(&"debug/performance_overlay", false)
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for _i in 30:
		await process_frame
	settings.set_value(&"debug/input_diagnostics", true)
	var diagnostics := root.get_node("InputDiagnostics")
	var events: Array[InputEvent] = []
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_LEFT_STICK]:
		var press := InputEventJoypadButton.new()
		press.device = 0
		press.button_index = button
		press.pressed = true
		events.append(press)
	for pair: Array in [[JOY_AXIS_LEFT_X, 0.6], [JOY_AXIS_LEFT_Y, -0.7], [JOY_AXIS_TRIGGER_RIGHT, 0.85]]:
		var motion := InputEventJoypadMotion.new()
		motion.device = 0
		motion.axis = pair[0]
		motion.axis_value = pair[1]
		events.append(motion)
	for event: InputEvent in events:
		Input.parse_input_event(event)
	for _i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(out_path)
	print("CAPTURA ", out_path, " ", image.get_size(), " eventos no desenho: ", diagnostics.get("_diagram").get_joypad_event_count())
	quit(0)
