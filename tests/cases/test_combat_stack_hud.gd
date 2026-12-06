extends TestCase

const HUD := preload("res://ui/hud/game_hud.tscn")


func test_combat_stack_keeps_readouts_left_and_touches_independent() -> void:
	var previous_scheme := InputService.current_scheme
	var previous_mode := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	var layout := GameSettings.get_touch_layout().duplicate(true)
	for target: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720)]:
		var viewport := SubViewport.new()
		viewport.size = target
		viewport.disable_3d = true
		add_node(viewport)
		var layer := HUD.instantiate()
		viewport.add_child(layer)
		var hud := layer.get_node("GameplayHud") as GameplayHud
		var touch := layer.get_node("TouchControls") as TouchControls
		var deck := hud.get_node("%CombatStack") as Control
		var ability := hud.get_node("%Ability1Slot") as Control
		GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, "never")
		InputService._set_scheme(InputService.Scheme.GAMEPAD)
		await wait_frames(4)
		check(ability.is_visible_in_tree(), "%s: habilidade e dica de controle" % target)
		check((hud.get_node("%WeaponPanel") as Control).get_global_rect().end.x < target.x * 0.5,
			"%s: arma/munição no cluster inferior esquerdo" % target)
		check(deck.get_global_rect().size.y <= 128.0, "%s: indicador compacto no controle" % target)
		check(deck.get_global_rect().end.y > target.y * 0.85,
			"%s: posição baixo sem botões táteis" % target)

		GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, "always")
		InputService._set_scheme(InputService.Scheme.TOUCH)
		await wait_frames(4)
		var stick := touch.get_elements()[TouchControls.ELEMENT_MOVE_STICK] as Control
		var prior := deck.get_global_rect()
		check(not ability.is_visible_in_tree(), "%s: poderes legíveis sem duplicar botão tátil" % target)
		check(not prior.intersects(_visual_rect(stick)), "%s: analógico padrão livre" % target)
		var moved := layout.duplicate(true)
		moved[TouchControls.ELEMENT_MOVE_STICK] = {"position": Vector2(0.12, 0.82), "scale": 1.10}
		touch.apply_layout(moved)
		await wait_frames(4)
		check(not deck.get_global_rect().intersects(_visual_rect(stick)),
			"%s: leitura cede ao analógico personalizado" % target)
		check_eq(GameSettings.get_touch_layout(), layout, "%s: preferências do editor intactas" % target)
		check_eq(deck.mouse_filter, Control.MOUSE_FILTER_IGNORE, "interface informativa passiva")
		viewport.queue_free()
		await wait_frames(2)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, previous_mode)
	InputService._set_scheme(previous_scheme)


static func _visual_rect(control: Control) -> Rect2:
	return control.get_global_transform() * Rect2(Vector2.ZERO, control.size)
