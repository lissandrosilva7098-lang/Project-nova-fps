extends TestCase

const PLAYER := preload("res://player/player.tscn")


func _spawn_player() -> Player:
	var player := PLAYER.instantiate() as Player
	add_node(player)
	return player


func test_real_oculo_floats_to_the_side_and_tracks_player() -> void:
	add_node(make_floor())
	var pilot := _spawn_player()
	await wait_physics_frames(8)
	var d := pilot.get_node(^"OculoCompanion") as Node3D
	check(d.is_visible_in_tree(), "Óculo está visível na formação")
	var delta := d.global_position - pilot.global_position
	check_near(delta.x, -1.44, 0.05, "lado esquerdo sem ocupar mira")
	check_near(delta.y, 1.57, 0.07, "flutua sem tocar o chão")
	check_near(delta.z, -1.70, 0.05, "ligeiramente à frente")
	var parts := d.find_children("*", "MeshInstance3D", true, false)
	check(not parts.is_empty(), "malha GLB original presente")
	var clips := d.find_children("*", "AnimationPlayer", true, false)
	check(not clips.is_empty(), "animações originais presentes")
	check_eq((clips[0] as AnimationPlayer).current_animation, &"idle", "somente ciclo amigável")
	check(d.find_children("*", "CollisionObject3D", true, false).is_empty(), "sem alvo, área ou colisão de combate")
	check(d.get_groups().is_empty(), "não participa de grupos de inimigos")
	var original := d.global_position
	pilot.global_position.x += 1.0
	await wait_physics_frames(2)
	check(d.global_position.distance_to(original) < 0.75, "segue suavemente sem teleportar a cada passo")
	await wait_physics_frames(45)
	check_near(d.global_position.x - pilot.global_position.x, -1.44, 0.08, "alcança a formação após deslocamento")


func test_follower_uses_open_side_and_hides_during_transitions() -> void:
	add_node(make_floor())
	add_node(make_block(Vector3(-0.8, 1.2, -1.2), Vector3(0.19, 3.0, 2.9)))
	var pilot := _spawn_player()
	await wait_physics_frames(8)
	var d := pilot.get_node(^"OculoCompanion") as Node3D
	check(d.is_visible_in_tree(), "a parede lateral não impede o Óculo de acompanhar")
	check(d.global_position.x > 0.9, "sem atravessar a parede: prefere lado aberto")
	pilot.hide()
	check(not d.visible, "some imediatamente com o piloto na transição")
	var far_spawn := Transform3D(Basis.IDENTITY, Vector3(18.0, 0.2, 3.0))
	pilot.place_at_spawn(far_spawn)
	pilot.show()
	await wait_physics_frames(4)
	check(d.is_visible_in_tree() and d.global_position.distance_to(pilot.global_position) < 3.25,
		"retorna junto do piloto depois da chegada ou respawn")


func test_follower_does_not_reveal_invisible_player() -> void:
	add_node(make_floor())
	var pilot := _spawn_player()
	await wait_physics_frames(8)
	var d := pilot.get_node(^"OculoCompanion") as Node3D
	check(d.is_visible_in_tree(), "Óculo presente antes do Véu")
	check(pilot.activate_veil(), "Véu ativado no jogador real")
	await wait_physics_frames(3)
	check(d.is_visible_in_tree(), "Véu afeta apenas o jogador; Óculo continua visível e não é alvo")
