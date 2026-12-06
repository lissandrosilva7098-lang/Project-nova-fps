extends Node
## Roteiro das capturas do assalto (carregado por tools/capture_assault.gd depois dos autoloads).

const SCENE := "res://world/missions/assault_zenith_core.tscn"
const SETTLE_FRAMES := 40

var _scene: WorldRoot
var _runner: MissionRunner
var _spawner: EncounterSpawner
var _label: Label
var _objective_text: String = ""
var _out_dir: String = ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() > 0 else "user://captures"
	DirAccess.make_dir_recursive_absolute(_out_dir)
	GameSettings.set_value(&"debug/performance_overlay", false)
	GameSettings.set_value(&"debug/input_diagnostics", false)
	EventBus.mission_objective_updated.connect(_on_objective)
	_scene = (load(SCENE) as PackedScene).instantiate() as WorldRoot
	_runner = _scene.get_node("Mission/MissionRunner") as MissionRunner
	_runner.auto_start = false
	_runner.mission_override = _fast_copy()
	get_tree().root.add_child(_scene)
	_spawner = _scene.get_node("Mission/Encounters") as EncounterSpawner
	_add_overlay()
	await _frames(SETTLE_FRAMES)
	_scene.player.get_health().invulnerable = true
	_runner.start()

	# 1. Entrada: o feixe âmbar no mirante oeste guia a exploração.
	await _shot("assalto_01_entrada", Vector3(0, 0.1, 26), 32.0, -2.0, false)
	EventBus.area_reached.emit(&"overlook_west")
	await _until(func() -> bool: return _runner.current_index == 1)
	# 2. Primeiro contato: a patrulha no setor oeste, vista do mirante.
	await _let_enemies_move(70)
	await _shot("assalto_02_patrulha", Vector3(-22, 1.6, -5), -35.0, -8.0, false)
	await _kill_until(2)
	# 3. Terminais sob pressão: terminal norte pronto (âmbar), ondas chegando.
	await _let_enemies_move(50)
	await _shot("assalto_03_terminal_norte", Vector3(16.5, 0.1, -21.5), 24.0, -6.0, false)
	(_runner.find_interactable(&"terminal_north") as Interactable).interact(_scene.player)
	await _shot("assalto_04_terminal_ativado_1p", Vector3(14.6, 0.1, -24.4), 10.0, -16.0, true)
	(_runner.find_interactable(&"terminal_east") as Interactable).interact(_scene.player)
	await _until(func() -> bool: return _runner.current_index == 3)
	# 4. Defesa do núcleo: núcleo âmbar pulsando, feixe e ondas.
	_scene.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -12)))
	await _let_enemies_move(90)
	await _shot("assalto_05_defesa_nucleo", Vector3(-2.5, 0.1, -11.5), -12.0, 3.0, false)
	await _kill_until(4, Vector3(0, 0.1, -12))
	# 5. Encontro final: a Guarda de Elite (provisória) sai do portal.
	await _let_enemies_move(80)
	await _shot("assalto_06_guarda_de_elite", Vector3(1.5, 0.1, -11), 0.0, 0.0, false)
	await _kill_until(5)
	# 6. Extração: feixe ciano no portal, núcleo protegido (ciano).
	await _shot("assalto_07_extracao", Vector3(-4.5, 0.1, -12.5), -14.0, 4.0, false)
	EventBus.area_reached.emit(&"extraction")
	await _frames(10)
	_objective_text = "Missão concluída: +1500 XP, Glaive Eclipse (estado %d)" % _runner.state
	await _shot("assalto_08_concluida", Vector3(-6, 0.1, -10), -25.0, 4.0, false)
	print("CAPTURA_MEDIDA vivos_pico=%d criados=%d" % [_spawner.get_peak_alive(), _spawner.get_total_spawned()])
	get_tree().quit(0)


func _fast_copy() -> MissionDefinition:
	var original := DataRegistry.get_definition(MissionDefinition.CATEGORY, &"assault_zenith_core") as MissionDefinition
	var fast := original.duplicate(true) as MissionDefinition
	fast.objective_transition_seconds = 0.1
	for objective: ObjectiveDefinition in fast.objectives:
		if objective.type == ObjectiveDefinition.Type.DEFEND:
			objective.duration_seconds = 40.0
		for wave: WaveDefinition in objective.waves:
			wave.delay_seconds = minf(wave.delay_seconds, 0.3)
	return fast


func _on_objective(_id: StringName, index: int, text: String, progress: int, goal: int) -> void:
	_objective_text = "Etapa %d: %s%s" % [index + 1, text, ("  %d/%d" % [progress, goal]) if goal > 0 else ""]


func _add_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	_label = Label.new()
	_label.position = Vector2(24, 64)
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	layer.add_child(_label)
	get_tree().root.add_child(layer)


func _shot(file_name: String, position: Vector3, yaw: float, pitch: float, first_person: bool) -> void:
	var player := _scene.player
	for enemy: Node in _spawner.get_alive_enemies():
		enemy.set_physics_process(false)
	player.place_at_spawn(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), position))
	var rig := player.get_camera_rig()
	rig.set_preview_perspective(CameraRig.Perspective.FIRST_PERSON if first_person else CameraRig.Perspective.THIRD_PERSON)
	var pivot := rig.get_node("Pivot") as Node3D
	rig.add_pitch(-pivot.rotation_degrees.x)
	rig.add_pitch(pitch)
	_label.text = "[captura] " + _objective_text
	await _frames(SETTLE_FRAMES)
	await RenderingServer.frame_post_draw
	var image := get_tree().root.get_texture().get_image()
	var path := _out_dir.path_join(file_name + ".jpg")
	image.save_jpg(path, 0.88)
	print("CAPTURA ", path, " ", image.get_size(), " ", _objective_text)
	for enemy: Node in _spawner.get_alive_enemies():
		enemy.set_physics_process(true)


func _let_enemies_move(frames: int) -> void:
	await _frames(frames)


func _kill_until(index: int, hold_at: Vector3 = Vector3.INF) -> void:
	for _i in 2400:
		if hold_at != Vector3.INF and _scene.player.global_position.distance_to(hold_at) > 2.0:
			_scene.player.place_at_spawn(Transform3D(Basis.IDENTITY, hold_at))
		for enemy: Node in _spawner.get_alive_enemies():
			var health := HealthComponent.find_on(enemy)
			if health != null and not health.is_dead:
				health.apply_damage(DamageInfo.create(100000.0))
		if _runner.current_index >= index:
			return
		await get_tree().physics_frame


func _until(predicate: Callable) -> void:
	for _i in 600:
		if predicate.call():
			return
		await get_tree().physics_frame


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
