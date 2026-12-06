extends TestCase

const PLAYER := preload("res://player/player.tscn")
const Gesture := preload("res://core/input/weapon_button_gesture.gd")


func test_y_distinguishes_press_release_and_long_hold() -> void:
	var gesture := Gesture.new()
	gesture.press()
	check_eq(gesture.advance(.20), Gesture.Result.NONE, "Y ainda não decidiu o gesto")
	check_eq(gesture.release(), Gesture.Result.TAP, "soltar cedo alterna uma arma")
	gesture.press()
	check_eq(gesture.advance(.18), Gesture.Result.NONE, "primeira parte do tempo")
	gesture.press()
	check_eq(gesture.advance(.16), Gesture.Result.HOLD, "repetição não reinicia cronômetro")
	check_eq(gesture.advance(.70), Gesture.Result.NONE, "segurar não repete o saque")
	check_eq(gesture.release(), Gesture.Result.NONE, "soltar depois do saque não troca arma")
	gesture.press()
	gesture.reset()
	check_eq(gesture.release(), Gesture.Result.NONE, "pausa, desconexão ou foco perdido cancelam")


func test_pad_maps_crouch_only_to_b_sprint_does_not_emit_crouch() -> void:
	for stick: JoyButton in [JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_LEFT_STICK]:
		var click := _event(stick, true)
		check(click.is_action_pressed(InputActions.SPRINT_TOGGLE), "cliques de analógico compatíveis alternam corrida")
		check(not click.is_action_pressed(InputActions.CROUCH), "clique de analógico nunca aciona agachar")
	var b := _event(JOY_BUTTON_B, true)
	check(b.is_action_pressed(InputActions.CROUCH), "B agacha no combate")
	check(b.is_action_pressed(&"ui_cancel"), "B ainda cancela nos menus")
	check(_event(JOY_BUTTON_DPAD_UP, true).is_action_pressed(InputActions.INTERACT), "interação continua no controle")


func test_player_y_draws_katana_and_fire_leaves_gun_ammo_intact() -> void:
	add_node(make_floor())
	var player := PLAYER.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
	var katana := player.get_node(^"Katana") as PlayerKatana
	if not PlayerKatana.model_is_available():
		var stub := PackedScene.new()
		var node := Node3D.new()
		stub.pack(node)
		node.free()
		katana.model_override = stub
	var original := PlayerData.loadout.get_equipped(LoadoutSlots.GLAIVE)
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, PlayerKatana.ID)
	var gun := player.get_weapon()
	gun.set_loadout([&"zephyr_pulse", &"lumen"])
	await wait_physics_frames(6)
	var gun_id := gun.definition.id
	player._input(_event(JOY_BUTTON_Y, true))
	await wait_physics_frames(4)
	check_eq(gun.definition.id, gun_id, "pressionar não troca antes de avaliar a duração")
	player._input(_event(JOY_BUTTON_Y, false))
	await wait_physics_frames(36)
	check(gun.definition.id != gun_id and not katana.is_drawn(), "toque curto troca entre armas")
	gun_id = gun.definition.id
	var ammunition := gun.get_ammo_for(gun_id)
	player._input(_event(JOY_BUTTON_Y, true))
	await wait_physics_frames(29)
	check(katana.is_drawn() and not katana.is_swinging(), "Y longo saca sem iniciar golpe")
	player._input(_event(JOY_BUTTON_Y, false))
	check_eq(gun.definition.id, gun_id, "soltar após saque preserva última arma de fogo")
	var trigger := InputEventAction.new()
	trigger.action = InputActions.FIRE
	trigger.pressed = true
	player._input(trigger)
	await wait_physics_frames(5)
	check(katana.is_swinging(), "gatilho golpeia enquanto a katana está na mão")
	await wait_physics_frames(44)
	check(katana.is_drawn(), "katana mantém postura depois do golpe")
	check_eq(gun.get_ammo_for(gun_id), ammunition, "gatilho não dispara a arma guardada")
	player._input(_event(JOY_BUTTON_Y, true))
	player._input(_event(JOY_BUTTON_Y, false))
	await wait_physics_frames(9)
	check(not katana.is_drawn() and gun.definition.id == gun_id, "toque volta à arma de fogo que estava equipada")
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, original)


func test_b_crouches_without_backing_out_of_the_game() -> void:
	var before := GameManager.state
	GameManager._set_state(GameState.Id.GAMEPLAY)
	add_node(make_floor())
	var player := PLAYER.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
	await wait_physics_frames(6)
	var b := _event(JOY_BUTTON_B, true)
	b.device = 17
	Input.parse_input_event(b)
	await wait_physics_frames(5)
	var release := _event(JOY_BUTTON_B, false)
	release.device = 17
	Input.parse_input_event(release)
	await wait_physics_frames(5)
	check(player.is_crouched(), "B muda a postura pelo caminho real da entrada")
	check_eq(GameManager.state, GameState.Id.GAMEPLAY, "B de jogo não abre a pausa")
	GameManager._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check_eq(GameManager.state, GameState.Id.GAMEPLAY, "notificação Android duplicada não abre a pausa")
	GameManager._set_state(before)


func _event(button: JoyButton, down: bool) -> InputEventJoypadButton:
	var result := InputEventJoypadButton.new()
	result.button_index = button
	result.pressed = down
	result.pressure = 1.0 if down else 0.0
	return result
