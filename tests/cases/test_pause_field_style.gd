extends TestCase

const MENU := preload("res://ui/pause/pause_menu.tscn")


func test_pause_field_style_uses_graphite_and_keeps_actions_accessible() -> void:
	var previous := GameManager.state
	GameManager.call(&"_set_state", GameState.Id.GAMEPLAY)
	var pause := add_node(MENU.instantiate()) as Control
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	pause.size = Vector2(1280, 720)
	GameManager.set_paused(true)
	await wait_frames(3)
	var stage := pause.get_node(^"%Stage") as Control
	var panel := pause.get_node(^"%Panel") as PanelContainer
	var resume := pause.get_node(^"%ResumeButton") as Button
	var close := pause.get_node(^"%LobbyButton") as Button
	check(stage.is_visible_in_tree(), "tela larga mantém o cenário e informação ao lado")
	var style := panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	check(style != null and style.bg_color.b <= style.bg_color.r + 0.015, "grafite neutro, sem o antigo painel azul")
	check(resume.icon != null and close.icon != null, "ações têm ícones próprios")
	check(resume.get_theme_stylebox(&"focus") != null, "controle e teclado conservam foco nítido")
	check(close.get_global_rect().end.y < pause.size.y - 20.0, "último botão cabe acima da margem inferior")
	pause.size = Vector2(740, 720)
	await wait_frames(3)
	check(not stage.is_visible_in_tree(), "janela compacta oculta decoração, não navegação")
	check_near(panel.get_global_rect().get_center().x, pause.size.x * 0.5, 1.0, "menu centraliza no formato compacto")
	check(close.is_visible_in_tree() and resume.is_visible_in_tree(), "ações continuam acessíveis")
	GameManager.set_paused(false)
	GameManager.call(&"_set_state", previous)
