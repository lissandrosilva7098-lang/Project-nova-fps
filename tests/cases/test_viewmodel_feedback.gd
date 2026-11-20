extends TestCase
## Testes do movimento do modelo da arma (recuo e recarga) e do rótulo do
## modelo provisório.

const PLAYER_SCENE := preload("res://player/player.tscn")


func _spawn() -> Dictionary:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(30)
	var feedback := player.get_node("ViewmodelFeedback") as ViewmodelFeedback
	return {"player": player, "weapon": player.get_weapon(), "feedback": feedback}


func test_the_model_has_a_readable_rifle_silhouette_with_a_muzzle() -> void:
	var setup := await _spawn()
	var model := (setup["weapon"] as WeaponController).get_model()
	check(model != null, "a arma tem modelo")
	for part in ["Body", "Barrel", "Stock", "Grip", "Magazine", "Sight", "Accent"]:
		check(model.get_node_or_null(part) != null, "o modelo tem '%s'" % part)
	check(model.find_child("Muzzle", true, false) != null, "e o ponto do cano")


func test_a_shot_kicks_the_model_back_and_it_settles() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	var feedback := setup["feedback"] as ViewmodelFeedback
	var model := weapon.get_model()
	var rest := model.transform
	check(not feedback.is_processing(), "parado antes do disparo")
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(3)
	Input.action_release(InputActions.FIRE)
	var peak := 0.0
	for _i in 6:
		peak = maxf(peak, feedback.get_current_offset().z)
		await wait_frames(1)
	check(peak > 0.005, "o modelo recua ao disparar (%.3f m)" % peak)
	await wait_physics_frames(45)
	check(model.transform.is_equal_approx(rest), "e volta exatamente à pose original")
	check(not feedback.is_processing(), "e dorme de novo")


func test_reload_lowers_the_model_and_restores_it() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	var feedback := setup["feedback"] as ViewmodelFeedback
	var model := weapon.get_model()
	var rest := model.transform
	weapon.magazine = 10
	check(weapon.request_reload(), "recarga iniciada")
	await wait_physics_frames(int(weapon.definition.reload_seconds * 60.0 * 0.5))
	check(feedback.get_current_offset().y < -0.03, "a meio da recarga o modelo está abaixado (%.3f)" % feedback.get_current_offset().y)
	await wait_physics_frames(int(weapon.definition.reload_seconds * 60.0) + 40)
	check(model.transform.is_equal_approx(rest), "ao terminar volta à pose original")
	check(not feedback.is_processing(), "e dorme")


func test_swapping_weapons_recaptures_the_model_pose() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	weapon.equip(weapon.definition)
	await wait_physics_frames(3)
	var feedback := setup["feedback"] as ViewmodelFeedback
	check_eq(feedback.get_current_offset(), Vector3.ZERO, "sem deslocamento após reequipar")
