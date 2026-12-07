extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const Driver := preload("res://player/components/rover_seated_body.gd")


func test_sabia_seated_body_fits_the_cabin_and_restores_the_walking_view() -> void:
	var sector := add_node(Node3D.new()) as Node3D
	sector.add_to_group(ExplorationRover.WORLD_GROUP)
	sector.add_child(make_floor())
	var actor := PLAYER_SCENE.instantiate() as Player
	sector.add_child(actor)
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	await wait_physics_frames(14)
	var rig := actor.get_camera_rig()
	var camera := rig.get_camera()
	var initial_mask := camera.cull_mask
	var body := actor.get_node(^"BodyMesh") as CharacterVisual
	var skeleton := body.get_skeleton()
	var body_transform := body.transform
	check(actor.summon_exploration_vehicle(), "chama o veículo real")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	check(actor.board_exploration_vehicle(rover), "jogador real entra no Sabiá")
	await wait_physics_frames(12)
	var seat := rover.get_driver_hip()
	check(seat != null and body.visible, "personagem tem pose renderizável no assento")
	if seat != null:
		var hips := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hips")).origin)
		check(hips.distance_to(seat.to_global(Driver.CUSHION_SETTLE)) < 0.016,
			"pelve fica no apoio traseiro da almofada, sem deslocar a câmera")
	check(camera.cull_mask & Driver.DRIVER_MASK == 0, "corpo externo não atravessa a câmera do motorista")
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "dirigir mantém câmera jogável em primeira pessoa")
	var grips := rover.get_steering_grips()
	var armor := body.find_child("Torso", true, false) as MeshInstance3D
	_check_back_support(skeleton, seat, armor, "em linha reta")
	for i in 2:
		var side := "L" if i == 0 else "R"
		var knee := rover.to_local(skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("shin." + side)).origin))
		var foot := rover.to_local(skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("foot." + side)).origin))
		check(knee.z < 0.35 and foot.y < knee.y and foot.y > 0.15, "%s: perna dobrada no espaço dos pedais" % side)
		_check_wrist_at_grip(skeleton, grips[i], side, "em linha reta")
		if is_instance_valid(grips[i]):
			var column := grips[i].get_parent_node_3d().get_parent_node_3d()
			var elbow_bone := skeleton.find_bone("forearm." + side)
			var elbow := column.to_local(skeleton.to_global(skeleton.get_bone_global_pose(elbow_bone).origin))
			check(absf(elbow.x) < 0.215, "%s: cotovelo não abre para o lado da cabine" % side)
	var vehicle_visual := rover.get_node(^"Visual")
	for steer: float in [-0.60, 0.60]:
		for tick: int in 35:
			vehicle_visual.call(&"update_drive", 1.0 / 60.0, 4.0, steer, Vector3.UP)
		actor.call(&"_sync_rover_seat", rover)
		actor.call(&"_update_seated_appearance", rover)
		var state := "na curva %+.2f" % steer
		_check_back_support(skeleton, seat, armor, state)
		for i: int in 2:
			_check_wrist_at_grip(skeleton, grips[i], "L" if i == 0 else "R", state)
	if seat != null and grips[0] != null and grips[1] != null:
		var center := (grips[0].global_position + grips[1].global_position) * 0.5
		var before := camera.to_local(center)
		var cockpit := seat.get_parent().get_parent() as Node3D
		cockpit.rotation.x += 0.25
		cockpit.rotation.z += 0.19
		actor.call(&"_sync_rover_seat", rover)
		center = (grips[0].global_position + grips[1].global_position) * 0.5
		check(before.distance_to(camera.to_local(center)) < 0.025,
			"as rampas não deslocam o volante em relação aos olhos do piloto")
	check(actor.leave_exploration_vehicle(), "desembarca em piso livre")
	check(actor.global_basis.y.distance_to(Vector3.UP) < 0.001, "desembarca de pé após a inclinação da cabine")
	await wait_physics_frames(3)
	check_eq(camera.cull_mask, initial_mask, "restaura máscara da câmera ao sair")
	check_eq(body.transform, body_transform, "pose sentada não desloca corpo a pé")
	check(not body.visible and actor.is_combat_enabled(), "restaura visão de caminhada e combate")



func _check_wrist_at_grip(skeleton: Skeleton3D, grip: Node3D, side: String, state: String) -> void:
	check(grip != null, "%s: tem pegada no aro %s" % [side, state])
	if grip == null:
		return
	var i := skeleton.find_bone("hand." + side)
	var wrist := skeleton.to_global(skeleton.get_bone_global_pose(i).origin)
	var contact := Driver.steering_contact(grip, -1.0 if side == "L" else 1.0)
	var expected := contact * -Driver.WRIST_FROM_PALM
	check(wrist.distance_to(expected) < 0.024,
		"%s: mão acompanha volante %s (erro %.3f m)" % [side, state, wrist.distance_to(expected)])


func _check_back_support(skeleton: Skeleton3D, seat: Node3D, armor: MeshInstance3D, state: String) -> void:
	if seat == null or armor == null:
		check(false, "encosto e armadura reais disponíveis")
		return
	for name: StringName in [&"SeatBackLower", &"SeatBackUpper"]:
		var support := seat.get_parent().get_node_or_null(NodePath(name)) as Node3D
		check(support != null, "%s: apoio físico no banco" % name)
		if support != null:
			var at := seat.to_local(support.global_position)
			var back := _skin_surface_back(armor, skeleton, seat, Vector2(at.x, at.y))
			var gap := at.z - back
			check(is_finite(gap) and gap >= -0.016 and gap <= 0.020,
				"%s: costas encostam %s, sem espaço nem atravessar (%.3f m)" % [name, state, gap])


## Intersect the actual skin-deformed torso mesh at the height of the seat
## supports in the local cabin. Checking the bones alone wouldn't detect a
## driver floating in front of the pad or armored geometry clipping into it.
func _skin_surface_back(mesh: MeshInstance3D, skeleton: Skeleton3D, seat: Node3D, xy: Vector2) -> float:
	var out := -INF
	var poses: Array[Transform3D] = []
	for bind: int in mesh.skin.get_bind_count():
		var bone := mesh.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
		poses.append(skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
	for surface: int in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var posed := PackedVector3Array()
		posed.resize(verts.size())
		var stride := roundi(float(bones.size()) / float(verts.size()))
		for i: int in verts.size():
			var at := Vector3.ZERO
			for j: int in stride:
				var w := weights[i * stride + j]
				if w > 0.0:
					at += (poses[bones[i * stride + j]] * verts[i]) * w
			posed[i] = seat.to_local(skeleton.to_global(at))
		var count := posed.size() if indices.is_empty() else indices.size()
		for i: int in range(0, count, 3):
			var a := posed[i if indices.is_empty() else indices[i]]
			var b := posed[i + 1 if indices.is_empty() else indices[i + 1]]
			var c := posed[i + 2 if indices.is_empty() else indices[i + 2]]
			var origin := Vector2(a.x, a.y)
			var u := Vector2(b.x, b.y) - origin
			var v := Vector2(c.x, c.y) - origin
			var w := xy - origin
			var area := u.cross(v)
			if absf(area) < 0.000001:
				continue
			var s := w.cross(v) / area
			var t := u.cross(w) / area
			if s >= -0.0001 and t >= -0.0001 and s + t <= 1.0001:
				out = maxf(out, a.z + s * (b.z - a.z) + t * (c.z - a.z))
	return out
