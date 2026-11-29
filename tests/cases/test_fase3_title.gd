extends TestCase
## Fase 3 (A1): tela de entrada animada; ENTRAR leva direto ao lobby (L1).
##
## Cobre: a cena carrega com o fundo, as máscaras e o logotipo; a versão vem do
## ProjectSettings; o texto muda com o esquema de controle; a arte preenche 20:9,
## 16:9 e 4:3 cortando, sem distorcer, com logotipo/texto/versão dentro da tela;
## nenhuma textura passa de 2048 px; e o fluxo real boot -> entrada -> lobby por
## toque, clique e botão do controle (eventos simulados pelo `Input`), sem o menu
## intermediário (removido a pedido do dono).

const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const BOOT_SCENE := "res://core/boot/boot.tscn"
const TITLE_ASSETS := "res://assets/ui/title"
const MAX_TEXTURE_SIDE := 2048
const FLOW_TIMEOUT_FRAMES := 900
## Cena do menu intermediário removido (montada por partes: o validador estático
## reprova caminhos inexistentes, e aqui a ausência é justamente o que se confere).
const REMOVED_MENU_SCENE := "res:/" + "/ui/main_menu/main_menu.tscn"
const ASPECTS := [Vector2(2400, 1080), Vector2(1920, 1080), Vector2(1440, 1080)]

var _original_scheme: int = -1


func _remember_scheme() -> void:
	if _original_scheme < 0:
		_original_scheme = InputService.current_scheme


func _restore_scheme() -> void:
	if _original_scheme >= 0:
		InputService.call(&"_set_scheme", _original_scheme)


func _new_title() -> TitleScreen:
	return add_node((load(TITLE_SCENE) as PackedScene).instantiate()) as TitleScreen


func _touch() -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.pressed = true
	event.position = Vector2(400, 300)
	return event


func _click() -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = Vector2(400, 300)
	return event


func _gamepad_button() -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = JOY_BUTTON_A
	event.pressed = true
	return event


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await wait_frames(2)


func test_scene_loads_with_layers_and_real_version() -> void:
	var title := _new_title()
	await wait_frames(3)
	var backdrop := title.get_node("%Backdrop") as TitleBackdrop
	check(backdrop != null, "o fundo animado existe")
	var material := backdrop.get_backdrop_material()
	check(material != null and material.shader != null, "o fundo usa o shader da tela")
	if material != null:
		for param: StringName in [&"background", &"masks", &"sparkle", &"noise_tex"]:
			check(material.get_shader_parameter(param) is Texture2D, "textura '%s' ligada ao shader" % param)
	var logo := title.get_node("%Logo") as TitleLogo
	check(logo != null and logo.get_node("Letters") is TextureRect, "o logotipo recriado tem as letras")
	check(title.get_node("%Snow") is GPUParticles2D and title.get_node("%Motes") is GPUParticles2D, "partículas de neve e brilho")
	check(title.get_node("%Ship") is Sprite2D and title.get_node("%FarShip") is Sprite2D, "naves animadas")
	var version := str(ProjectSettings.get_setting("application/config/version"))
	check_eq((title.get_node("%VersionLabel") as Label).text, "v" + version, "a versão vem do ProjectSettings")
	check((title.get_node("%BuildLabel") as Label).text.begins_with("Build "), "o build aparece no canto")
	check(not title.is_ready_for_input(), "a abertura começa animando")
	title.skip_intro()
	check(title.is_ready_for_input(), "pular a abertura deixa a tela pronta")
	check_near(logo.letters_reveal, 1.0, 0.001, "as letras ficam inteiras no estado final")


func test_intro_finishes_by_itself() -> void:
	var title := _new_title()
	var finished := await wait_until(func() -> bool: return title.is_ready_for_input(),
		int(TitleScreen.INTRO_SECONDS * Engine.physics_ticks_per_second) + 120)
	check(finished, "a abertura termina sozinha em %.1f s" % TitleScreen.INTRO_SECONDS)


func test_prompt_follows_control_scheme() -> void:
	_remember_scheme()
	var title := _new_title()
	await wait_frames(2)
	title.skip_intro()
	title.set_process_input(false)
	await _send(_gamepad_button())
	check_eq(title.get_prompt_text(), TitleScreen.PROMPT_BUTTON, "com controle: 'PRESSIONE QUALQUER BOTÃO'")
	var touch := _touch()
	touch.device = 0
	await _send(touch)
	check_eq(title.get_prompt_text(), TitleScreen.PROMPT_TOUCH, "com toque: 'TOQUE PARA COMEÇAR'")
	_restore_scheme()


func test_accept_events_filter() -> void:
	check(TitleScreen.is_accept_event(_touch()), "toque conta")
	check(TitleScreen.is_accept_event(_click()), "clique conta")
	check(TitleScreen.is_accept_event(_gamepad_button()), "botão do controle conta")
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	check(TitleScreen.is_accept_event(key), "tecla conta")
	key.echo = true
	check(not TitleScreen.is_accept_event(key), "repetição de tecla não conta")
	var emulated := _click()
	emulated.device = InputEvent.DEVICE_ID_EMULATION
	check(not TitleScreen.is_accept_event(emulated), "mouse emulado pelo toque não conta de novo")
	var axis := InputEventJoypadMotion.new()
	axis.axis = JOY_AXIS_LEFT_X
	axis.axis_value = 0.9
	check(not TitleScreen.is_accept_event(axis), "eixo do controle (deriva) não conta")
	var release := _touch()
	release.pressed = false
	check(not TitleScreen.is_accept_event(release), "soltar o dedo não conta")


func test_fills_aspect_ratios_without_distortion() -> void:
	var title := _new_title()
	await wait_frames(2)
	title.skip_intro()
	var backdrop := title.get_node("%Backdrop") as TitleBackdrop
	var logo := title.get_node("%Logo") as TitleLogo
	var prompt := title.get_node("%Prompt") as Label
	var source_ratio := TitleLayout.SOURCE_SIZE.x / TitleLayout.SOURCE_SIZE.y
	for view: Vector2 in ASPECTS:
		title.size = view
		await wait_frames(3)
		var label := "%dx%d" % [int(view.x), int(view.y)]
		check(backdrop.size.is_equal_approx(view), "%s: o fundo ocupa a tela inteira" % label)
		var art := backdrop.get_cover_rect()
		check_near(art.size.x / art.size.y, source_ratio, 0.001, "%s: a arte mantém a proporção (sem distorção)" % label)
		check(art.size.x >= view.x - 0.5 and art.size.y >= view.y - 0.5, "%s: a arte cobre a tela (corta, não deixa faixas)" % label)
		var cover := backdrop.get_backdrop_material().get_shader_parameter(&"cover_scale") as Vector2
		check(cover.x <= 1.0001 and cover.y <= 1.0001 and maxf(cover.x, cover.y) > 0.999,
			"%s: o shader mostra só a parte da arte que cabe" % label)
		var screen := Rect2(Vector2.ZERO, view)
		check(screen.encloses(logo.get_letters_screen_rect()), "%s: o logotipo inteiro aparece" % label)
		check(screen.encloses(Rect2(prompt.position, prompt.size)), "%s: o aviso inteiro aparece" % label)
		var version_box := title.get_node("%VersionBox") as Control
		check(screen.encloses(version_box.get_global_rect()), "%s: versão/build dentro da tela" % label)
		check(version_box.get_global_rect().position.x > view.x * 0.5, "%s: versão ancorada à direita" % label)
		var brand := title.get_node("%Brand") as Control
		check(brand.get_global_rect().position.x < view.x * 0.25, "%s: marca ancorada à esquerda" % label)


func test_textures_within_mobile_limit() -> void:
	var dir := DirAccess.open(TITLE_ASSETS)
	check(dir != null, "pasta de assets da entrada existe")
	if dir == null:
		return
	var count := 0
	for file_name: String in dir.get_files():
		if not file_name.ends_with(".png"):
			continue
		var texture := load(TITLE_ASSETS.path_join(file_name)) as Texture2D
		check(texture != null, "%s carrega" % file_name)
		if texture == null:
			continue
		count += 1
		check(texture.get_width() <= MAX_TEXTURE_SIDE and texture.get_height() <= MAX_TEXTURE_SIDE,
			"%s tem no máximo %d px (%dx%d)" % [file_name, MAX_TEXTURE_SIDE, texture.get_width(), texture.get_height()])
	check(count >= 10, "todas as texturas da entrada foram verificadas (%d)" % count)
	var background := load(TITLE_ASSETS.path_join("title_bg.png")) as Texture2D
	check(background != null and background.get_width() >= 1920 and background.get_height() >= 1080,
		"o fundo foi ampliado para pelo menos 1920x1080")


## Espera a tela de entrada ficar ativa pelo SceneManager.
func _wait_title() -> TitleScreen:
	var arrived := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == TitleScreen.SCENE_ID and not SceneManager.is_changing_scene(),
		FLOW_TIMEOUT_FRAMES)
	check(arrived, "a tela de entrada fica ativa")
	return tree.current_scene as TitleScreen if arrived else null


## ENTRAR leva DIRETO ao lobby: a cena ativa vira o Bastião Órion em GAMEPLAY e a
## única troca de cena depois da entrada é para o lobby (o menu intermediário não
## existe mais).
func _wait_lobby(how: String, visited: Array[StringName]) -> bool:
	var arrived := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, FLOW_TIMEOUT_FRAMES)
	check(arrived, "%s leva ao lobby (Bastião Órion)" % how)
	check(visited.size() == 1 and visited[0] == SceneIds.LOBBY, "%s vai direto ao lobby, sem menu intermediário (trocas: %s)" % [how, visited])
	return arrived


func _track_scene_changes() -> Array[StringName]:
	var visited: Array[StringName] = []
	EventBus.scene_change_started.connect(func(scene_id: StringName) -> void: visited.append(scene_id))
	return visited


func _run_flow(event: InputEvent, how: String) -> void:
	SceneManager.change_scene(TitleScreen.SCENE_ID)
	var title := await _wait_title()
	if title == null:
		return
	# Primeiro gesto durante a abertura: só adianta a animação.
	await _send(event.duplicate())
	check(title.is_ready_for_input(), "%s durante a abertura a adianta" % how)
	check(not title.is_leaving(), "%s durante a abertura não sai da tela" % how)
	await wait_frames(int(TitleScreen.ACCEPT_DEBOUNCE_MSEC / 16.0) + 6)
	var visited := _track_scene_changes()
	await _send(event.duplicate())
	check(title.is_leaving(), "%s com a tela pronta inicia a transição" % how)
	await _wait_lobby(how, visited)


func test_zz_flow_boot_title_lobby_by_touch_click_and_gamepad() -> void:
	_remember_scheme()
	var saved := LobbyTestSupport.backup()
	# Boot real: depois das conferências, abre a tela de entrada.
	add_node((load(BOOT_SCENE) as PackedScene).instantiate())
	var title := await _wait_title()
	check(title != null, "o boot abre a tela de entrada")
	check(GameManager.state == GameState.Id.MAIN_MENU, "a entrada é uma tela de menu (fora do gameplay)")
	if title != null:
		title.skip_intro()
		var visited := _track_scene_changes()
		await _send(_touch())
		await _wait_lobby("o toque", visited)
	await _run_flow(_click(), "o clique")
	await _run_flow(_gamepad_button(), "o botão do controle")
	check(not ResourceLoader.exists(REMOVED_MENU_SCENE), "o menu principal intermediário foi removido")
	check(not DataRegistry.has_definition(SceneDefinition.CATEGORY, &"main_menu"), "não há cena 'main_menu' registrada")
	# Lobby: o menu do lobby (pausa do hub) tem o que o menu antigo oferecia, com foco visível no controle.
	var hud := tree.get_first_node_in_group(LobbyHud.GROUP) as LobbyHud
	check(hud != null, "o lobby tem a interface do lobby")
	if hud != null and SceneManager.get_current_scene_id() == SceneIds.LOBBY:
		InputService.call(&"_set_scheme", InputService.Scheme.GAMEPAD)
		hud.open_menu()
		await wait_frames(3)
		check(hud.is_menu_open(), "o menu do lobby abre")
		for button_name: StringName in [&"ResumeButton", &"ActivitiesButton", &"SettingsButton", &"NewGameButton", &"InfoButton", &"QuitButton"]:
			check(hud.get_menu().get_button(button_name) is Button, "o menu do lobby tem %s" % button_name)
		var focus := tree.root.gui_get_focus_owner()
		check(focus is Button, "com controle, um botão do menu recebe o foco")
		if focus is Button:
			check((focus as Button).has_theme_stylebox(&"focus"), "o foco tem estilo visível")
		hud.close_menu()
		await wait_frames(2)
	_restore_scheme()
	# Os testes seguintes rodam sem cena atual (como antes deste arquivo).
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(2)
	LobbyTestSupport.restore(saved)
