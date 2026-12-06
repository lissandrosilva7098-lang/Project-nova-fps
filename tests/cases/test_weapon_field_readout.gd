extends TestCase


func test_vortex_field_display_uses_actual_ammo_at_equip_and_after_discharge() -> void:
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	var weapon := player.get_weapon()
	weapon.set_loadout([&"nemesis_vortex"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "modelo de combate da Nêmesis")
	await wait_physics_frames(20)
	var card := weapon.get_view_model().get_node_or_null(^"ChargeReadout/ChargeText") as Label3D
	check(card != null, "indicador é parte física da arma")
	if card == null:
		return
	check_eq(card.text, "%02d" % weapon.magazine, "nasce com a carga real")
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(4)
	Input.action_release(InputActions.FIRE)
	check_eq(card.text, "%02d" % weapon.magazine, "segue a munição sem contador paralelo")
	weapon.magazine = 2
	weapon.ammo_changed.emit(weapon.magazine, weapon.reserve)
	check(card.modulate.r > card.modulate.b, "sinal âmbar avisa célula baixa")
