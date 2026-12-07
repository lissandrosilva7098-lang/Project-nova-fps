extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")


func _button(index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = index
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _axis(index: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = index
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _player() -> Player:
	var outdoor := Node3D.new()
	add_node(outdoor)
	outdoor.add_to_group(ExplorationRover.WORLD_GROUP)
	outdoor.add_child(make_floor(Vector2(130, 130)))
	var actor := PLAYER_SCENE.instantiate() as Player
	outdoor.add_child(actor)
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.04))
	await wait_physics_frames(14)
	return actor


func test_sabia_gamepad_uses_context_buttons_and_independent_pedals() -> void:
	var actor := await _player()
	var aim_before := InputService.current_scheme
	var weapon := actor.get_weapon()
	check(actor.summon_exploration_vehicle(), "Sabiá chamado em solo aberto")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	await wait_physics_frames(7)
	var rounds := weapon.magazine
	var initial_id := weapon.definition.id
	# Encosta na lateral olhando para fora: Y não exige alinhar a mira ao carro.
	actor.global_position = rover.global_position + Vector3(1.55, 0.08, 0)
	actor.rotation.y = -PI * 0.5
	await wait_physics_frames(14)
	_button(JOY_BUTTON_Y, true)
	_button(JOY_BUTTON_Y, false)
	await wait_physics_frames(3)
	check(actor.is_riding_exploration_vehicle(), "Y embarca pela lateral, sem virar a mira para o carro")
	check_eq(weapon.definition.id, initial_id, "Y de embarque não inicia a troca de arma")
	check_eq(GameplayHud.rover_interact_key_for(InputService.Scheme.GAMEPAD, false), "Y", "HUD de embarque")
	check_eq(GameplayHud.rover_interact_key_for(InputService.Scheme.GAMEPAD, true), "", "desembarque sem texto nem dica constante")
	check(await wait_until(func() -> bool: return not actor.is_rover_transition_active(), 57),
		"entra no banco antes de habilitar os pedais")
	var origin := rover.global_position
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait_physics_frames(18)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	check(rover.global_position.distance_to(origin) < 0.20, "analógico longitudinal não substitui o RT")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.88)
	_axis(JOY_AXIS_LEFT_X, 0.52)
	await wait_physics_frames(55)
	check(rover.speed > 4.0 and rover.global_position.distance_to(origin) > 2.0, "RT acelera e move o veículo")
	check(absf(rover.global_rotation.y) > 0.23, "analógico esquerdo dirige enquanto RT acelera")
	check_eq(weapon.magazine, rounds, "RT não atira enquanto sentado")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	var before_brake := rover.speed
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.91)
	await wait_physics_frames(5)
	check(rover.speed > 0.0 and rover.speed < before_brake - 0.30,
		"LT vence RT simultâneo e freia antes de inverter")
	check(not actor.is_aiming(), "LT não usa ADS de combate no veículo")
	await wait_physics_frames(53)
	check(rover.speed < -2.0, "o mesmo LT segurado engata ré depois de parar")
	var reverse_from := rover.global_position
	await wait_physics_frames(19)
	check((rover.global_position - reverse_from).dot(rover.global_basis.z) > 0.75,
		"LT realmente move para trás, não só indica velocidade negativa")
	_button(JOY_BUTTON_B, true)
	_button(JOY_BUTTON_B, false)
	check(await wait_until(func() -> bool: return not actor.is_rover_transition_active(), 57),
		"espera a animação de saída completar")
	check(not actor.is_riding_exploration_vehicle(), "B desembarca em local livre")
	check(not tree.paused, "B é consumido em condução e não abre menu")
	check_eq(weapon.magazine, rounds, "nem RT ainda segurado dispara ao sair")
	check(not actor.is_aiming(), "nem LT ainda segurado liga a mira ao sair")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait_physics_frames(4)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait_physics_frames(8)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check(weapon.magazine < rounds, "nova pressão de RT a pé dispara normalmente")
	InputService.call(&"_set_scheme", aim_before)


func test_sabia_gamepad_y_out_of_range_remains_weapon_swap() -> void:
	var actor := await _player()
	var weapon := actor.get_weapon()
	var scheme := InputService.current_scheme
	weapon.set_loadout([&"nemesis_vortex", &"lumen"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "primeira arma equipada para verificar gesto")
	await wait_physics_frames(22)
	check(actor.summon_exploration_vehicle(), "veículo existe mas ficará estacionado longe")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	rover.global_position += Vector3(-9.0, 0.0, -10.0)
	_button(JOY_BUTTON_Y, true)
	await wait_physics_frames(4)
	_button(JOY_BUTTON_Y, false)
	await wait_physics_frames(35)
	check(not actor.is_riding_exploration_vehicle(), "Y não teletransporta até um veículo distante")
	check_eq(weapon.definition.id, &"lumen", "Y longe do veículo alterna arma")
	InputService.call(&"_set_scheme", scheme)


func test_sabia_gamepad_android_trigger_fallback_matches_the_rover_pedals() -> void:
	var source := AndroidInputDevices.SOURCE_KEYBOARD
	var down := AndroidInputBridge.KEY_ACTION_DOWN
	for binding: Array in [[105, InputActions.ROVER_THROTTLE, InputActions.ROVER_BRAKE], [104, InputActions.ROVER_BRAKE, InputActions.ROVER_THROTTLE]]:
		var event := GamepadMapping.bridge_event_for_android_key(binding[0], source, 5, down, 0, [])
		check(event is InputEventJoypadMotion, "gatilho digital Android vira eixo de pressão")
		if event != null:
			check(InputMap.event_is_action(event, binding[1], true), "a ponte usa o pedal esperado")
			check(not InputMap.event_is_action(event, binding[2], true), "sem trocar acelerador e freio")


func test_sabia_gamepad_keeps_tires_out_of_asphalt_at_a_real_grade_change() -> void:
	var scene := load("res://world/earth/earth_frontier.tscn") as PackedScene
	var earth := scene.instantiate() as WorldRoot
	add_node(earth)
	var actor := earth.player
	var old_scheme := InputService.current_scheme
	var ground: Vector3 = earth.call(&"surface_point", Vector2(-1.5, 99.0), 0.13)
	actor.place_at_spawn(Transform3D(Basis(Vector3.UP, 0.24), ground))
	check(await wait_until(actor.is_on_floor, 50), "pisou na estrada de verdade")
	var ray := PhysicsRayQueryParameters3D.create(ground + Vector3.UP * 0.60, ground - Vector3.UP,
		PhysicsLayers.WORLD, [actor.get_rid()])
	var hit := earth.get_world_3d().direct_space_state.intersect_ray(ray)
	var body := hit.get("collider") as StaticBody3D
	check(body != null and body.get_parent().name == &"EstradaPrincipal", "colisão bate na superfície visível do asfalto")
	check(actor.summon_exploration_vehicle(), "chamada possível junto da mudança de inclinação")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	await wait_physics_frames(8)
	_button(JOY_BUTTON_Y, true)
	_button(JOY_BUTTON_Y, false)
	await wait_physics_frames(3)
	check(actor.is_riding_exploration_vehicle(), "Y embarca na estrada pavimentada")
	check(await wait_until(func() -> bool: return not actor.is_rover_transition_active(), 57),
		"termina o embarque na estrada")
	var pose := rover.get_node(^"Visual/SuspendedMonocoque") as Node3D
	var start := rover.global_position
	var min_clearance := INF
	var samples := 0
	for i: int in 140:
		var p := rover.global_position
		var target := Vector2(-23, 59) if p.z < 87.0 else Vector2(-6, 81)
		var err := wrapf(atan2(p.x - target.x, p.z - target.y) - rover.global_rotation.y, -PI, PI)
		var steer := clampf(-err * 2.65, -0.82, 0.82)
		steer = 0.0 if absf(steer) < 0.035 else signf(steer) * lerpf(0.20, 1.0, absf(steer))
		_axis(JOY_AXIS_LEFT_X, steer)
		_axis(JOY_AXIS_TRIGGER_RIGHT, 0.78 if i < 33 else 0.60)
		await wait_physics_frames(1)
		if i % 3 != 0:
			continue
		for name: String in ["LF", "LR", "RF", "RR"]:
			var point := (pose.get_node(name) as Node3D).global_position
			ray.from = point + Vector3.UP * 0.4
			ray.to = point - Vector3.UP * 0.9
			ray.exclude = [actor.get_rid(), rover.get_rid()]
			var surface := earth.get_world_3d().direct_space_state.intersect_ray(ray)
			var pavement := surface.get("collider") as StaticBody3D
			if pavement == null or pavement.get_parent().name != &"EstradaPrincipal":
				continue
			var y: Vector3 = surface["position"]
			min_clearance = minf(min_clearance, point.y - 0.352 - y.y)
			samples += 1
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check(rover.global_position.distance_to(start) > 10.0, "o teste realmente atravessa o trecho inclinado")
	check(samples > 90, "quatro pneus amostrados ao trafegar pela estrada")
	check(min_clearance >= -0.072,
		"pneu não fica meio enterrado no asfalto (%.3f m)" % min_clearance)
	InputService.call(&"_set_scheme", old_scheme)


func test_sabia_gamepad_cockpit_lap_and_controller_chase_camera() -> void:
	var original_view := GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE)
	var original_scheme := InputService.current_scheme
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "first_person")
	var actor := await _player()
	check(actor.summon_exploration_vehicle(), "Sabiá chamado para verificar câmera")
	await wait_physics_frames(7)
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, original_view)
		return
	_button(JOY_BUTTON_Y, true)
	_button(JOY_BUTTON_Y, false)
	check(await wait_until(func() -> bool:
		return actor.is_riding_exploration_vehicle() and not actor.is_rover_transition_active(), 60),
		"controle chega ao banco")
	var rig := actor.get_camera_rig()
	var camera := rig.get_camera()
	var body := actor.get_node(^"%BodyMesh") as CharacterVisual
	var legs := body.find_child("Legs", true, false) as MeshInstance3D
	var arms := body.find_child("Arms", true, false) as MeshInstance3D
	check(legs != null and (legs.layers & camera.cull_mask) != 0,
		"primeira pessoa mostra pernas reais quando olha para o próprio banco")
	check(arms != null and (arms.layers & camera.cull_mask) == 0,
		"primeira pessoa não duplica os braços ajustados ao volante")
	var gauge := rover.get_node(^"Visual/SuspendedMonocoque/Speedometer") as Node3D
	check(camera.is_position_in_frustum(gauge.global_position), "velocímetro está no enquadramento neutro da cabine")
	_button(JOY_BUTTON_DPAD_LEFT, true)
	_button(JOY_BUTTON_DPAD_LEFT, false)
	await wait_physics_frames(38)
	check_eq(rig.perspective, CameraRig.Perspective.THIRD_PERSON, "direcional esquerdo abre câmera externa num controle")
	check(rig.get_pivot_distance() > 2.75, "chassi próprio não bloqueia a câmera de perseguição")
	check(camera.is_position_in_frustum(rover.global_position + Vector3.UP), "câmera de perseguição enquadra o carro")
	check((arms.layers & camera.cull_mask) != 0 and body.visible, "terceira pessoa inclui o piloto inteiro sentado")
	_button(JOY_BUTTON_DPAD_LEFT, true)
	_button(JOY_BUTTON_DPAD_LEFT, false)
	await wait_physics_frames(28)
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "segunda pressão retorna ao volante")
	check((arms.layers & camera.cull_mask) == 0, "retorno ao volante mantém apenas as luvas da cabine")
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, original_view)
	InputService.call(&"_set_scheme", original_scheme)
