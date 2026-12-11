extends SceneTree
## Automated integration smoke test. Run from the project root with a clean XDG
## data directory: godot --headless --path . --fixed-fps 60 --script
## res://tools/qa_r217_weapon_profiles.gd -- /absolute/output
## Run graphically for frames with --capture. Distances below are bone probes,
## not a skin/receiver intersection test. Inspect both sides separately.

const PILOTS: Array[StringName] = [&"challenger", &"vesper", &"point"]
const UNSUPPORTED: StringName = &"lumen"
var player: CharacterBody3D
var rig: Node
var weapon: Node
var arms: Node
var blade: Node
var shared_id := 0
var failures: Array[String] = []
var rows: Array[String] = []
var observed: Dictionary = {}
var prev := {}
var frame := 0
var output := "/tmp/nova-r217-qa"
var capture := false
var graphics := false
var shots := 0
var events: Array[StringName] = []
var profile_ids := {}
var worst_step := 0.0
var worst_camera_step := 0.0
var worst_bend := Vector2.ZERO
var bad_visible_frames := 0
var bad_shape_frames := 0
var bad_profile_frames := 0
var reload_signals := Vector4i.ZERO
var reload_rows: Array[String] = []
var require_motion := false
var require_r220 := false


func _initialize() -> void:
	create_timer(65.0).timeout.connect(func():
		printerr("QA_FAIL: tempo limite do teste; confirme script e --fixed-fps 60")
		quit(5))
	_main.call_deferred()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and not args[0].begins_with("--"):
		output = args[0]
	graphics = DisplayServer.get_name() != "headless"
	capture = graphics and args.has("--capture")
	require_r220 = args.has("--r220")
	require_motion = args.has("--r219") or require_r220
	DirAccess.make_dir_recursive_absolute(output)
	var settings := root.get_node("GameSettings")
	var previous_auto: Variant = settings.call("get_value", &"controls/auto_fire")
	settings.call("set_value", &"controls/auto_fire", false)
	var arena_scene := load("res://world/arena/nova_arena.tscn") as PackedScene
	if arena_scene == null:
		_fail("Cena da Arena Zênite indisponível")
		_finish(settings, previous_auto)
		return
	var arena := arena_scene.instantiate()
	root.add_child(arena)
	await _settle(12)
	player = arena.get("player") as CharacterBody3D
	if player == null:
		_fail("Jogador da arena não inicializou")
		_finish(settings, previous_auto)
		return
	for e: Node in arena.find_children("*", "CharacterBody3D", true, false):
		if e != player:
			e.set_physics_process(false)
	rig = player.call("get_camera_rig") as Node
	weapon = player.call("get_weapon") as Node
	arms = player.find_child("FpsArmRig", true, false)
	blade = player.get_node_or_null(^"Katana")
	if rig == null or weapon == null or arms == null:
		_fail("Rig, controlador ou viewmodel ausente")
		_finish(settings, previous_auto)
		return
	weapon.connect("reload_started", func(_duration: float): reload_signals.x += 1)
	weapon.connect("reload_inserted", func(): reload_signals.y += 1)
	weapon.connect("reload_finished", func(): reload_signals.z += 1)
	weapon.connect("reload_cancelled", func(): reload_signals.w += 1)
	weapon.connect("fired", func(_definition: Resource): shots += 1)
	weapon.connect("weapon_equipped", func(definition: Resource): events.append(definition.id))
	var wanted: Array[StringName] = PILOTS.duplicate()
	wanted.append(UNSUPPORTED)
	weapon.call("set_loadout", wanted)
	_expect(weapon.call("equip_by_id", &"challenger"), "equipar Challenger da definição real")
	rig.call("set_preview_perspective", 0)
	player.call("place_at_spawn", Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 12.0)))
	var pivot := rig.get_node_or_null(^"Pivot") as Node3D
	if pivot != null:
		rig.call("add_pitch", -pivot.rotation_degrees.x - 2.0)
	await _settle(20)
	await _phase("idle_challenger", 24)
	_expect_state("idle_challenger", &"fp_idle")

	Input.action_press(&"move_forward")
	await _phase("walk", 38)
	_expect(observed["walk"].speed >= 0.25, "caminhada movimentou o jogador")
	Input.action_press(&"sprint")
	await _phase("sprint", 40)
	_expect(observed["sprint"].sprint > 0, "corrida ativou no rig")
	_expect_state("sprint", &"fp_sprint")
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await _phase("stop", 30)
	_expect_state("stop", &"fp_idle")
	_expect(observed["stop"].end_speed <= 0.25, "locomoção chegou à parada")
	Input.action_press(&"jump")
	await _phase("jump", 2)
	Input.action_release(&"jump")
	await _phase("landing", 100)
	_expect(observed["jump"].air + observed["landing"].air > 0, "salto saiu do chão")
	_expect(player.is_on_floor(), "salto retornou ao chão")

	await _exercise_weapon(&"challenger")
	await _switch(1, &"vesper")
	await _exercise_weapon(&"vesper")
	await _switch(2, &"point")
	await _exercise_weapon(&"point")
	await _switch(0, &"challenger")
	await _phase("return_challenger", 18)
	_expect_state("return_challenger", &"fp_idle")

	await _switch(3, UNSUPPORTED)
	await _phase("unsupported", 18)
	_expect(shared_id != 0, "malha R217 foi selecionada para o conjunto piloto")
	await _switch(0, &"challenger")
	var loadout: RefCounted = root.get_node("PlayerData").get("loadout")
	var prior_blade: StringName = loadout.call("get_equipped", &"glaive")
	loadout.call("set_slot_unchecked", &"glaive", &"crimson_katana")
	await _settle(32)
	if blade != null and blade.has_method("toggle_drawn") and blade.call("toggle_drawn"):
		await _phase("blade_drawn", 32)
		_expect_state("blade_drawn", &"fp_melee")
		blade.call("cancel")
		await _phase("blade_return", 28)
	else:
		_fail("lâmina equipada não ativou")
	loadout.call("set_slot_unchecked", &"glaive", prior_blade)
	_expect(bad_visible_frames == 0, "nunca renderiza zero ou dois rigs de braços com o viewmodel ativo")
	_expect(bad_profile_frames == 0, "R217 compartilhada nos perfis piloto; fallback permanece nas outras armas")
	_expect(bad_shape_frames == 0, "juntas monitoradas finitas e segmentos com comprimentos estáveis")
	_finish(settings, previous_auto)


func _exercise_weapon(id: StringName) -> void:
	var tag := String(id)
	var definition: Resource = weapon.get("definition")
	var field_registered := "fps_grip_profile" in definition
	_expect(field_registered, "WeaponDefinition expõe calibração opcional: " + tag)
	if field_registered:
		var profile: Resource = definition.get("fps_grip_profile")
		_expect(profile != null, "arma piloto tem recurso de calibração: " + tag)
		if profile != null:
			var profile_id := profile.get_instance_id()
			_expect(not profile_ids.has(profile_id), "cada arma usa sua própria calibração: " + tag)
			profile_ids[profile_id] = id
			var vm: Node3D = weapon.call("get_view_model")
			for property in ["dominant_anchor", "support_anchor"]:
				var path: NodePath = profile.get(property)
				_expect(vm != null and not path.is_empty() and vm.get_node_or_null(path) is Node3D,
					"marcador %s existe no modelo real de %s" % [String(property), tag])
	Input.action_press(&"aim")
	await _phase("aim_" + tag, 30)
	_expect(observed["aim_" + tag].aim > 0, "mira ativa: " + tag)
	var checked_weapon: Resource = weapon.get("definition")
	var rounds := int(weapon.get("magazine"))
	var last := shots
	Input.action_press(&"fire")
	await _phase("fire_" + tag, 24)
	Input.action_release(&"fire")
	Input.action_release(&"aim")
	var spent := rounds - int(weapon.get("magazine"))
	_expect(spent == shots - last and spent > 0, "disparo real decrementa a munição: " + tag)
	_expect(spent == 1 if int(checked_weapon.fire_mode) == 0 else spent > 1, "modo de disparo conservado: " + tag)
	_expect_state("fire_" + tag, &"fp_fire")
	await _phase("release_" + tag, 16)
	var mag_before := int(weapon.get("magazine"))
	var reserve_before := int(weapon.get("reserve"))
	var capacity := int(checked_weapon.magazine_size)
	var infinite := bool(checked_weapon.call("has_unlimited_reserve"))
	var recovered := capacity - mag_before if infinite else mini(capacity - mag_before, reserve_before)
	if recovered <= 0:
		_fail("recarga não exercitada com munição válida: " + tag)
		return
	await _detailed_reload(checked_weapon, mag_before, reserve_before)

func _detailed_reload(checked: Resource, rounds_before: int, reserve_before: int) -> void:
	var id: StringName = checked.id
	var tag := String(id)
	var profile: Resource = checked.get("fps_grip_profile")
	var model := weapon.call("get_view_model") as Node3D
	var part := model.find_child("Magazine", true, false) as Node3D
	var animator: Node = weapon.call("get_view_model_animator")
	var body_animator: Node = weapon.call("get_body_model_animator")
	var has_profile_motion := profile != null and "reload_motion" in profile
	var motion: Resource = profile.get("reload_motion") if has_profile_motion else null
	_expect(part != null and animator != null, "malha móvel e animador encontrados: " + tag)
	if require_motion:
		_expect(motion != null, "recurso R219 atribuído: " + tag)
	if part == null or animator == null:
		return
	var insert_at := float(checked.reload_insert_fraction)
	if motion != null:
		_check_authored_phases(motion, id, insert_at)
	var fps_rest := part.transform
	var body_part: Node3D = body_animator.get("_magazine") if body_animator != null else null
	var body_rest: Transform3D = body_part.transform if body_part != null else Transform3D.IDENTITY
	var old := _signals()
	_expect(bool(weapon.call("request_reload")), "recarga detalhada aceita: " + tag)
	var trace := await _collect_reload(checked, "complete", part, fps_rest, animator, body_part, body_rest, body_animator, motion)
	_expect(_signals() - old == Vector4i(1, 1, 1, 0), "sinais início→encaixe→fim, uma vez cada: " + tag)
	_expect(trace.eject and trace.hidden and trace.appear and trace.returning,
		"peça viajou, sumiu, reapareceu e retornou ao encaixe: " + tag)
	_expect(0.0 <= trace.first_hidden and trace.first_hidden < trace.first_return, "janela escondida antes da reposição: " + tag)
	_expect(trace.pre_finish_ammo_ok, "munição não é creditada antes do sinal final: " + tag)
	_expect(trace.outside_clip == 0, "clipe da mão acompanha relógio de recarga: " + tag)
	_expect(trace.bad_offset == 0 and trace.bad_visible == 0, "pose/visibilidade do animador seguem dados R219: " + tag)
	_expect(trace.bad_body == 0, "terceira pessoa mantém via legada original: " + tag)
	_expect(_at_rest(part, fps_rest), "peça visível e recolocada depois de concluir: " + tag)
	var capacity := int(checked.magazine_size)
	var unlimited := bool(checked.call("has_unlimited_reserve"))
	var taken := capacity - rounds_before if unlimited else mini(capacity - rounds_before, reserve_before)
	_expect(int(weapon.get("magazine")) == rounds_before + taken and int(weapon.get("reserve")) == reserve_before - (0 if unlimited else taken),
		"mesmos resultados de munição e reserva: " + tag)
	print("QA_R219_TRACE ", tag, " ", trace)

	for case in ["before_eject", "while_hidden", "post_seat", "switch_hidden"]:
		if int(weapon.get("magazine")) >= capacity:
			# Deplete with a real player input, not production state changes.
			Input.action_press(&"fire")
			await _settle(4)
			Input.action_release(&"fire")
			await _settle(18)
		var old_counts := Vector2i(int(weapon.get("magazine")), int(weapon.get("reserve")))
		var cancel_signals := _signals()
		if not bool(weapon.call("request_reload")):
			_fail("preparação de cancelamento não aceita: %s / %s" % [tag, case])
			continue
		var reached := false
		for i in ceili(float(checked.reload_seconds) * 60.0):
			await _next()
			var p := float(weapon.call("get_reload_progress"))
			if not bool(weapon.call("is_reloading")):
				break
			reached = ((p > 0.025 and p < 0.07) if case == "before_eject" else
				(p >= insert_at + 0.025) if case == "post_seat" else not part.is_visible_in_tree())
			if reached:
				break
		_expect(reached, "fase de cancelamento atingida: %s / %s" % [tag, case])
		if case == "switch_hidden":
			var from_slot := PILOTS.find(id)
			var to_slot := (from_slot + 1) % PILOTS.size()
			_expect(bool(weapon.call("switch_to_slot", to_slot)), "troca real durante recarga: " + tag)
			_expect(_at_rest(part, fps_rest), "peça volta antes de ocultar arma antiga na troca: " + tag)
			await _settle(47)
			_expect(weapon.get("definition").id == PILOTS[to_slot], "troca terminou na arma esperada: " + tag)
			_expect(bool(weapon.call("switch_to_slot", from_slot)), "retorno à arma interrompida: " + tag)
			await _settle(47)
			model = weapon.call("get_view_model")
			part = model.find_child("Magazine", true, false) as Node3D
		else:
			weapon.call("cancel_reload")
			await _settle(22)
		var emitted := _signals() - cancel_signals
		_expect(emitted == Vector4i(1, 1 if case == "post_seat" else 0, 0, 1),
			"cancelamento emite sinais esperados sem concluir: %s / %s" % [tag, case])
		_expect(not bool(weapon.call("is_reloading")) and Vector2i(int(weapon.get("magazine")), int(weapon.get("reserve"))) == old_counts,
			"cancelamento não consome nem repõe munição: %s / %s" % [tag, case])
		_expect(part != null and _at_rest(part, fps_rest), "cancelamento restaura peça e visibilidade: %s / %s" % [tag, case])
		_expect(StringName(arms.call("get_clip")) == &"fp_idle" and absf(float(arms.get("_mag_contact_weight"))) < 0.001,
			"cancelamento limpa gesto/contato: %s / %s" % [tag, case])

	await _third_person_stock(checked)


func _check_authored_phases(motion: Resource, id: StringName, seat: float) -> void:
	var extras := PackedStringArray(["phase_points", "stage", "palm_gate", "palm_clearance", "finger_open", "weapon_pose"])
	var has_extras := true
	for method in extras:
		has_extras = has_extras and motion.has_method(method)
		if require_r220:
			_expect(motion.has_method(method), "%s: método de fase %s" % [id, method])
	var phases: Variant = motion.call("phase_points", seat) if has_extras else {}
	var first_movement := -1.0
	var first_latch := -1.0
	var first_hidden := -1.0
	var first_reappear := -1.0
	var low_grip := 1.0
	var ground_grip := 0.0
	var offscreen_gate := 0.0
	var transitions := 0
	var bad_finiteness := 0
	var bad_bounds := 0
	var bad_stages := 0
	var extra_motion := 0.0
	var extra_fingers := 0.0
	var extra_pose := 0.0
	var max_part_step := 0.0
	var max_part_rotation_step := 0.0
	var stages := {}
	var last_stage := 0
	var prev := Transform3D.IDENTITY
	var prev_visible := true
	const SAMPLES := 480
	for i in range(SAMPLES + 1):
		var p := float(i) / float(SAMPLES)
		var transform: Transform3D = motion.call("magazine", p, seat)
		var visible := bool(motion.call("piece_visible", p, seat))
		var grip := float(motion.call("grip", p, seat))
		var support := float(motion.call("support", p, seat))
		bad_finiteness += int(not transform.is_finite() or not is_finite(grip) or not is_finite(support))
		bad_bounds += int(grip < -0.0001 or grip > 1.0001 or support < -0.0001 or support > 1.0001)
		if grip > 0.95 and first_latch < 0:
			first_latch = p
		if transform.origin.length() >= 0.002 and visible and first_movement < 0:
			first_movement = p
		if visible and p < seat and transform.origin.length() >= 0.002:
			low_grip = minf(low_grip, grip)
		if p >= seat and p < seat + 0.015:
			ground_grip = maxf(ground_grip, grip)
		if visible != prev_visible:
			transitions += 1
			if visible:
				first_reappear = p
			else:
				first_hidden = p
		if i > 0:
			max_part_step = maxf(max_part_step, transform.origin.distance_to(prev.origin))
			max_part_rotation_step = maxf(max_part_rotation_step, rad_to_deg(prev.basis.get_rotation_quaternion().angle_to(transform.basis.get_rotation_quaternion())))
		prev = transform
		prev_visible = visible
		if has_extras:
			var gate := float(motion.call("palm_gate", p, seat))
			var stage := int(motion.call("stage", p, seat))
			var clearance: Vector3 = motion.call("palm_clearance", p, seat)
			var fingers: Variant = motion.call("finger_open", p, seat)
			var pose: Vector3 = motion.call("weapon_pose", p, seat)
			stages[stage] = true
			bad_stages += int(stage < last_stage or stage < 0 or stage > 8)
			last_stage = stage
			bad_finiteness += int(not clearance.is_finite() or not pose.is_finite() or not is_finite(gate))
			bad_bounds += int(gate < -0.0001 or gate > 1.0001)
			if not visible:
				offscreen_gate = maxf(offscreen_gate, gate)
			extra_motion = maxf(extra_motion, clearance.length())
			extra_pose = maxf(extra_pose, pose.length())
			if fingers is float or fingers is int:
				bad_finiteness += int(not is_finite(float(fingers)))
				bad_bounds += int(float(fingers) < -0.0001 or float(fingers) > 1.0001)
				extra_fingers = maxf(extra_fingers, float(fingers))
	var rest_at_seat: Transform3D = motion.call("magazine", seat, seat)
	_expect(bad_finiteness == 0 and bad_bounds == 0, "amostras finitas/calibradas de recarga: " + String(id))
	_expect(transitions == 2 and first_hidden < first_reappear and first_reappear < seat,
		"uma única janela vazia antes do encaixe: " + String(id))
	_expect(first_latch > 0.0 and first_latch < first_movement and low_grip > 0.85 and ground_grip > 0.85,
		"pegada precede transporte e persiste até assentar: " + String(id))
	_expect(rest_at_seat.is_equal_approx(Transform3D.IDENTITY), "encaixe coincide exatamente com posição de repouso: " + String(id))
	_expect(max_part_step < 0.016 and max_part_rotation_step < 2.8, "sem saltos na curva da peça (480 subdivisões): " + String(id))
	if require_r220:
		_expect(has_extras and bad_stages == 0 and stages.size() == 9, "nove etapas ordenadas sem voltas: " + String(id))
		_expect(extra_motion > 0.004 and extra_pose > 1.0, "trajetória livre e apresentação têm deslocamento próprio: " + String(id))
	print("QA_R220_PHASES ", id, " ", JSON.stringify({
		"landmarks": phases, "latch": first_latch, "move": first_movement, "hide": first_hidden, "replace": first_reappear,
		"seat": seat, "minimum_grip_in_motion": low_grip, "seat_grip": ground_grip, "last_stage": last_stage,
		"stage_count": stages.size(), "peak_free_palm_m": extra_motion, "peak_weapon_degrees": extra_pose,
		"peak_finger_open": extra_fingers, "peak_gate_hidden": offscreen_gate, "max_part_step_m": max_part_step,
		"max_part_rotation_step_deg": max_part_rotation_step}))


func _third_person_stock(checked: Resource) -> void:
	var tag := String(checked.id)
	rig.call("set_preview_perspective", 1)
	await _settle(36)
	var vm: Node3D = weapon.call("get_view_model")
	var body: Node3D = weapon.call("get_body_model")
	var anim: Node = weapon.call("get_body_model_animator")
	var part: Node3D = anim.get("_magazine") if anim != null else null
	var view_correct := body != null and body.is_visible_in_tree() and vm != null and not vm.is_visible_in_tree()
	_expect(view_correct and part != null, "3P câmera ativa com arma do corpo e sem viewmodel FPS: " + tag)
	if not view_correct or part == null:
		rig.call("set_preview_perspective", 0)
		await _settle(28)
		return
	var rest := part.transform
	var fraction := float(checked.reload_insert_fraction)
	var started := bool(weapon.call("request_reload"))
	_expect(started, "recarga real com a câmera 3P: " + tag)
	var frames_3p := 0
	var bad_3p := 0
	var hidden_3p := 0
	for i in ceili(float(checked.reload_seconds) * 60.0) + 2:
		await _next()
		if not bool(weapon.call("is_reloading")):
			break
		var p := float(anim.call("_reload_progress"))
		var pose: Vector3 = anim.call("magazine_pose", p, fraction, false)
		var local := rest.affine_inverse() * part.transform
		bad_3p += int(absf(local.origin.y + pose.x) > 0.001 or part.visible != (pose.z > 0.5))
		hidden_3p += int(not part.visible)
		frames_3p += 1
	_expect(frames_3p > 30 and hidden_3p > 0 and bad_3p == 0 and _at_rest(part, rest),
		"recarga 3P completa mantém trajetória/visibilidade legadas: " + tag)
	print("QA_R219_3P ", tag, " frames=", frames_3p, " hidden=", hidden_3p, " mismatch=", bad_3p)
	rig.call("set_preview_perspective", 0)
	await _settle(40)


func _collect_reload(checked: Resource, tag: String, part: Node3D, rest: Transform3D, animator: Node, body_part: Node3D, body_rest: Transform3D, body_animator: Node, motion: Resource) -> Dictionary:
	var insert_at := float(checked.reload_insert_fraction)
	var counts := Vector2i(int(weapon.get("magazine")), int(weapon.get("reserve")))
	var results := {"eject":false, "hidden":false, "appear":false, "returning":false,
		"first_hidden":-1.0, "first_return":-1.0, "outside_clip":0, "bad_offset":0, "bad_visible":0, "bad_body":0,
		"pre_finish_ammo_ok":true, "max_pose_error":0.0, "max_quat_error":0.0, "max_palm_gap_m":0.0,
		"max_right_gap_while_loaded_m":0.0, "max_rigid_contact_gap_m":0.0,
		"min_latched_frames":0, "max_seat_late_frac":0.0, "stages_sampled":{}, "left_screen_bad_while_latched":0,
		"peak_visible_wrist_bend_deg":0.0, "peak_visible_latched_wrist_bend_deg":0.0}
	var sk: Skeleton3D = arms.get("_r217_skeleton")
	var vf_model := weapon.call("get_view_model") as Node3D
	var g_right := vf_model.get_node_or_null(^"GripRight") as Node3D
	var g_left := vf_model.get_node_or_null(^"GripLeft") as Node3D
	var profile: Resource = checked.get("fps_grip_profile")
	var bounds: AABB = arms.get("_magazine_bounds")
	var model_palm_mark: Vector3 = profile.get("magazine_palm_mark") if profile != null else Vector3(0.5, 0.5, 0.5)
	var contact := bounds.position + model_palm_mark * bounds.size
	var prev_palm := Vector3.INF
	var max_live_step := Vector3.ZERO
	for i in ceili(float(checked.reload_seconds) * 60.0) + 2:
		await _next()
		if not bool(weapon.call("is_reloading")):
			break
		var p := float(animator.call("_reload_progress"))
		var active := part.visible
		var actual := rest.affine_inverse() * part.transform
		var rest_dist := actual.origin.length()
		var grip := float(arms.get("_mag_contact_weight"))
		results.pre_finish_ammo_ok = results.pre_finish_ammo_ok and counts == Vector2i(int(weapon.get("magazine")), int(weapon.get("reserve")))
		results.outside_clip += int(StringName(arms.call("get_clip")) != &"fp_reload")
		if not results.hidden:
			results.eject = results.eject or active and rest_dist > 0.01
			if not active:
				results.hidden = true
				results.first_hidden = p
		elif not results.appear and active and p < insert_at:
			results.appear = true
			results.first_return = p
		if active and p > insert_at + 0.03 and rest_dist < 0.010:
			results.returning = true
		var predict_err := -1.0
		var pose_angle := -1.0
		if motion != null:
			var predicted: Transform3D = motion.call("magazine", p, insert_at)
			predict_err = actual.origin.distance_to(predicted.origin)
			pose_angle = rad_to_deg(actual.basis.orthonormalized().get_rotation_quaternion().angle_to(predicted.basis.orthonormalized().get_rotation_quaternion()))
			results.max_pose_error = maxf(results.max_pose_error, predict_err)
			results.max_quat_error = maxf(results.max_quat_error, pose_angle)
			results.bad_offset += int(predict_err > 0.001 or pose_angle > 0.5)
			results.bad_visible += int(active != bool(motion.call("piece_visible", p, insert_at)))
		if body_part != null:
			var tp := float(body_animator.call("_reload_progress"))
			var legacy: Vector3 = body_animator.call("magazine_pose", tp, insert_at, false)
			var local := body_rest.affine_inverse() * body_part.transform
			results.bad_body += int(absf(local.origin.y + legacy.x) > 0.001 or body_part.visible != (legacy.z > 0.5))
		var palm_gap := -1.0
		var hand_diff := -1.0
		var resume_gap := -1.0
		var fingers := PackedFloat32Array()
		var stage := int(motion.call("stage", p, insert_at)) if motion != null and motion.has_method("stage") else -1
		var palm_step := -1.0
		var wrist_bend := -1.0
		var wrist_local := Transform3D.IDENTITY
		var palm_screen := Vector2(-2.0, -2.0)
		results.stages_sampled[stage] = true
		if p >= insert_at and p <= insert_at + 0.02:
			results.max_seat_late_frac = maxf(results.max_seat_late_frac, rest_dist)
		if sk != null and bounds.has_volume():
			var h := sk.find_bone(&"hand.L")
			var l := sk.find_bone(&"forearm.L")
			if h >= 0 and l >= 0:
				var wrist := sk.get_bone_global_pose(h)
				var forearm := sk.get_bone_global_pose(l)
				wrist_bend = rad_to_deg((wrist.origin - forearm.origin).angle_to(wrist.basis.y))
				wrist_local = vf_model.global_transform.affine_inverse() * sk.global_transform * wrist
				if active:
					results.peak_visible_wrist_bend_deg = maxf(results.peak_visible_wrist_bend_deg, wrist_bend)
					if grip > 0.85:
						results.peak_visible_latched_wrist_bend_deg = maxf(results.peak_visible_latched_wrist_bend_deg, wrist_bend)
			var lp := _palm(sk, &"hand.L", Vector3(0.0, 0.05, -0.026))
			var rp := _palm(sk, &"hand.R", Vector3(0.0, 0.05, -0.030))
			palm_gap = lp.distance_to(part.to_global(contact))
			var local_palm := vf_model.to_local(lp)
			if prev_palm.is_finite():
				palm_step = prev_palm.distance_to(local_palm)
				max_live_step.x = maxf(max_live_step.x, palm_step)
				if not active:
					max_live_step.y = maxf(max_live_step.y, palm_step)
				if active and grip > 0.85:
					max_live_step.z = maxf(max_live_step.z, palm_step)
			prev_palm = local_palm
			hand_diff = rp.distance_to(g_right.global_position) if g_right != null else -1.0
			resume_gap = lp.distance_to(g_left.global_position) if g_left != null else -1.0
			if active and grip > 0.85:
				results.min_latched_frames += 1
				var cam := root.get_camera_3d()
				if cam != null:
					var pos := cam.unproject_position(lp)
					palm_screen = pos / root.get_visible_rect().size
					results.left_screen_bad_while_latched += int(cam.is_position_behind(lp) or not root.get_visible_rect().has_point(pos))
				results.max_rigid_contact_gap_m = maxf(results.max_rigid_contact_gap_m, palm_gap)
			results.max_right_gap_while_loaded_m = maxf(results.max_right_gap_while_loaded_m, hand_diff)
			for finger in ["thumb.02.L", "index.03.L", "middle.03.L", "ring.03.L", "pinky.03.L"]:
				var j := sk.find_bone(StringName(finger))
				if j >= 0:
					var local := part.to_local(sk.to_global(sk.get_bone_global_pose(j).origin))
					fingers.append(_aabb_distance(local, bounds))
		reload_rows.append("%s,%s,%d,%.6f,%s,%d,%.6f,%.6f,%.5f,%.5f,%.5f,%.5f,%.5f,%d,%d,%s,%d,%.5f,%.4f,%.5f,%.5f,%.5f,%.5f,%.5f" % [
			checked.id, tag, i, p, str(arms.call("get_clip")), int(active), rest_dist, predict_err, pose_angle,
			grip, palm_gap, hand_diff, resume_gap, int(weapon.get("magazine")), int(weapon.get("reserve")),
			";".join(Array(fingers).map(func(x): return "%.5f" % x)), stage, palm_step, wrist_bend, wrist_local.origin.x, wrist_local.origin.y, wrist_local.origin.z, palm_screen.x, palm_screen.y])
		if capture and i % 2 == 0:
			root.get_texture().get_image().save_jpg(output.path_join("reload-%s-%03d.jpg" % [checked.id, i]), 0.93)
	_expect(results.min_latched_frames > 12, "rastreamento de contato ativo em vários quadros: " + String(checked.id))
	if require_r220:
		_expect(results.stages_sampled.size() >= 8 and results.max_seat_late_frac < 0.001, "estágios renderizados e peça firme no encaixe: " + String(checked.id))
	results.max_palm_step_weaponspace_m = max_live_step.x
	results.max_palm_step_hidden_m = max_live_step.y
	results.max_palm_step_latched_m = max_live_step.z
	return results


func _at_rest(part: Node3D, rest: Transform3D) -> bool:
	return is_instance_valid(part) and part.visible and part.transform.is_equal_approx(rest)


func _palm(sk: Skeleton3D, label: StringName, offset: Vector3) -> Vector3:
	var b := sk.find_bone(label)
	return sk.to_global(sk.get_bone_global_pose(b) * offset) if b >= 0 else Vector3.ZERO


func _aabb_distance(point: Vector3, bounds: AABB) -> float:
	return point.distance_to(point.clamp(bounds.position, bounds.end))


func _signals() -> Vector4i:
	return reload_signals


func _switch(slot: int, id: StringName) -> void:
	var orig: StringName = weapon.get("definition").id
	var old_model: Node = weapon.call("get_view_model")
	var n := events.size()
	var phase := "switch_%s_to_%s" % [orig, id]
	_expect(weapon.call("switch_to_slot", slot), "troca real aceita: " + phase)
	await _phase(phase, 48)
	_expect_state(phase, &"fp_equip")
	_expect(observed[phase].swap > 1, "troca tem janela intermediária: " + phase)
	_expect(weapon.get("definition").id == id and not weapon.call("is_swapping"), "troca chega à arma esperada: " + phase)
	_expect(weapon.call("get_view_model") != old_model, "troca substitui o modelo da arma: " + phase)
	_expect(events.size() == n + 1 and events.back() == id, "troca emite exatamente um equip: " + phase)


func _phase(label: String, duration_at_60hz: int) -> void:
	var stat := {"clips": {}, "speed": 0.0, "end_speed": 0.0, "sprint": 0, "aim": 0, "air": 0, "reload": 0, "swap": 0}
	for i in duration_at_60hz:
		await _next()
		var clip := StringName(arms.call("get_clip"))
		var current: Resource = weapon.get("definition")
		var id: StringName = current.id
		var should_show: bool = id in PILOTS and not (blade != null and bool(blade.call("is_blade_active")))
		var vm: Node3D = weapon.call("get_view_model")
		var is_blade: bool = blade != null and bool(blade.call("is_blade_active"))
		var visual: Node3D = _r217_node()
		var active := visual != null and visual.is_visible_in_tree()
		var skeletons := arms.find_children("*", "Skeleton3D", true, false)
		var visible_skeletons := 0
		var render_skeleton: Skeleton3D
		for item: Node in skeletons:
			var sk := item as Skeleton3D
			if sk.is_visible_in_tree():
				visible_skeletons += 1
				render_skeleton = sk
		if (vm != null and vm.is_visible_in_tree() or is_blade) and visible_skeletons != 1:
			bad_visible_frames += 1
		if active != should_show:
			bad_profile_frames += 1
		if active:
			var instance := visual.get_instance_id()
			if shared_id == 0:
				shared_id = instance
			elif shared_id != instance:
				bad_profile_frames += 1
		var metrics := _wrist_metrics(render_skeleton, vm, id, active)
		if active and not metrics.ok:
			bad_shape_frames += 1
		var gait := bool(rig.call("is_ground_sprinting"))
		var aim := bool(rig.call("is_aiming"))
		var reloading := bool(weapon.call("is_reloading"))
		var swapping := bool(weapon.call("is_swapping"))
		var grounded := player.is_on_floor()
		stat.clips[clip] = true
		stat.end_speed = Vector2(player.velocity.x, player.velocity.z).length()
		stat.speed = maxf(stat.speed, stat.end_speed)
		stat.sprint += int(gait)
		stat.aim += int(aim)
		stat.air += int(not grounded)
		stat.reload += int(reloading)
		stat.swap += int(swapping)
		rows.append("%d,%s,%s,%s,%d,%d,%d,%d,%.4f,%.4f,%d,%d,%d,%d,%.4f,%.4f,%.2f,%.2f,%.5f,%.5f,%.5f,%.5f" % [
			frame, label, id, clip, int(grounded), int(gait), int(aim), int(active), float(weapon.call("get_reload_progress")),
			float(weapon.call("get_swap_progress")), int(weapon.get("magazine")), int(weapon.get("reserve")),
			visible_skeletons, shots, metrics.left_gap, metrics.right_gap, metrics.left_bend, metrics.right_bend, metrics.step, metrics.camera_step, metrics.left_camera_step, metrics.right_camera_step])
		if capture:
			root.get_texture().get_image().save_jpg(output.path_join("frame-%04d.jpg" % frame), 0.92)
		frame += 1
	observed[label] = stat


func _r217_node() -> Node3D:
	for item: Node in arms.find_children("*", "Node3D", true, false):
		if item.scene_file_path.ends_with("/nova_r217_fps.glb"):
			return item as Node3D
	return null


func _wrist_metrics(sk: Skeleton3D, vm: Node3D, id: StringName, active: bool) -> Dictionary:
	var r := {"ok": sk != null, "left_gap": -1.0, "right_gap": -1.0, "left_bend": -1.0, "right_bend": -1.0, "step": -1.0, "camera_step": -1.0, "left_camera_step": -1.0, "right_camera_step": -1.0}
	if sk == null:
		prev.clear()
		return r
	for i in 2:
		var hand := sk.find_bone(&"hand.L" if i == 0 else &"hand.R")
		var forearm := sk.find_bone(&"forearm.L" if i == 0 else &"forearm.R")
		var upper := sk.find_bone(&"upperarm.L" if i == 0 else &"upperarm.R")
		if mini(hand, mini(forearm, upper)) < 0:
			r.ok = false
			continue
		var wrist := sk.get_bone_global_pose(hand)
		var elbow := sk.get_bone_global_pose(forearm).origin
		var shoulder := sk.get_bone_global_pose(upper).origin
		var ulen := shoulder.distance_to(elbow)
		var flen := elbow.distance_to(wrist.origin)
		var urest := sk.get_bone_rest(forearm).origin.length()
		var frest := sk.get_bone_rest(hand).origin.length()
		if not wrist.is_finite() or absf(ulen - urest) > 0.05 or absf(flen - frest) > 0.05:
			r.ok = false
		var side := "left" if i == 0 else "right"
		var bend := rad_to_deg((wrist.origin - elbow).angle_to(wrist.basis.y))
		r[side + "_bend"] = bend
		if active:
			worst_bend[i] = maxf(worst_bend[i], bend)
		var cam := root.get_camera_3d()
		if cam != null and active:
			var cp := cam.to_local(sk.to_global(wrist.origin))
			var ck := "cam:%d" % i
			if prev.has(ck):
				var cstep := cp.distance_to(prev[ck])
				r.camera_step = maxf(r.camera_step, cstep)
				r[side + "_camera_step"] = cstep
				worst_camera_step = maxf(worst_camera_step, cstep)
			prev[ck] = cp
		elif prev.has("cam:%d" % i):
			prev.erase("cam:%d" % i)
		if vm != null:
			var position_in_vm := vm.to_local(sk.to_global(wrist.origin))
			var previous_key := "%s:%d" % [id, i]
			if active and prev.has(previous_key):
				var step := position_in_vm.distance_to(prev[previous_key])
				r.step = maxf(r.step, step)
				worst_step = maxf(worst_step, step)
			if active:
				prev[previous_key] = position_in_vm
			else:
				prev.erase(previous_key)
			var marker := vm.get_node_or_null(^"GripLeft" if i == 0 else ^"GripRight") as Node3D
			if marker != null:
				r[side + "_gap"] = sk.to_global(wrist.origin).distance_to(marker.global_position)
	for key: Variant in prev.keys():
		if not String(key).begins_with(String(id) + ":") and not String(key).begins_with("cam:"):
			prev.erase(key)
	return r


func _expect_state(phase: String, clip: StringName) -> void:
	_expect(observed[phase].clips.has(clip), "%s observou clipe %s" % [phase, clip])


func _next() -> void:
	if graphics:
		await RenderingServer.frame_post_draw
	else:
		await process_frame
		# process_frame fires before _process. Wait until after scene nodes
		# have evaluated the new arm pose, so switch/aim samples aren't stale.
		await create_timer(0.0).timeout


func _settle(n: int) -> void:
	for i in n:
		await _next()


func _expect(value: bool, message: String) -> void:
	if value:
		print("QA_OK: ", message)
	else:
		_fail(message)


func _fail(message: String) -> void:
	failures.append(message)
	printerr("QA_FAIL: ", message)


func _finish(settings: Node, previous_auto: Variant) -> void:
	if previous_auto != null:
		settings.call("set_value", &"controls/auto_fire", previous_auto)
	var f := FileAccess.open(output.path_join("frames.csv"), FileAccess.WRITE)
	if f != null:
		f.store_string("frame,state,weapon,clip,floor,sprint,aim,r217,reload,swap,magazine,reserve,visible_rigs,shots,left_wrist_to_anchor_m,right_wrist_to_anchor_m,left_bend_deg,right_bend_deg,wrist_step_weaponspace_m,wrist_step_cameraspace_m,left_wrist_step_cameraspace_m,right_wrist_step_cameraspace_m\n" + "\n".join(rows))
		f.close()
	var rf := FileAccess.open(output.path_join("reload.csv"), FileAccess.WRITE)
	if rf != null:
		rf.store_string("weapon,test,elapsed_frame,p,clip,visible,travel_m,d_pose_m,d_pose_deg,grip,palm_to_mag_mark_m,right_palm_to_grip_m,left_palm_to_foregrip_m,magazine,reserve,fingers_to_mag_aabb_m,phase_stage,palm_step_m,wrist_bend_deg,left_wrist_x,left_wrist_y,left_wrist_z,palm_screen_x,palm_screen_y\n" + "\n".join(reload_rows))
		rf.close()
	print("QA_RESULT frames=", frame, " visible_bad=", bad_visible_frames, " profile_bad=", bad_profile_frames,
		" invalid_shape=", bad_shape_frames, " max_continuity_step_weaponspace=", worst_step,
		" max_continuity_step_cameraspace=", worst_camera_step, " max_flex_degrees=", worst_bend, " failures=", failures.size())
	quit(0 if failures.is_empty() else 4)

