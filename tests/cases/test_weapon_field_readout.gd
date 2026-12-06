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


func test_vortex_readout_glass_and_lettering_fit_inside_the_recessed_bezel() -> void:
	var packed := load("res://weapons/models/nemesis_vortex_model.tscn") as PackedScene
	var model := packed.instantiate() as Node3D
	add_node(model)
	var bevel := model.get_node_or_null(^"ChargeReadout/Bezel") as MeshInstance3D
	var glass := model.get_node_or_null(^"ChargeReadout/Glass") as MeshInstance3D
	var label := model.get_node_or_null(^"ChargeReadout/ChargeText") as Label3D
	check(bevel != null and glass != null and label != null, "caixilho, vidro e visor têm função distinta")
	if bevel == null or glass == null or label == null:
		return
	var outer := bevel.get_aabb()
	var inset := glass.get_aabb()
	check(outer.has_volume() and inset.has_volume(), "peças não são planos vazios")
	check(inset.size.x < outer.size.x and inset.size.y < outer.size.y, "vidro ocupa só a abertura")
	check(label.position.z > inset.end.z and label.position.z - outer.end.z < 0.003,
		"texto fica na frente do vidro, sem par acima da arma")
	check(bevel.mesh.get_faces().size() / 3 < 144, "chanfro decorativo usa menos de 144 triângulos")
