extends TestCase
## Exercita a malha e o esqueleto reais do jogador com a geometria de contato do Sabiá.

const SCENE := preload("res://player/player.tscn")
const ROVER := preload("res://world/vehicle/exploration_rover.tscn")


func test_driving_palms_follow_rotating_wheel_through_free_look() -> void:
	add_node(make_floor())
	var player := SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)))
	await wait_physics_frames(14)
	var camera_rig := player.get_camera_rig()
	var arm_rig := camera_rig.find_child("FpsArmRig", true, false) as FpsArmRig
	check(arm_rig != null, "primeira pessoa disponibiliza braços com rig")
	if arm_rig == null:
		return
	var skeleton := arm_rig.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rover := ROVER.instantiate() as ExplorationRover
	add_node(rover)
	# Keep the unloaded vehicle update from recentering the test wheel.
	rover.set_physics_process(false)
	rover.position.z = -0.37
	var grips := rover.get_steering_grips()
	check(grips.size() == 2 and grips[0] != null and grips[1] != null, "aro do Sabiá contém as duas marcas reais")
	if grips.size() != 2 or grips[0] == null or grips[1] == null:
		return
	var left: Node3D = grips[0]
	var right: Node3D = grips[1]
	var wheel := left.get_parent_node_3d()
	check_eq(right.get_parent_node_3d(), wheel, "ambas as marcas giram com a mesma peça")
	var viewmodel := player.get_weapon().get_view_model()
	var meshes := viewmodel.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(), "arma de jogo tem geometria renderizada para ocultar")
	if meshes.is_empty():
		return
	var mesh := meshes[0] as MeshInstance3D
	var weapon_layers := mesh.layers
	var initial_upper := _bone_pos(skeleton, &"upperarm.L").distance_to(_bone_pos(skeleton, &"forearm.L"))
	var initial_lower := _bone_pos(skeleton, &"forearm.L").distance_to(_bone_pos(skeleton, &"hand.L"))
	arm_rig.set_driving_pose(left, right)
	var neutral_palms := PackedVector3Array()
	var neutral_tip: Vector3
	var rim := wheel.get_node_or_null(^"RimLeather") as MeshInstance3D
	var spokes := wheel.get_node_or_null(^"ForgedSpokes") as MeshInstance3D
	check(rim != null and rim.mesh is TorusMesh and spokes != null,
		"volante usa a borracha e os raios 3D reais, não um aro substituto de teste")
	if rim == null or not rim.mesh is TorusMesh or spokes == null:
		return
	# 0.589 rad = giro visual máximo real (STEER_ANGLE 0.38 x razão 1.55).
	for angle: float in [0.0, 0.35, -0.42, 0.589, -0.589]:
		wheel.basis = Basis(Vector3.BACK, angle)
		player.rotation.y = angle * -0.91
		await wait_physics_frames(4)
		await tree.create_timer(0.0).timeout
		check(arm_rig.is_visible_in_tree(), "ambas as luvas ficam visíveis ao dirigir")
		var lp := _palm_pos(skeleton, &"hand.L", FpsArmRig.LEFT_PALM)
		var rp := _palm_pos(skeleton, &"hand.R", FpsArmRig.RIGHT_PALM)
		if is_zero_approx(angle):
			neutral_palms = PackedVector3Array([wheel.to_local(lp), wheel.to_local(rp)])
		else:
			check(wheel.to_local(lp).distance_to(neutral_palms[0]) < 0.003,
				"palma esquerda gira rigidamente com o aro em %.2f rad" % angle)
			check(wheel.to_local(rp).distance_to(neutral_palms[1]) < 0.003,
				"palma direita gira rigidamente com o aro em %.2f rad" % angle)
		check(absf(_bone_pos(skeleton, &"upperarm.L").distance_to(_bone_pos(skeleton, &"forearm.L")) - initial_upper) < 0.004, "volante não estica braço")
		check(absf(_bone_pos(skeleton, &"forearm.L").distance_to(_bone_pos(skeleton, &"hand.L")) - initial_lower) < 0.004, "volante não estica antebraço")
		for side: String in ["L", "R"]:
			var palm := wheel.to_local(lp if side == "L" else rp)
			var wrist := wheel.to_local(_bone_pos(skeleton, StringName("hand." + side)))
			var knuckle := wheel.to_local(_bone_pos(skeleton, StringName("middle.01." + side)))
			var elbow := wheel.to_local(_bone_pos(skeleton, StringName("forearm." + side)))
			# With a high grip the palm can extend slightly downward across
			# the section. The wrist stays behind, with the sleeve rising
			# from below the wheel (in the fixed column's frame).
			var column := wheel.get_parent_node_3d()
			# Referência 9h/3h: no quadro fixo da coluna, cada palma fica no
			# seu lado do aro mesmo no giro máximo, sem cruzar o volante.
			var palm_column := column.to_local(wheel.to_global(palm))
			var side_sign := -1.0 if side == "L" else 1.0
			check(palm_column.x * side_sign > 0.07,
				"%s: palma fica no seu lado do volante em %.2f rad (x %.3f)" % [side, angle, palm_column.x])
			var sleeve_low := column.to_local(wheel.to_global(elbow))
			var arm_high := column.to_local(wheel.to_global(wrist))
			check(wrist.z > palm.z + 0.025 and sleeve_low.y < arm_high.y - 0.009,
				"%s: braço chega de baixo e pulso fica atrás da empunhadura (Δy %.3f; Δz %.3f)" %
					[side, arm_high.y - sleeve_low.y, wrist.z - palm.z])
			check(knuckle.z < wrist.z - 0.035 and knuckle.y > wrist.y + 0.020,
				"%s: dedos saem do pulso para frente e para cima" % side)
			var bend := rad_to_deg((wrist - elbow).angle_to(knuckle - wrist))
			check(bend <= 72.0, "%s: pulso não dobra além da pegada natural (%.1f graus)" % [side, bend])
			var marker := left if side == "L" else right
			var thumb_base := wheel.to_local(_bone_pos(skeleton, StringName("thumb.01." + side)))
			var thumb_pad := wheel.to_local(_bone_pos(skeleton, StringName("thumb.02." + side)))
			var thumb_tip_bone := skeleton.find_bone(StringName("thumb.02." + side))
			var thumb_distal := wheel.global_basis.inverse() * skeleton.global_basis \
					* skeleton.get_bone_global_pose(thumb_tip_bone).basis.y
			var thumb_flex := rad_to_deg((thumb_pad - thumb_base).angle_to(thumb_distal))
			check(thumb_flex >= 25.0 and thumb_flex <= 55.0,
				"%s: ponta do polegar curva sem dobrar para trás (%.1f°)" % [side, thumb_flex])
			var curled_index := wheel.to_local(_bone_pos(skeleton, StringName("index.02." + side)))
			var curled_middle := wheel.to_local(_bone_pos(skeleton, StringName("middle.02." + side)))
			check(thumb_pad.y > thumb_base.y + 0.010 and thumb_distal.normalized().y > 0.15,
				"%s: polegar sobe sobre o aro em vez de apontar para baixo" % side)
			for digit: String in ["index", "middle", "ring", "pinky"]:
				var distal := wheel.to_local(_bone_pos(skeleton, StringName(digit + ".03." + side)))
				check(distal.y > 0.005, "%s %s: dedos terminam acima do eixo horizontal do volante" % [side, digit])
			check(thumb_pad.z > marker.position.z - 0.026 and
				maxf(curled_index.z, curled_middle.z) < marker.position.z - 0.042,
				"%s: polegar e dedos fecham por lados opostos da borracha" % side)
		var tip_relative := wheel.to_local(_bone_pos(skeleton, &"middle.03.L"))
		if is_zero_approx(angle):
			neutral_tip = tip_relative
		else:
			check(tip_relative.distance_to(neutral_tip) < 0.08, "dedos giram com a empunhadura")
		_check_driving_skin(arm_rig, skeleton, rim, spokes, angle)
		check_eq(mesh.layers, 0, "arma não aparece na câmera ao dirigir")
	arm_rig.clear_driving_pose()
	await tree.process_frame
	await tree.process_frame
	check_eq(mesh.layers, weapon_layers, "ao sair a arma retorna na mesma camada")
	check_eq(arm_rig.get_clip(), &"fp_idle", "ao sair as mãos voltam ao repouso da arma")


func _bone_pos(skeleton: Skeleton3D, bone: StringName) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin)


func _palm_pos(skeleton: Skeleton3D, bone: StringName, offset: Vector3) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(bone)) * offset)

## Medir as superfícies renderizadas, não só as marcas usadas pela IK. A
## referência de contato vem das dimensões da malha de borracha do veículo.
func _check_driving_skin(arms: FpsArmRig, skeleton: Skeleton3D, rim: MeshInstance3D,
		spokes: MeshInstance3D, angle: float) -> void:
	var torus := rim.mesh as TorusMesh
	var center_radius := (torus.inner_radius + torus.outer_radius) * 0.5
	var rubber_radius := (torus.outer_radius - torus.inner_radius) * 0.5
	var rim_from_skeleton := rim.global_transform.affine_inverse() * skeleton.global_transform
	var spoke_from_rim := spokes.global_transform.affine_inverse() * rim.global_transform
	var spoke_bounds := spokes.get_aabb().grow(0.0004)
	var spoke_faces := spokes.mesh.get_faces()
	var min_glove_l := INF
	var min_glove_r := INF
	var thumb_clearances := Vector2(INF, INF)
	var thumb_l := skeleton.find_bone(&"thumb.02.L")
	var thumb_r := skeleton.find_bone(&"thumb.02.R")
	var total := 0
	for layer: String in ["PilotAnatomicalGlove", "PilotLeatherPanels", "PilotWristSkin", "PilotKnitCuff", "PilotSleeveCuff"]:
		var glove := arms.find_child(layer, true, false) as MeshInstance3D
		check(glove != null and glove.is_visible_in_tree() and glove.skin != null,
			"testa cada camada visível do braço: " + layer)
		if glove == null or not glove.is_visible_in_tree() or glove.skin == null:
			continue
		var transforms: Array[Transform3D] = []
		var bind_bones := PackedInt32Array()
		for bind in glove.skin.get_bind_count():
			var bone := skeleton.find_bone(glove.skin.get_bind_name(bind))
			if bone < 0:
				bone = glove.skin.get_bind_bone(bind)
			bind_bones.append(bone)
			transforms.append(rim_from_skeleton * skeleton.get_bone_global_pose(bone) * glove.skin.get_bind_pose(bind))
		var minimum := INF
		var spoke_hit := false
		for surface in glove.mesh.get_surface_count():
			var arrays := glove.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if vertices.is_empty() or joints.is_empty():
				continue
			total += vertices.size()
			var stride := int(float(joints.size()) / float(vertices.size()))
			var skin := PackedVector3Array()
			skin.resize(vertices.size())
			for i in vertices.size():
				var point := Vector3.ZERO
				var thumb_weight := Vector2.ZERO
				for k in stride:
					var weight := weights[i * stride + k]
					if weight <= 0.0:
						continue
					var bind := joints[i * stride + k]
					point += (transforms[bind] * vertices[i]) * weight
					if bind_bones[bind] == thumb_l:
						thumb_weight.x += weight
					elif bind_bones[bind] == thumb_r:
						thumb_weight.y += weight
				skin[i] = point
				var d := _rubber_clearance(point, center_radius, rubber_radius)
				minimum = minf(minimum, d)
				if layer == "PilotAnatomicalGlove":
					if thumb_weight.x >= 0.68:
						thumb_clearances.x = minf(thumb_clearances.x, d)
					elif thumb_weight.y >= 0.68:
						thumb_clearances.y = minf(thumb_clearances.y, d)
					if point.x < 0.0:
						min_glove_l = minf(min_glove_l, d)
					else:
						min_glove_r = minf(min_glove_r, d)
			for i in range(0, faces.size(), 3):
				var a := skin[faces[i]]
				var b := skin[faces[i + 1]]
				var c := skin[faces[i + 2]]
				# Vértices do lado de fora ainda podem esconder uma face que
				# corta a borracha entre dois pontos. Amostrar as arestas e o interior.
				for point: Vector3 in [(a + b) * 0.5, (b + c) * 0.5, (c + a) * 0.5, (a + b + c) / 3.0]:
					minimum = minf(minimum, _rubber_clearance(point, center_radius, rubber_radius))
				if spoke_hit:
					continue
				var sa := spoke_from_rim * a
				var sb := spoke_from_rim * b
				var sc := spoke_from_rim * c
				spoke_hit = _spoke_segment(sa, sb, spoke_bounds, spoke_faces) \
						or _spoke_segment(sb, sc, spoke_bounds, spoke_faces) \
						or _spoke_segment(sc, sa, spoke_bounds, spoke_faces)
		check(minimum >= -0.001, "%s não atravessa a borracha em %.2f rad (folga %.2f mm)" % [layer, angle, minimum * 1000.0])
		check(not spoke_hit, "%s não atravessa um raio real em %.2f rad" % [layer, angle])
	check(total > 1000, "contato usa milhares de vértices deformados reais")
	check(maxf(thumb_clearances.x, thumb_clearances.y) <= 0.005,
		"almofadas dos dois polegares alcançam a borracha sem flutuar (%.2f / %.2f mm)" %
			[thumb_clearances.x * 1000.0, thumb_clearances.y * 1000.0])
	check(maxf(min_glove_l, min_glove_r) <= 0.008,
		"as duas luvas chegam na borracha sem flutuar em %.2f rad (%.2f / %.2f mm)" %
			[angle, min_glove_l * 1000.0, min_glove_r * 1000.0])


func _rubber_clearance(point: Vector3, center_radius: float, rubber_radius: float) -> float:
	return Vector2(Vector2(point.x, point.z).length() - center_radius, point.y).length() - rubber_radius


func _spoke_segment(a: Vector3, b: Vector3, bounds: AABB, faces: PackedVector3Array) -> bool:
	if not bounds.intersects_segment(a, b):
		return false
	for i in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(a, b, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false
