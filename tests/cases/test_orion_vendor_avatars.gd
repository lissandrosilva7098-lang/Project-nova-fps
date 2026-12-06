extends TestCase

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const NPC_IDS: Array[StringName] = [&"strategist_iara", &"quartermaster_brann", &"archivist_oren"]
const PANEL_IDS: Array[StringName] = [&"activities", &"weapon_vendor", &"abilities"]


func test_vendors_keep_identity_and_use_distinct_mobile_rigs() -> void:
	var avatars: Array[Mesh] = []
	for i in NPC_IDS.size():
		var vendor := _make_vendor(NPC_IDS[i])
		check(vendor.get_definition() != null, "definição preservada: %s" % NPC_IDS[i])
		if vendor.get_definition() == null:
			continue
		check_eq(vendor.get_definition().panel_id, PANEL_IDS[i], "painel real preservado")
		var avatar := vendor.get_model() as OrionVendorAvatar
		check(avatar != null, "avatar original de Órion instanciado")
		if avatar == null:
			continue
		check_eq(avatar.profile, i, "cada vendedor usa a própria silhueta")
		var skin_mesh := avatar.get_node(^"ArmatureShell") as MeshInstance3D
		var rig := avatar.get_node(^"Skeleton") as Skeleton3D
		check(skin_mesh != null and skin_mesh.skin != null and rig != null, "uma malha com skin e rig")
		if skin_mesh == null or rig == null:
			continue
		check(rig.get_bone_count() >= 10, "capacete, tronco e braços articulados")
		check(skin_mesh.mesh.get_surface_count() <= 6, "até seis superfícies animadas por personagem")
		check(skin_mesh.visibility_range_end > 30.0, "avatar tem corte de distância para Android")
		check(not avatars.has(skin_mesh.mesh), "malha não é uma simples recoloração de outro vendedor")
		avatars.append(skin_mesh.mesh)
		var duplicates := _make_vendor(NPC_IDS[i]).get_model()
		var other := duplicates.get_node(^"ArmatureShell") as MeshInstance3D
		check_eq(other.mesh, skin_mesh.mesh, "duas instâncias reutilizam a mesma geometria")
		var animator := avatar.get_animator()
		check(animator.has_animation(&"idle") and animator.has_animation(&"greet"), "gesto e repouso")
		var normal_map_count := 0
		for slot in skin_mesh.mesh.get_surface_count():
			var material := skin_mesh.mesh.surface_get_material(slot) as StandardMaterial3D
			if material.normal_enabled and material.normal_texture != null:
				normal_map_count += 1
		check(normal_map_count >= 1, "material PBR mantém detalhe de superfície")
		avatar.set_player_gaze(Vector3(-2.0, 1.68, -2.5), 0.65)
		check(absf(avatar.get_node(^"RootJoint/Spine/Gaze").rotation.y) > 0.2, "a cabeça acompanha a aproximação")
		var signal_value: Array = []
		var heard := func(id: StringName, kind: StringName) -> void: signal_value.assign([id, kind])
		EventBus.interacted.connect(heard, CONNECT_ONE_SHOT)
		vendor.interact(vendor)
		if EventBus.interacted.is_connected(heard):
			EventBus.interacted.disconnect(heard)
		check_eq(signal_value, [NPC_IDS[i], &"npc"], "interação ainda emite evento para seu painel")
		check_eq(animator.current_animation, &"greet", "interação também inicia gesto")
		check_eq(avatar.process_mode, Node.PROCESS_MODE_ALWAYS, "a saudação continua quando o painel pausa o jogo")
		animator.advance(0.0)
		for frame in 22:
			animator.advance(1.0 / 60.0)
		var arm := rig.find_bone("RootJoint_Spine_RightArm" if i != 2 else "RootJoint_Spine_LeftArm")
		avatar._sync_joints()
		var posed_angle := rig.get_bone_pose_rotation(arm).angle_to(rig.get_bone_rest(arm).basis.get_rotation_quaternion()) if arm >= 0 else 0.0
		check(posed_angle > 0.12, "o gesto move a malha pelo osso (%s: %.2f rad)" % [NPC_IDS[i], posed_angle])
		animator.advance(1.5)
		check_eq(animator.current_animation, &"idle", "o gesto volta ao repouso")
		check_eq(avatar.process_mode, Node.PROCESS_MODE_INHERIT, "repouso respeita o estado de pausa original")


func test_real_enemy_lenses_signal_attack_without_cross_talk() -> void:
	var cyclop := _make_enemy(&"cyclop")
	var second := _make_enemy(&"cyclop")
	var scolitex := _make_enemy(&"scolitex")
	var warm := _lens(cyclop)
	var other := _lens(second)
	var teal := _lens(scolitex)
	check(warm != null and other != null and teal != null, "os GLBs usam suas próprias lentes visíveis")
	if warm == null or other == null or teal == null:
		return
	check(warm != other and warm.emission != teal.emission, "cor por espécie e estado por instância")
	var dummy := Node3D.new()
	add_node(dummy)
	dummy.position.z = -1.2
	cyclop.set_target(dummy)
	cyclop._begin_attack()
	cyclop._process_attack(cyclop.definition.attack_windup_seconds * 0.72)
	check(warm.emission_energy_multiplier > Enemy.IDLE_EYE_ENERGY, "a lente real avisa antes do golpe")
	check_near(other.emission_energy_multiplier, Enemy.IDLE_EYE_ENERGY, 0.001, "não altera o espectador próximo")
	cyclop._process_attack(cyclop.definition.attack_windup_seconds * 0.5)
	check_near(warm.emission_energy_multiplier, Enemy.IDLE_EYE_ENERGY, 0.001, "a lente volta ao repouso")
	var visual := scolitex.get_node("%Model") as CharacterVisual
	var chitin: Dictionary[Color, bool] = {}
	for mesh: MeshInstance3D in visual.get_meshes():
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and material.normal_texture != null:
				chitin[material.albedo_color] = true
	check(chitin.size() >= 2, "garras e carapaça do Scolitex têm superfícies distintas")


func _make_vendor(id: StringName) -> HubNpc:
	var vendor := HubNpc.new()
	vendor.npc_id = id
	add_node(vendor)
	return vendor


func _make_enemy(id: StringName) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.enemy_id = id
	add_node(enemy)
	enemy.set_physics_process(false)
	return enemy


func _lens(enemy: Enemy) -> StandardMaterial3D:
	var visual := enemy.get_node("%Model") as CharacterVisual
	for mesh: MeshInstance3D in visual.get_meshes():
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and material.resource_name == "Aurora.Lente":
				return material
	return null
