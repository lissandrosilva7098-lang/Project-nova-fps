extends TestCase
## Exercita uma instância real do Player/GLB, não um mock do esqueleto.

const SCENE := preload("res://player/player.tscn")


func _spawn() -> Player:
	add_node(make_floor())
	var player := SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)))
	await wait_physics_frames(35)
	return player


func test_equipped_arms_fit_grip_and_follow_actual_shot_and_reload() -> void:
	var player := await _spawn()
	var rig := player.get_camera_rig()
	var weapon := player.get_weapon()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	check(arms != null and arms.is_visible_in_tree(), "braços com rig e malha são visíveis na partida")
	if arms == null:
		return
	check_eq(arms.get_clip(), &"fp_idle", "clipe de repouso importado está tocando")
	var bones := arms.find_children("*", "Skeleton3D", true, false)
	check_eq(bones.size(), 1, "rig dedicado à câmera, não é o corpo inteiro")
	var model := weapon.get_view_model()
	var grip := model.get_node_or_null("GripRight") as Node3D
	if bones.is_empty() or grip == null:
		check(false, "o equipamento tem esqueleto e ponto de encaixe")
		return
	var skeleton := bones[0] as Skeleton3D
	var grip_bone := skeleton.find_bone(&"fp_weapon")
	check(grip_bone >= 0, "osso de encaixe existe")
	if grip_bone < 0:
		return
	var grip_world := skeleton.to_global(skeleton.get_bone_global_pose(grip_bone).origin)
	check(grip_world.distance_to(grip.global_position) < 0.025, "mão principal acompanhando o encaixe da arma")
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(3)
	Input.action_release(InputActions.FIRE)
	check_eq(arms.get_clip(), &"fp_fire", "disparo real toca o clipe do gatilho")
	await wait_physics_frames(20)
	weapon.magazine -= 1
	Input.action_press(InputActions.RELOAD)
	await wait_physics_frames(2)
	Input.action_release(InputActions.RELOAD)
	var half := int(weapon.definition.reload_seconds * 60.0 * 0.5)
	await wait_physics_frames(half)
	check(weapon.is_reloading(), "recarga real ainda em curso")
	check_eq(arms.get_clip(), &"fp_reload", "animação de mão acompanha a recarga")
	check_near(arms.get_clip_position(), 1.8 * weapon.get_reload_progress(), 0.10, "relógio visual segue o progresso da arma")
	await wait_physics_frames(half + 25)
	check_eq(arms.get_clip(), &"fp_idle", "repouso reaparece ao concluir a recarga")
	player.set_combat_enabled(false)
	await wait_physics_frames(4)
	check(not arms.is_visible_in_tree(), "sem braços de combate no hub seguro")


func test_swap_lowers_weapon_and_arms_then_new_model_is_ready() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	if arms == null:
		check(false, "braços presentes")
		return
	var alternate: StringName = &"nemesis_vortex" if weapon.definition.id != &"nemesis_vortex" else &"zephyr_pulse"
	weapon.set_loadout([weapon.definition.id, alternate])
	var previous := weapon.get_view_model()
	check(weapon.switch_to_slot(1), "comando real inicia troca")
	await wait_physics_frames(5)
	check_eq(arms.get_clip(), &"fp_equip", "clipe de equipar toca durante a troca")
	await wait_physics_frames(55)
	check(weapon.get_view_model() != previous and weapon.definition.id == alternate, "equipamento trocou")
	check_eq(arms.get_clip(), &"fp_idle", "mãos retornam ao repouso com a nova arma")
