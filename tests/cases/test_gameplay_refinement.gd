extends TestCase

const VEIL = preload("res://resources/definitions/abilities/veil.tres")
const Timeline = preload("res://player/components/veil_timeline.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const TOUCH_SCENE := preload("res://ui/hud/touch/touch_controls.tscn")
const HUD_SCENE := preload("res://ui/hud/gameplay_hud.tscn")


func _spawn_player() -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	await wait_physics_frames(15)
	return player


func _click_crouch_from_gamepad() -> void:
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_B
	button.device = 17
	button.pressure = 1.0
	button.pressed = true
	Input.parse_input_event(button)
	await wait_physics_frames(2)
	var release := InputEventJoypadButton.new()
	release.button_index = JOY_BUTTON_B
	release.device = 17
	Input.parse_input_event(release)
	await wait_physics_frames(2)


func test_crouch_blocks_stand_until_headroom_is_clear() -> void:
	var player := await _spawn_player()
	var capsule := player.get_node("CollisionShape") as CollisionShape3D
	var height := (capsule.shape as CapsuleShape3D).height
	var standing_y := player.get_camera_rig().get_camera().global_position.y
	var floor_y := player.global_position.y
	var skeleton := (player.get_node("BodyMesh") as CharacterVisual).get_skeleton()
	var hips := skeleton.find_bone(&"hips")
	var standing_hips_y := skeleton.get_bone_global_pose(hips).origin.y
	var knee := skeleton.find_bone(&"shin.L")
	var standing_knee := skeleton.get_bone_pose_rotation(knee)
	await _click_crouch_from_gamepad()
	await wait_physics_frames(25)
	check(player.is_crouched(), "B agacha sem manter pressionado")
	check((capsule.shape as CapsuleShape3D).height < height, "cápsula realmente encolhe")
	check_near(player.global_position.y, floor_y, 0.03, "pés continuam no chão")
	check(player.get_camera_rig().get_camera().global_position.y < standing_y - 0.3, "olhos acompanham a cápsula")
	check(skeleton.get_bone_global_pose(hips).origin.y < standing_hips_y - 0.15,
		"quadril do rig realmente abaixa")
	check(standing_knee.angle_to(skeleton.get_bone_pose_rotation(knee)) > 0.45,
		"joelho do rig realmente flexiona")
	var roof := make_block(Vector3(0, 1.47, 0), Vector3(3.0, 0.23, 3.0))
	add_node(roof)
	await wait_physics_frames(3)
	await _click_crouch_from_gamepad()
	check(player.is_crouched(), "não fica de pé embaixo do teto")
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(15)
	check(player.get_real_velocity().length() < 3.2, "agachar reduz a velocidade")
	check(player.is_crouched(), "permanece agachado até desobstruir a cabeça")
	await wait_physics_frames(90)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(not player.is_crouched(), "pedido de levantar é concluído ao sair")
	check_near((capsule.shape as CapsuleShape3D).height, height, 0.001, "altura original é restaurada")
	Input.joy_connection_changed.emit(17, false)


func test_crouch_touch_uses_toggle_not_hold() -> void:
	var player := await _spawn_player()
	var touch := TOUCH_SCENE.instantiate() as TouchControls
	add_node(touch)
	var button := touch.get_elements()[TouchControls.ELEMENT_CROUCH] as TouchButton
	for state: bool in [true, false]:
		var press := InputEventScreenTouch.new()
		press.index = 2
		press.pressed = true
		button._gui_input(press)
		await wait_physics_frames(3)
		var release := InputEventScreenTouch.new()
		release.index = 2
		button._gui_input(release)
		await wait_physics_frames(3)
		check_eq(player.is_crouched(), state, "o toque alterna e soltar não desfaz a postura")


func test_veil_shared_by_hud_touch_and_combat() -> void:
	var player := await _spawn_player()
	var hud := HUD_SCENE.instantiate() as GameplayHud
	add_node(hud)
	var touch := TOUCH_SCENE.instantiate() as TouchControls
	add_node(touch)
	var hud_timer := hud.get_ability_state(1)
	var touch_timer := (touch.get_elements()[TouchControls.ELEMENT_ABILITY_1] as TouchButton).get_cooldown()
	var actual_cooldown: float = VEIL.cooldown_seconds * PlayerData.get_stat_modifier(EquipmentStats.FOCUS)
	var original: Dictionary = {}
	for mesh: MeshInstance3D in player.get_node("BodyMesh").find_children("*", "MeshInstance3D", true, false):
		original[mesh] = mesh.material_override
	check(player.activate_veil(), "ativação inicial disponível")
	check(player.is_cloaked(), "ativação muda estado de gameplay")
	var replaced := false
	for mesh: MeshInstance3D in original:
		replaced = replaced or mesh.material_override != original[mesh]
	check(replaced, "efeito visual realmente aplicado")
	check(hud_timer.is_active() and touch_timer.is_active(), "HUD e toque exibem VÉU ativo")
	check_eq(hud_timer.get_countdown_text(), touch_timer.get_countdown_text(), "mesmo contador em ambas as interfaces")
	player._advance_veil(VEIL.duration_seconds - 0.25)
	hud_timer.advance(80.0)
	touch_timer.advance(12.0)
	check_near(hud_timer.remaining_seconds, 0.25, 0.00001, "renderização não avança o relógio do HUD")
	check_near(touch_timer.remaining_seconds, 0.25, 0.00001, "renderização não avança o relógio do toque")
	check(not player.activate_veil(), "não reativa durante efeito")
	player._advance_veil(0.35)
	check(not player.is_cloaked(), "efeito termina na duração configurada")
	for mesh: MeshInstance3D in original:
		check_eq(mesh.material_override, original[mesh], "material original restaurado ao expirar")
	check(hud_timer.cooling_down and touch_timer.cooling_down, "recarga começa após o efeito")
	check_near(hud_timer.remaining_seconds, actual_cooldown - 0.10, 0.00001, "tick carrega a fração restante à recarga")
	check(not player.activate_veil(), "não reativa durante recarga")
	player._advance_veil(actual_cooldown + 1.0)
	check_eq(hud_timer.get_countdown_text(), "", "sem contagem negativa quando pronta")
	check_near(touch_timer.remaining_seconds, 0.0, 0.00001, "tempo final é zero")
	check(player.activate_veil(), "nova ativação só quando pronta")


func test_veil_boundary_independent_of_tick() -> void:
	for fps: int in [30, 60, 120]:
		var timeline := Timeline.new()
		check(timeline.activate(2.0, 3.0), "início a %d Hz" % fps)
		for i in fps * 2 - 1:
			timeline.advance(1.0 / fps)
		check_eq(timeline.phase, Timeline.Phase.ACTIVE, "permanece ativa até o último tick")
		timeline.advance(1.0 / fps)
		check_eq(timeline.phase, Timeline.Phase.RECHARGING, "recarga após dois segundos")
		check_near(timeline.seconds_left, 3.0, 0.00001, "recarga completa inicia sem descontar fase ativa")
		for i in fps * 3:
			timeline.advance(1.0 / fps)
		check_eq(timeline.phase, Timeline.Phase.READY, "pronta após duração+recarga")


func test_hidden_stick_keeps_gamepad_and_other_touch_controls() -> void:
	var touch := TOUCH_SCENE.instantiate() as TouchControls
	add_node(touch)
	var saved := GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, false)
	GameSettings.save_now()
	var config := ConfigFile.new()
	check_eq(config.load(GameSettings.SETTINGS_PATH), OK, "preferência gravada em disco")
	check_eq(config.get_value("controls", "show_virtual_stick", true), false, "valor sobrevive ao fechamento")
	var elements := touch.get_elements()
	var stick := elements[TouchControls.ELEMENT_MOVE_STICK] as VirtualStick
	check(stick.visible and not stick.is_graphic_visible(), "somente o desenho do analógico está oculto")
	check((touch.get_node("MoveZone") as Control).visible, "zona de captura mantém movimento por toque")
	check((elements[TouchControls.ELEMENT_JUMP] as Control).visible, "pular continua disponível")
	check((elements[TouchControls.ELEMENT_CROUCH] as Control).visible, "agachar continua disponível por toque")
	var forward := InputEventJoypadMotion.new()
	forward.axis = JOY_AXIS_LEFT_Y
	forward.device = 17
	forward.axis_value = -1.0
	Input.parse_input_event(forward)
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	check(Input.get_action_strength(InputActions.MOVE_FORWARD) > 0.95, "eixo físico ainda movimenta o jogador")
	var zero := InputEventJoypadMotion.new()
	zero.axis = JOY_AXIS_LEFT_Y
	zero.device = 17
	Input.parse_input_event(zero)
	Input.flush_buffered_events()
	Input.joy_connection_changed.emit(17, false)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, saved)
	GameSettings.save_now()
