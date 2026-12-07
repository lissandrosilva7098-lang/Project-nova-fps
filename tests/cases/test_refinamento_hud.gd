extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")


func test_hud_readability_without_cards() -> void:
	var prior := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, "never")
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
		check(bar.get_theme_stylebox(&"fill") is StyleBoxFlat,
			"preenchimento e dados continuam visíveis em " + path)
	for path: String in ["%PlayerName", "%LevelLabel", "%WeaponName", "%HealthLabel"]:
		check(not (hud.get_node(path) as Label).is_visible_in_tree(), "sem nomes ou rótulos fixos: " + path)
	for path: String in ["%MagazineCount", "%ReserveCount"]:
		var label := hud.get_node(path) as Label
		check(label.is_visible_in_tree() and label.get_theme_constant(&"outline_size") >= 3,
			"números de munição nítidos: " + path)
	check(not (hud.get_node("%HealthPanel") as Control).visible, "vida cheia não ocupa o topo")
	var health := (world.get("player") as Player).get_health()
	health.health_changed.emit(67.0, 100.0)
	check((hud.get_node("%HealthBar") as ProgressBar).is_visible_in_tree(), "vida aparece ao perder pontos")
	health.health_changed.emit(100.0, 100.0)
	check(not (hud.get_node("%HealthPanel") as Control).visible, "vida some ao encher")
	EventBus.mission_objective_updated.emit(&"earth_campaign_broken_signal", 0, "Localize a origem", 1, 3)
	await wait_frames(2)
	var radar := hud.get_node("%Radar") as Control
	var mission := hud.get_node("%ObjectivePanel") as Control
	var deck := hud.get_node("%CombatStack") as Control
	check(radar.get_global_rect().end.y < mission.global_position.y, "o minimapa fica imediatamente acima da missão")
	check(deck.global_position.x < 130 and deck.global_position.y > hud.size.y * 0.55, "HUD de combate no canto inferior esquerdo")
	var player := world.get("player") as Player
	check(player.activate_veil(), "ativa o Véu real")
	await wait_frames(2)
	var strip := hud.get_node("%PowerStrip") as Control
	check(strip.get("_active") and not String(strip.get("_veil_seconds")).is_empty(), "losango lê a invisibilidade ativa e o tempo")
	player.get_veil_timeline().end_effect()
	await wait_frames(2)
	check(not strip.get("_active") and not String(strip.get("_veil_seconds")).is_empty(), "losango segue a fase de recarga")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, prior)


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
