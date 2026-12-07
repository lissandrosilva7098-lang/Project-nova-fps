extends TestCase

const Backdrops := preload("res://ui/common/menu_backdrop.gd")


func test_backdrops_cover_all_dark_fullscreen_menus_without_eating_input() -> void:
	var screens := [&"lobby", &"pause", &"settings", &"character", &"arsenal", &"inventory",
		&"abilities", &"map", &"info", &"weapon_synthesis", &"weapon_vendor",
		&"navigation", &"earth_atlas", &"hud_layout"]
	var art := {}
	for screen: StringName in screens:
		var host := ColorRect.new()
		host.size = Vector2(1230, 570)
		add_node(host)
		var close := Button.new()
		host.add_child(close)
		Backdrops.mount(host, screen)
		var pane := host.get_node_or_null(^"MenuBackdrop") as TextureRect
		check(pane != null and pane.texture != null, "pano válido para %s" % screen)
		if pane == null or pane.texture == null:
			continue
		check(not art.has(pane.texture.resource_path), "arte de %s não repete tela anterior" % screen)
		art[pane.texture.resource_path] = true
		check_eq(pane.get_index(), 0, "arte abaixo dos controles")
		check_eq(pane.stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_COVERED, "arte sem distorcer")
		check_eq(pane.anchor_right, 1.0, "arte preenche a largura")
		check_eq(pane.anchor_bottom, 1.0, "arte preenche a altura")
		check_eq(pane.mouse_filter, Control.MOUSE_FILTER_IGNORE, "arte não recebe toque")
		check_eq((pane.get_child(0) as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "camada de contraste não recebe toque")
		Backdrops.mount(host, screen)
		check_eq(host.get_child_count(), 2, "reabrir não duplica camadas")
	var activity := ColorRect.new()
	add_node(activity)
	Backdrops.mount(activity, &"activities")
	check_eq(activity.get_child_count(), 0, "Atividades preserva o panorama próprio")
