extends TestCase

const CONFIG := preload("res://ui/settings/settings_screen.tscn")


func test_settings_controls_editor_is_first_and_keeps_changes_only_when_saved() -> void:
	var original := GameSettings.get_touch_layout().duplicate(true)
	var scheme := InputService.current_scheme
	InputService.call(&"_set_scheme", InputService.Scheme.GAMEPAD)
	var screen := CONFIG.instantiate() as Control
	add_node(screen)
	check(bool(screen.call(&"select_category", &"controls")), "Controles é uma categoria real")
	await wait_frames(3)
	var button := screen.find_child("EditHudButton", true, false) as Button
	check(button != null and button.is_visible_in_tree(), "Editar HUD fica visível mesmo com controle físico")
	if button == null:
		InputService.call(&"_set_scheme", scheme)
		return
	check_eq(button.get_index(), 0, "atalho vem antes dos ajustes secundários")
	check_eq(tree.root.gui_get_focus_owner(), button, "foco entra na ação de editar pelo controle")
	button.pressed.emit()
	await wait_frames(4)
	var editor := screen.find_child("HudLayoutEditor", true, false) as Control
	check(editor != null and editor.visible, "o botão abre o modal real")
	if editor == null:
		InputService.call(&"_set_scheme", scheme)
		return
	var preview := editor.get("_preview") as TouchControls
	var selector := editor.find_child("HudElementSelector", true, false) as OptionButton
	var slider := editor.find_child("HudElementScale", true, false) as HSlider
	check(preview != null and preview.get_elements().has(&"jump") and selector.item_count > 8,
		"prévia usa a cena viva dos botões, não desenho descartável")
	var selected: StringName = editor.get("_selection")
	var before := preview.get_layout_element_position(selected)
	(editor.find_child("NudgeHudRight", true, false) as Button).pressed.emit()
	slider.value = 140
	await wait_frames(3)
	var candidate := editor.get("_draft") as Dictionary
	check((candidate.get(selected, {}) as Dictionary).has("position"), "controle move a posição normalizada")
	check_near(float(candidate[selected]["scale"]), 1.4, 0.001, "escala do rascunho")
	check_near(float(candidate[selected]["position"].x), before.x + 0.015, 0.025, "seta desloca no sentido esperado")
	check_eq(GameSettings.get_touch_layout(), original, "rascunho não altera a configuração real")
	(editor.find_child("CancelHudLayoutButton", true, false) as Button).pressed.emit()
	await wait_frames(4)
	check(screen.find_child("HudLayoutEditor", true, false) == null and button.is_visible_in_tree(),
		"cancelar retorna à aba Controles")
	check_eq(GameSettings.get_touch_layout(), original, "cancelar descarta alterações")
	button.pressed.emit()
	await wait_frames(4)
	editor = screen.find_child("HudLayoutEditor", true, false) as Control
	var restore := editor.find_child("ResetHudLayoutButton", true, false) as Button
	restore.pressed.emit()
	check_eq(editor.get("_draft"), {}, "restaurar limpa apenas o rascunho")
	check_eq(GameSettings.get_touch_layout(), original, "restaurar ainda não afeta o jogo")
	(editor.find_child("NudgeHudDown", true, false) as Button).pressed.emit()
	var saved := (editor.get("_draft") as Dictionary).duplicate(true)
	(editor.find_child("SaveHudLayoutButton", true, false) as Button).pressed.emit()
	await wait_frames(4)
	check_eq(GameSettings.get_touch_layout(), saved, "Salvar confirma o layout normalizado real")
	GameSettings.set_touch_layout(original)
	GameSettings.save_now()
	InputService.call(&"_set_scheme", scheme)


func test_touch_drag_uses_hud_preview_without_firing() -> void:
	var old_scheme := InputService.current_scheme
	InputService.call(&"_set_scheme", InputService.Scheme.TOUCH)
	var screen := CONFIG.instantiate() as Control
	add_node(screen)
	screen.call(&"select_category", &"controls")
	var button := screen.find_child("EditHudButton", true, false) as Button
	button.pressed.emit()
	await wait_frames(5)
	var editor := screen.find_child("HudLayoutEditor", true, false) as Control
	var preview := editor.get("_preview") as TouchControls
	var fire := preview.get_elements().get(&"fire") as Control
	var middle := fire.get_global_transform_with_canvas() * (fire.size * 0.5)
	var original := preview.get_layout_element_position(&"fire")
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = middle
	down.pressed = true
	tree.root.push_input(down, true)
	await wait_frames(1)
	check_eq(editor.get("_selection"), &"fire", "tocar no controle visível seleciona Disparo")
	var swipe := InputEventScreenDrag.new()
	swipe.index = 0
	swipe.position = middle + Vector2(-22.0, -10.0)
	swipe.relative = Vector2(-22.0, -10.0)
	tree.root.push_input(swipe, true)
	await wait_frames(3)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = swipe.position
	tree.root.push_input(release, true)
	check(preview.get_layout_element_position(&"fire").x < original.x, "o gesto move o botão real da prévia")
	check(not Input.is_action_pressed(InputActions.FIRE), "o mesmo gesto não emite disparo")
	(editor.find_child("CancelHudLayoutButton", true, false) as Button).pressed.emit()
	InputService.call(&"_set_scheme", old_scheme)



func test_editor_hide_stick_is_preview_only_until_saved_and_persists() -> void:
	var previous := GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, true)
	var screen := CONFIG.instantiate() as Control
	add_node(screen)
	screen.call(&"select_category", &"controls")
	var open_button := screen.find_child("EditHudButton", true, false) as Button
	open_button.pressed.emit()
	await wait_frames(3)
	var editor := screen.find_child("HudLayoutEditor", true, false) as Control
	var hide_button := editor.find_child("HideHudStick", true, false) as CheckButton
	var preview := editor.get("_preview") as TouchControls
	var stick := preview.get_elements()[TouchControls.ELEMENT_MOVE_STICK] as VirtualStick
	check(not hide_button.button_pressed and stick.is_graphic_visible(), "rascunho parte da preferência salva")
	hide_button.button_pressed = true
	check(not stick.is_graphic_visible(), "a prévia mostra a mudança imediatamente")
	check(GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK), "rascunho não altera a preferência")
	(editor.find_child("CancelHudLayoutButton", true, false) as Button).pressed.emit()
	await wait_frames(3)
	check(GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK), "cancelar mantém preferência")
	open_button.pressed.emit()
	await wait_frames(3)
	editor = screen.find_child("HudLayoutEditor", true, false) as Control
	hide_button = editor.find_child("HideHudStick", true, false) as CheckButton
	hide_button.button_pressed = true
	(editor.find_child("SaveHudLayoutButton", true, false) as Button).pressed.emit()
	await wait_frames(3)
	check(not GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK), "Salvar confirma que só a arte fica oculta")
	var reader := preload("res://core/settings/game_settings.gd").new() as Node
	reader._load_from_disk()
	check(not bool(reader.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK)), "reabrir mantém o analógico invisível")
	reader.free()
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, previous)
	GameSettings.save_now()


func test_each_control_can_be_hidden_and_restored_in_editor() -> void:
	var original := GameSettings.get_touch_layout()
	GameSettings.reset_touch_layout()
	var screen := CONFIG.instantiate() as Control
	add_node(screen)
	screen.call(&"select_category", &"controls")
	(screen.find_child("EditHudButton", true, false) as Button).pressed.emit()
	await wait_frames(5)
	var editor := screen.find_child("HudLayoutEditor", true, false) as Control
	var preview := editor.get("_preview") as TouchControls
	var ids: Array = editor.get("_ids")
	var select := editor.find_child("HudElementSelector", true, false) as OptionButton
	var show := editor.find_child("ShowHudElement", true, false) as CheckButton
	for id: StringName in ids:
		select.item_selected.emit(ids.find(id))
		show.button_pressed = true
		show.button_pressed = false
		check(not (preview.get_elements()[id] as Control).visible, "%s removido da prévia" % id)
		check_eq(editor.get("_draft")[id]["visible"], false, "visibilidade no rascunho")
		show.button_pressed = true
		check((preview.get_elements()[id] as Control).visible, "%s pode ser recolocado" % id)
	select.item_selected.emit(ids.find(TouchControls.ELEMENT_PULSE))
	var grenade := preview.get_elements()[TouchControls.ELEMENT_PULSE] as Control
	var before := preview.get_layout_element_position(TouchControls.ELEMENT_PULSE)
	(editor.find_child("NudgeHudLeft", true, false) as Button).pressed.emit()
	show.button_pressed = false
	check(not grenade.visible, "granada escondida no editor")
	check_eq(GameSettings.get_touch_layout(), {}, "rascunho continua isolado")
	(editor.find_child("SaveHudLayoutButton", true, false) as Button).pressed.emit()
	await wait_frames(3)
	var saved: Dictionary = GameSettings.get_touch_layout()[TouchControls.ELEMENT_PULSE]
	check(saved["position"].x < before.x and not saved["visible"], "salva posição e remoção juntas")
	GameSettings.set_touch_layout(original)
	GameSettings.save_now()
