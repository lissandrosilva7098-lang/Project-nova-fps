extends TestCase

const TOUCH := preload("res://ui/hud/touch/touch_controls.tscn")


func test_saved_layout_round_trip_deep_copy_and_invalid_fields() -> void:
	var previous := GameSettings.get_touch_layout()
	var layout := {
		"fire": {"position": Vector2(-1, 2), "scale": 50, "visible": false},
		"jump": {"position": Vector2(INF, NAN), "scale": "invalid"},
		"aim": {"position": Vector2(0.83, 0.61), "scale": 0, "visible": "sim"},
		"unknown": {"position": Vector2(0.5, 0.5), "scale": 1},
	}
	GameSettings.set_touch_layout(layout)
	var saved := GameSettings.get_touch_layout()
	check_eq(saved.size(), 2, "ignora controles e campos inválidos")
	check(saved[&"fire"].visible == false and not saved[&"aim"].has("visible"), "só visibilidade booleana é válida")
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
		var example := preview.get_elements()[TouchControls.ELEMENT_SWAP] as TouchButton
		check_eq(example.get_displayed_weapon_ids().size(), 2, "editor mostra as duas linhas para posicionar a faixa")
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


func test_mobile_ammo_button_is_movable_and_tap_cycles_light_weapons() -> void:
	var original_mode := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	var original_layout := GameSettings.get_touch_layout()
	GameSettings.reset_touch_layout()
	var scheme := InputService.current_scheme
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, "auto")
	InputService._set_scheme(InputService.Scheme.TOUCH)
	add_node(make_floor())
	var player := preload("res://player/player.tscn").instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D.IDENTITY)
	var layer := preload("res://ui/hud/game_hud.tscn").instantiate()
	add_node(layer)
	await wait_frames(4)
	var touch := layer.get_node("TouchControls") as TouchControls
	var hud := layer.get_node("GameplayHud") as GameplayHud
	var swap := touch.get_elements()[TouchControls.ELEMENT_SWAP] as TouchButton
	check(swap.is_visible_in_tree() and not (hud.get_node("%CombatStack") as Control).visible,
		"somente o botão de munição assume a troca no mobile")
	var safe := touch.get_layout_area()
	var weapon_rect := swap.get_global_rect()
	var grenade := touch.get_elements()[TouchControls.ELEMENT_PULSE] as Control
	var veil := touch.get_elements()[TouchControls.ELEMENT_ABILITY_1] as Control
	check(weapon_rect.get_center().x > safe.position.x + safe.size.x * 0.75
		and weapon_rect.get_center().y < safe.position.y + safe.size.y * 0.4,
		"munição de toque fica do lado direito, acima dos botões")
	var radar := hud.get_node("%Radar") as Control
	check(radar.get_global_rect().end.y < weapon_rect.position.y
		and radar.get_global_rect().get_center().x > safe.get_center().x,
		"minimapa móvel fica acima do painel de munição à direita")
	check((hud.get_node("%Layout/MobileVitals") as Control).is_visible_in_tree(),
		"vida e energia têm um medidor central no mobile")
	check(grenade.get_global_rect().position.y > safe.get_center().y * 0.82
		and veil.get_global_rect().position.y > safe.get_center().y * 0.82,
		"Véu e granada continuam no grupo inferior")
	var weapon := player.get_weapon()
	var arsenal: Array[StringName] = [&"nemesis_vortex", &"lumen", &"meridian"]
	var lights: Array[StringName] = [&"nemesis_vortex", &"lumen"]
	weapon.set_loadout(arsenal)
	check(weapon.equip_by_id(&"nemesis_vortex"), "equipou a primeira leve")
	await wait_frames(2)
	check_eq(swap.get_displayed_weapon_ids(), lights, "mostra as duas leves, sem a pesada guardada")
	var previous_id := weapon.definition.id
	var press := InputEventScreenTouch.new()
	press.index = 3
	press.position = swap.get_global_rect().get_center()
	press.pressed = true
	tree.root.push_input(press, true)
	await wait_physics_frames(2)
	press.pressed = false
	tree.root.push_input(press, true)
	await wait_physics_frames(40)
	check(weapon.definition.id != previous_id, "tocar na área de munição alterna as armas reais")
	check_eq(swap.get_displayed_weapon_ids(), lights, "troca não oculta a outra leve")
	check(weapon.equip_by_id(&"meridian"), "saca a pesada para mostrar a terceira linha")
	await wait_frames(2)
	check_eq(swap.get_displayed_weapon_ids(), arsenal, "só acrescenta a pesada em mãos")
	check(weapon.equip_by_id(&"lumen"), "guarda a pesada novamente")
	await wait_frames(2)
	check_eq(swap.get_displayed_weapon_ids(), lights, "terceira linha some quando a pesada é guardada")
	GameSettings.set_touch_layout({TouchControls.ELEMENT_SWAP: {"visible": false, "position": Vector2(0.3,0.7)},
		TouchControls.ELEMENT_MOVE_STICK: {"visible": false}})
	await wait_frames(2)
	check(not swap.visible and not (touch.get_node("MoveZone") as Control).visible,
		"remover troca e analógico retira seus alvos")
	GameSettings.set_touch_layout({TouchControls.ELEMENT_SWAP: {"visible": true, "position": Vector2(0.3,0.7)}})
	await wait_frames(2)
	check(swap.visible and touch.get_layout_element_position(TouchControls.ELEMENT_SWAP).distance_to(Vector2(0.3,0.7)) < 0.002,
		"restaurar a faixa devolve a troca na posição escolhida")
	var fake_device := 17
	InputService._on_joy_connection_changed(fake_device, true)
	await wait_frames(2)
	check(not touch.visible and (hud.get_node("%CombatStack") as Control).visible,
		"conectar controle ativa HUD limpo sem pressionar botão físico")
	InputService._set_scheme(InputService.Scheme.TOUCH)
	await wait_frames(2)
	check(not touch.visible, "um toque com controle conectado não religa botões")
	InputService._on_joy_connection_changed(fake_device, false)
	await wait_frames(2)
	check(touch.visible, "ao desconectar, o modo toque volta")
	InputService._update_quick_nav_presence(true)
	await wait_frames(2)
	check(not touch.visible, "detecção física Android também cobre teclado externo")
	InputService._update_quick_nav_presence(false)
	GameSettings.set_touch_layout(original_layout)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, original_mode)
	InputService._set_scheme(scheme)
