extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")


func _spawn_on_floor(opt_in: bool) -> Player:
	var outdoor := Node3D.new()
	add_node(outdoor)
	if opt_in:
		outdoor.add_to_group(ExplorationRover.WORLD_GROUP)
	outdoor.add_child(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	outdoor.add_child(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.06))
	return player


func test_exploration_rover_dispatch_requires_a_supported_world_and_free_space() -> void:
	var player := _spawn_on_floor(false)
	await wait_physics_frames(9)
	check(not player.can_call_exploration_vehicle(), "mapa sem permissão não oferece chamado")
	check(not player.summon_exploration_vehicle(), "nenhum veículo em mapa sem permissão")
	player.get_parent().add_to_group(ExplorationRover.WORLD_GROUP)
	var wall := make_block(Vector3(0, 1.1, -2.25), Vector3(7.0, 2.2, 2.0))
	player.get_parent().add_child(wall)
	await wait_physics_frames(3)
	check(player.can_call_exploration_vehicle(), "opção continua disponível se algum local estiver bloqueado")
	check(not player.summon_exploration_vehicle(), "não atravessa nem surge sobre a parede")
	wall.queue_free()
	await wait_physics_frames(4)
	check(player.summon_exploration_vehicle(), "posiciona em solo aberto")
	var first := player.get_exploration_vehicle()
	check(first != null, "há uma instância estacionada")
	check(player.summon_exploration_vehicle(), "novo chamado permitido com veículo estacionado")
	check_eq(player.get_exploration_vehicle(), first, "novo chamado reaproveita instância")
	player.respawn()
	check(player.get_exploration_vehicle() == null, "respawn remove a instância anterior")


func test_exploration_rover_drives_turns_dismounts_and_does_not_drive_through_wall() -> void:
	var player := _spawn_on_floor(true)
	await wait_physics_frames(9)
	check(player.summon_exploration_vehicle(), "chamada em superfície aberta")
	var rover := player.get_exploration_vehicle()
	if rover == null:
		return
	var wall := make_block(Vector3(0.0, 1.4, -12.0), Vector3(14, 2.8, 0.70))
	player.get_parent().add_child(wall)
	await wait_physics_frames(6)
	var interaction := player.get_interaction()
	interaction.refresh()
	var prompts := PackedStringArray()
	interaction.focus_changed.connect(func(target: Node) -> void:
		prompts.append(PlayerInteraction.prompt_text_of(target)))
	check(interaction.interact(), "Interagir embarca")
	check(player.is_riding_exploration_vehicle(), "motorista entrou")
	check(not prompts.is_empty(), "o mesmo foco é renovado para ocultar a dica após embarcar")
	check_eq(player.get_camera_rig().perspective, CameraRig.Perspective.FIRST_PERSON, "mantém câmera em primeira pessoa")
	check(not player.is_combat_enabled(), "o veículo não equipa armamentos")
	check(not player.can_call_exploration_vehicle(), "não duplica veículo com motorista")
	check(await wait_until(func() -> bool: return not player.is_rover_transition_active(), 57),
		"o embarque termina antes de dirigir")
	var initial := rover.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(115)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(rover.global_position.z < initial.z - 7.0, "avança acelerando pelo eixo normal de movimento")
	check(rover.global_position.z > -10.55, "colisão evita atravessar parede")
	check_near(player.global_position.distance_to(rover.seat_position()), 0.0, 0.04, "câmera e jogador permanecem no próprio assento")
	var initial_yaw := rover.global_rotation.y
	Input.action_press(InputActions.MOVE_BACK)
	Input.action_press(InputActions.MOVE_RIGHT)
	await wait_physics_frames(55)
	Input.action_release(InputActions.MOVE_BACK)
	Input.action_release(InputActions.MOVE_RIGHT)
	check(absf(rover.global_rotation.y - initial_yaw) > 0.15, "ré e direção usam os mesmos eixos")
	check(player.get_interaction().interact(), "mesma ação sai do veículo")
	check(await wait_until(func() -> bool: return not player.is_rover_transition_active(), 57),
		"desembarque termina antes de caminhar")
	check(not player.is_riding_exploration_vehicle(), "motorista desembarcou")
	check(player.global_position.distance_to(rover.global_position) > 1.2, "desembarca no chão ao lado")
	check(player.is_combat_enabled(), "reapresenta o combate de pé")
	check_eq(player.collision_mask, PhysicsLayers.WORLD, "restaura colisões do jogador")


func test_exploration_rover_works_at_real_earth_landing() -> void:
	var planet := load("res://world/earth/earth_frontier.tscn") as PackedScene
	var world := planet.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(16)
	var player := world.player
	check(player != null, "Terra cria o jogador")
	if player == null:
		return
	check(player.can_call_exploration_vehicle(), "Terra opta pelo veículo de exploração")
	check(player.summon_exploration_vehicle(), "chamado funciona no desembarque real")
	var rover := player.get_exploration_vehicle()
	if rover == null:
		return
	await wait_physics_frames(5)
	var old_scheme := InputService.current_scheme
	InputService.call(&"_set_scheme", InputService.Scheme.GAMEPAD)
	player.get_interaction().refresh()
	var hud := world.find_child("GameplayHud", true, false) as GameplayHud
	var prompt := hud.get_node(^"%InteractPrompt") as PanelContainer
	var prompt_text := hud.get_node(^"%InteractText") as Label
	var prompt_key := hud.get_node(^"%InteractKey") as Label
	check(prompt.visible and prompt_key.text == "Y" and not prompt_text.visible,
		"no cenário real o carro tem apenas o glifo Y, sem legenda")
	check(prompt.get_theme_stylebox(&"panel") is StyleBoxEmpty, "a dica do carro não usa o antigo bloco azul")
	check(player.get_interaction().interact(), "embarque funciona junto ao desembarque real")
	check(not prompt.visible, "o HUD não cobre o volante com o aviso de desembarque")
	InputService.call(&"_set_scheme", old_scheme)
	check(player.is_riding_exploration_vehicle(), "assento inicia na Terra")
	var touch := world.find_child("TouchControls", true, false) as TouchControls
	check(touch != null, "controles móveis reais presentes na Terra")
	if touch != null:
		var elements := touch.get_elements()
		check(not (elements[TouchControls.ELEMENT_FIRE] as Control).visible, "toque omite combate enquanto dirige")
		check((elements[TouchControls.ELEMENT_INTERACT] as Control).visible, "toque mantém desembarque acessível")
	check(await wait_until(func() -> bool: return not player.is_rover_transition_active(), 57),
		"o embarque termina na Terra")
	var prior := rover.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(48)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(rover.global_position.distance_to(prior) > 1.0, "avança no terreno real")
	check(player.leave_exploration_vehicle(), "encontra solo seguro ao desembarcar na Terra")



func test_exploration_rover_motor_is_a_lightweight_seamless_sfx_loop() -> void:
	var rover := (load("res://world/vehicle/exploration_rover.tscn") as PackedScene).instantiate() as ExplorationRover
	add_node(rover)
	var motor := rover.get_node("ElectricDrive") as AudioStreamPlayer
	check(motor != null, "mix do motorista independe da câmera ou de sua distância")
	if motor == null:
		return
	var wave := ExplorationRover._electric_loop()
	check_eq(motor.bus, &"SFX", "respeita o volume de efeitos")
	check_eq(wave.loop_mode, AudioStreamWAV.LOOP_FORWARD, "loop original")
	check_eq(wave.loop_end - wave.loop_begin, wave.mix_rate, "um período de um segundo")
	check_eq(wave.data.size(), 16000, "16 quilobytes, mono")
	check(absf(float(wave.data.decode_s16(0) - wave.data.decode_s16(wave.data.size() - 2))) < 2200.0,
		"última amostra em fase com a primeira")
	check_eq(ExplorationRover._electric_loop(), wave, "reutiliza o loop no próximo veículo")
	check(not motor.playing, "veículo estacionado não toca motor")

func test_exploration_rover_motor_continues_in_third_person_and_stops_on_exit() -> void:
	var player := _spawn_on_floor(true)
	await wait_physics_frames(9)
	check(player.summon_exploration_vehicle(), "despacha o carro para testar o áudio")
	var rover := player.get_exploration_vehicle()
	if rover == null:
		return
	var motor := rover.get_node("ElectricDrive") as AudioStreamPlayer
	if motor == null:
		check(false, "motor do motorista não deve depender do ouvinte 3D")
		return
	var rig := player.get_camera_rig()
	rig.set_perspective(CameraRig.Perspective.FIRST_PERSON)
	check(player.board_exploration_vehicle(rover), "motorista no banco")
	await wait_physics_frames(6)
	check(motor.playing, "motor ligado na cabine")
	if not motor.playing:
		return
	var playback := motor.get_stream_playback()
	rig.set_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(8)
	check_eq(rig.perspective, CameraRig.Perspective.THIRD_PERSON, "mudou para a câmera externa")
	check(motor.playing, "a câmera externa não silencia o carro")
	if motor.playing:
		check_eq(motor.get_stream_playback(), playback, "troca de câmera continua o mesmo loop")
	rig.set_perspective(CameraRig.Perspective.FIRST_PERSON)
	check(player.leave_exploration_vehicle(), "desembarca com espaço livre")
	check(not motor.playing, "motor desliga no desembarque")
