extends TestCase
## Testes dos controles de toque. Eventos de toque são entregues direto aos
## controles (`_gui_input`), o que valida a lógica de cada controle. O
## roteamento real de dedos pela tela e o conforto do layout só podem ser
## confirmados em um aparelho Android.

const TOUCH_SCENE := preload("res://ui/hud/touch/touch_controls.tscn")
const SCREEN_SIZE := Vector2(1280.0, 720.0)
const MAX_ELEMENT_SIZE := 130.0
## Fração máxima da tela ocupada pelos controles.
const MAX_SCREEN_COVERAGE := 0.12

var _saved_opacity: float = 0.85
var _saved_scale: float = 1.0


func _make_controls() -> TouchControls:
	_saved_opacity = GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_OPACITY)
	_saved_scale = GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_SCALE)
	# A janela raiz do modo headless tem tamanho zero: hospeda os controles
	# em um Control com o tamanho lógico da tela do jogo.
	var host := Control.new()
	host.size = SCREEN_SIZE
	add_node(host)
	var controls := TOUCH_SCENE.instantiate() as TouchControls
	host.add_child(controls)
	await wait_frames(3)
	return controls


func _restore_settings() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_OPACITY, _saved_opacity)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE, _saved_scale)


func _touch(index: int, pressed: bool, position: Vector2 = Vector2.ZERO) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = position
	return event


func _drag(index: int, position: Vector2, relative: Vector2 = Vector2.ZERO) -> InputEventScreenDrag:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	event.relative = relative
	event.screen_relative = relative
	return event


func test_all_required_elements_exist() -> void:
	var controls := await _make_controls()
	var elements := controls.get_elements()
	for id: StringName in [TouchControls.ELEMENT_MOVE_STICK, TouchControls.ELEMENT_FIRE, TouchControls.ELEMENT_JUMP,
			TouchControls.ELEMENT_RELOAD, TouchControls.ELEMENT_SPRINT, TouchControls.ELEMENT_PAUSE]:
		check(elements.has(id), "elemento '%s' presente" % id)
	check_eq((elements[TouchControls.ELEMENT_FIRE] as TouchButton).action, InputActions.FIRE, "botão de disparo aciona 'fire'")
	check_eq((elements[TouchControls.ELEMENT_RELOAD] as TouchButton).action, InputActions.RELOAD, "botão de recarga aciona 'reload'")
	check_eq((elements[TouchControls.ELEMENT_JUMP] as TouchButton).action, InputActions.JUMP, "botão de pulo aciona 'jump'")
	check(not elements.has(&"camera"), "não há botão de terceira pessoa no toque")
	check_eq((elements[TouchControls.ELEMENT_PAUSE] as TouchButton).action, InputActions.OPTIONS, "engrenagem abre configurações")


func test_fire_button_presses_and_releases_action() -> void:
	var controls := await _make_controls()
	var fire := controls.get_elements()[TouchControls.ELEMENT_FIRE] as TouchButton
	fire._gui_input(_touch(0, true))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.FIRE), "tocar no botão pressiona 'fire'")
	fire._gui_input(_touch(0, false))
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.FIRE), "soltar o dedo solta 'fire'")


func test_button_ignores_other_fingers_while_held() -> void:
	var controls := await _make_controls()
	var fire := controls.get_elements()[TouchControls.ELEMENT_FIRE] as TouchButton
	fire._gui_input(_touch(3, true))
	fire._gui_input(_touch(7, false))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.FIRE), "soltar outro dedo não solta o botão")
	fire._gui_input(_touch(3, false))
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.FIRE), "o dedo original solta o botão")


func test_multitouch_stick_and_fire_together() -> void:
	var controls := await _make_controls()
	var stick := controls.get_elements()[TouchControls.ELEMENT_MOVE_STICK] as VirtualStick
	var fire := controls.get_elements()[TouchControls.ELEMENT_FIRE] as TouchButton
	stick._gui_input(_touch(0, true, Vector2(100.0, 100.0)))
	stick._gui_input(_drag(0, Vector2(100.0 + stick.radius, 100.0)))
	fire._gui_input(_touch(1, true))
	await wait_frames(2)
	check(Input.get_action_strength(InputActions.MOVE_RIGHT) > 0.95, "analógico para a direita com o dedo 0")
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.FIRE), "disparo simultâneo com o dedo 1")
	stick._gui_input(_touch(0, false))
	await wait_frames(2)
	check_eq(Input.get_action_strength(InputActions.MOVE_RIGHT), 0.0, "soltar o analógico zera o movimento")
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.FIRE), "o disparo continua pressionado")
	fire._gui_input(_touch(1, false))


func test_stick_maps_directions_and_dead_zone() -> void:
	var controls := await _make_controls()
	var stick := controls.get_elements()[TouchControls.ELEMENT_MOVE_STICK] as VirtualStick
	var origin := Vector2(100.0, 100.0)
	stick._gui_input(_touch(0, true, origin))
	stick._gui_input(_drag(0, origin + Vector2(stick.radius * 0.05, 0.0)))
	check_eq(stick.get_value(), Vector2.ZERO, "movimento dentro da zona morta é ignorado")
	stick._gui_input(_drag(0, origin + Vector2(0.0, -stick.radius * 0.5)))
	await wait_frames(2)
	check(Input.get_action_strength(InputActions.MOVE_FORWARD) > 0.4, "arrastar para cima = frente")
	stick._gui_input(_drag(0, origin + Vector2(0.0, stick.radius * 0.5)))
	await wait_frames(2)
	check(Input.get_action_strength(InputActions.MOVE_BACK) > 0.4, "arrastar para baixo = trás")
	await wait_frames(2)
	check_eq(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.0, "frente zerada ao inverter")
	stick._gui_input(_drag(0, origin + Vector2(-stick.radius * 3.0, 0.0)))
	check_near(stick.get_value().length(), 1.0, 0.01, "o valor é limitado ao raio do analógico")
	await wait_frames(2)
	check(Input.get_action_strength(InputActions.MOVE_LEFT) > 0.95, "arrastar para a esquerda")
	stick._gui_input(_touch(0, false))


func test_stick_auto_sprint_only_when_pushed_forward_to_the_edge() -> void:
	var controls := await _make_controls()
	var stick := controls.get_elements()[TouchControls.ELEMENT_MOVE_STICK] as VirtualStick
	var origin := Vector2(100.0, 100.0)
	stick._gui_input(_touch(0, true, origin))
	stick._gui_input(_drag(0, origin + Vector2(0.0, -stick.radius * 0.6)))
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.SPRINT), "inclinação parcial anda sem correr")
	stick._gui_input(_drag(0, origin + Vector2(0.0, -stick.radius * 1.2)))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.SPRINT), "empurrar até o fim corre")
	stick._gui_input(_drag(0, origin + Vector2(0.0, -stick.radius * 0.6)))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.SPRINT), "voltar para o meio mantém a trava até cancelar")
	stick._gui_input(_drag(0, origin + Vector2(0.0, stick.radius)))
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.SPRINT), "empurrar para trás não corre")
	stick._gui_input(_drag(0, origin + Vector2(0.0, -stick.radius * 1.2)))
	stick._gui_input(_touch(0, false))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.SPRINT), "soltar mantém corrida travada")
	stick.release()


func test_look_area_converts_drag_to_degrees() -> void:
	var controls := await _make_controls()
	var look := controls.get_node("%LookArea") as TouchLookArea
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SENSITIVITY, 1.0)
	InputService.clear_look_delta()
	look._gui_input(_touch(0, true, Vector2(900.0, 300.0)))
	look._gui_input(_drag(0, Vector2(950.0, 300.0), Vector2(50.0, 0.0)))
	look._gui_input(_touch(0, false))
	var delta := InputService.consume_look_delta()
	check_near(delta.x, 50.0 * InputService.TOUCH_DEGREES_PER_PIXEL, 0.01, "50 px viram graus conforme a sensibilidade")
	check_near(delta.y, 0.0, 0.0001, "sem movimento vertical")
	look._gui_input(_drag(0, Vector2(960.0, 300.0), Vector2(10.0, 0.0)))
	check_eq(InputService.consume_look_delta(), Vector2.ZERO, "arrastar sem dedo apoiado não gira a câmera")


func test_release_all_clears_every_held_action() -> void:
	var controls := await _make_controls()
	var elements := controls.get_elements()
	(elements[TouchControls.ELEMENT_FIRE] as TouchButton)._gui_input(_touch(1, true))
	(elements[TouchControls.ELEMENT_JUMP] as TouchButton)._gui_input(_touch(2, true))
	var stick := elements[TouchControls.ELEMENT_MOVE_STICK] as VirtualStick
	stick._gui_input(_touch(3, true, Vector2(100.0, 100.0)))
	stick._gui_input(_drag(3, Vector2(100.0, 100.0 - stick.radius)))
	controls.release_all()
	await wait_frames(2)
	for action: StringName in [InputActions.FIRE, InputActions.JUMP, InputActions.MOVE_FORWARD, InputActions.SPRINT]:
		await wait_frames(2)
		check(not Input.is_action_pressed(action), "'%s' solta após release_all" % action)


func test_layout_is_compact_and_reachable() -> void:
	var controls := await _make_controls()
	# Containers ocultos não distribuem os filhos: o conjunto só é medido visível.
	controls.visible = true
	await wait_frames(3)
	var elements := controls.get_elements()
	var covered_area := 0.0
	var rects: Dictionary = {}
	for id: StringName in elements:
		var control := elements[id] as Control
		var rect := Rect2(control.global_position, control.size * control.scale)
		rects[id] = rect
		covered_area += rect.size.x * rect.size.y
		check(rect.size.x <= MAX_ELEMENT_SIZE * 2.4 and rect.size.y <= MAX_ELEMENT_SIZE * 2.4, "'%s' não é grande demais (%s)" % [id, rect.size])
		check(Rect2(Vector2.ZERO, SCREEN_SIZE).encloses(rect), "'%s' está dentro da tela (%s)" % [id, rect])
	check(covered_area / (SCREEN_SIZE.x * SCREEN_SIZE.y) < MAX_SCREEN_COVERAGE,
		"os controles ocupam pouca tela (%.1f%%)" % (covered_area / (SCREEN_SIZE.x * SCREEN_SIZE.y) * 100.0))
	var stick_rect: Rect2 = rects[TouchControls.ELEMENT_MOVE_STICK]
	check(stick_rect.get_center().x < SCREEN_SIZE.x * 0.35 and stick_rect.get_center().y > SCREEN_SIZE.y * 0.5, "analógico no canto inferior esquerdo")
	for id: StringName in [TouchControls.ELEMENT_FIRE, TouchControls.ELEMENT_JUMP, TouchControls.ELEMENT_RELOAD]:
		var rect: Rect2 = rects[id]
		check(rect.get_center().x > SCREEN_SIZE.x * 0.7, "'%s' ao alcance do polegar direito" % id)
	var ids: Array = rects.keys()
	for first in ids.size():
		for second in range(first + 1, ids.size()):
			check(not (rects[ids[first]] as Rect2).intersects(rects[ids[second]] as Rect2), "'%s' e '%s' não se sobrepõem" % [ids[first], ids[second]])


func test_opacity_and_scale_follow_settings() -> void:
	var controls := await _make_controls()
	var fire := controls.get_elements()[TouchControls.ELEMENT_FIRE] as Control
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_OPACITY, 0.4)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE, 1.2)
	check_near((controls.get_node("%Layout") as Control).modulate.a, 0.4, 0.001, "opacidade aplicada")
	check_near(fire.scale.x, 1.2, 0.001, "escala aplicada")
	_restore_settings()


func test_apply_layout_moves_and_scales_elements() -> void:
	var controls := await _make_controls()
	var fire := controls.get_elements()[TouchControls.ELEMENT_FIRE] as Control
	var before := fire.position
	var before_scale := fire.scale.x
	controls.apply_layout({TouchControls.ELEMENT_FIRE: {
		TouchControls.LAYOUT_OFFSET: Vector2(-40.0, -30.0), TouchControls.LAYOUT_SCALE: 1.5}})
	await wait_frames(2)
	check_near(fire.position.x, before.x - 40.0, 0.5, "deslocamento horizontal aplicado")
	check_near(fire.position.y, before.y - 30.0, 0.5, "deslocamento vertical aplicado")
	check_near(fire.scale.x, before_scale * 1.5, 0.001, "escala individual aplicada")
	controls.apply_layout({})
	await wait_frames(2)
	check_near(fire.position.x, before.x, 0.5, "layout vazio volta ao padrão")
	check_near(fire.scale.x, before_scale, 0.001, "escala volta ao padrão")
	_restore_settings()


func test_button_labels_fit_inside_their_circles() -> void:
	var host := Control.new()
	host.size = Vector2(1280.0, 720.0)
	add_node(host)
	var controls := TOUCH_SCENE.instantiate() as TouchControls
	host.add_child(controls)
	await wait_frames(3)
	for id: StringName in controls.get_elements():
		var button := controls.get_elements()[id] as TouchButton
		if button == null or button.label_text.is_empty():
			continue
		var font_size := button.get_label_font_size()
		var width := button.get_theme_default_font().get_string_size(button.label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		check(font_size >= TouchButton.LABEL_MIN_FONT_SIZE, "rótulo de '%s' legível (%d)" % [id, font_size])
		check(width <= button.button_radius * 2.0, "rótulo de '%s' cabe no círculo (%.0f <= %.0f)" % [id, width, button.button_radius * 2.0])



func test_mobile_layout_has_direct_grenade_and_emits_punch_and_swap_hold() -> void:
	var controls := await _make_controls()
	var elements := controls.get_elements()
	var jump := elements[TouchControls.ELEMENT_JUMP] as TouchButton
	var crouch := elements[TouchControls.ELEMENT_CROUCH] as TouchButton
	var grenade := elements[TouchControls.ELEMENT_PULSE] as TouchButton
	var punch := elements[TouchControls.ELEMENT_MELEE] as TouchButton
	var swap := elements[TouchControls.ELEMENT_SWAP] as TouchButton
	check_eq(controls._default_centers[TouchControls.ELEMENT_JUMP], Vector2(-46.0, -156.0), "Pular mudou para o lugar anterior de Pulso")
	check_eq(controls._default_centers[TouchControls.ELEMENT_CROUCH], Vector2(-56.0, -64.0), "Agachar mudou para o lugar anterior de Pular")
	check_eq(jump.action, InputActions.JUMP, "Pular preserva a própria ação")
	check_eq(crouch.action, InputActions.CROUCH, "Agachar preserva a própria ação")
	check_eq(grenade.label_text, "Granada", "identifica o que o botão arremessa")
	check_eq(grenade.action, InputActions.PULSE_GRENADE, "Granada usa a habilidade real")
	check_eq(punch.label_text, "Soco", "legenda explícita para o corpo a corpo")
	check_eq(punch.action, InputActions.MELEE, "Soco usa a ação real")
	check_eq(swap.action, InputActions.WEAPON_GESTURE, "toque e pressão longa passam pelo mesmo gesto")
	punch._gui_input(_touch(22, true))
	swap._gui_input(_touch(23, true))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.MELEE), "toque mantém Soco pressionado")
	check(Input.is_action_pressed(InputActions.WEAPON_GESTURE), "Trocar fica pressionado para o reconhecedor de gesto")
	punch._gui_input(_touch(22, false))
	swap._gui_input(_touch(23, false))
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.MELEE), "Soco solta")
	check(not Input.is_action_pressed(InputActions.WEAPON_GESTURE), "Trocar informa a soltura")


func test_hiding_stick_art_preserves_zone_drag_and_held_direction() -> void:
	var show_before := GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK)
	var mode_before := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, true)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, InputService.TOUCH_MODE_ALWAYS)
	var controls := await _make_controls()
	var zone := controls.get_node("%MoveZone") as TouchMoveZone
	var stick := controls.get_elements()[TouchControls.ELEMENT_MOVE_STICK] as VirtualStick
	var origin := Vector2(120.0, 240.0)
	zone._gui_input(_touch(25, true, origin))
	zone._gui_input(_drag(25, origin + Vector2(40.0, 0.0)))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.MOVE_RIGHT), "zona entrega o arrasto")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, false)
	await wait_frames(2)
	check(zone.is_visible_in_tree() and stick.is_visible_in_tree(), "os controles de entrada continuam ativos")
	check(not stick.is_graphic_visible(), "desenho é ocultado")
	check(Input.is_action_pressed(InputActions.MOVE_RIGHT), "ocultar não interrompe o dedo atual")
	zone._gui_input(_touch(25, false))
	zone._gui_input(_touch(26, true, origin))
	zone._gui_input(_drag(26, origin + Vector2(0.0, -35.0)))
	await wait_frames(2)
	check(Input.get_action_strength(InputActions.MOVE_FORWARD) > 0.20, "novo toque anda mesmo sem desenho")
	zone._gui_input(_touch(26, false))
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.MOVE_FORWARD), "soltar continua zerando o eixo")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SHOW_STICK, show_before)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, mode_before)
