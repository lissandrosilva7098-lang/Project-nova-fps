extends SceneTree
## Capturas REAIS da arma equipada em 1ª pessoa, dentro da Arena Zênite.
##
## Uso (precisa de renderizador de verdade, não --headless):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-method mobile \
##       --resolution 1280x720 --script res://tools/capture_weapon_ingame.gd -- <pasta_saida> [prefixo]
##
## Gera: `<prefixo>repouso`, `<prefixo>disparo` (com o clarão aceso),
## `<prefixo>recarga_saida` (carregador fora) e `<prefixo>recarga_encaixe`
## (carregador voltando). No disparo os efeitos são congelados (processamento
## desligado) logo após o tiro, para o clarão de 45 ms aparecer; na recarga o
## tempo do jogo é congelado (`Engine.time_scale = 0`) no quadro capturado.

const ARENA := "res://world/arena/nova_arena.tscn"
const SETTLE_FRAMES := 45
## Posição e rumo do jogador: olhando para o corredor com coberturas e um inimigo.
const VIEW_POSITION := Vector3(0.0, 0.1, 12.0)
const VIEW_HEADING_DEGREES := 0.0
const VIEW_PITCH_DEGREES := -2.0
const RELOAD_OUT_PROGRESS := 0.4
const RELOAD_INSERT_PROGRESS := 0.6

var _frozen: Array[Node] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://captures"
	var prefix: String = args[1] if args.size() > 1 else "arma_ingame_"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings := root.get_node("GameSettings")
	settings.set_value(&"debug/performance_overlay", false)
	settings.set_value(&"debug/input_diagnostics", false)
	settings.set_value(&"camera/perspective", "first_person")
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for _i in SETTLE_FRAMES:
		await process_frame
	var player = arena.get("player")
	for enemy: Node in arena.find_children("*", "CharacterBody3D", true, false):
		if enemy != player:
			enemy.set_physics_process(false)
	var rig = player.call("get_camera_rig")
	rig.call("set_preview_perspective", 0)
	player.call("place_at_spawn", Transform3D(Basis(Vector3.UP, deg_to_rad(VIEW_HEADING_DEGREES)), VIEW_POSITION))
	var pivot := (rig as Node).get_node("Pivot") as Node3D
	rig.call("add_pitch", -pivot.rotation_degrees.x)
	rig.call("add_pitch", VIEW_PITCH_DEGREES)
	for _i in SETTLE_FRAMES:
		await process_frame
	var weapon = player.call("get_weapon")
	weapon.call("set_loadout", [&"nemesis_vortex"])
	weapon.call("equip_by_id", &"nemesis_vortex")
	for _i in 15:
		await process_frame
	print("ARMA ", weapon.definition.id, " modelo ", weapon.call("get_model").name)
	await _shot(out_dir, prefix + "repouso")

	# Disparo: congela os efeitos do tiro logo depois do sinal (antes do
	# _process do mesmo quadro), senão um quadro lento do lavapipe já apagaria o
	# clarão de 45 ms.
	_frozen = [weapon.call("get_effects"), weapon.call("get_model_animator"), (player as Node).get_node("ViewmodelFeedback")]
	(weapon as Object).connect(&"fired", _freeze_shot_visuals, CONNECT_ONE_SHOT)
	weapon.call("set_trigger", true)
	await _wait_signal_or_frames(weapon, 20)
	weapon.call("set_trigger", false)
	var flash := (weapon.call("get_model") as Node).find_child("MuzzleFlash", true, false) as Node3D
	print("DISPARO tempo=%.2f clarão=%s efeitos=%s" % [Engine.time_scale, flash.visible if flash != null else false,
		str(weapon.call("get_effects").call("get_active_counts"))])
	await _shot(out_dir, prefix + "disparo")
	for node: Node in _frozen:
		node.set_process(true)
	for _i in 30:
		await process_frame

	# Recarga: dois instantes (carregador fora e voltando).
	weapon.set("magazine", 4)
	weapon.call("request_reload")
	await _wait_progress(weapon, RELOAD_OUT_PROGRESS)
	Engine.time_scale = 0.0
	await _shot(out_dir, prefix + "recarga_saida")
	Engine.time_scale = 1.0
	await _wait_progress(weapon, RELOAD_INSERT_PROGRESS)
	Engine.time_scale = 0.0
	await _shot(out_dir, prefix + "recarga_encaixe")
	Engine.time_scale = 1.0
	quit(0)


## Congela só os efeitos visuais do tiro (clarão, rastro, recuo, núcleo) no
## instante do disparo, sem parar o resto do jogo.
func _freeze_shot_visuals(_definition: Resource) -> void:
	for node: Node in _frozen:
		if is_instance_valid(node):
			node.set_process(false)


func _wait_signal_or_frames(weapon: Object, frames: int) -> void:
	var start: int = weapon.get("magazine")
	for _i in frames:
		await physics_frame
		if int(weapon.get("magazine")) < start:
			return


func _wait_progress(weapon: Object, progress: float) -> void:
	for _i in 600:
		await physics_frame
		if float(weapon.call("get_reload_progress")) >= progress:
			return


func _shot(out_dir: String, file_name: String) -> void:
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(file_name + ".jpg")
	image.resize(800, 450, Image.INTERPOLATE_LANCZOS)
	image.save_jpg(path, 0.84)
	print("CAPTURA ", path, " ", image.get_size())
