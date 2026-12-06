extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")


func test_hud_readability_without_cards() -> void:
	var world := EARTH.instantiate()
	add_node(world)
	await wait_frames(5)
	var hud := world.get_node("GameHUD/GameplayHud") as GameplayHud
	for path: String in ["%StatusPanel", "%WeaponPanel", "%HealthPanel"]:
		var panel := hud.get_node(path) as PanelContainer
		check(panel.get_theme_stylebox(&"panel") is StyleBoxEmpty, "sem cartão de fundo em " + path)
	for path: String in ["%HealthBar", "%SuperEnergy"]:
		var bar := hud.get_node(path) as ProgressBar
		var track := bar.get_theme_stylebox(&"background") as StyleBoxFlat
		check(track != null and not track.draw_center, "sem fundo sólido na barra " + path)
		check(bar.is_visible_in_tree() and bar.get_theme_stylebox(&"fill") is StyleBoxFlat,
			"preenchimento e dados continuam visíveis em " + path)
	for path: String in ["%PlayerName", "%LevelLabel", "%WeaponName", "%AmmoLabel", "%HealthLabel"]:
		var label := hud.get_node(path) as Label
		check(label.get_theme_constant(&"outline_size") >= 3, "texto legível sem cartão: " + path)


func test_earth_map_only_opens_via_pause_menu_or_m() -> void:
	var original_state := GameManager.state
	var original_scheme := InputService.current_scheme
	var was_paused := tree.paused
	tree.paused = false
	GameManager.call(&"_set_state", GameState.Id.GAMEPLAY)
	InputService.call(&"_set_scheme", InputService.Scheme.GAMEPAD)
	var world := EARTH.instantiate()
	add_node(world)
	await wait_frames(5)
	var atlas := world.get_node("AtlasTerra") as NovaEarthAtlas
	var pause := world.get_node("GameHUD/PauseMenu") as Control
	var menu_map := pause.get_node("%MapButton") as Button
	check(atlas.find_child("MapShortcut", true, false) == null, "atalho Mapa ausente do HUD jogável")
	check(not menu_map.is_visible_in_tree(), "Mapa do menu não fica por cima da jogabilidade")

	GameManager.set_paused(true)
	await wait_frames(2)
	check(menu_map.is_visible_in_tree(), "Mapa disponível pelo menu durante a pausa")
	menu_map.pressed.emit()
	await wait_frames(2)
	check(bool(atlas.get("_active")), "botão de menu abre o atlas")
	check(tree.root.gui_get_focus_owner() == atlas.get("_close_button"), "controle ganha foco no botão Voltar")
	(atlas.get("_close_button") as Button).pressed.emit()
	await wait_frames(2)
	check(not bool(atlas.get("_active")), "Voltar fecha o mapa")
	check_eq(GameManager.state, GameState.Id.PAUSED, "volta à pausa quando veio do menu")
	check(tree.root.gui_get_focus_owner() == menu_map, "controle recupera o foco no botão Mapa")

	GameManager.set_paused(false)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_M
	key.pressed = true
	atlas._unhandled_key_input(key)
	check(bool(atlas.get("_active")), "M abre o mapa direto da jogabilidade")
	atlas._unhandled_key_input(key)
	check_eq(GameManager.state, GameState.Id.GAMEPLAY, "M fecha o mapa direto sem deixar o jogo pausado")
	InputService.call(&"_set_scheme", original_scheme)
	GameManager.call(&"_set_state", original_state)
	tree.paused = was_paused
