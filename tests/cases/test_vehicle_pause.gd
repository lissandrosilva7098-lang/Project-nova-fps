extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")
const MENU := preload("res://ui/pause/pause_menu.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")


func test_vehicle_pause_only_offers_the_call_on_earth() -> void:
	var previous := GameManager.state
	GameManager.call(&"_set_state", GameState.Id.GAMEPLAY)
	var arena_player := add_node(PLAYER_SCENE.instantiate()) as Player
	var menu := add_node(MENU.instantiate()) as Control
	GameManager.set_paused(true)
	check(not (menu.get_node(^"%VehicleButton") as Button).is_visible_in_tree(), "sem chamada em arenas e outros mapas")
	GameManager.set_paused(false)
	arena_player.queue_free()
	menu.queue_free()
	await wait_frames(2)

	var world := add_node(EARTH.instantiate()) as WorldRoot
	await wait_physics_frames(12)
	# Section of the main road outside the hangar; no test terrain or mock spawn.
	var open_ground: Vector3 = world.call(&"surface_point", Vector2(-6, 81), 0.13)
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, open_ground))
	check(await wait_until(world.player.is_on_floor, 40), "jogador chega ao chão da estrada antes de pausar")
	var pause := world.get_node(^"GameHUD/PauseMenu") as Control
	var button := pause.get_node(^"%VehicleButton") as Button
	var combat_hud := world.get_node(^"GameHUD/GameplayHud") as Control
	var view_socket := world.player.get_camera_rig().get_view_socket()
	var hands := view_socket.get_parent().get_node_or_null(^"FpsArmRig") as Node3D
	var hands_before := hands.visible if hands != null else false
	var hud_before := combat_hud.visible
	var view_before := view_socket.visible
	check(not button.is_visible_in_tree(), "não ocupa o HUD de jogo")
	GameManager.set_paused(true)
	check(not combat_hud.visible and not view_socket.visible, "a pausa não sobrepõe a interface e a arma ao cenário")
	check(hands == null or not hands.visible, "as mãos também saem do fundo da pausa")
	check(button.is_visible_in_tree() and not button.disabled, "a Terra oferece Chamar veículo na pausa")
	check_eq(button.text, "Chamar veículo", "ação identificável para toque e controle")
	button.pressed.emit()
	await wait_physics_frames(4)
	check(world.player.get_exploration_vehicle() != null, "a pausa chama o Sabiá real para a estrada da Terra")
	check_eq(GameManager.state, GameState.Id.GAMEPLAY, "chamada bem sucedida retoma a exploração")
	check(not pause.is_visible_in_tree(), "sucesso não deixa o painel sobre a tela")
	check_eq(combat_hud.visible, hud_before, "retomar recupera o HUD anterior")
	check_eq(view_socket.visible, view_before, "retomar recupera a visão anterior")
	check(hands == null or hands.visible == hands_before, "retomar recupera a visibilidade das mãos")
	if tree.paused:
		GameManager.set_paused(false)
	GameManager.call(&"_set_state", previous)
