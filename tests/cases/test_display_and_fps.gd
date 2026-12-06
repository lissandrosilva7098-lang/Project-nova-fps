extends TestCase
## Testes de monitor externo e de FPS: cálculo do teto de quadros, aplicação do
## limite/VSync/escala da interface, margens do HUD e painel de desempenho.
##
## O teto real de FPS em um aparelho (Swappy, taxa da tela, monitor externo)
## só pode ser medido no próprio RedMagic; aqui valida-se a lógica do jogo.

const HUD_SCENE := preload("res://ui/hud/gameplay_hud.tscn")
const SAFE_SCENE_SCRIPT := preload("res://ui/common/safe_area_container.gd")
const OVERLAY_SCENE := preload("res://ui/debug/performance_overlay.tscn")

var _saved: Dictionary = {}


func _remember(keys: Array[StringName]) -> void:
	for key: StringName in keys:
		_saved[key] = GameSettings.get_value(key)


func _restore() -> void:
	for key: StringName in _saved:
		GameSettings.set_value(key, _saved[key])
	_saved.clear()


func test_effective_cap_is_the_smallest_of_limit_and_refresh_rate() -> void:
	check_near(FramePacing.get_effective_cap(60, 144.0, true), 60.0, 0.01, "limite 60 em tela de 144 Hz = 60")
	check_near(FramePacing.get_effective_cap(120, 144.0, true), 120.0, 0.01, "limite 120 em tela de 144 Hz = 120")
	check_near(FramePacing.get_effective_cap(120, 60.0, true), 60.0, 0.01, "limite 120 em monitor de 60 Hz = 60 (a tela manda)")
	check_near(FramePacing.get_effective_cap(0, 60.0, true), 60.0, 0.01, "sem limite + VSync em 60 Hz = 60")
	check_near(FramePacing.get_effective_cap(0, 60.0, false), 0.0, 0.01, "sem limite e sem VSync = sem teto")
	check_near(FramePacing.get_effective_cap(90, 60.0, false), 90.0, 0.01, "sem VSync só o limite conta")
	check_near(FramePacing.get_effective_cap(60, 0.0, true), 60.0, 0.01, "taxa desconhecida: vale o limite")


func test_limit_reachability_and_explanations() -> void:
	check(FramePacing.is_limit_reachable(60, 60.0, true), "60 em 60 Hz é alcançável")
	check(not FramePacing.is_limit_reachable(120, 60.0, true), "120 em 60 Hz com VSync não é alcançável")
	check(FramePacing.is_limit_reachable(120, 60.0, false), "sem VSync o limite vale")
	check(FramePacing.is_limit_reachable(0, 60.0, true), "sem limite sempre é permitido")
	check_eq(FramePacing.describe_limit(0), "livre", "sem limite")
	check_eq(FramePacing.describe_limit(90), "90", "limite numérico")
	check(FramePacing.explain(120, 60.0, true).contains("tela"), "a explicação cita a tela quando ela limita")
	check(FramePacing.explain(60, 144.0, true).contains("opções"), "a explicação cita as opções quando elas limitam")
	check(FramePacing.explain(0, 0.0, false).contains("sem teto"), "sem teto conhecido")


func test_display_refresh_rate_is_never_negative() -> void:
	check(FramePacing.get_display_refresh_rate() >= 0.0, "a taxa informada é 0 (desconhecida) ou positiva")


func test_all_fps_options_are_offered_and_none_is_forced() -> void:
	var values: Array = []
	for spec: SettingSpec in GameSettings.get_specs():
		if spec.key == SettingKeys.GRAPHICS_FPS_LIMIT:
			for option: Dictionary in spec.options:
				values.append(option["value"])
	for expected in [30, 60, 90, 120, 0]:
		check(values.has(expected), "o limite %d está disponível" % expected)
	check_eq(GameSettings.get_spec(SettingKeys.GRAPHICS_FPS_LIMIT).default_value, 60, "o padrão continua 60 (120 nunca é imposto)")


func test_fps_limit_and_vsync_settings_reach_the_engine() -> void:
	_remember([SettingKeys.GRAPHICS_FPS_LIMIT, SettingKeys.GRAPHICS_VSYNC])
	var previous_max := Engine.max_fps
	for limit in [30, 90, 120, 0]:
		GameSettings.set_value(SettingKeys.GRAPHICS_FPS_LIMIT, limit)
		check_eq(Engine.max_fps, limit, "Engine.max_fps = %d" % limit)
	GameSettings.set_value(SettingKeys.GRAPHICS_VSYNC, false)
	if DisplayServer.get_name() != "headless":
		check_eq(DisplayServer.window_get_vsync_mode(), DisplayServer.VSYNC_DISABLED, "VSync desligado")
	_restore()
	Engine.max_fps = previous_max


func test_android_frame_pacing_does_not_auto_downgrade_the_frame_rate() -> void:
	check_eq(ProjectSettings.get_setting("display/window/frame_pacing/android/swappy_mode", -1), 0,
		"Swappy sem redução automática de FPS (modo 0)")


func test_ui_scale_setting_changes_the_window_content_scale() -> void:
	_remember([SettingKeys.GRAPHICS_UI_SCALE])
	GameSettings.set_value(SettingKeys.GRAPHICS_UI_SCALE, 1.25)
	check_near(tree.root.content_scale_factor, 1.25, 0.001, "a escala da interface chega à janela")
	GameSettings.set_value(SettingKeys.GRAPHICS_UI_SCALE, 0.8)
	check_near(tree.root.content_scale_factor, 0.8, 0.001, "e pode diminuir")
	_restore()
	check_near(tree.root.content_scale_factor, GameSettings.get_float(SettingKeys.GRAPHICS_UI_SCALE), 0.001, "restaurada")


func test_hud_margin_setting_moves_the_safe_area_in_from_every_edge() -> void:
	_remember([SettingKeys.GRAPHICS_HUD_MARGIN])
	GameSettings.set_value(SettingKeys.GRAPHICS_HUD_MARGIN, 0.0)
	var safe := SAFE_SCENE_SCRIPT.new() as SafeAreaContainer
	add_node(safe)
	await wait_frames(2)
	var base := safe.get_margins()
	check(base.x >= safe.minimum_margin and base.y >= safe.minimum_margin, "margem mínima respeitada")
	GameSettings.set_value(SettingKeys.GRAPHICS_HUD_MARGIN, 32.0)
	var wider := safe.get_margins()
	check_eq(wider.x, base.x + 32, "margem esquerda +32")
	check_eq(wider.y, base.y + 32, "margem de cima +32")
	check_eq(wider.z, base.z + 32, "margem direita +32")
	check_eq(wider.w, base.w + 32, "margem de baixo +32")
	_restore()


func test_taskbar_margin_only_applies_on_android_without_touch() -> void:
	check_eq(SafeAreaContainer.get_auto_bottom_margin(true, InputService.Scheme.KEYBOARD_MOUSE), SafeAreaContainer.DESKTOP_TASKBAR_MARGIN, "Android com mouse: folga da barra")
	check_eq(SafeAreaContainer.get_auto_bottom_margin(true, InputService.Scheme.GAMEPAD), SafeAreaContainer.DESKTOP_TASKBAR_MARGIN, "Android com controle: folga da barra")
	check_eq(SafeAreaContainer.get_auto_bottom_margin(true, InputService.Scheme.TOUCH), 0, "Android com toque: sem folga")
	check_eq(SafeAreaContainer.get_auto_bottom_margin(false, InputService.Scheme.KEYBOARD_MOUSE), 0, "desktop: sem folga")


func test_hud_stays_inside_the_screen_and_panels_do_not_overlap_in_any_aspect() -> void:
	_remember([SettingKeys.GRAPHICS_HUD_MARGIN])
	GameSettings.set_value(SettingKeys.GRAPHICS_HUD_MARGIN, 0.0)
	for size in [Vector2(1280.0, 720.0), Vector2(1600.0, 720.0), Vector2(1280.0, 960.0), Vector2(2560.0, 1080.0), Vector2(1920.0, 1080.0)]:
		var host := Control.new()
		host.size = size
		add_node(host)
		var hud := HUD_SCENE.instantiate() as Control
		host.add_child(hud)
		await wait_frames(3)
		var screen := Rect2(Vector2.ZERO, size)
		var rects: Array[Rect2] = []
		for panel_name in ["HealthPanel", "WeaponPanel"]:
			var panel := hud.find_child(panel_name, true, false) as Control
			check(panel != null, "%s existe" % panel_name)
			if panel == null:
				continue
			var rect := panel.get_global_rect()
			check(screen.encloses(rect), "%s dentro da tela %s: %s" % [panel_name, size, rect])
			rects.append(rect)
		if rects.size() == 2:
			check(not rects[0].intersects(rects[1]), "vida e arma não se sobrepõem em %s" % size)
		host.queue_free()
		await wait_frames(1)
	_restore()


func test_hud_panels_move_in_when_the_external_monitor_margin_is_raised() -> void:
	_remember([SettingKeys.GRAPHICS_HUD_MARGIN])
	var host := Control.new()
	host.size = Vector2(1920.0, 1080.0)
	add_node(host)
	var hud := HUD_SCENE.instantiate() as Control
	host.add_child(hud)
	GameSettings.set_value(SettingKeys.GRAPHICS_HUD_MARGIN, 0.0)
	await wait_frames(3)
	# Fase 3: o canto superior esquerdo agora é o retrato (`StatusPanel`) e o painel
	# de baixo é o da vida (`HealthPanel`); o teste prova o mesmo de antes: os
	# painéis encostados nas bordas entram junto com a margem.
	var corner := hud.find_child("StatusPanel", true, false) as Control
	var bottom := hud.find_child("HealthPanel", true, false) as Control
	var corner_before := corner.get_global_rect().position
	var bottom_before := bottom.get_global_rect().end.y
	GameSettings.set_value(SettingKeys.GRAPHICS_HUD_MARGIN, 40.0)
	await wait_frames(3)
	check(corner.get_global_rect().position.x >= corner_before.x + 39.0, "painel do canto se afasta da borda esquerda")
	check(corner.get_global_rect().position.y >= corner_before.y + 39.0, "painel do canto se afasta do topo")
	check(bottom.get_global_rect().end.y <= bottom_before - 39.0, "painel de vida sobe, saindo da barra de tarefas")
	_restore()


func test_hud_text_stays_legible_on_a_large_monitor() -> void:
	var host := Control.new()
	host.size = Vector2(1280.0, 720.0)
	add_node(host)
	var hud := HUD_SCENE.instantiate() as Control
	host.add_child(hud)
	await wait_frames(3)
	for label: Node in hud.find_children("*", "Label", true, false):
		var size := (label as Label).get_theme_font_size(&"font_size")
		check(size >= 16, "fonte de '%s' tem ao menos 16 (%d)" % [label.name, size])


func test_performance_overlay_shows_real_fps_and_the_frame_cap_explanation() -> void:
	_remember([SettingKeys.DEBUG_PERFORMANCE_OVERLAY])
	var overlay := OVERLAY_SCENE.instantiate()
	add_node(overlay)
	await wait_frames(2)
	GameSettings.set_value(SettingKeys.DEBUG_PERFORMANCE_OVERLAY, true)
	await wait_frames(2)
	var text: String = overlay.call("_build_text")
	for expected in ["FPS reais", "Tela:", "Limite:", "VSync:", "Render CPU", "Draw calls", "Janela:", "Entrada:"]:
		check(text.contains(expected), "o painel mostra '%s'" % expected)
	check(not text.contains("nan") and not text.contains("inf"), "sem valores inválidos")
	_restore()


func test_performance_overlay_does_not_cover_the_touch_controls() -> void:
	var overlay := OVERLAY_SCENE.instantiate()
	add_node(overlay)
	await wait_frames(2)
	var panel := overlay.get_node("Panel") as Control
	var rect := Rect2(panel.offset_left, panel.offset_top, panel.offset_right - panel.offset_left, panel.offset_bottom - panel.offset_top)
	# Analógico (embaixo à esquerda) e botões (embaixo à direita) ficam na metade de baixo do 1280x720.
	check(rect.end.y < 720.0 * 0.5, "o painel fica na metade de cima da tela (%.0f)" % rect.end.y)
	check(rect.end.x < 1280.0 * 0.45, "e não invade o lado dos botões de ação")


func test_android_monitor_3d_pixel_budget_preserves_ui_and_requested_fps() -> void:
	check_near(GraphicsSettingsApplier.resolve_render_scale(1.0, Vector2i(3840, 2160), true), 0.5, 0.001, "4K Android: render 3D Full HD")
	check_near(GraphicsSettingsApplier.resolve_render_scale(0.8, Vector2i(1920, 1080), true), 0.8, 0.001, "a escala menor escolhida é preservada")
	check_near(GraphicsSettingsApplier.resolve_render_scale(0.75, Vector2i.ZERO, true), 0.75, 0.001, "resize sem resolução ainda conserva escolha")
	check_near(GraphicsSettingsApplier.resolve_render_scale(1.0, Vector2i(3840, 2160), false), 1.0, 0.001, "desktop nativo sem teto extra")


func test_android_hub_keeps_background_loader_without_child_threads() -> void:
	check(not SceneManager.uses_parallel_load(true, false, true), "Órion Android usa um único carregador em segundo plano")
	check(SceneManager.uses_parallel_load(true, false, false), "outras experiências Android não perdem carregamento paralelo")
	check(SceneManager.uses_parallel_load(false, false, true), "desktop nativo usa carregamento paralelo")
	check(not SceneManager.uses_parallel_load(false, true, true), "headless do CI mantém carregamento serial")


func test_android_ultra_keeps_textures_without_cloud_ray_march() -> void:
	var quality: GDScript = load("res://world/environment/orion_surface_quality.gd")
	check(not quality.uses_volume_clouds(true, true), "Ultra Android não atrela texturas à camada volumétrica")
	check(quality.uses_volume_clouds(true, false), "desktop Ultra mantém a camada volumétrica")
	check(not quality.uses_volume_clouds(false, false), "qualidade padrão não adiciona mais amostras")
