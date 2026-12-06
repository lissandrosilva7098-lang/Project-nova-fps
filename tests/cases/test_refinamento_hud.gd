extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")


func test_shortcut_tracks_ammunition_panel_without_covering_it() -> void:
	var world := EARTH.instantiate()
	add_node(world)
	await wait_frames(6)
	var ammo := world.get_node("GameHUD/GameplayHud/Safe/Layout/WeaponPanel") as Control
	var shortcut := world.get_node("AtlasTerra").find_child("MapShortcut", true, false) as Button
	check(shortcut != null and ammo != null, "atalho e painel real da Terra presentes")
	if shortcut == null or ammo == null:
		return
	_expect_separation(ammo, shortcut)
	ammo.size.y += 32.0
	await wait_frames(3)
	_expect_separation(ammo, shortcut)


func _expect_separation(ammo: Control, shortcut: Control) -> void:
	var ammo_rect := ammo.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, ammo.size)
	var button_rect := shortcut.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, shortcut.size)
	check(not ammo_rect.intersects(button_rect), "atalho não cobre a munição")
	check(button_rect.position.y >= ammo_rect.end.y + 8.0, "folga visual abaixo do painel")
