extends TestCase

const KEY := SettingKeys.GRAPHICS_PLANET_VIBRANCE
const EARTH := preload("res://world/earth/earth_frontier.tscn")
const MARS := preload("res://world/mars/mars.tscn")
const SCREEN := preload("res://ui/settings/settings_screen.tscn")


func test_vibrance_is_optional_and_persists_from_the_graphics_menu() -> void:
	var original := GameSettings.get_bool(KEY)
	var preset := GameSettings.get_string(SettingKeys.GRAPHICS_PRESET)
	var spec := GameSettings.get_spec(KEY)
	check_eq(spec.default_value, false, "perfis existentes mantêm o visual padrão")
	check_eq(spec.get_section(), &"graphics", "opção em Gráficos")
	check(not GraphicsPreset.get_managed_keys().has(KEY), "trocar preset preserva a preferência")
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	add_node(viewport)
	var screen := SCREEN.instantiate() as Control
	viewport.add_child(screen)
	await wait_frames(2)
	var row := (screen.get("_rows") as Dictionary).get(KEY) as SettingRow
	check(row != null, "seletor presente na tela")
	if row != null:
		var toggle := row.primary_control() as CheckButton
		check(toggle != null, "opção acionável por toque ou controle")
		if toggle != null:
			toggle.button_pressed = false
			toggle.button_pressed = true
			check_eq(GameSettings.get_bool(KEY), true, "opção ligada pelo menu")
			check_eq(GameSettings.get_string(SettingKeys.GRAPHICS_PRESET), preset, "não altera qualidade")
			check(GameSettings.save_now(), "configuração gravada")
			var reload_settings := preload("res://core/settings/game_settings.gd").new() as Node
			reload_settings.call(&"_register_specs", SettingsSchema.build([]))
			reload_settings.call(&"_load_from_disk")
			check_eq(reload_settings.call(&"get_bool", KEY), true, "carrega ligada em nova sessão")
			reload_settings.free()
	GameSettings.set_value(KEY, original)
	GameSettings.save_now()


func test_worlds_have_distinct_live_grades_and_restore_exact_authored_values() -> void:
	var previous := GameSettings.get_bool(KEY)
	GameSettings.set_value(KEY, false)
	var earth := EARTH.instantiate()
	var earth_environment := earth.get_node(^"Environment") as WorldEnvironment
	earth.remove_child(earth_environment)
	earth.free()
	var mars := MARS.instantiate()
	var terrain := Node3D.new()
	mars.set(&"_terrain", terrain)
	mars.call(&"_make_atmosphere")
	var mars_environment: WorldEnvironment
	for child: Node in terrain.get_children():
		if child is WorldEnvironment:
			mars_environment = child
			break
	check(mars_environment != null, "a atmosfera de Marte foi construída no caminho original")
	mars.free()

	var earth_base := earth_environment.environment
	_world_with(earth_environment)
	check(earth_environment.environment != earth_base, "ajuste não vaza para o recurso compartilhado")
	check(earth_environment.environment.sky == earth_base.sky, "céu não é duplicado nem recarregado")
	check_eq(earth_environment.environment.adjustment_enabled, false, "Terra sem filtro por padrão")

	if mars_environment != null:
		var mars_base := mars_environment.environment
		_world_with(terrain)
		check_eq(mars_environment.environment.adjustment_enabled, false, "Marte sem filtro por padrão")
		GameSettings.set_value(KEY, true)
		check_eq(earth_environment.environment.adjustment_enabled, true, "Terra aplica sem trocar de cena")
		check_eq(mars_environment.environment.adjustment_enabled, true, "Marte aplica sem trocar de cena")
		check(earth_environment.environment.adjustment_saturation > mars_environment.environment.adjustment_saturation, "cada planeta tem uma intensidade própria")
		check(earth_environment.environment.fog_light_color != earth_base.fog_light_color, "Terra ganha névoa fria mais rica")
		check(mars_environment.environment.fog_light_color != mars_base.fog_light_color, "Marte ganha névoa de poeira mais quente")
		check_eq(earth_environment.environment.fog_density, earth_base.fog_density, "densidade da névoa preservada")
		check_eq(mars_environment.environment.fog_density, mars_base.fog_density, "alcance visual de Marte preservado")
		check_eq(earth_base.adjustment_enabled, false, "recurso original não sofreu alteração")
		GameSettings.set_value(KEY, false)
		for pair in [[earth_environment.environment, earth_base], [mars_environment.environment, mars_base]]:
			check_eq(pair[0].adjustment_enabled, pair[1].adjustment_enabled, "restaura estado do filtro")
			check_eq(pair[0].adjustment_saturation, pair[1].adjustment_saturation, "restaura saturação")
			check_eq(pair[0].adjustment_contrast, pair[1].adjustment_contrast, "restaura contraste")
			check_eq(pair[0].fog_light_color, pair[1].fog_light_color, "restaura cor da névoa")
	else:
		terrain.free()
	GameSettings.set_value(KEY, previous)


func test_world_opened_with_vibrance_already_enabled_keeps_option() -> void:
	var previous := GameSettings.get_bool(KEY)
	GameSettings.set_value(KEY, true)
	var scene := EARTH.instantiate()
	var env := scene.get_node(^"Environment") as WorldEnvironment
	scene.remove_child(env)
	scene.free()
	_world_with(env)
	check_eq(env.environment.adjustment_enabled, true, "Terra aberta já no visual escolhido")
	GameSettings.set_value(KEY, previous)


func _world_with(content: Node) -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(128, 72)
	viewport.add_child(content)
	add_node(viewport)
