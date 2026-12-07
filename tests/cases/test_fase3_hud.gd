extends TestCase
## Fase 3 (A2): HUD mobile, controles de toque, troca de arma e interação.
##
## Eventos simulados provam a LÓGICA (layout em unidades do viewport lógico,
## sinais, ações). Não provam o aparelho: conforto do polegar, toque real em várias
## telas, mouse capturado e controle físico só o RedMagic confirma.

const PLAYER_SCENE := preload("res://player/player.tscn")
const HUD_SCENE := preload("res://ui/hud/game_hud.tscn")
const TOUCH_SCENE := preload("res://ui/hud/touch/touch_controls.tscn")
## Resoluções físicas de referência (stretch canvas_items/expand com base 1280x720).
const RESOLUTIONS: Array[Vector2i] = [Vector2i(2400, 1080), Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1024, 768)]
const BASE := Vector2(1280.0, 720.0)
## Área central que nada pode cobrir (mira e anel de dano ficam livres).
const CENTER_FREE_HALF := Vector2(130.0, 90.0)
const PRIMARY := &"challenger"
const ZEPHYR := &"zephyr_pulse"

var _saved: Dictionary = {}


## Interativo de teste (a classe base real fica em `world/interaction/`, do mundo).
class FakeInteractable extends Area3D:
	var interaction_id: StringName = &"test_terminal"
	var prompt_text: String = "Ativar terminal"
	var kind: StringName = &"terminal"
	var allowed: bool = true
	var used_by: Array[Node] = []

	func _init() -> void:
		add_to_group(&"interactable")

	func can_interact(_by: Node) -> bool:
		return allowed

	func interact(by: Node) -> void:
		used_by.append(by)
		EventBus.interacted.emit(interaction_id, kind)


static func logical_size(resolution: Vector2i) -> Vector2:
	var aspect := float(resolution.x) / float(resolution.y)
	if aspect >= BASE.x / BASE.y:
		return Vector2(roundf(BASE.y * aspect), BASE.y)
	return Vector2(BASE.x, roundf(BASE.x / aspect))


func _save_settings() -> void:
	for key: StringName in [SettingKeys.CONTROLS_TOUCH_SCALE, SettingKeys.CONTROLS_TOUCH_SCALE_MOVE,
			SettingKeys.CONTROLS_TOUCH_SCALE_COMBAT, SettingKeys.CONTROLS_TOUCH_LEFT_FIRE]:
		_saved[key] = GameSettings.get_value(key)


func _restore_settings() -> void:
	for key: StringName in _saved:
		GameSettings.set_value(key, _saved[key])
	_saved.clear()


## HUD completo (CanvasLayer) dentro de um SubViewport do tamanho lógico pedido.
func _make_hud_viewport(size: Vector2) -> Dictionary:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(size)
	viewport.disable_3d = true
	add_node(viewport)
	var layer := HUD_SCENE.instantiate()
	viewport.add_child(layer)
	await wait_frames(4)
	return {"viewport": viewport, "hud": layer.get_node("GameplayHud"), "touch": layer.get_node("TouchControls")}


func _spawn_player() -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(5)
	return player


func _touch(index: int, pressed: bool, position: Vector2 = Vector2.ZERO) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = position
	return event


func _drag(index: int, position: Vector2) -> InputEventScreenDrag:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	return event


static func _rect_of(control: Control) -> Rect2:
	return control.get_global_transform() * Rect2(Vector2.ZERO, control.size)


## Mostra tudo o que pode aparecer ao mesmo tempo (pior caso de ocupação).
func _show_everything(hud: GameplayHud, touch: TouchControls) -> void:
	touch.visible = true
	(touch.get_elements()[TouchControls.ELEMENT_INTERACT] as Control).visible = true
	EventBus.mission_started.emit(&"assault_zenith_core")
	EventBus.mission_objective_updated.emit(&"assault_zenith_core", 0, "Elimine os rastreadores da praça central", 3, 8)
	EventBus.boss_encounter_started.emit(&"warden_colossus", "Colosso Guardião")
	(hud.get_node("%TargetPanel") as Control).visible = true
	(hud.get_node("%InteractPrompt") as Control).visible = true


func _hide_everything() -> void:
	EventBus.boss_encounter_ended.emit(&"warden_colossus", true)
	EventBus.mission_failed.emit(&"assault_zenith_core", "")


func _hud_panels(hud: GameplayHud) -> Dictionary:
	var panels := {}
	for node_name: String in ["Radar", "ObjectivePanel", "BossPanel", "TargetPanel", "CombatStack", "InteractPrompt"]:
		var control := hud.get_node("%" + node_name) as Control
		if control.is_visible_in_tree():
			panels[node_name] = _rect_of(control)
	var vitals := hud.get_node("%Layout/MobileVitals") as Control
	if vitals.is_visible_in_tree():
		panels["MobileVitals"] = _rect_of(vitals)
	return panels


func _touch_rects(touch: TouchControls) -> Dictionary:
	var rects := {}
	for id: StringName in touch.get_elements():
		var control := touch.get_elements()[id] as Control
		if control.visible:
			rects[String(id)] = _rect_of(control)
	return rects


func _check_layout(hud: GameplayHud, touch: TouchControls, screen: Vector2, label: String) -> void:
	var screen_rect := Rect2(Vector2.ZERO, screen)
	var center_rect := Rect2(screen * 0.5 - CENTER_FREE_HALF, CENTER_FREE_HALF * 2.0)
	var panels := _hud_panels(hud)
	var buttons := _touch_rects(touch)
	check(panels.size() == 6, "%s: os 6 painéis informativos estão visíveis (%d)" % [label, panels.size()])
	check(buttons.size() == 15, "%s: 15 posições editáveis, incluindo os dois tipos de poder (%d)" % [label, buttons.size()])
	var all := {}
	for key: String in panels:
		all["hud:" + key] = panels[key]
	for key: String in buttons:
		all["toque:" + key] = buttons[key]
	var problems: Array[String] = []
	for key: String in all:
		var rect: Rect2 = all[key]
		if not screen_rect.encloses(rect):
			problems.append("%s fora da tela %s" % [key, rect])
		if rect.intersects(center_rect):
			problems.append("%s cobre o centro %s" % [key, rect])
	var keys: Array = all.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			if (all[keys[i]] as Rect2).intersects(all[keys[j]] as Rect2):
				problems.append("%s × %s" % [keys[i], keys[j]])
	check(problems.is_empty(), "%s: nada fora da tela, sobre o centro ou sobreposto (%s)" % [label, "; ".join(problems)])


func test_layout_fits_without_overlap_in_every_reference_resolution() -> void:
	_save_settings()
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_LEFT_FIRE, true)
	for resolution: Vector2i in RESOLUTIONS:
		var size := logical_size(resolution)
		var setup := await _make_hud_viewport(size)
		var hud := setup["hud"] as GameplayHud
		var touch := setup["touch"] as TouchControls
		for scale_case: Array in [[1.0, 1.0, 1.0], [1.4, 1.25, 1.25], [0.7, 0.8, 0.8]]:
			GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE, scale_case[0])
			GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE_MOVE, scale_case[1])
			GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE_COMBAT, scale_case[2])
			_show_everything(hud, touch)
			await wait_frames(3)
			_check_layout(hud, touch, size, "%dx%d escala %.2f×%.2f" % [resolution.x, resolution.y, scale_case[0], scale_case[2]])
		_hide_everything()
		(setup["viewport"] as Node).queue_free()
		await wait_frames(2)
	_restore_settings()


func test_only_equipped_power_is_shown_during_play() -> void:
	var kit := tree.root.get_node("PlayerData") as PlayerDataService
	var previous := kit.loadout.equipped_power
	kit.loadout.equip_power(NovaPower.DEFAULT)
	var player := await _spawn_player()
	var setup := await _make_hud_viewport(BASE)
	var touch := setup["touch"] as TouchControls
	touch._bind_player(player)
	var veil := touch.get_elements()[TouchControls.ELEMENT_ABILITY_1] as Control
	var gravity := touch.get_elements()[TouchControls.ELEMENT_ABILITY_2] as Control
	check(veil.visible and not gravity.visible, "só o botão do Véu fica disponível")
	kit.loadout.equip_power(&"gravity_repel")
	check(gravity.visible and not veil.visible, "mudar a build troca o botão para o poder equipado")
	kit.loadout.equip_power(previous)


func test_safe_scale_limits_each_group_and_scales_positions_together() -> void:
	_save_settings()
	var setup := await _make_hud_viewport(Vector2(1280.0, 720.0))
	var touch := setup["touch"] as TouchControls
	touch.visible = true
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE, 1.0)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE_COMBAT, 1.2)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE_MOVE, 1.0)
	await wait_frames(2)
	check_near(touch.get_group_scale(TouchControls.GROUP_COMBAT), 1.2, 0.001, "escala do combate = geral × grupo")
	check_near(touch.get_group_scale(TouchControls.GROUP_MOVE), 1.0, 0.001, "o lado do movimento não muda")
	check_near((touch.get_elements()[TouchControls.ELEMENT_FIRE] as Control).scale.x, 1.2, 0.001, "botão de tiro escalado")
	check_near((touch.get_elements()[TouchControls.ELEMENT_MOVE_STICK] as Control).scale.x, 1.0, 0.001, "analógico não escalado")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE, 1.4)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SCALE_COMBAT, 1.25)
	await wait_frames(2)
	var limit := touch.get_group_scale_limit(TouchControls.GROUP_COMBAT)
	check(limit < 1.75, "o tamanho seguro limita o pedido de 1,75 (limite %.2f)" % limit)
	check_near(touch.get_group_scale(TouchControls.GROUP_COMBAT), limit, 0.001, "a escala efetiva para no limite")
	(setup["viewport"] as Node).queue_free()
	_restore_settings()


func test_every_touch_button_triggers_its_action() -> void:
	var host := Control.new()
	host.size = BASE
	add_node(host)
	var controls := TOUCH_SCENE.instantiate() as TouchControls
	host.add_child(controls)
	await wait_frames(3)
	var expected := {
		TouchControls.ELEMENT_FIRE: InputActions.FIRE, TouchControls.ELEMENT_FIRE_LEFT: InputActions.FIRE,
		TouchControls.ELEMENT_AIM: InputActions.AIM, TouchControls.ELEMENT_JUMP: InputActions.JUMP,
		TouchControls.ELEMENT_CROUCH: InputActions.CROUCH,
		TouchControls.ELEMENT_RELOAD: InputActions.RELOAD, TouchControls.ELEMENT_SWAP: InputActions.WEAPON_GESTURE,
		TouchControls.ELEMENT_MELEE: InputActions.MELEE, TouchControls.ELEMENT_PULSE: InputActions.PULSE_GRENADE,
		TouchControls.ELEMENT_ABILITY_1: InputActions.ABILITY_1,
		TouchControls.ELEMENT_ABILITY_2: InputActions.ABILITY_2, TouchControls.ELEMENT_INTERACT: InputActions.INTERACT,
		TouchControls.ELEMENT_PAUSE: InputActions.OPTIONS,
		TouchControls.ELEMENT_SPRINT: InputActions.SPRINT,
	}
	for id: StringName in expected:
		var button := controls.get_elements()[id] as TouchButton
		check_eq(button.action, expected[id], "'%s' aciona '%s'" % [id, expected[id]])
		if expected[id] == InputActions.OPTIONS:
			continue  # Pausar de verdade muda o estado do jogo; a ação já foi conferida acima.
		button._gui_input(_touch(4, true))
		await wait_frames(2)
		check(Input.is_action_pressed(expected[id]), "tocar em '%s' pressiona '%s'" % [id, expected[id]])
		button._gui_input(_touch(4, false))
		await wait_frames(2)
		check(not Input.is_action_pressed(expected[id]), "soltar '%s' solta '%s'" % [id, expected[id]])
	# Dois botões de tiro: soltar um não solta o tiro enquanto o outro está apertado.
	var right := controls.get_elements()[TouchControls.ELEMENT_FIRE] as TouchButton
	var left := controls.get_elements()[TouchControls.ELEMENT_FIRE_LEFT] as TouchButton
	right._gui_input(_touch(1, true))
	left._gui_input(_touch(2, true))
	right._gui_input(_touch(1, false))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.FIRE), "o tiro continua com o botão da esquerda apertado")
	left._gui_input(_touch(2, false))
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.FIRE), "soltar o último dedo solta o tiro")


func test_floating_stick_starts_where_the_thumb_lands() -> void:
	var host := Control.new()
	host.size = BASE
	add_node(host)
	var controls := TOUCH_SCENE.instantiate() as TouchControls
	host.add_child(controls)
	controls.visible = true
	await wait_frames(3)
	var zone := controls.get_node("%MoveZone") as TouchMoveZone
	var stick := controls.get_elements()[TouchControls.ELEMENT_MOVE_STICK] as VirtualStick
	var landing := Vector2(zone.size.x * 0.75, zone.size.y * 0.3)
	zone._gui_input(_touch(0, true, landing))
	var expected_origin := zone.to_stick(landing)
	check(stick.is_active(), "tocar na zona esquerda ativa o analógico")
	check(stick.get_origin().distance_to(expected_origin) < 0.5, "a base nasce sob o polegar (%s)" % stick.get_origin())
	check(not Rect2(Vector2.ZERO, stick.size).has_point(expected_origin), "mesmo fora do círculo de repouso")
	zone._gui_input(_drag(0, landing + Vector2(0.0, -stick.radius)))
	await wait_frames(2)
	check(Input.get_action_strength(InputActions.MOVE_FORWARD) > 0.95, "arrastar para cima anda para a frente")
	check(not Input.is_action_pressed(InputActions.SPRINT), "até a borda anda; corrida exige arrastar acima")
	zone._gui_input(_touch(0, false, landing))
	await wait_frames(2)
	check(not stick.is_active() and not Input.is_action_pressed(InputActions.MOVE_FORWARD), "soltar solta o analógico")
	check_eq(stick.get_origin(), stick.size * 0.5, "a base volta ao repouso")


func test_left_fire_option_and_visibility_follow_the_input_scheme() -> void:
	_save_settings()
	var setup := await _make_hud_viewport(BASE)
	var touch := setup["touch"] as TouchControls
	var left := touch.get_elements()[TouchControls.ELEMENT_FIRE_LEFT] as Control
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_LEFT_FIRE, false)
	check(not left.visible, "opção desligada esconde o tiro à esquerda")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_LEFT_FIRE, true)
	check(left.visible, "opção ligada mostra o tiro à esquerda")
	# O conjunto segue o InputService (comportamento das fases anteriores preservado).
	var screen_touch := InputEventScreenTouch.new()
	screen_touch.pressed = true
	Input.parse_input_event(screen_touch)
	await wait_frames(1)
	var screen_release := InputEventScreenTouch.new()
	Input.parse_input_event(screen_release)
	await wait_frames(2)
	check_eq(touch.visible, InputService.are_touch_controls_shown(), "toque: controles seguem o InputService")
	var mouse := InputEventMouseMotion.new()
	mouse.device = InputEvent.DEVICE_ID_MOUSE
	mouse.relative = Vector2(3.0, 0.0)
	mouse.screen_relative = mouse.relative
	Input.parse_input_event(mouse)
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "mouse físico = teclado e mouse")
	check(not touch.visible, "com teclado e mouse os controles de toque somem")
	var hud := setup["hud"] as GameplayHud
	check((hud.get_node("%PowerStrip") as Control).is_visible_in_tree(), "faixa de poderes permanece com teclado")
	check_eq((hud.get_node("%InteractKey") as Label).text, "E", "aviso de interação com a tecla E")
	(setup["viewport"] as Node).queue_free()
	_restore_settings()


func test_mission_signals_update_objective_and_result_panels() -> void:
	var setup := await _make_hud_viewport(BASE)
	var hud := setup["hud"] as GameplayHud
	var objective := hud.get_node("%ObjectivePanel") as Control
	check(not objective.visible, "sem missão, sem painel de objetivo")
	EventBus.mission_started.emit(&"assault_zenith_core")
	check(objective.visible, "mission_started mostra o painel")
	check_eq((hud.get_node("%MissionTitle") as Label).text, GameplayHud.mission_display_name(&"assault_zenith_core").to_upper(), "título da missão")
	EventBus.mission_objective_updated.emit(&"assault_zenith_core", 1, "Elimine os rastreadores", 3, 8)
	check_eq((hud.get_node("%ObjectiveText") as Label).text, "Elimine os rastreadores", "texto do objetivo")
	check_eq((hud.get_node("%ObjectiveProgress") as Label).text, "3 / 8", "progresso do objetivo")
	check_near((hud.get_node("%ObjectiveBar") as ProgressBar).value, 3.0 / 8.0, 0.001, "barra do objetivo")
	EventBus.mission_objective_updated.emit(&"assault_zenith_core", 2, "Alcance o núcleo", 0, 0)
	check(not (hud.get_node("%ProgressRow") as Control).visible, "objetivo sem contador esconde o progresso")
	EventBus.mission_completed.emit(&"assault_zenith_core", {"xp": 450, "items": [&"zephyr_pulse"]})
	var result := hud.get_node("%ResultPanel") as Control
	check(result.visible and not objective.visible, "mission_completed troca o objetivo pelo resultado")
	check_eq((hud.get_node("%ResultTitle") as Label).text, GameplayHud.MISSION_COMPLETED_TEXT, "título de sucesso")
	check_eq((hud.get_node("%ResultXp") as Label).text, "+450 XP", "XP da recompensa")
	await wait_frames(2)
	check_near(hud.result_display_seconds, 3.0, 0.01, "o aviso dura três segundos por padrão")
	check(result.size.x <= 340.0 and result.size.y < 85.0, "aviso pequeno não toma a tela")
	check(result.position.y < 100.0, "aviso acima do centro do combate")
	check((hud.get_node("%ResultItems") as Label).text.contains("Zéfiro") or (hud.get_node("%ResultItems") as Label).text.contains("Zephyr"),
		"itens da recompensa pelo nome (%s)" % (hud.get_node("%ResultItems") as Label).text)
	EventBus.mission_failed.emit(&"assault_zenith_core", "O núcleo foi destruído")
	check_eq((hud.get_node("%ResultTitle") as Label).text, GameplayHud.MISSION_FAILED_TEXT, "título de falha")
	check_eq((hud.get_node("%ResultHint") as Label).text, "O núcleo foi destruído", "motivo da falha")
	hud.result_display_seconds = 0.2
	EventBus.mission_failed.emit(&"assault_zenith_core", "")
	await tree.create_timer(0.4).timeout
	check(not result.visible, "o resultado some sozinho")
	(setup["viewport"] as Node).queue_free()


func test_boss_ability_and_progression_signals_update_their_elements() -> void:
	var setup := await _make_hud_viewport(BASE)
	var hud := setup["hud"] as GameplayHud
	var boss := hud.get_node("%BossPanel") as Control
	EventBus.boss_health_changed.emit(&"warden_colossus", 10.0, 100.0)
	check(not boss.visible, "vida de chefe sem encontro não mostra a barra")
	EventBus.boss_encounter_started.emit(&"warden_colossus", "Colosso Guardião")
	check(boss.visible, "boss_encounter_started mostra a barra")
	check_eq((hud.get_node("%BossName") as Label).text, "COLOSSO GUARDIÃO", "nome do chefe")
	EventBus.boss_health_changed.emit(&"warden_colossus", 600.0, 1000.0)
	check_eq((hud.get_node("%BossBar") as ProgressBar).value, 600.0, "vida do chefe")
	check(((hud.get_node("%BossTrail") as ProgressBar).value > 600.0), "o rastro fica atrás e desce depois")
	EventBus.boss_phase_changed.emit(&"warden_colossus", 1, 0.6)
	check_eq((hud.get_node("%BossPhase") as Label).text, "FASE 2", "fase do chefe")
	EventBus.boss_encounter_ended.emit(&"warden_colossus", true)
	check(not boss.visible, "fim do encontro esconde a barra")
	var slot := hud.get_ability_state(1)
	check(slot != null and not slot.cooling_down, "espaço 1 começa sem recarga")
	check(slot.is_empty() == (AbilityCooldown.definition_for_slot(1) == null), "sem definição o espaço fica vazio (desabilitado)")
	EventBus.ability_used.emit(&"vortex_burst", 1)
	check(slot.cooling_down and slot.get_remaining_fraction() > 0.0, "ability_used começa a recarga radial")
	check_eq(slot.ability_id, &"vortex_burst", "o espaço adota a habilidade usada")
	EventBus.ability_ready.emit(&"vortex_burst", 1)
	check(not slot.cooling_down and slot.get_remaining_fraction() == 0.0, "ability_ready deixa pronta")
	var known := AbilityCooldown.new(2)
	known.start(4.0)
	known.advance(1.0)
	check_near(known.get_remaining_fraction(), 0.75, 0.001, "recarga radial com duração conhecida")
	check_eq(known.get_countdown_text(), "3", "contagem em segundos")
	EventBus.level_up.emit(3)
	EventBus.xp_gained.emit(120, 980)
	check((hud.get_node("%LevelLabel") as Label).text.contains("NÍVEL 3") and (hud.get_node("%LevelLabel") as Label).text.contains("980"),
		"nível e XP no retrato (%s)" % (hud.get_node("%LevelLabel") as Label).text)
	EventBus.level_up.emit(1)
	EventBus.xp_gained.emit(0, 0)
	(setup["viewport"] as Node).queue_free()


func test_weapon_swap_preserves_each_weapon_ammo_and_announces_it() -> void:
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var feedback := player.get_node("ViewmodelFeedback") as ViewmodelFeedback
	check_eq(weapon.get_loadout(), [PRIMARY, ZEPHYR] as Array[StringName], "loadout padrão: Challenger e Pulso Zéfiro")
	check_eq(weapon.definition.id, PRIMARY, "começa com a Challenger")
	weapon.magazine = 7
	weapon.reserve = 40
	var switched: Array = []
	var on_switched := func(weapon_id: StringName, slot: int) -> void: switched.append([weapon_id, slot])
	EventBus.weapon_switched.connect(on_switched)
	var equips: Array[StringName] = []
	weapon.weapon_equipped.connect(func(definition: WeaponDefinition) -> void: equips.append(definition.id))
	var swap := InputEventAction.new()
	swap.action = InputActions.WEAPON_SWAP
	swap.pressed = true
	Input.parse_input_event(swap)
	# O loop gráfico e o headless podem agrupar os eventos em quadros
	# diferentes. Despache a entrada real antes de medir a transição.
	Input.flush_buffered_events()
	var began := await wait_until(func() -> bool: return weapon.is_swapping(), 8)
	check(began, "a ação 'weapon_swap' começa a troca")
	check(not weapon.request_reload(), "não recarrega durante a troca")
	var lowest := 0.0
	for _i in 40:
		lowest = minf(lowest, feedback.get_current_offset().y)
		await wait_physics_frames(1)
	var swap_release := InputEventAction.new()
	swap_release.action = InputActions.WEAPON_SWAP
	Input.parse_input_event(swap_release)
	Input.flush_buffered_events()
	check(lowest < -0.1, "a arma desce na troca (%.3f m)" % lowest)
	check(not weapon.is_swapping(), "a troca termina")
	check_eq(weapon.definition.id, ZEPHYR, "agora com a Pulso Zéfiro")
	check_eq(weapon.magazine, weapon.definition.magazine_size, "a Zéfiro nunca usada vem cheia")
	check_eq(switched, [[ZEPHYR, 1]], "EventBus.weapon_switched(id, espaço) uma vez")
	check_eq(equips, [ZEPHYR] as Array[StringName], "weapon_equipped uma vez (dispara o som 'equip')")
	check_eq(weapon.get_ammo_for(PRIMARY), Vector2i(7, 40), "munição da Challenger guardada")
	weapon.magazine = 12
	# Tecla 1 = espaço 1 (a Nêmesis).
	await _tap_key(KEY_1)
	var done := await wait_until(func() -> bool: return not weapon.is_swapping() and weapon.definition.id == PRIMARY, 90)
	check(done, "a tecla 1 volta para a Nêmesis")
	check_eq(Vector2i(weapon.magazine, weapon.reserve), Vector2i(7, 40), "a Nêmesis volta com a munição que tinha")
	check_eq(weapon.get_ammo_for(ZEPHYR), Vector2i(12, 0), "e a Zéfiro guarda a dela")
	check(not weapon.switch_to_slot(0), "trocar para a arma em mãos não faz nada")
	weapon.refill_ammo()
	check_eq(weapon.get_ammo_for(ZEPHYR).x, 12, "reaparecer não fabrica munição especial")
	EventBus.weapon_switched.disconnect(on_switched)


func test_hud_shows_secondary_weapon_and_melee_is_registered() -> void:
	var player := await _spawn_player()
	var layer := HUD_SCENE.instantiate()
	add_node(layer)
	await wait_frames(3)
	var hud := layer.get_node("GameplayHud") as GameplayHud
	var weapon := player.get_weapon()
	check((hud.get_node("%Secondary") as Control).visible, "linha da arma secundária visível")
	check_eq((hud.get_node("%SecondaryName") as Label).text, "PULSO ZÉFIRO", "secundária = Pulso Zéfiro")
	check((hud.get_node("%WeaponIcon") as TextureRect).texture != null, "ícone da arma ativa carregado")
	check((hud.get_node("%SecondaryIcon") as TextureRect).texture != null, "ícone da secundária carregado")
	weapon.magazine = 9
	weapon.switch_to_slot(1)
	await wait_until(func() -> bool: return not weapon.is_swapping(), 90)
	check_eq((hud.get_node("%WeaponName") as Label).text, "PULSO ZÉFIRO · ESP", "HUD mostra a arma nova")
	check_eq((hud.get_node("%SecondaryAmmo") as Label).text, "∞", "arma primária guardada mostra reserva infinita")
	var melee_count := [0]
	player.melee_requested.connect(func() -> void: melee_count[0] += 1)
	await _tap_key(KEY_V)
	check_eq(melee_count[0], 1, "V pede o corpo a corpo (sem efeito até a glaive)")
	check(InputMap.has_action(InputActions.MELEE) and InputActions.GAMEPLAY_ACTIONS.has(InputActions.MELEE), "ação 'melee' registrada e solta com as outras")
	check(InputMap.event_is_action(_dpad_up(), InputActions.INTERACT), "D-pad ↑ = interagir")
	check(InputMap.event_is_action(_dpad_up(), &"ui_up"), "D-pad ↑ continua navegando menus")


## Aperta e solta uma tecla (eventos novos, um quadro entre eles).
func _tap_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_frames(2)


static func _dpad_up() -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_DPAD_UP
	event.pressed = true
	return event


func test_interaction_focuses_nearest_in_front_and_interacts() -> void:
	var player := await _spawn_player()
	var layer := HUD_SCENE.instantiate()
	add_node(layer)
	await wait_frames(3)
	var hud := layer.get_node("GameplayHud") as GameplayHud
	var touch := layer.get_node("TouchControls") as TouchControls
	var interaction := player.get_interaction()
	var behind := FakeInteractable.new()
	behind.position = Vector3(0.0, 1.0, 1.6)
	add_node(behind)
	var far := FakeInteractable.new()
	far.position = Vector3(0.0, 1.0, -6.0)
	add_node(far)
	interaction.refresh()
	check(interaction.get_focused() == null, "atrás do jogador ou longe demais: nada em foco")
	check(not (hud.get_node("%InteractPrompt") as Control).visible, "sem aviso")
	var front := FakeInteractable.new()
	front.position = Vector3(0.3, 1.0, -1.6)
	front.prompt_text = "Ativar terminal"
	add_node(front)
	var nearer := FakeInteractable.new()
	nearer.position = Vector3(-0.2, 1.0, -1.1)
	nearer.prompt_text = "Abrir porta"
	add_node(nearer)
	interaction.refresh()
	check(interaction.get_focused() == nearer, "o mais próximo à frente fica em foco")
	check((hud.get_node("%InteractPrompt") as Control).visible, "aviso 'Interagir' aparece")
	check_eq((hud.get_node("%InteractText") as Label).text, "Abrir porta", "com o texto do interativo")
	check((touch.get_elements()[TouchControls.ELEMENT_INTERACT] as Control).visible, "botão 'Usar' do toque aparece")
	var events: Array = []
	var on_interacted := func(target_id: StringName, kind: StringName) -> void: events.append([target_id, kind])
	EventBus.interacted.connect(on_interacted)
	await _tap_key(KEY_E)
	check_eq(nearer.used_by, [player] as Array[Node], "E chama interact(jogador) no alvo em foco")
	check_eq(events, [[&"test_terminal", &"terminal"]], "o interativo emite EventBus.interacted")
	nearer.allowed = false
	interaction.refresh()
	check(interaction.get_focused() == front, "quem recusa (can_interact = false) perde o foco")
	front.queue_free()
	nearer.queue_free()
	await wait_frames(1)
	interaction.refresh()
	check(interaction.get_focused() == null, "sem interativos: sem foco")
	check(not (hud.get_node("%InteractPrompt") as Control).visible, "o aviso some")
	check(not (touch.get_elements()[TouchControls.ELEMENT_INTERACT] as Control).visible, "o botão 'Usar' some")
	EventBus.interacted.disconnect(on_interacted)


func test_crosshair_opens_with_movement_and_closes_when_aiming() -> void:
	var player := await _spawn_player()
	var layer := HUD_SCENE.instantiate()
	add_node(layer)
	await wait_frames(3)
	var hud := layer.get_node("GameplayHud") as GameplayHud
	var still := hud.compute_spread_pixels()
	player.velocity = Vector3(Player.SPRINT_SPEED, 0.0, 0.0)
	var moving := hud.compute_spread_pixels()
	player.velocity = Vector3.ZERO
	check(moving > still + 5.0, "a mira abre ao correr (%.1f → %.1f px)" % [still, moving])
	check(still > 0.0, "parada, a mira mostra o cone real da arma (%.1f px)" % still)
	var crosshair := hud.get_node("%Crosshair") as Crosshair
	crosshair.set_spread_pixels(30.0)
	check_near(crosshair.get_target_gap(), Crosshair.TICK_GAP + 30.0, 0.01, "a abertura pedida chega à mira")
	EventBus.target_hit.emit(player, 5.0, true)
	check(crosshair.is_showing_kill(), "marcador de abate")
	var indicator := hud.get_node("%DamageIndicator") as DamageDirectionIndicator
	var enemy := Node3D.new()
	add_node(enemy)
	enemy.global_position = player.global_position + Vector3(5.0, 1.0, 0.0)
	player.get_health().apply_damage(DamageInfo.create(1.0, enemy))
	check_eq(indicator.get_mark_count(), 1, "golpe com origem marca a direção do dano")
	var angle := indicator.screen_angle_of(enemy.global_position)
	check(angle > deg_to_rad(45.0) and angle < deg_to_rad(135.0), "inimigo à direita = arco à direita (%.0f°)" % rad_to_deg(angle))
