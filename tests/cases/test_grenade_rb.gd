extends TestCase

const ACTOR := preload("res://player/player.tscn")
const ION_PULSE := preload("res://combat/pulse_grenade.gd")


func test_grenade_rb_launches_without_spending_ammo_and_rt_still_fires() -> void:
	add_node(make_floor())
	var player := add_node(ACTOR.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.06))
	await wait_physics_frames(18)
	var rifle := player.get_weapon()
	var rounds := rifle.magazine
	check(rounds > 0, "começa com arma carregada")
	var rb := InputEventJoypadButton.new()
	rb.device = 0
	rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	rb.pressed = true
	rb.pressure = 1.0
	Input.parse_input_event(rb)
	Input.flush_buffered_events()
	await wait_physics_frames(4)
	check_eq(tree.get_nodes_in_group(&"nova_pulse_grenades").size(), 1, "RB cria a granada real")
	check(player.get_pulse_cooldown_remaining() > 0.0, "o arremesso entra em recarga")
	check_eq(rifle.magazine, rounds, "RB não gasta munição")
	check(not Input.is_action_pressed(InputActions.FIRE), "a ação de disparar permanece solta")
	check(not Input.is_action_pressed(InputActions.ABILITY_2), "RB não aciona uma segunda ação de combate")
	var release := rb.duplicate() as InputEventJoypadButton
	release.pressed = false
	release.pressure = 0.0
	Input.parse_input_event(release)
	var rt := InputEventJoypadMotion.new()
	rt.device = 0
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	Input.parse_input_event(rt)
	Input.flush_buffered_events()
	await wait_physics_frames(4)
	check(rifle.magazine < rounds, "RT dispara a mesma arma")
	var idle := rt.duplicate() as InputEventJoypadMotion
	idle.axis_value = 0.0
	Input.parse_input_event(idle)
	Input.flush_buffered_events()


func test_grenade_rb_android_fallback_maps_the_same_button() -> void:
	var event := GamepadMapping.bridge_event_for_android_key(103, AndroidInputDevices.SOURCE_KEYBOARD,
		5, AndroidInputBridge.KEY_ACTION_DOWN, 0, [])
	check(event is InputEventJoypadButton, "caso Android em que RB é recebido como tecla")
	if event != null:
		check(InputMap.event_is_action(event, InputActions.PULSE_GRENADE, true), "saída da ponte lança granada")
		check(not InputMap.event_is_action(event, InputActions.FIRE, true), "a ponte também não duplica o disparo")


func test_ion_grenade_bursts_once_and_can_damage_thrower() -> void:
	add_node(make_floor())
	var player := add_node(ACTOR.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.06))
	await wait_physics_frames(12)
	var health := HealthComponent.find_on(player)
	var damage_events: Array[float] = []
	health.damaged.connect(func(_info: DamageInfo, amount: float) -> void: damage_events.append(amount))
	var pulse := _launch_test_pulse(player, Vector3(0.0, 0.57, -1.02))
	check(await wait_until(func() -> bool: return pulse.phase == ION_PULSE.Phase.DISCHARGED, 90),
		"a granada cai, anuncia a área e descarrega")
	check_eq(damage_events.size(), 1, "a descarga pode ferir o próprio jogador")
	check(health.current_health < health.max_health, "altera a vida real do jogador")
	if damage_events.size() == 1:
		check(damage_events[0] > 20.0 and damage_events[0] < ION_PULSE.GAME_DAMAGE, "o dano cai com a distância")
	var burst := pulse.get_node_or_null("DescargaIonizada")
	check(burst != null, "aciona a apresentação única da explosão")
	if burst != null:
		var sound := burst.get_node_or_null("ImpactoIonico") as AudioStreamPlayer3D
		check(sound != null and sound.stream != null and sound.bus == &"SFX", "explosão tem som 3D no grupo de efeitos")
		var sparks := burst.get_node_or_null("Fagulhas") as MultiMeshInstance3D
		check(sparks != null and sparks.multimesh.instance_count == 28, "fagulhas em uma malha instanciada")
		check(burst.get_node_or_null("LuzDaDescarga") is OmniLight3D, "clarão ilumina brevemente a área")
	await wait_physics_frames(95)
	check_eq(damage_events.size(), 1, "efeitos que persistem não reaplicam dano")
	check(not is_instance_valid(pulse), "a descarga se remove da cena")


func test_ion_grenade_respects_cover_and_range_for_thrower() -> void:
	add_node(make_floor())
	add_node(make_block(Vector3(0.0, 0.72, -0.66), Vector3(3.2, 1.44, 0.16)))
	var player := add_node(ACTOR.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.06))
	await wait_physics_frames(12)
	var health := HealthComponent.find_on(player)
	var shielded := _launch_test_pulse(player, Vector3(0.0, 0.57, -1.21))
	var far := _launch_test_pulse(player, Vector3(5.2, 0.57, 0.0))
	var discharged := func() -> bool:
		return (shielded.phase == ION_PULSE.Phase.DISCHARGED
			and far.phase == ION_PULSE.Phase.DISCHARGED)
	check(await wait_until(discharged, 90), "os dois pulsos chegam à descarga")
	check_near(health.current_health, health.max_health, 0.01, "cobertura e distância protegem o arremessador")


func _launch_test_pulse(source: Node3D, origin: Vector3) -> ION_PULSE:
	var pulse := add_node(ION_PULSE.new()) as ION_PULSE
	pulse.global_position = origin
	pulse.configure(source, Vector3.DOWN)
	return pulse
