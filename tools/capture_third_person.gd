extends SceneTree
## Capturas REAIS do protagonista com a arma na mão, em 3ª pessoa, na Arena Zênite.
##
## Uso (precisa de renderizador de verdade, não --headless):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-method mobile \
##       --resolution 1280x720 --script res://tools/capture_third_person.gd -- <pasta_saida> [prefixo]
##
## Gera (com o prefixo, padrão `tps_`). "Câmera do jogo" = a câmera de 3ª pessoa
## de verdade, com a HUD (a mira no centro não pode ser tampada pela ombreira,
## pelo elmo nem pela capa); "câmera auxiliar" = uma câmera solta, só para ver a
## arma na mão de outros ângulos:
## - `parado_mirando`: câmera do jogo, mirando parado;
## - `mira_cima` / `mira_baixo`: câmera do jogo mirando a +35° e -40° (correção
##   da mira dobrando o tronco; a mira continua livre);
## - `disparo`: câmera do jogo no quadro do tiro (rastro saindo da mão);
## - `disparo_lado`: câmera auxiliar à direita, no quadro do tiro (clarão no cano
##   da arma da mão);
## - `lado` / `frente`: câmera auxiliar à direita e à frente-esquerda, mirando;
## - `costas_capa`: câmera auxiliar atrás e acima, parado (capa e arma de costas);
## - `correndo`: câmera do jogo, correndo (capa nas molas);
## - `recarga`: câmera do jogo, recarregando correndo;
## - `recarga_lado`: câmera auxiliar à direita, carregador fora da arma da mão.
## O tempo do jogo é congelado (`Engine.time_scale = 0`) em cada instantâneo.

const ARENA := "res://world/arena/nova_arena.tscn"
const SETTLE_FRAMES := 45
const VIEW_POSITION := Vector3(0.0, 0.1, 12.0)
const VIEW_HEADING_DEGREES := 0.0
const VIEW_PITCH_DEGREES := -4.0
const RUN_FRAMES := 40
const RELOAD_OUT_PROGRESS := 0.4
## Câmeras auxiliares: posição e ponto olhado, no espaço do jogador (olha para -Z).
const SIDE_CAMERA := [Vector3(2.6, 1.45, -0.6), Vector3(0.0, 1.2, -0.45)]
const FRONT_CAMERA := [Vector3(-1.5, 1.6, -2.6), Vector3(0.1, 1.2, -0.3)]
const BACK_CAMERA := [Vector3(1.2, 2.3, 3.0), Vector3(0.0, 1.1, 0.0)]

var _frozen: Array[Node] = []
var _helper: Camera3D = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://captures"
	var prefix: String = args[1] if args.size() > 1 else "tps_"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings := root.get_node("GameSettings")
	settings.set_value(&"debug/performance_overlay", false)
	settings.set_value(&"debug/input_diagnostics", false)
	settings.set_value(&"camera/perspective", "third_person")
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for _i in SETTLE_FRAMES:
		await process_frame
	var player = arena.get("player")
	for enemy: Node in arena.find_children("*", "CharacterBody3D", true, false):
		if enemy != player:
			enemy.set_physics_process(false)
	var rig = player.call("get_camera_rig")
	var game_camera := rig.call("get_camera") as Camera3D
	_helper = Camera3D.new()
	_helper.fov = 50.0
	_helper.near = 0.05
	root.add_child(_helper)
	rig.call("set_preview_perspective", 1)
	_place(player, rig, VIEW_PITCH_DEGREES)
	for _i in SETTLE_FRAMES:
		await process_frame
	var weapon = player.call("get_weapon")
	var body := player as Node3D
	print("ARMA ", weapon.definition.id, " modelo ativo ", (weapon.call("get_model") as Node).get_path())

	# Mirando parado, câmera do jogo: reto, para cima e para baixo.
	Input.action_press(&"aim")
	await _settle(40)
	await _shot(out_dir, prefix + "parado_mirando")
	_place(player, rig, 35.0)
	await _settle(30)
	await _shot(out_dir, prefix + "mira_cima")
	_place(player, rig, -40.0)
	await _settle(30)
	await _shot(out_dir, prefix + "mira_baixo")
	_place(player, rig, VIEW_PITCH_DEGREES)
	await _settle(30)

	# Disparo: câmera do jogo e câmera auxiliar ao lado.
	await _fire_and_shot(weapon, out_dir, prefix + "disparo")
	await _settle(60)
	_use_helper(body, SIDE_CAMERA)
	await _fire_and_shot(weapon, out_dir, prefix + "disparo_lado")
	await _settle(40)

	# Arma na mão, mirando: lado e frente.
	await _shot(out_dir, prefix + "lado")
	_use_helper(body, FRONT_CAMERA)
	await _shot(out_dir, prefix + "frente")
	Input.action_release(&"aim")
	await _settle(150)
	_use_helper(body, BACK_CAMERA)
	await _shot(out_dir, prefix + "costas_capa")

	# Recarga parado, vista de lado (carregador fora).
	_use_helper(body, SIDE_CAMERA)
	weapon.set("magazine", 4)
	weapon.call("request_reload")
	await _wait_progress(weapon, RELOAD_OUT_PROGRESS)
	await _shot(out_dir, prefix + "recarga_lado")
	await _wait_reload_end(weapon)

	# Correndo e recarregando correndo, câmera do jogo.
	game_camera.current = true
	_place(player, rig, VIEW_PITCH_DEGREES)
	await _settle(20)
	Input.action_press(&"move_forward")
	for _i in RUN_FRAMES:
		await physics_frame
	await _shot(out_dir, prefix + "correndo")
	weapon.set("magazine", 4)
	weapon.call("request_reload")
	await _wait_progress(weapon, RELOAD_OUT_PROGRESS)
	await _shot(out_dir, prefix + "recarga")
	Input.action_release(&"move_forward")
	quit(0)


func _place(player: Object, rig: Object, pitch_degrees: float) -> void:
	player.call("place_at_spawn", Transform3D(Basis(Vector3.UP, deg_to_rad(VIEW_HEADING_DEGREES)), VIEW_POSITION))
	var pivot := (rig as Node).get_node("Pivot") as Node3D
	rig.call("add_pitch", -pivot.rotation_degrees.x)
	rig.call("add_pitch", pitch_degrees)


func _settle(frames: int) -> void:
	for _i in frames:
		await process_frame


## Liga a câmera auxiliar em `view[0]` (espaço do jogador) olhando para `view[1]`.
func _use_helper(body: Node3D, view: Array) -> void:
	_helper.global_position = body.global_transform * (view[0] as Vector3)
	_helper.look_at(body.global_transform * (view[1] as Vector3), Vector3.UP)
	_helper.current = true


## Dispara e captura no quadro seguinte. Rastro, clarão e núcleo são congelados
## no sinal (o clarão dura 45 ms; um quadro lento do lavapipe já o apagaria).
func _fire_and_shot(weapon: Object, out_dir: String, file_name: String) -> void:
	_frozen = [weapon.call("get_effects"), weapon.call("get_body_model_animator")]
	weapon.connect(&"fired", _freeze_shot_visuals, CONNECT_ONE_SHOT)
	weapon.call("set_trigger", true)
	await _wait_fired(weapon, 20)
	weapon.call("set_trigger", false)
	await process_frame
	var flash := weapon.call("get_muzzle_flash") as Node3D
	print("DISPARO %s clarão=%s efeitos=%s" % [file_name, flash.visible if flash != null else false, str(weapon.call("get_effects").call("get_active_counts"))])
	await _shot(out_dir, file_name)
	for node: Node in _frozen:
		node.set_process(true)


func _freeze_shot_visuals(_definition: Resource) -> void:
	for node: Node in _frozen:
		if is_instance_valid(node):
			node.set_process(false)


func _wait_fired(weapon: Object, frames: int) -> void:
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


func _wait_reload_end(weapon: Object) -> void:
	for _i in 600:
		await physics_frame
		if not bool(weapon.call("is_reloading")):
			return


## Congela o jogo, espera o quadro ser desenhado e salva o JPG.
func _shot(out_dir: String, file_name: String) -> void:
	Engine.time_scale = 0.0
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(file_name + ".jpg")
	image.save_jpg(path, 0.88)
	print("CAPTURA ", path, " ", image.get_size())
	Engine.time_scale = 1.0
