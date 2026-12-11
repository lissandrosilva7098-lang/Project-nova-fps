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
var armor_id := 0
var armor_bad := 0
var expect_armor := false


func _initialize() -> void:
	create_timer(40.0).timeout.connect(func():
		printerr("QA_FAIL: tempo limite do teste; confirme script e --fixed-fps 60")
		quit(5))
	_main.call_deferred()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and not args[0].begins_with("--"):
		output = args[0]
	graphics = DisplayServer.get_name() != "headless"
	capture = graphics and args.has("--capture")
	expect_armor = args.has("--armor")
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
	if expect_armor:
		_expect(armor_id > 0 and armor_bad == 0, "R218 usa uma só malha de armadura visível, vinculada ao Skin R217")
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
	var started := bool(weapon.call("request_reload"))
	_expect(started, "controlador aceita recarga: " + tag)
	await _phase("reload_" + tag, ceili(float(checked_weapon.reload_seconds) * 60.0) + 18)
	_expect_state("reload_" + tag, &"fp_reload")
	_expect(observed["reload_" + tag].reload > 1, "recarga avançou por vários quadros: " + tag)
	_expect(not weapon.call("is_reloading"), "recarga terminou: " + tag)
	_expect(int(weapon.get("magazine")) == mag_before + recovered, "munição reposta exatamente: " + tag)
	_expect(int(weapon.get("reserve")) == reserve_before - (0 if infinite else recovered), "reserva preservada/debitada corretamente: " + tag)
	_expect(StringName(arms.call("get_clip")) == &"fp_idle", "volta ao repouso após recarga: " + tag)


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
		if visual != null:
			_check_armor(visual, active)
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


func _check_armor(visual: Node3D, active: bool) -> void:
	var armor := visual.find_child("R218Armor", true, false) as MeshInstance3D
	if not expect_armor:
		if armor != null:
			armor_bad += 1
		return
	if armor == null or armor.is_visible_in_tree() != active:
		armor_bad += 1
		return
	if armor_id != 0:
		if armor.get_instance_id() != armor_id:
			armor_bad += 1
		return
	armor_id = armor.get_instance_id()
	var src := visual.find_child("NOVA_R216_Mangas_e_Luvas", true, false) as MeshInstance3D
	_expect(src != null and armor.skin == src.skin, "armadura usa o Skin importado, sem criar rig")
	var sk := armor.get_node_or_null(armor.skeleton) as Skeleton3D
	_expect(sk != null and armor.mesh.get_surface_count() == 2, "duas superfícies de armadura ligadas ao esqueleto")
	if sk == null or armor.skin == null:
		return
	var used := {}
	var triangles := 0
	var malformed := 0
	for surface in armor.mesh.get_surface_count():
		var a := armor.mesh.surface_get_arrays(surface)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var j: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		if v.size() == 0 or v.size() % 3 != 0 or v.size() != n.size() or v.size() * 4 != j.size() or j.size() != w.size():
			malformed += 1
			continue
		triangles += int(float(v.size()) / 3.0)
		for k in v.size():
			var t := k * 4
			if not v[k].is_finite() or not n[k].is_finite() or n[k].length() < 0.9 or j[t] >= armor.skin.get_bind_count() or not is_equal_approx(w[t], 1.0):
				malformed += 1
				continue
			var b := armor.skin.get_bind_name(j[t])
			if b.is_empty():
				b = sk.get_bone_name(armor.skin.get_bind_bone(j[t]))
			used[b] = true
		for t in range(0, v.size(), 3):
			if (v[t + 1] - v[t]).cross(v[t + 2] - v[t]).length_squared() < 1e-20:
				malformed += 1
	print("QA_ARMOR triangles=", triangles, " malformed=", malformed, " bind_joints=", used.keys())
	_expect(malformed == 0 and triangles > 0, "triângulos e pesos rígidos de armadura válidos")
	_expect(used.has(&"forearm.L") and used.has(&"forearm.R") and used.has(&"hand.L") and used.has(&"hand.R"), "placas mapeadas para antebraços e mãos dos dois lados")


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
	print("QA_RESULT frames=", frame, " visible_bad=", bad_visible_frames, " profile_bad=", bad_profile_frames,
		" invalid_shape=", bad_shape_frames, " max_continuity_step_weaponspace=", worst_step,
		" max_continuity_step_cameraspace=", worst_camera_step, " max_flex_degrees=", worst_bend, " failures=", failures.size())
	quit(0 if failures.is_empty() else 4)
