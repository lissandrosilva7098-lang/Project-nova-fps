extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const HUD_SCENE := preload("res://ui/hud/game_hud.tscn")

func _spawn() -> Dictionary:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.get_weapon().auto_advance = false
	var layer := HUD_SCENE.instantiate()
	add_node(layer)
	await wait_physics_frames(3)
	return {"player": player, "hud": layer.get_node("GameplayHud") as GameplayHud}

func cleanup() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_FIRE_AIM, false)
	super.cleanup()

func test_fire_aim_option_is_optional_and_releases_with_fire() -> void:
	var setup := await _spawn()
	var player := setup["player"] as Player
	GameSettings.set_value(SettingKeys.CONTROLS_FIRE_AIM, false)
	Input.action_press(InputActions.FIRE)
	player._apply_weapon_input()
	check(not player.is_aiming(), "opção desligada permite tiro livre")
	GameSettings.set_value(SettingKeys.CONTROLS_FIRE_AIM, true)
	player._apply_weapon_input()
	check(player.is_aiming(), "segurar tiro entra na mira")
	check(player.get_camera_rig().is_aiming(), "zoom da câmera acompanha")
	Input.action_release(InputActions.FIRE)
	player._apply_weapon_input()
	check(not player.is_aiming(), "soltar tiro sai da mira automática")
	Input.action_press(InputActions.AIM)
	player._apply_weapon_input()
	check(player.is_aiming(), "mira manual permanece independente")

func test_empty_hides_sight_until_an_actual_shot_after_reload() -> void:
	var setup := await _spawn()
	var player := setup["player"] as Player
	var weapon := player.get_weapon()
	Input.action_press(InputActions.AIM)
	player._apply_weapon_input()
	check(player.should_show_weapon_sight(), "mira disponível ao mirar")
	weapon.magazine = 0
	weapon.ammo_changed.emit(0, weapon.reserve)
	check(not player.should_show_weapon_sight(), "pente vazio oculta")
	weapon.refill_ammo()
	check(not player.should_show_weapon_sight(), "reabastecer sozinho não reabre a mira")
	weapon.set_trigger(true)
	weapon.advance(0.02)
	check(player.should_show_weapon_sight(), "disparo real reabre")
	weapon.set_trigger(false)
	check(weapon.request_reload(), "recarga manual iniciada")
	check(not player.should_show_weapon_sight(), "recarga oculta")
	weapon.cancel_reload()
	check(player.should_show_weapon_sight(), "recarga cancelada com balas retorna")
	# Deixa a cadência anterior terminar com o gatilho solto.
	weapon.advance(1.0)
	weapon.magazine = 1
	weapon.set_trigger(true)
	for tick in 20:
		weapon.advance(1.0 / 60.0)
	check_eq(weapon.magazine, 0, "a última munição foi disparada")
	check(not player.should_show_weapon_sight(), "última bala oculta imediatamente")

func test_hud_uses_equipped_weapon_sight_and_hides_on_empty() -> void:
	var setup := await _spawn()
	var player := setup["player"] as Player
	var hud := setup["hud"] as GameplayHud
	var crosshair := hud.get_node("%Crosshair") as Crosshair
	Input.action_press(InputActions.AIM)
	player._apply_weapon_input()
	hud._update_crosshair(0.0)
	check(crosshair.is_weapon_sight_active(), "HUD mostra visor ao mirar")
	var first_style := crosshair.get_sight_style()
	player.get_weapon().equip_by_id(&"zephyr_pulse")
	hud._update_crosshair(0.0)
	check(crosshair.get_sight_style() != first_style, "trocar arma troca desenho")
	player.get_weapon().magazine = 0
	player.get_weapon().ammo_changed.emit(0, 0)
	hud._update_crosshair(0.0)
	check(not crosshair.visible, "HUD oculta mira no pente vazio")

func test_auto_aim_is_disabled_in_lobby_and_during_reload() -> void:
	var setup := await _spawn()
	var player := setup["player"] as Player
	GameSettings.set_value(SettingKeys.CONTROLS_FIRE_AIM, true)
	Input.action_press(InputActions.FIRE)
	player.set_combat_enabled(false)
	player._apply_weapon_input()
	check(not player.is_aiming(), "lobby sem mira ou disparo")
	player.set_combat_enabled(true)
	var weapon := player.get_weapon()
	weapon.magazine -= 1
	weapon.request_reload()
	player._apply_weapon_input()
	check(not player.is_aiming(), "recarga não aciona zoom por tiro")
	check(not player.should_show_weapon_sight(), "recarga sem visor")

func test_curated_materials_load_and_concrete_is_not_metal() -> void:
	var stone := load("res://world/hub/materials/hub_stone.tres") as StandardMaterial3D
	check(stone != null and stone.albedo_texture != null and stone.normal_texture != null, "concreto com cor e relevo")
	check_eq(stone.metallic, 0.0, "concreto não metálico")
	check(stone.albedo_texture.resource_path.contains("polyhaven/concrete"), "concreto CC0 realmente integrado")
	check_eq(stone.albedo_texture.get_width(), 1024, "textura dentro do orçamento Android")
	var hull := load("res://world/hub/materials/hub_ship_hull.tres") as ShaderMaterial
	check(hull != null and hull.shader.resource_path.ends_with("ship_alloy.gdshader"), "liga da nave independente de mapas de alvenaria")
	for path in ["res://assets/materials/weapon_metal.tres", "res://assets/materials/arch_dark_metal.tres"]:
		var material := load(path) as StandardMaterial3D
		check(material.normal_enabled and material.roughness_texture != null, "PBR ativo: " + path)

func test_veil_interrupts_detection_for_ten_seconds() -> void:
	var player := preload("res://player/player.tscn").instantiate() as Player
	var enemy := preload("res://enemies/enemy.tscn").instantiate() as Enemy
	add_node(player)
	add_node(enemy)
	enemy.set_target(player)
	check(player.activate_veil(), "Véu disponível no combate")
	player._advance_veil(9.99)
	check(player.is_cloaked() and not enemy._is_target_alive(), "IA perde o jogador enquanto o véu está ativo")
	player._advance_veil(0.02)
	check(not player.is_cloaked() and enemy._is_target_alive(), "visibilidade restaurada em dez segundos")
	check(not player.activate_veil(), "recarga impede reativação imediata")
	var cooldown: float = preload("res://resources/definitions/abilities/veil.tres").cooldown_seconds \
		* PlayerData.get_stat_modifier(EquipmentStats.FOCUS)
	player._advance_veil(cooldown)
	check(player.activate_veil(), "habilidade pronta depois da recarga completa iniciada no fim do Véu")

func test_physical_ads_returns_to_shoulder() -> void:
	var setup := await _spawn()
	var player := setup["player"] as Player
	var rig := player.get_camera_rig()
	rig.set_preview_perspective(CameraRig.Perspective.THIRD_PERSON)
	Input.action_press(InputActions.AIM)
	await wait_physics_frames(90)
	check(not player.get_weapon().is_third_person(), "colimador usa o modelo de primeira pessoa")
	var anchor := player.get_weapon().get_view_model().get_node("SightAnchor") as Node3D
	var camera := rig.get_camera()
	var screen := camera.get_viewport().get_visible_rect().size
	check(camera.unproject_position(anchor.global_position).distance_to(screen*0.5) < 6.0, "centro óptico alinhado à câmera")
	Input.action_release(InputActions.AIM)
	await wait_physics_frames(90)
	check(player.get_weapon().is_third_person(), "ao soltar volta ao ombro")
