extends TestCase

const MENU := preload("res://ui/pause/pause_menu.tscn")

func test_nova_arsenal_pause_returns_to_pause_without_resuming() -> void:
	var before := GameManager.state
	var pause_menu := add_node(MENU.instantiate()) as Control
	GameManager.call(&"_set_state", GameState.Id.GAMEPLAY)
	GameManager.set_paused(true)
	var button := pause_menu.get_node(^"%ArsenalButton") as Button
	button.pressed.emit()
	await wait_frames(2)
	var panel := pause_menu.get_node_or_null(^"%OverlayHost/Panel_arsenal") as LobbyPanel
	check(panel != null and panel.visible, "o Arsenal abre no menu de pausa de campo")
	check(tree.paused, "o mundo continua pausado durante o Arsenal")
	check(not (pause_menu.get_node(^"Center") as Control).visible, "o fundo da pausa não compete com o Arsenal")
	GameManager.request_back()
	await wait_frames(2)
	check(not is_instance_valid(panel), "Voltar fecha o Arsenal")
	check(tree.paused and pause_menu.visible, "Voltar mostra a pausa sem retomar o jogo")
	check((pause_menu.get_node(^"Center") as Control).visible, "as opções da pausa voltam a aparecer")
	button.pressed.emit()
	await wait_frames(2)
	GameManager.set_paused(false)
	await wait_frames(2)
	check(pause_menu.get_node(^"%OverlayHost").get_child_count() == 0, "retomar por fora da janela não deixa painel órfão")
	GameManager.call(&"_set_state", before)
