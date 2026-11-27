extends SceneTree
## Capturas REAIS do protagonista renderizado pelo Godot (não são renders do Blender).
##
## Uso (precisa de renderizador de verdade, não --headless; confira "Forward Mobile" no log):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" \
##       godot --path . --rendering-method mobile --resolution 1280x720 \
##       --script res://tools/capture_protagonist.gd -- docs/capturas/fase3 [corpo|fp|tudo]
##
## Gera `protagonista_v2_*.jpg`:
## - corpo: frente, lados, costas (capa), 3/4, capacete (frente/lado/trás), poses de
##   combate (idle_combat, aim, shoot, reload) e a corrida (capa nas molas), com a
##   Vórtice Nêmesis presa ao `weapon.R`; e a folha `protagonista_v2_comparacao.jpg`
##   (em cima a ref. 3 do dono, embaixo as capturas na mesma ordem e direção);
## - fp: braços em 1ª pessoa (characters/preview/fp_arms_preview.tscn) em repouso,
##   disparo, recarga (tirando e encaixando) e corpo a corpo, pela câmera da prévia.
## As opções de depuração do `settings.cfg` (compartilhado) são restauradas no fim.

const PREVIEW := "res://characters/preview/protagonist_preview.tscn"
const FP_PREVIEW := "res://characters/preview/fp_arms_preview.tscn"
const REFERENCE := "res://docs/referencias/imagens/ref3_protagonista_vistas.png"
const WEAPON := "res://weapons/models/nemesis_vortex_model.tscn"
const SETTLE_FRAMES := 30
const TARGET := Vector3(0.0, 0.95, 0.0)
const DEBUG_KEYS: Array[StringName] = [&"debug/performance_overlay", &"debug/input_diagnostics"]

## nome, direção da câmera a partir do alvo (o modelo olha para -Z), distância, animação,
## tempo da animação (s), velocidade de deslocamento (m/s, para a capa), altura extra do alvo
const VIEWS := [
	["frente", Vector3(0, 0.04, -1), 3.4, &"idle", 0.0, 0.0, 0.0],
	["lado_direito", Vector3(1, 0.04, 0), 3.4, &"idle", 0.0, 0.0, 0.0],
	["lado_esquerdo", Vector3(-1, 0.04, 0), 3.4, &"idle", 0.0, 0.0, 0.0],
	["costas", Vector3(0, 0.06, 1), 3.4, &"idle", 0.0, 0.0, 0.0],
	["tres_quartos", Vector3(0.75, 0.12, -1), 3.0, &"idle", 0.4, 0.0, 0.0],
	["tres_quartos_costas", Vector3(-0.8, 0.15, 1), 3.0, &"idle", 0.4, 0.0, 0.0],
	["capacete", Vector3(0.45, 0.08, -1), 0.85, &"idle", 0.0, 0.0, 0.75],
	["capacete_lado", Vector3(1, 0.1, -0.15), 0.85, &"idle", 0.0, 0.0, 0.75],
	["capacete_tras", Vector3(-0.35, 0.25, 1), 0.85, &"idle", 0.0, 0.0, 0.75],
	["combate_espera", Vector3(0.8, 0.1, -1), 3.0, &"idle_combat", 0.5, 0.0, 0.0],
	["combate_mira", Vector3(0.8, 0.1, -1), 3.0, &"aim", 0.5, 0.0, 0.0],
	["combate_mira_perto", Vector3(-0.6, 0.15, -1), 1.5, &"aim", 0.5, 0.0, 0.42],
	["combate_disparo", Vector3(1, 0.1, -0.6), 3.0, &"shoot", 0.05, 0.0, 0.0],
	["combate_recarga", Vector3(0.9, 0.1, -1), 3.0, &"reload", 0.3, 0.0, 0.0],
	["corrida", Vector3(1, 0.08, 0.35), 3.2, &"run", 0.18, 6.0, 0.0],
]
## A ref. 3 tem, no alto, FRENTE / LADO ESQUERDO (olhando para a direita da imagem) /
## LADO DIREITO (olhando para a esquerda) / COSTAS; a folha usa a mesma direção de olhar.
const SHEET := ["frente", "lado_direito", "lado_esquerdo", "costas"]
const SHEET_REF_RECT := Rect2i(0, 0, 1536, 600)

## nome, animação, tempo (s)
const FP_VIEWS := [
	["fp_repouso", &"fp_idle", 0.6],
	["fp_disparo", &"fp_fire", 0.05],
	["fp_recarga_tira", &"fp_reload", 0.38],
	["fp_recarga_encaixa", &"fp_reload", 1.2],
	["fp_corpo_a_corpo", &"fp_melee", 0.24],
	["fp_corrida", &"fp_sprint", 0.2],
]

var _saved: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://captures"
	var mode: String = args[1] if args.size() > 1 else "tudo"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_quiet_debug()
	if mode != "fp":
		await _capture_body(out_dir)
	if mode != "corpo" and ResourceLoader.exists(FP_PREVIEW):
		await _capture_fp(out_dir)
	_restore_debug()
	quit(0)


## settings.cfg é compartilhado: desliga as sobreposições só durante a captura.
func _quiet_debug() -> void:
	var settings := root.get_node_or_null("GameSettings")
	if settings == null:
		return
	for key in DEBUG_KEYS:
		_saved[key] = settings.call("get_value", key)
		settings.call("set_value", key, false)


func _restore_debug() -> void:
	var settings := root.get_node_or_null("GameSettings")
	if settings == null:
		return
	for key: StringName in _saved:
		settings.call("set_value", key, _saved[key])
	settings.call("save_now")


func _capture_body(out_dir: String) -> void:
	var scene := (load(PREVIEW) as PackedScene).instantiate() as Node3D
	root.add_child(scene)
	var visual := scene.get_node("Protagonist") as CharacterVisual
	var camera := scene.get_node("Camera3D") as Camera3D
	_attach_weapon(visual)
	for _i in SETTLE_FRAMES:
		await process_frame
	print("TRIANGULOS ", visual.get_triangle_count(), " MALHAS ", visual.get_part_names())
	var shots := {}
	for view: Array in VIEWS:
		shots[view[0]] = await _capture_view(view, visual, camera, out_dir)
	_comparison_sheet(shots, out_dir)
	scene.queue_free()
	await process_frame


func _capture_view(view: Array, visual: CharacterVisual, camera: Camera3D, out_dir: String) -> Image:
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
	var path := out_dir.path_join("protagonista_v2_%s.jpg" % view[0])
	image.save_jpg(path, 0.9)
	print("CAPTURA ", path, " ", image.get_size(), " anim=", animation, " t=", at_time)
	return image


## Vórtice Nêmesis presa ao osso weapon.R como no jogo: GripRight na origem do osso.
func _attach_weapon(visual: CharacterVisual) -> void:
	var skeleton := visual.get_skeleton()
	if skeleton == null or skeleton.find_bone("weapon.R") < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = "weapon.R"
	skeleton.add_child(attachment)
	var weapon := (load(WEAPON) as PackedScene).instantiate() as Node3D
	weapon.position = -(weapon.get_node("GripRight") as Node3D).position
	attachment.add_child(weapon)


func _aim_camera(camera: Camera3D, body: Vector3, view: Array) -> void:
	var target := body + TARGET + Vector3(0, view[6], 0)
	var direction := (view[1] as Vector3).normalized()
	camera.global_position = target + direction * float(view[2])
	camera.look_at(target, Vector3.UP)


## Folha: ref. 3 (vistas do alto) em cima; as quatro capturas embaixo, mesmo tamanho.
func _comparison_sheet(shots: Dictionary, out_dir: String) -> void:
	var reference := Image.load_from_file(ProjectSettings.globalize_path(REFERENCE))
	if reference == null or reference.is_empty():
		print("AVISO referência não encontrada: ", REFERENCE)
		return
	reference.convert(Image.FORMAT_RGB8)
	var top := reference.get_region(SHEET_REF_RECT)
	var cell := Vector2i(SHEET_REF_RECT.size.x / SHEET.size(), SHEET_REF_RECT.size.y)
	var sheet := Image.create(SHEET_REF_RECT.size.x, SHEET_REF_RECT.size.y * 2 + 8, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.05, 0.05, 0.06))
	sheet.blit_rect(top, Rect2i(Vector2i.ZERO, top.get_size()), Vector2i.ZERO)
	for i in SHEET.size():
		var shot := shots.get(SHEET[i]) as Image
		if shot == null:
			continue
		shot.convert(Image.FORMAT_RGB8)
		var height := shot.get_height()
		var width := int(height * float(cell.x) / float(cell.y))
		var crop := shot.get_region(Rect2i((shot.get_width() - width) / 2, 0, width, height))
		crop.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(i * cell.x, cell.y + 8))
	var path := out_dir.path_join("protagonista_v2_comparacao.jpg")
	sheet.save_jpg(path, 0.9)
	print("CAPTURA ", path, " ", sheet.get_size())


## Braços em 1ª pessoa pela câmera da prévia (a raiz dos braços é o olho).
func _capture_fp(out_dir: String) -> void:
	var scene := (load(FP_PREVIEW) as PackedScene).instantiate() as Node3D
	root.add_child(scene)
	for _i in SETTLE_FRAMES:
		await process_frame
	var player := scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var camera := scene.get_node("Camera3D") as Camera3D
	for view: Array in FP_VIEWS:
		player.play(view[1], 0.0)
		player.seek(view[2], true)
		player.pause()
		for _i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := camera.get_viewport().get_texture().get_image()
		var path := out_dir.path_join("protagonista_v2_%s.jpg" % view[0])
		image.save_jpg(path, 0.9)
		print("CAPTURA ", path, " ", image.get_size(), " anim=", view[1], " t=", view[2])
	scene.queue_free()
	await process_frame
