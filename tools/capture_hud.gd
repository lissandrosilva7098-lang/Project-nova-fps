extends SceneTree
## Capturas REAIS do HUD de combate (Fase 3) e geração dos ícones das armas.
##
## Ícones (fundo transparente, renderizados pelo Godot a partir do modelo):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
##       --resolution 1280x720 --script res://tools/capture_hud.gd -- icons res://assets/ui/icons
## HUD na Arena Zênite (missão, chefe, interativo e habilidade simulados por sinal):
##   ... --resolution 2400x1080 --script res://tools/capture_hud.gd -- hud <pasta> <prefixo> <touch|kbm> <fps|tps>
## Confira "Forward Mobile" no log (sem Vulkan o Godot cai em OpenGL).

const ARENA := "res://world/arena/nova_arena.tscn"
const WEAPONS := ["nemesis_vortex", "zephyr_pulse"]
const ICON_RENDER_SIZE := Vector2i(1024, 512)
const ICON_MAX_SIZE := Vector2i(256, 96)
const SETTLE_FRAMES := 45
## Interativo de demonstração (o real é do mundo, em `world/interaction/`).
const FAKE_INTERACTABLE_SOURCE := """extends Area3D
var interaction_id: StringName = &"demo_terminal"
var prompt_text: String = "Ativar terminal de acesso"
var kind: StringName = &"terminal"
func _init() -> void:
	add_to_group(&"interactable")
func can_interact(_by: Node) -> bool:
	return true
func interact(_by: Node) -> void:
	pass
"""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "hud"
	if mode == "icons":
		await _make_icons(args[1] if args.size() > 1 else "res://assets/ui/icons")
	else:
		await _capture_hud(args[1] if args.size() > 1 else "user://captures",
			args[2] if args.size() > 2 else "hud_", args[3] if args.size() > 3 else "touch",
			args[4] if args.size() > 4 else "tps")
	quit(0)


# --- Ícones --------------------------------------------------------------------

func _make_icons(out_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var viewport := SubViewport.new()
	viewport.size = ICON_RENDER_SIZE
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.own_world_3d = true
	root.add_child(viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	environment.ambient_light_energy = 0.9
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	for rotation: Vector3 in [Vector3(-35.0, 60.0, 0.0), Vector3(-10.0, -120.0, 0.0)]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = rotation
		light.light_energy = 1.5 if rotation.y > 0.0 else 0.6
		viewport.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	camera.current = true
	for weapon_id: String in WEAPONS:
		var definition := load("res://resources/definitions/weapons/%s.tres" % weapon_id)
		var model := (load(String(definition.get("model_scene_path"))) as PackedScene).instantiate() as Node3D
		viewport.add_child(model)
		var bounds := _bounds(model)
		# Lado direito da arma (cano para a direita da imagem): câmera em +X olhando -X.
		var center := bounds.get_center()
		camera.size = maxf(bounds.size.z / 2.0 * 1.15, bounds.size.y * 1.15)
		camera.global_transform = Transform3D(Basis.IDENTITY, center + Vector3(3.0, 0.0, 0.0)).looking_at(center, Vector3.UP)
		for _i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		var used := image.get_used_rect()
		image = image.get_region(used)
		_stylize(image)
		var scale := minf(float(ICON_MAX_SIZE.x) / image.get_width(), float(ICON_MAX_SIZE.y) / image.get_height())
		image.resize(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
		var path := out_dir.path_join("weapon_%s.png" % weapon_id)
		image.save_png(ProjectSettings.globalize_path(path))
		print("ICONE ", path, " ", image.get_size(), " (recorte ", used, ")")
		model.queue_free()
		await process_frame


## Ícone de HUD: cores dessaturadas e clareadas (lê bem em painel escuro), alfa intacto.
static func _stylize(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a <= 0.0:
				continue
			var luma := color.get_luminance()
			var tinted := Color(color.r, color.g, color.b).lerp(Color(luma, luma, luma), 0.55)
			tinted = tinted.lerp(Color(0.92, 0.97, 1.0), 0.35)
			image.set_pixel(x, y, Color(tinted.r, tinted.g, tinted.b, color.a))


static func _bounds(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.name == "MuzzleFlash" or mesh.mesh == null:
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result


# --- HUD na arena --------------------------------------------------------------

func _capture_hud(out_dir: String, prefix: String, scheme: String, perspective: String) -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings := root.get_node("GameSettings")
	# As opções mexidas aqui são gravadas em user://: devolvidas no fim da captura.
	var saved := {}
	for key: StringName in [&"debug/performance_overlay", &"debug/input_diagnostics", &"controls/touch_controls_mode", &"camera/perspective"]:
		saved[key] = settings.call("get_value", key)
	settings.set_value(&"debug/performance_overlay", false)
	settings.set_value(&"debug/input_diagnostics", false)
	settings.set_value(&"controls/touch_controls_mode", "always" if scheme == "touch" else "never")
	settings.set_value(&"camera/perspective", "first_person" if perspective == "fps" else "third_person")
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for _i in SETTLE_FRAMES:
		await process_frame
	var player := arena.get("player") as Node3D
	for enemy: Node in arena.find_children("*", "CharacterBody3D", true, false):
		if enemy != player:
			enemy.set_physics_process(false)
	var input_service := root.get_node("InputService")
	if scheme == "touch":
		# Um toque de verdade põe o InputService no esquema de toque.
		var finger := InputEventScreenTouch.new()
		finger.pressed = true
		finger.position = Vector2(5.0, 5.0)
		Input.parse_input_event(finger)
		await process_frame
		var lift := InputEventScreenTouch.new()
		lift.position = Vector2(5.0, 5.0)
		Input.parse_input_event(lift)
		await process_frame
	else:
		var motion := InputEventMouseMotion.new()
		motion.device = InputEvent.DEVICE_ID_MOUSE
		motion.relative = Vector2(0.1, 0.0)
		Input.parse_input_event(motion)
	print("ESQUEMA ", input_service.get("current_scheme"))
	var rig = player.call("get_camera_rig")
	rig.call("set_preview_perspective", 0 if perspective == "fps" else 1)
	player.global_position = Vector3(0.0, 0.1, 12.0)
	# Interativo de demonstração logo à frente.
	var script := GDScript.new()
	script.source_code = FAKE_INTERACTABLE_SOURCE
	script.reload()
	var terminal := Area3D.new()
	terminal.set_script(script)
	arena.add_child(terminal)
	terminal.global_position = player.global_position + Vector3(0.3, 1.0, -1.5)
	var bus := root.get_node("EventBus")
	bus.emit_signal(&"mission_started", &"assault_zenith_core")
	bus.emit_signal(&"mission_objective_updated", &"assault_zenith_core", 0, "Elimine os rastreadores na praça do núcleo", 3, 8)
	bus.emit_signal(&"boss_encounter_started", &"warden_colossus", "Colosso Guardião")
	bus.emit_signal(&"boss_health_changed", &"warden_colossus", 1000.0, 1000.0)
	bus.emit_signal(&"boss_health_changed", &"warden_colossus", 640.0, 1000.0)
	bus.emit_signal(&"boss_phase_changed", &"warden_colossus", 1, 0.64)
	bus.emit_signal(&"level_up", 4)
	bus.emit_signal(&"xp_gained", 120, 1340)
	var weapon = player.call("get_weapon")
	weapon.set("magazine", 21)
	weapon.emit_signal(&"ammo_changed", 21, weapon.get("reserve"))
	for _i in 30:
		await process_frame
	# Habilidade 1 em recarga (radial), mostrada sem habilidade definida ainda.
	var hud := arena.find_child("GameplayHud", true, false)
	var touch := arena.find_child("TouchControls", true, false)
	var state = hud.call("get_ability_state", 1)
	state.call("start", 10.0)
	state.call("advance", 4.0)
	if touch != null:
		var button = (touch.call("get_elements") as Dictionary)[&"ability_1"]
		button.call("get_cooldown").call("start", 10.0)
		button.call("get_cooldown").call("advance", 4.0)
		button.call("queue_redraw")
	# Um golpe vindo da esquerda para o indicador de direção do dano.
	var attacker := Node3D.new()
	arena.add_child(attacker)
	attacker.global_position = player.global_position + Vector3(-6.0, 1.0, 1.0)
	var info := DamageInfo.create(8.0, attacker)
	player.call("get_health").call("apply_damage", info)
	for _i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(prefix + ".jpg")
	image.save_jpg(path, 0.88)
	print("CAPTURA ", path, " ", image.get_size())
	for key: StringName in saved:
		settings.set_value(key, saved[key])
