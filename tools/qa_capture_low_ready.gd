extends SceneTree
## Captura reproduzível da arma sacada, da corrida e da recarga real na Arena.
## Utilize um renderizador gráfico, nunca headless:
## godot --path . --fixed-fps 24 --resolution 1152x518 ##   --script res://tools/qa_capture_low_ready.gd -- /tmp/nova-review
## Gera sequências de JPEG sem alterar a cena ou o save do jogo, fora do projeto.

const ARENA := "res://world/arena/nova_arena.tscn"
const SETTLE_FRAMES := 5
## Posição e rumo do jogador: olhando para o corredor com coberturas e um inimigo.
const VIEW_POSITION := Vector3(0.0, 0.1, 12.0)
const VIEW_HEADING_DEGREES := 0.0
const VIEW_PITCH_DEGREES := -2.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A captura precisa de renderização gráfica real.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://nova_review"
	DirAccess.make_dir_recursive_absolute(out_dir)
	# Altera só o viewport deste processo de captura, sem gravar o preset.
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	root.scaling_3d_scale = 1.0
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
	var setup: Array[StringName] = [&"nemesis_vortex", &"lumen"]
	weapon.call("set_loadout", setup)
	weapon.call("equip_by_id", &"nemesis_vortex")
	for i in 20:
		await process_frame
	var sprinted := 0
	for i in 79:
		if i == 25:
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
		if i == 64:
			Input.action_release(&"sprint")
			Input.action_release(&"move_forward")
		await RenderingServer.frame_post_draw
		if rig.is_ground_sprinting():
			sprinted += 1
		_save(out_dir, i, "vortex")
	print("VORTEX_ESTADOS corrida=", sprinted, "/79 quadros")
	player.call("place_at_spawn", Transform3D(Basis.IDENTITY, VIEW_POSITION))
	var snap := rig.get_node(^"Pivot") as Node3D
	rig.add_pitch(-snap.rotation_degrees.x + VIEW_PITCH_DEGREES)
	weapon.call("equip_by_id", &"lumen")
	for i in 19:
		await process_frame
	var reloading := 0
	for i in 87:
		if i == 23:
			weapon.magazine = 4
			weapon.request_reload()
		await RenderingServer.frame_post_draw
		if weapon.is_reloading():
			reloading += 1
		_save(out_dir, i, "lumen")
	print("LUMEN_ESTADOS recarga=", reloading, "/87 quadros")
	quit(0)


func _save(out_dir: String, index: int, tag: String) -> void:
	var image := root.get_texture().get_image()
	image.save_jpg(out_dir.path_join("%s_%04d.jpg" % [tag, index]), 0.93)
