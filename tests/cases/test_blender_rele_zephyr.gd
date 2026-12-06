extends TestCase

const RELE := preload("res://weapons/models/relay_model.tscn")
const ZEFIRO := preload("res://weapons/models/zephyr_pulse_model.tscn")


func test_atelier_geometry_has_depth_and_keeps_gameplay_markers() -> void:
	_assert_scene(RELE, Vector3(0, 0.012, -0.616), Vector3(0, 0.112, -0.0675),
		Vector3(0, -0.075, 0.015), Vector3(-0.025, -0.054, -0.29))
	_assert_scene(ZEFIRO, Vector3(0, 0.015, -0.505), Vector3(0, 0.105, -0.07),
		Vector3(0, -0.095, 0.065), Vector3(-0.025, -0.038, -0.29))


func _assert_scene(scene: PackedScene, muzzle: Vector3, sight: Vector3, strong: Vector3, support: Vector3) -> void:
	var body := scene.instantiate() as Node3D
	add_node(body)
	check_eq((body.get_node("Muzzle") as Marker3D).position, muzzle, "boca mantém origem exata do disparo")
	check_eq((body.get_node("SightAnchor") as Marker3D).position, sight, "mira mantém encaixe exato")
	check_eq((body.get_node("GripRight") as Marker3D).position, strong, "mão forte mantém seu alvo de IK")
	check_eq((body.get_node("GripLeft") as Marker3D).position, support, "mão de apoio mantém seu alvo de IK")
	var root := body.get_node("Core") as Node3D
	var cell := body.get_node("Magazine") as Node3D
	check_eq(cell.position, Vector3.ZERO, "animação de recarga mantém o pivô original")
	check(not cell.find_children("*", "MeshInstance3D", true, false).is_empty(), "célula de recarga realmente tem geometria separada")
	var triangles := 0
	var minimum_z := INF
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface: int in part.mesh.get_surface_count():
			triangles += part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX].size() / 3
		minimum_z = minf(minimum_z, body.to_local(part.to_global(part.get_aabb().position)).z)
	check(triangles > 8000 and triangles <= 15000, "chamadas e geometria limitadas, sem depender de caixas simples")
	check_near(minimum_z, muzzle.z, 0.004, "o novo bocal fica no lugar do marcador de partículas")
	var flash := body.get_node_or_null("Muzzle/MuzzleFlash") as MeshInstance3D
	check(flash != null and not flash.visible, "efeito existente continua no bocal, oculto em repouso")


func test_atelier_cell_follows_live_first_person_reload() -> void:
	add_node(make_floor())
	var player := preload("res://player/player.tscn").instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	await wait_physics_frames(10)
	var controller := player.get_weapon()
	for id: StringName in [&"relay", &"zephyr_pulse"]:
		check(controller.equip_by_id(id), "catálogo ainda equipa %s" % id)
		var model := controller.get_view_model()
		var cell := model.get_node("Magazine") as Node3D
		var before := cell.transform
		controller.magazine = 1
		check(controller.request_reload(), "recarga de %s começa com o relógio real" % id)
		await wait_physics_frames(17)
		check(cell.position.y < before.origin.y - 0.03, "célula de %s sai fisicamente da carenagem" % id)
		await wait_until(func() -> bool: return not controller.is_reloading(), 130)
		await wait_frames(3)
		check_eq(cell.transform, before, "célula de %s volta ao pivô" % id)
		check_eq(controller.magazine, controller.definition.magazine_size, "munição recarregada de %s" % id)
