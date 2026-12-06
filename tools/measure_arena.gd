extends SceneTree
## Mede o custo de renderização da Arena Zênite em enquadramentos fixos:
## draw calls, objetos, primitivas e memória de vídeo, como o motor informa.
## Em renderizador por software (xvfb + lavapipe) só as CONTAGENS valem; tempo
## de quadro só se mede no aparelho (painel de desempenho, F10). Cada
## enquadramento sai duas vezes: completo e `_sem_jogador` (custo do personagem).
## Confira no log "Vulkan ... Forward Mobile" (sem o driver Vulkan o Godot cai
## em silêncio para OpenGL): use VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json.
##
## Uso: xvfb-run -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
##        --resolution 1280x720 --script res://tools/measure_arena.gd

const ARENA := "res://world/arena/nova_arena.tscn"
const VIEWS := [
	["entrada_3p", Vector3(0.0, 0.1, 26.0), 0.0, false],
	["centro_1p", Vector3(0.0, 0.1, -6.0), 0.0, true],
	["canto_1p", Vector3(22.0, 0.1, -18.0), -35.0, true],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := root.get_node("GameSettings")
	settings.set_value(&"debug/performance_overlay", false)
	settings.set_value(&"debug/input_diagnostics", false)
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for _i in 40:
		await process_frame
	var player = arena.get("player")
	for enemy: Node in arena.find_children("*", "CharacterBody3D", true, false):
		if enemy != player:
			enemy.set_physics_process(false)
	var rig = player.call("get_camera_rig")
	for view: Array in VIEWS:
		player.call("place_at_spawn", Transform3D(Basis(Vector3.UP, deg_to_rad(view[2])), view[1]))
		rig.call("set_preview_perspective", 0 if view[3] else 1)
		for _i in 40:
			await process_frame
		_print_measure(view[0])
		# Mesmo quadro sem o jogador (corpo, arma e as sombras deles): a diferença
		# é o custo do personagem e da arma nesse enquadramento.
		player.call("set", "visible", false)
		for _i in 10:
			await process_frame
		_print_measure("%s_sem_jogador" % view[0])
		player.call("set", "visible", true)
	print("MEDIDA memoria_estatica_mb=%.1f nos=%d" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	quit(0)


func _print_measure(label: String) -> void:
	print("MEDIDA %s draw_calls=%d objetos=%d primitivas=%d vram_mb=%.1f texturas_mb=%.1f" % [
		label,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
