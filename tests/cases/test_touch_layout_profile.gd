extends TestCase

const TOUCH := preload("res://ui/hud/touch/touch_controls.tscn")


func test_saved_layout_round_trip_deep_copy_and_invalid_fields() -> void:
	var previous := GameSettings.get_touch_layout()
	var layout := {
		"fire": {"position": Vector2(-1, 2), "scale": 50},
		"jump": {"position": Vector2(INF, NAN), "scale": "invalid"},
		"aim": {"position": Vector2(0.83, 0.61), "scale": 0},
		"unknown": {"position": Vector2(0.5, 0.5), "scale": 1},
	}
	GameSettings.set_touch_layout(layout)
	var saved := GameSettings.get_touch_layout()
	check_eq(saved.size(), 2, "ignora controles e campos inválidos")
	check_eq(saved[&"fire"].position, Vector2(0.0, 1.0), "normaliza a posição")
	check_near(saved[&"fire"].scale, 1.5, 0.01, "limita tamanho máximo")
	check_near(saved[&"aim"].scale, 0.65, 0.01, "limita tamanho mínimo")
	layout["fire"]["scale"] = 1.0
	saved[&"fire"]["scale"] = 1.0
	check_near(GameSettings.get_touch_layout()[&"fire"].scale, 1.5, 0.01, "rascunhos não mudam o perfil")
	check(GameSettings.save_now(), "settings.cfg foi gravado")
	var reader := preload("res://core/settings/game_settings.gd").new() as Node
	reader._load_from_disk()
	check_eq(reader.get_touch_layout(), GameSettings.get_touch_layout(), "nova instância lê o mesmo layout do arquivo real")
	GameSettings.reset_touch_layout()
	check_eq(GameSettings.get_touch_layout(), {}, "volta ao padrão original")
	check(GameSettings.save_now(), "restauração é persistida")
	reader._load_from_disk()
	check_eq(reader.get_touch_layout(), {}, "reabertura mantém o layout padrão")
	reader.free()
	GameSettings.set_touch_layout(previous)
	GameSettings.save_now()


func test_preview_is_passive_and_runtime_applies_saved_layout_on_different_sizes() -> void:
	var previous := GameSettings.get_touch_layout()
	var previous_mode := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, InputService.TOUCH_MODE_ALWAYS)
	GameSettings.reset_touch_layout()
	for viewport_size: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 960)]:
		var host := SubViewport.new()
		host.size = viewport_size
		add_node(host)
		var actual := TOUCH.instantiate() as TouchControls
		host.add_child(actual)
		var preview := TOUCH.instantiate() as TouchControls
		preview.set_layout_preview(true)
		host.add_child(preview)
		await wait_frames(3)
		var id := TouchControls.ELEMENT_FIRE
		var default_pos := actual.get_layout_element_position(id)
		preview.apply_layout({id: {"position": Vector2(0.72, 0.45), "scale": 1.30},
			TouchControls.ELEMENT_JUMP: {"position": Vector2(1.0, 0.0), "scale": 1.5}})
		await wait_frames(2)
		check(preview.get_layout_element_position(id).distance_to(Vector2(0.72, 0.45)) < 0.003, "preview usa centro normalizado")
		check_eq(actual.get_layout_element_position(id), default_pos, "rascunho não desloca HUD jogável")
		check_eq(GameSettings.get_touch_layout(), {}, "editar não salva")
		var fire := preview.get_elements()[id] as TouchButton
		var jump := preview.get_elements()[TouchControls.ELEMENT_JUMP] as TouchButton
		check(preview.get_layout_area().grow(0.01).encloses(jump.get_global_rect()), "mantém botão ampliado totalmente na área segura")
		var tap := InputEventScreenTouch.new()
		tap.index = 5
		tap.pressed = true
		fire._gui_input(tap)
		await wait_frames(1)
		check(not fire.is_held() and not Input.is_action_pressed(InputActions.FIRE), "preview ignora até entrega direta de entrada")
		GameSettings.set_touch_layout({id: {"position": Vector2(0.72, 0.45), "scale": 1.30}})
		await wait_frames(2)
		check(actual.get_layout_element_position(id).distance_to(Vector2(0.72, 0.45)) < 0.003, "HUD aplica salvar em tempo real")
		check_near((actual.get_elements()[id] as Control).scale.x, fire.scale.x, 0.001, "HUD e edição usam a mesma escala")
		GameSettings.reset_touch_layout()
		await wait_frames(2)
		check_eq(actual.get_layout_element_position(id), default_pos, "restaura sem mover o rascunho aberto")
		host.queue_free()
		await wait_frames(1)
	GameSettings.set_touch_layout(previous)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, previous_mode)
	GameSettings.save_now()
