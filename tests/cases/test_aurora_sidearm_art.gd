extends TestCase

const PLAYER := preload("res://player/player.tscn")


func test_aurora_close_weapons_keep_markers_and_animate_real_cassettes() -> void:
	add_node(make_floor())
	var player := PLAYER.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)))
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	await wait_physics_frames(10)
	var weapon := player.get_weapon()
	var sights := {&"lumen": Vector3(0, 0.112, -0.0360), &"vesper": Vector3(0, 0.112, -0.0615)}
	var muzzles := {&"lumen": Vector3(0, 0.012, -0.2812), &"vesper": Vector3(0, 0.012, -0.4908)}
	var grips := {&"lumen": Vector3(-0.059, -0.087, 0.001), &"vesper": Vector3(-0.025, -0.045, -0.23)}
	for id: StringName in sights:
		check(weapon.equip_by_id(id), "equipar arma verdadeira: %s" % id)
		await wait_physics_frames(5)
		var model := weapon.get_view_model()
		check_eq((model.get_node("GripRight") as Node3D).position, Vector3(0, -0.075, 0.015), "grip original")
		check_eq((model.get_node("GripLeft") as Node3D).position, grips[id], "suporte original")
		check_eq((model.get_node("SightAnchor") as Node3D).position, sights[id], "mira original")
		check_eq((model.get_node("Muzzle") as Node3D).position, muzzles[id], "saída de FX original")
		var slide := model.get_node_or_null("Core/Slide") as Node3D
		var cassette := model.get_node_or_null("Magazine") as Node3D
		check(slide != null and cassette != null, "módulo superior e cassete são malhas independentes")
		if slide == null or cassette == null:
			continue
		var base_z := slide.position.z
		var peak := PackedFloat32Array([base_z])
		var on_fired := func(_definition: WeaponDefinition) -> void:
			peak[0] = maxf(peak[0], slide.position.z)
		weapon.fired.connect(on_fired)
		var before := weapon.magazine
		Input.action_press(InputActions.FIRE)
		for tick in 12:
			await wait_physics_frames(1)
			if weapon.magazine < before:
				break
		Input.action_release(InputActions.FIRE)
		weapon.fired.disconnect(on_fired)
		check(weapon.magazine < before and peak[0] > base_z + 0.004, "disparo real aciona módulo no quadro do clarão: %s" % id)
		await wait_physics_frames(12)
		check_near(slide.position.z, base_z, 0.002, "módulo retorna à posição de repouso")
		check(weapon.request_reload(), "recarga real inicia")
		await wait_physics_frames(18)
		check(cassette.position.y < -0.025, "cassete sai no relógio já existente")
		weapon.cancel_reload()
		await wait_physics_frames(4)
		check_near(cassette.position.y, 0.0, 0.002, "cancelar restitui a peça")
