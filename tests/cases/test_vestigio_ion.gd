extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const ID := &"vestigio_ion"


func _account() -> PlayerDataService:
	var data := PlayerDataService.new()
	data.listen_global_events = false
	data.register_save_sections = false
	add_node(data)
	return data


func test_recipe_and_json_roundtrip_keep_dagger_in_real_loadout() -> void:
	var data := _account()
	check(data.get_synthesis_recipe_ids().has(ID), "adaga está na Síntese real")
	check(data.get_synthesis_result(ID) != Inventory.ExchangeResult.OK, "receita não concede adaga sem recursos")
	data.grant_item(PlayerDataService.SALVAGE_ITEM_ID, 5)
	check_eq(data.synthesize_weapon(ID), Inventory.ExchangeResult.OK, "compra usa cinco fragmentos reais")
	check_eq(data.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID), 0, "fragmentos consumidos uma vez")
	check_eq(data.equip_item(ID), Loadout.Result.OK, "adaga ocupa espaço Glaive")
	var saved: Dictionary = {}
	for section: SaveSection in data.get_save_sections():
		saved[section.get_section_id()] = section.capture_state()
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(saved))
	var restored := _account()
	for section: SaveSection in restored.get_save_sections():
		section.restore_state(loaded[String(section.get_section_id())], section.get_section_version())
	restored.reconcile()
	check(restored.inventory.has_item(ID), "modelo do inventário preserva a posse")
	check_eq(restored.get_equipped_weapon_id(LoadoutSlots.GLAIVE), ID, "estado serializado preserva a adaga equipada")


func test_actual_dagger_draw_lunge_palm_damage_and_wall() -> void:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	var blade_ctrl := player.get_node("Katana") as PlayerKatana
	var target := make_block(Vector3(0, 1.2, -1.30), Vector3(0.43, 1.25, 0.25))
	target.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	health.max_health = 200
	target.add_child(health)
	add_node(target)
	await wait_physics_frames(26)
	var previous := PlayerData.loadout.get_equipped(LoadoutSlots.GLAIVE)
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, ID)
	var gun := player.get_weapon()
	var ammo := gun.get_ammo_for(gun.definition.id)
	check(blade_ctrl.toggle_drawn(), "o fluxo original de saque encontra a adaga")
	await wait_physics_frames(5)
	var dagger := blade_ctrl.get_fps_blade()
	check(dagger != null and dagger.visible and dagger.name == &"VestigioDaggerView", "modelo próprio visível na primeira pessoa")
	if dagger == null:
		PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)
		return
	var meshs := dagger.find_children("*", "MeshInstance3D", true, false)
	check_eq(meshs.size(), 1, "SLIM: modelo artístico consolidado")
	if meshs.size() == 1:
		var visual := meshs[0] as MeshInstance3D
		check_near(visual.get_aabb().size.z, 0.419, 0.006, "escala do modelo não é tamanho de katana")
	var arms := player.find_child("FpsArmRig", true, false) as FpsArmRig
	var rest := dagger.position
	var action := InputEventAction.new()
	action.action = InputActions.FIRE
	action.pressed = true
	player._input(action)
	await wait_physics_frames(5)
	check(blade_ctrl.is_swinging(), "disparo com a adaga sacada inicia o golpe")
	check_eq(health.current_health, 200.0, "não atinge antes do quadro de contato")
	await wait_physics_frames(6)
	check(rest.z - dagger.position.z > 0.09, "o movimento é um avanço rápido da mão, não um arco longo")
	if arms != null:
		var skeletons := arms.find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			var skeleton := skeletons[0] as Skeleton3D
			var pose := skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.R"))
			var palm := skeleton.to_global(pose * Vector3(0, 0.05, -0.03))
			check(dagger.global_position.distance_to(palm) < 0.025, "arma continua presa à palma durante o avanço")
	await wait_physics_frames(20)
	check_near(200.0 - health.current_health, 31.0 * PlayerData.get_stat_modifier(EquipmentStats.STRENGTH),
		0.05, "um único golpe usa o dano registrado")
	check(not blade_ctrl.is_swinging() and blade_ctrl.is_drawn(), "recupera para a postura sacada")
	check_eq(gun.get_ammo_for(gun.definition.id), ammo, "golpe não usa munição")
	add_node(make_block(Vector3(0, 1.00, -0.74), Vector3(1.20, 2.0, 0.15)))
	player.get_camera_rig().set_preview_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(18)
	var before := health.current_health
	player._input(action)
	await wait_physics_frames(12)
	var third := player.find_child("VestigioDaggerHand", true, false) as Node3D
	check(third != null and third.visible and not dagger.visible, "terceira pessoa usa mão do corpo")
	await wait_physics_frames(26)
	check_eq(health.current_health, before, "adaga não acerta através da parede")
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)
	check(not blade_ctrl.is_blade_active(), "mudar o equipamento guarda a adaga")


func test_vestigio_retains_a_compact_mapped_model_for_first_person() -> void:
	var source := load("res://assets/models/weapons/aurora/vestigio_ion.glb") as PackedScene
	check(source != null, "adaga real está importada")
	if source == null:
		return
	var model := source.instantiate()
	add_node(model)
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		parts.push_front(model)
	var faces := 0
	var mapped := 0
	for part: MeshInstance3D in parts:
		if part.mesh == null:
			continue
		faces += part.mesh.get_faces().size() / 3
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as StandardMaterial3D
			if material != null and material.normal_enabled and material.normal_texture != null and material.roughness_texture != null:
				mapped += 1
	check(faces >= 3000 and faces <= 3800, "malha curva permanece abaixo de 3.800 triângulos")
	check(mapped == 4, "borracha e placas recebem normal e rugosidade reais")
