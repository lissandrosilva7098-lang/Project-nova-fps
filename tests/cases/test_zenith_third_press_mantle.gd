extends TestCase

const ARENA_PATH := "res://world/arena/nova_arena.tscn"


func _jump_button(pressed: bool) -> void:
	var input := InputEventAction.new()
	input.action = InputActions.JUMP
	input.pressed = pressed
	input.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(input)
	Input.flush_buffered_events()


func _tap_jump() -> void:
	_jump_button(true)
	_jump_button(false)


func _double_jump(player: Player, keep_second_held := false) -> bool:
	_tap_jump()
	var first := await wait_until(func() -> bool:
		return not player.is_on_floor() and player.velocity.y <= 0.52 and player.global_position.y > 1.35, 45)
	check(first, "chega próximo ao ápice do pulo do chão")
	if not first:
		return false
	check(player.has_air_jump_charge(), "salto inicial ainda tem o reforço")
	_jump_button(true)
	if not keep_second_held:
		_jump_button(false)
	await wait_physics_frames(2)
	check(not player.has_air_jump_charge() and player.velocity.y > 4.0, "segundo toque dispara reforço único")
	return await wait_until(func() -> bool: return player.global_position.y >= 2.82, 24)


func test_third_press_grabs_real_zenith_pillar_and_animates() -> void:
	var scene := load(ARENA_PATH) as PackedScene
	var arena := scene.instantiate() as WorldRoot
	add_node(arena)
	var player := arena.player
	var step := arena.get_node(^"Props/PillarMid/PillarMantleStep") as StaticBody3D
	var ledge_shape := step.get_node(^"Footing") as CollisionShape3D
	var bounds := ledge_shape.shape as BoxShape3D
	var front := step.global_position.z + bounds.size.z * 0.5
	var top := step.global_position.y + bounds.size.y * 0.5
	var approach := Vector3(step.global_position.x, 0.05, front + 0.57)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, approach))
	check(await wait_until(player.is_on_floor, 24), "jogador pousa no piso real da arena")
	if not await _double_jump(player, true):
		_jump_button(false)
		check(false, "salto duplo chega à faixa do apoio do pilar")
		return
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(4)
	check(player.get_mantle_animation_progress() < 0.0, "avançar segurando o segundo pulo não ativa a escalada")
	Input.action_release(InputActions.MOVE_FORWARD)
	_jump_button(false)
	await wait_physics_frames(1)
	# Sem manter analógico: a direção de olhar aponta para a face do pilar.
	_tap_jump()
	var grabbed := await wait_until(func() -> bool: return player.get_mantle_animation_progress() >= 0.0, 10)
	check(grabbed, "terceiro aperto agarra o bordo real do pilar")
	if not grabbed:
		return
	var contact := player.get_mantle_visual_contact()
	check_near(contact.z, front, 0.012, "animação apoia no bordo de metal real")
	check_near(contact.y, top, 0.012, "apoio alcança a superfície do pilar")
	check(await wait_until(func() -> bool: return player.get_mantle_animation_progress() > 0.20, 24), "o gesto tem fase de puxar")
	check(await wait_until(func() -> bool: return player.is_on_floor() and player.global_position.y >= top - 0.06, 62), "termina aterrado em cima do apoio")
	check(player.global_position.z < front - 0.41, "cápsula inteira atravessa por cima, nunca por dentro da face")

	# A plataforma vira uma rota útil: um salto assistido dali chega ao topo
	# original do pilar, sem reduzir a altura dele no cenário.
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(4)
	_tap_jump()
	var reaches_pillar_top := await wait_until(func() -> bool:
		return player.is_on_floor() and player.global_position.y >= 5.94, 95)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(reaches_pillar_top, "o degrau permite subir até o topo original de 6 m")


func test_third_press_cannot_grab_unreachable_six_metre_pillar_face() -> void:
	var scene := load(ARENA_PATH) as PackedScene
	var arena := scene.instantiate() as WorldRoot
	add_node(arena)
	var player := arena.player
	var pillar := arena.get_node(^"Props/PillarMid") as StaticBody3D
	# Face norte, sem degrau: apos dois saltos ainda restam >2.5 m.
	var approach := pillar.global_position + Vector3(0, -2.95, -1.36)
	player.place_at_spawn(Transform3D(Basis(Vector3.UP, PI), approach))
	check(await wait_until(player.is_on_floor, 24), "encosta na outra face pelo piso real")
	if not await _double_jump(player):
		check(false, "segundo salto atinge altura real perto da parede")
		return
	var velocity_before := player.velocity.y
	_tap_jump()
	await wait_physics_frames(3)
	check(player.get_mantle_animation_progress() < 0.0, "borda fora do alcance nunca agarra")
	check(player.velocity.y < velocity_before, "terceiro toque não vira um terceiro impulso")
	check(player.global_position.y < 3.60, "não teleporta para cima do pilar")


func test_third_press_stays_disabled_without_combat_at_a_reachable_ledge() -> void:
	add_node(make_floor())
	var wall := make_block(Vector3(0.0, 2.01, -1.79), Vector3(3.5, 4.02, 1.4))
	add_node(wall)
	var scene := load("res://player/player.tscn") as PackedScene
	var player := add_node(scene.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06, -0.55)))
	player.set_combat_enabled(false)
	check(await wait_until(player.is_on_floor, 24), "piso validado em modo seguro")
	if not await _double_jump(player):
		check(false, "salto duplo permitido, só escalada é bloqueada")
		return
	_tap_jump()
	await wait_physics_frames(20)
	check(player.get_mantle_animation_progress() < 0.0, "modo seguro de Órion preservado no terceiro toque")
