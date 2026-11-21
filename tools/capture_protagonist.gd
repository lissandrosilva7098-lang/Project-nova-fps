extends SceneTree
## Capturas REAIS do protagonista renderizado pelo Godot (não são renders do Blender).
##
## Uso (precisa de renderizador de verdade, não --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
##       --resolution 1280x720 --script res://tools/capture_protagonist.gd -- docs/capturas/fase02_4
##
## Gera JPGs `protagonista_*.jpg`: frente, perfil, costas e 3/4 parado; quadros das
## animações walk/run/aim/shoot/reload (as de locomoção com o corpo andando, para a
## capa reagir de verdade às molas); e uma vista em terceira pessoa na arena.

const PREVIEW := "res://characters/preview/protagonist_preview.tscn"
const ARENA := "res://world/arena/nova_arena.tscn"
const SETTLE_FRAMES := 30
const TARGET := Vector3(0.0, 0.98, 0.0)
const WEAPON := "res://weapons/models/zephyr_pulse_model.tscn"
const WEAPON_GRIP := Vector3(0.0, -0.098, 0.048)

## nome, direção da câmera a partir do alvo (o modelo olha para -Z), distância, animação,
## tempo da animação (s), velocidade de deslocamento (m/s, para a capa), altura extra do alvo
const VIEWS := [
	["frente", Vector3(0, 0.05, -1), 3.5, &"idle", 0.0, 0.0, 0.0],
	["perfil", Vector3(1, 0.05, 0), 3.5, &"idle", 0.0, 0.0, 0.0],
	["costas", Vector3(0, 0.1, 1), 3.5, &"idle", 0.0, 0.0, 0.0],
	["tres_quartos", Vector3(0.75, 0.12, -1), 3.4, &"idle_combat", 0.5, 0.0, 0.0],
	["capacete", Vector3(0.7, 0.15, -1), 1.15, &"idle", 0.0, 0.0, 0.72],
	["walk", Vector3(1, 0.08, -0.35), 3.5, &"walk", 0.25, 1.9, 0.0],
	["run", Vector3(1, 0.08, 0.15), 3.6, &"run", 0.18, 6.0, 0.0],
	["aim", Vector3(0.8, 0.1, -1), 3.2, &"aim", 0.5, 0.0, 0.0],
	["shoot", Vector3(1, 0.1, -0.6), 3.2, &"shoot", 0.05, 0.0, 0.0],
	["reload", Vector3(0.9, 0.1, -1), 3.2, &"reload", 0.65, 0.0, 0.0],
	["air", Vector3(1, 0.05, 0.2), 3.5, &"air", 0.3, 4.0, 0.0],
	["fall", Vector3(1, 0.05, 0.4), 3.5, &"fall", 0.3, 0.0, 0.0],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://captures"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings := root.get_node_or_null("GameSettings")
	if settings != null:
		settings.set_value(&"debug/performance_overlay", false)
		settings.set_value(&"debug/input_diagnostics", false)
	var scene := (load(PREVIEW) as PackedScene).instantiate() as Node3D
	root.add_child(scene)
	var visual := scene.get_node("Protagonist") as CharacterVisual
	var camera := scene.get_node("Camera3D") as Camera3D
	_attach_placeholder_weapon(visual)
	for _i in SETTLE_FRAMES:
		await process_frame
	print("TRIANGULOS ", visual.get_triangle_count(), " MALHAS ", visual.get_part_names())
	for view: Array in VIEWS:
		await _capture_view(view, visual, camera, out_dir)
	scene.queue_free()
	await process_frame
	await _capture_arena(out_dir)
	quit(0)


func _capture_view(view: Array, visual: CharacterVisual, camera: Camera3D, out_dir: String) -> void:
	var animation: StringName = view[3]
	var at_time: float = view[4]
	var speed: float = view[5]
	visual.position = Vector3.ZERO
	var player := visual.get_animation_player()
	player.play(animation, 0.0)
	player.seek(0.0, true)
	# A capa precisa de tempo e movimento reais para as molas agirem: o corpo anda para
	# -Z (frente dele) por alguns quadros antes do instantâneo.
	var frames := SETTLE_FRAMES + int(at_time * 60.0)
	var length := player.get_animation(animation).length
	var start := fposmod(at_time - frames / 60.0, length) if player.get_animation(animation).loop_mode != Animation.LOOP_NONE else 0.0
	player.seek(start, true)
	for i in frames:
		visual.position.z -= speed / 60.0
		_aim_camera(camera, visual.position, view)
		await process_frame
	player.seek(at_time, true)
	player.pause()
	for _i in 2:
		_aim_camera(camera, visual.position, view)
		await process_frame
	await RenderingServer.frame_post_draw
	var image := camera.get_viewport().get_texture().get_image()
	var path := out_dir.path_join("protagonista_%s.jpg" % view[0])
	image.save_jpg(path, 0.88)
	print("CAPTURA ", path, " ", image.get_size(), " anim=", animation, " t=", at_time)


## Arma provisória (Pulso Zéfiro atual) presa ao osso weapon.R, só para mostrar o
## contrato (+Y = cima da arma, -Z = cano) nas poses. A arma definitiva é da tarefa 1C/2A.
func _attach_placeholder_weapon(visual: CharacterVisual) -> void:
	var skeleton := visual.get_skeleton()
	if skeleton == null or skeleton.find_bone("weapon.R") < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = "weapon.R"
	skeleton.add_child(attachment)
	var weapon := (load(WEAPON) as PackedScene).instantiate() as Node3D
	# Centro da empunhadura da Pulso Zéfiro no espaço do modelo (ver tools/blender/build_weapon.py).
	weapon.position = -WEAPON_GRIP
	attachment.add_child(weapon)


func _aim_camera(camera: Camera3D, body: Vector3, view: Array) -> void:
	var target := body + TARGET + Vector3(0, view[6], 0)
	var direction := (view[1] as Vector3).normalized()
	camera.global_position = target + direction * float(view[2])
	camera.look_at(target, Vector3.UP)


## Terceira pessoa real: o jogador da arena com a câmera do jogo.
func _capture_arena(out_dir: String) -> void:
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for _i in SETTLE_FRAMES:
		await process_frame
	var player = arena.get("player")
	for enemy: Node in arena.find_children("*", "CharacterBody3D", true, false):
		if enemy != player:
			enemy.set_physics_process(false)
	var rig = player.call("get_camera_rig")
	for shot: Array in [["arena_3p", Vector3(0.0, 0.1, 26.0), 0.0], ["arena_3p_lado", Vector3(9.0, 0.1, 25.0), 25.0]]:
		player.call("place_at_spawn", Transform3D(Basis(Vector3.UP, deg_to_rad(shot[2])), shot[1]))
		rig.call("set_perspective", 1)
		for _i in SETTLE_FRAMES * 2:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := out_dir.path_join("protagonista_%s.jpg" % shot[0])
		image.save_jpg(path, 0.88)
		print("CAPTURA ", path, " ", image.get_size())
	arena.queue_free()
