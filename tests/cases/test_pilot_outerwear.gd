extends TestCase

const HERO := preload("res://assets/models/characters/nova_protagonist.glb")
const PLAYER := preload("res://player/player.tscn")
const FINISH := preload("res://characters/pilot_outerwear.gd")


func test_full_body_uses_the_exact_fps_cloth_skin_and_glove_materials() -> void:
	var visual := CharacterVisual.new()
	visual.model_scene = HERO
	add_node(visual)
	var arms := visual.find_child("Arms", true, false) as MeshInstance3D
	var suit := visual.find_child("Undersuit", true, false) as MeshInstance3D
	var skeleton := visual.get_skeleton()
	if arms == null or suit == null or skeleton == null:
		check(false, "protagonista carregou as malhas e o mesmo rig")
		return
	check_eq(visual.find_children("*", "Skeleton3D", true, false).size(), 1, "não há esqueleto duplicado")
	check_eq(skeleton.get_bone_count(), 32, "animação do corpo e pose do volante usam os mesmos ossos")
	check(visual.find_child("Pauldron_L", true, false) is MeshInstance3D and visual.find_child("Helmet", true, false) is MeshInstance3D,
		"ombros, cabeça e restante da armadura permanecem")
	check_eq(visual.find_children("Arms", "MeshInstance3D", true, false).size(), 1, "nenhum braço em duplicidade")
	check_eq(arms.mesh.get_surface_count(), 5, "manga, punho, pele, luva e inserções reais")
	for surface: int in arms.mesh.get_surface_count():
		var label := arms.mesh.surface_get_material(surface).resource_name
		var skin_material := arms.get_active_material(surface) as StandardMaterial3D
		var reference_path: String = FINISH.MATERIALS.get(label, "")
		check(not reference_path.is_empty() and skin_material != null, "acabamento correspondente " + label)
		if reference_path.is_empty() or skin_material == null:
			continue
		var reference := load(reference_path) as StandardMaterial3D
		check(skin_material.albedo_texture == reference.albedo_texture and skin_material.normal_texture == reference.normal_texture
			and skin_material.albedo_color == reference.albedo_color, "compartilha cor e PBR da primeira pessoa")
		var arrays := arms.mesh.surface_get_arrays(surface)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var names := {}
		for i: int in bones.size():
			if arrays[Mesh.ARRAY_WEIGHTS][i] > 0.001:
				names[String(arms.skin.get_bind_name(bones[i]))] = true
		check(names.keys().all(func(n: String) -> bool: return n.begins_with("forearm.") or n.begins_with("hand.") or n.begins_with("upper_arm.")),
			"nenhum peso aponta para os antigos ossos de câmera")
		check(names.keys().any(func(n: String) -> bool: return n.ends_with(".L")) and
			names.keys().any(func(n: String) -> bool: return n.ends_with(".R")), "ambos os braços respondem ao rig")
	var native := HERO.instantiate()
	add_node(native)
	var original := native.find_child("Arms", true, false) as MeshInstance3D
	var original_suit := native.find_child("Undersuit", true, false) as MeshInstance3D
	check_eq(original.mesh.get_surface_count(), 1, "a malha de referência não foi sobrescrita")
	check(suit.mesh.surface_get_array_index_len(0) < original_suit.mesh.surface_get_array_index_len(0),
		"remove apenas o antigo revestimento interno sob a manga nova")
	var core := visual.find_child("Core", true, false) as MeshInstance3D
	var original_core := native.find_child("Core", true, false) as MeshInstance3D
	check(core.mesh.surface_get_array_index_len(0) < original_core.mesh.surface_get_array_index_len(0)
		and (core.get_active_material(0) as StandardMaterial3D).emission_enabled,
		"não deixa LEDs de antebraço flutuando, mas preserva o núcleo aceso")
	check(visual.has_animation(&"walk") and visual.has_animation(&"reload"), "não troca as animações do corpo")


func test_same_outfit_is_used_by_the_actual_walking_and_seated_player() -> void:
	var world := add_node(Node3D.new()) as Node3D
	world.add_to_group(ExplorationRover.WORLD_GROUP)
	world.add_child(make_floor())
	var actor := PLAYER.instantiate() as Player
	world.add_child(actor)
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.08))
	await wait_physics_frames(12)
	var body := actor.get_node(^"BodyMesh") as CharacterVisual
	var arms := body.find_child("Arms", true, false) as MeshInstance3D
	if arms == null:
		check(false, "jogador real usa vestimenta de piloto")
		return
	check_eq(arms.mesh.get_surface_count(), 5, "cinco partes prontas no jogador real")
	var mesh := arms.mesh
	var skeleton := body.get_skeleton()
	var r := skeleton.find_bone("hand.R")
	var before := skeleton.to_global(skeleton.get_bone_global_pose(r).origin)
	check(actor.summon_exploration_vehicle(), "o veículo original continua acessível")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	check(actor.board_exploration_vehicle(rover), "usa entrada e pose reais")
	await wait_physics_frames(20)
	check(skeleton.to_global(skeleton.get_bone_global_pose(r).origin).distance_to(before) > 0.10 and arms.mesh == mesh,
		"a roupa segue o osso real no volante sem trocar o modelo")
	check_eq(body.find_children("*", "Skeleton3D", true, false).size(), 1, "andar e sentar compartilham o mesmo esqueleto")


	var grips := rover.get_steering_grips()
	var wheel := grips[0].get_parent() as Node3D
	var visuals := rover.get_node(^"Visual")
	for turn: float in [0.0, -0.60, 0.60]:
		for tick: int in 35:
			visuals.call(&"update_drive", 1.0 / 60.0, 4.0 if turn != 0.0 else 0.0, turn, Vector3.UP)
		actor.call(&"_sync_rover_seat", rover)
		actor.call(&"_update_seated_appearance", rover)
		_check_glove_contact(arms, skeleton, wheel, turn)


func _check_glove_contact(arms: MeshInstance3D, skeleton: Skeleton3D, wheel: Node3D, steer: float) -> void:
	var seam := -1
	for i: int in arms.mesh.get_surface_count():
		if arms.mesh.surface_get_material(i).resource_name == "PilotAnatomicalGlove":
			seam = i
	var rim := wheel.get_node_or_null(^"RimLeather") as MeshInstance3D
	var torus := rim.mesh as TorusMesh if rim != null else null
	check(seam >= 0 and torus != null, "teste usa as malhas reais da luva e do aro")
	if seam < 0 or torus == null:
		return
	var major := (torus.outer_radius + torus.inner_radius) * 0.5
	var minor := (torus.outer_radius - torus.inner_radius) * 0.5
	var arrays := arms.mesh.surface_get_arrays(seam)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var stride := roundi(float(joints.size()) / points.size())
	var pose: Array[Transform3D] = []
	var sides: Array[bool] = []
	for i: int in arms.skin.get_bind_count():
		var id := arms.skin.get_bind_name(i)
		pose.append(skeleton.get_bone_global_pose(skeleton.find_bone(id)) * arms.skin.get_bind_pose(i))
		sides.append(String(id).ends_with(".R"))
	var deepest := [INF, INF]
	var contacts := [0, 0]
	for i: int in points.size():
		var skin_point := Vector3.ZERO
		var right_weight := 0.0
		for j: int in stride:
			var index := i * stride + j
			var w := weights[index]
			if w > 0.0:
				var bind := joints[index]
				skin_point += (pose[bind] * points[i]) * w
				if sides[bind]:
					right_weight += w
		var side := 1 if right_weight > 0.5 else 0
		var point := wheel.to_local(skeleton.to_global(skin_point))
		var distance := Vector2(Vector2(point.x, point.y).length() - major, point.z - rim.position.z).length() - minor
		deepest[side] = minf(deepest[side], distance)
		if absf(distance) < 0.003:
			contacts[side] += 1
	for side: int in 2:
		var label := "%s a %+.2f" % ["D" if side == 1 else "E", steer]
		check(deepest[side] >= -0.004, "luva %s não atravessa o aro (%.2f mm)" % [label, deepest[side] * 1000.0])
		check(contacts[side] >= 20, "luva %s realmente encosta no aro (%d vértices a ±3 mm)" % [label, contacts[side]])

