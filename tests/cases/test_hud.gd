extends TestCase
## Testes do HUD de gameplay: vida, arma, munição, recarga, alvo, mira,
## aviso de dano, eliminação e legibilidade.

const PLAYER_SCENE := preload("res://player/player.tscn")
const HUD_SCENE := preload("res://ui/hud/game_hud.tscn")
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const MIN_FONT_SIZE := 16


func _spawn() -> Dictionary:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	var layer := HUD_SCENE.instantiate()
	add_node(layer)
	await wait_physics_frames(5)
	return {"player": player, "hud": layer.get_node("GameplayHud") as GameplayHud}


func _label(hud: GameplayHud, node_name: String) -> Label:
	return hud.get_node("%" + node_name) as Label


func _bar(hud: GameplayHud, node_name: String) -> ProgressBar:
	return hud.get_node("%" + node_name) as ProgressBar


func test_initial_values_match_player_and_weapon() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	var weapon := (setup["player"] as Player).get_weapon()
	check_eq(_label(hud, "HealthLabel").text, "100 / 100", "texto de vida")
	check_eq(_bar(hud, "HealthBar").value, 100.0, "barra de vida cheia")
	check_eq(_label(hud, "WeaponName").text, weapon.definition.display_name.to_upper(), "nome da arma")
	check_eq(_label(hud, "AmmoLabel").text, "%d / %s" % [weapon.magazine, "∞" if weapon.definition.has_unlimited_reserve() else str(weapon.reserve)], "munição inicial")
	check(not (hud.get_node("%TargetPanel") as Control).visible, "painel de alvo oculto")
	check(not _bar(hud, "ReloadBar").visible, "barra de recarga oculta")
	check(not _label(hud, "DeathLabel").visible, "aviso de eliminação oculto")


func test_health_bar_label_color_and_damage_flash() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	var player := setup["player"] as Player
	player.get_health().apply_damage(DamageInfo.create(25.0))
	var expected := 100.0 - 25.0 * PlayerData.get_stat_modifier(EquipmentStats.RESILIENCE)
	check_eq(_label(hud, "HealthLabel").text, "%d / 100" % ceili(expected), "texto atualiza com o dano")
	check_near(_bar(hud, "HealthBar").value, expected, 0.01, "barra atualiza com o dano")
	check_eq(_bar(hud, "HealthBar").self_modulate, GameplayHud.HEALTH_COLOR, "cor normal acima de 30%")
	check((hud.get_node("%DamageFlash") as ColorRect).color.a > 0.1, "o aviso de dano acende")
	player.get_health().apply_damage(DamageInfo.create(50.0))
	check_eq(_bar(hud, "HealthBar").self_modulate, GameplayHud.HEALTH_LOW_COLOR, "cor de alerta com vida baixa")
	await tree.create_timer(0.6).timeout
	check((hud.get_node("%DamageFlash") as ColorRect).color.a < 0.02, "o aviso de dano apaga sozinho")


func test_ammo_label_follows_firing_and_warns_when_low() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	var weapon := (setup["player"] as Player).get_weapon()
	# O jogador relê a ação a cada tick: dispara pela entrada, como no jogo.
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(15)
	release_all_input()
	await wait_physics_frames(2)
	check(weapon.magazine < weapon.definition.magazine_size, "a arma disparou")
	check_eq(_label(hud, "AmmoLabel").text, "%d / %s" % [weapon.magazine, "∞" if weapon.definition.has_unlimited_reserve() else str(weapon.reserve)], "texto acompanha a munição")
	weapon.magazine = 5
	weapon.ammo_changed.emit(weapon.magazine, weapon.reserve)
	check_eq(_label(hud, "AmmoLabel").modulate, GameplayHud.AMMO_LOW_COLOR, "munição baixa em âmbar")
	weapon.magazine = 0
	weapon.ammo_changed.emit(weapon.magazine, weapon.reserve)
	check_eq(_label(hud, "AmmoLabel").modulate, GameplayHud.AMMO_EMPTY_COLOR, "pente vazio em vermelho")


func test_reload_shows_progress_then_returns_to_ammo() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	var weapon := (setup["player"] as Player).get_weapon()
	weapon.magazine = 10
	check(weapon.request_reload(), "a recarga começou")
	check_eq(_label(hud, "AmmoLabel").text, GameplayHud.RELOADING_TEXT, "texto de recarga")
	check(_bar(hud, "ReloadBar").visible, "barra de recarga visível")
	await tree.create_timer(0.7).timeout
	check(_bar(hud, "ReloadBar").value > 20.0, "a barra avança com o tempo (%.0f)" % _bar(hud, "ReloadBar").value)
	# Espera o resto da recarga da arma equipada (+0,5 s de folga, como antes com 1,6 s).
	await tree.create_timer(maxf(weapon.definition.reload_seconds + 0.5 - 0.7, 0.1)).timeout
	check(not _bar(hud, "ReloadBar").visible, "barra some ao terminar")
	check_eq(_label(hud, "AmmoLabel").text, "%d / %s" % [weapon.magazine, "∞" if weapon.definition.has_unlimited_reserve() else str(weapon.reserve)], "volta a mostrar a munição")
	check_eq(weapon.magazine, weapon.definition.magazine_size, "pente cheio depois da recarga")


func test_target_panel_shows_enemy_name_and_health_then_hides() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	hud.target_display_seconds = 0.4
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.position = Vector3(0.0, 0.05, -10.0)
	add_node(enemy)
	await wait_physics_frames(3)
	enemy.get_health().apply_damage(DamageInfo.create(15.0))
	EventBus.target_hit.emit(enemy, 15.0, false)
	var panel := hud.get_node("%TargetPanel") as Control
	check(panel.visible, "o painel do alvo aparece depois de um acerto")
	check_eq(_label(hud, "TargetName").text, "RASTREADOR", "nome do inimigo")
	check_eq(_bar(hud, "TargetBar").value, 45.0, "vida do alvo (60 - 15)")
	check_eq(_bar(hud, "TargetBar").max_value, 60.0, "vida máxima do alvo")
	await tree.create_timer(0.8).timeout
	check(not panel.visible, "o painel some depois do tempo configurado")


func test_crosshair_flashes_on_hit_and_on_kill() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	var crosshair := hud.get_node("%Crosshair") as Crosshair
	check(not crosshair.is_showing_hit(), "sem marcador antes de acertar")
	var dummy := Node3D.new()
	add_node(dummy)
	EventBus.target_hit.emit(dummy, 10.0, false)
	check(crosshair.is_showing_hit(), "marcador de acerto aparece")
	await tree.create_timer(0.4).timeout
	check(not crosshair.is_showing_hit(), "marcador some sozinho")
	EventBus.target_hit.emit(dummy, 10.0, true)
	check(crosshair.is_showing_hit(), "marcador de abate aparece")


func test_death_label_shows_while_dead_and_hides_on_respawn() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	var player := setup["player"] as Player
	player.get_health().apply_damage(DamageInfo.create(Player.MAX_HEALTH * 2.0))
	check(_label(hud, "DeathLabel").visible, "aviso de eliminação ao morrer")
	var back := await wait_until(func() -> bool: return not player.is_dead(), 240)
	check(back, "o jogador reaparece")
	check(not _label(hud, "DeathLabel").visible, "aviso some ao reaparecer")
	check_eq(_label(hud, "HealthLabel").text, "100 / 100", "vida volta a 100")


func test_hud_never_blocks_touch_input() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	var offenders: Array[String] = []
	for node: Node in hud.find_children("*", "Control", true, false):
		if (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			offenders.append(String(node.name))
	check(offenders.is_empty(), "todo elemento do HUD ignora toques (%s)" % ", ".join(offenders))
	check_eq(hud.mouse_filter, Control.MOUSE_FILTER_IGNORE, "a raiz do HUD ignora toques")


func test_texts_are_large_enough_for_phone_screens() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	for node: Node in hud.find_children("*", "Label", true, false):
		var label := node as Label
		check(label.get_theme_font_size("font_size") >= MIN_FONT_SIZE,
			"%s com fonte >= %d (%d)" % [label.name, MIN_FONT_SIZE, label.get_theme_font_size("font_size")])
	check(_label(hud, "AmmoLabel").get_theme_font_size("font_size") >= 28, "munição em destaque")


func test_drawn_kit_updates_weapon_hud_and_differentiates_special_ammo() -> void:
	var setup := await _spawn()
	var hud := setup["hud"] as GameplayHud
	var player := setup["player"] as Player
	var kit := tree.root.get_node(^"PlayerData") as PlayerDataService
	var previous := kit.loadout.get_equipped(LoadoutSlots.GLAIVE)
	var prior_energy := kit.loadout.get_equipped(LoadoutSlots.ENERGY)
	kit.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, &"crimson_katana")
	var gun := player.get_weapon()
	await wait_physics_frames(4)
	check(gun.equip_by_id(&"nemesis_vortex"), "arma leve de prova")
	await wait_physics_frames(46)
	await _hold_weapon_gesture(player)
	check("KATANA" in _label(hud, "WeaponName").text, "HUD acompanha lâmina realmente sacada")
	check_eq(_label(hud, "AmmoLabel").text, "CORPO A CORPO", "não mostra balas na lâmina")
	check(_label(hud, "SecondaryName").text.contains("NÊMESIS"), "mostra arma leve guardada")
	kit.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, &"quaternius_vertice")
	kit.loadout.set_slot_unchecked(LoadoutSlots.ENERGY, &"meridian")
	await wait_physics_frames(20)
	await _hold_weapon_gesture(player)
	check_eq(gun.definition.id, &"quaternius_vertice", "segurar saca a arma do slot pesado")
	check(_label(hud, "WeaponName").text.ends_with("PES"), "HUD identifica cartucho pesado")
	check(gun.equip_by_id(&"meridian"), "Meridiano equipa no espaço de munição especial")
	await wait_physics_frames(25)
	check(_label(hud, "WeaponName").text.ends_with("ESP"), "HUD distingue a munição especial da pesada")
	check_eq(_label(hud, "AmmoLabel").text, "%d / %d" % [gun.magazine, gun.reserve], "mostra reserva especial real")
	kit.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)
	kit.loadout.set_slot_unchecked(LoadoutSlots.ENERGY, prior_energy)
	await wait_physics_frames(2)


func _hold_weapon_gesture(player: Player) -> void:
	var event := InputEventAction.new()
	event.action = InputActions.WEAPON_GESTURE
	event.pressed = true
	event.strength = 1.0
	player._input(event)
	await wait_physics_frames(24)
	event.pressed = false
	event.strength = 0.0
	player._input(event)
	await wait_physics_frames(46)
