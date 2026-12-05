extends TestCase

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")


func _spawn_enemy(variant: StringName) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.enemy_id = variant
	add_node(enemy)
	enemy.set_physics_process(false)
	return enemy


func test_cyclop_preserves_authored_hover_and_moves_segmented_rig_in_all_new_states() -> void:
	var enemy := _spawn_enemy(&"cyclop")
	var visual := enemy.get_node("%Model") as CharacterVisual
	var skeleton := visual.get_skeleton()
	var source_idle: Animation = null
	var player := visual.get_animation_player()
	for clip: StringName in player.get_animation_list():
		if clip != &"idle" and str(clip).to_lower().contains("idle"):
			source_idle = player.get_animation(clip)
	check(source_idle != null, "clip autoral do Cíclope permaneceu disponível")
	check(visual.has_animation(&"idle"), "o jogo encontra a animação de repouso pelo nome esperado")
	if source_idle != null and visual.has_animation(&"idle"):
		var copied := player.get_animation(&"idle")
		check_eq(copied.get_track_count(), source_idle.get_track_count(), "repouso preserva todas as faixas")
		check_eq(copied.loop_mode, Animation.LOOP_LINEAR, "repouso em ciclo")
	for clip: StringName in [&"walk", &"run", &"attack", &"hurt", &"hurt_heavy"]:
		check(_bone_span(player, skeleton, "Spine_3", clip) > 3.2, "segmento esquelético de verdade: %s" % clip)


func test_scolitex_patrol_and_chase_animate_both_claws_and_choose_separate_cycles() -> void:
	var enemy := _spawn_enemy(&"scolitex")
	var visual := enemy.get_node("%Model") as CharacterVisual
	var skeleton := visual.get_skeleton()
	var player := visual.get_animation_player()
	enemy._set_state(Enemy.State.PATROL)
	check_eq(visual.get_current_animation(), &"walk", "patrulha escolhe marcha")
	enemy._set_state(Enemy.State.CHASE)
	check_eq(visual.get_current_animation(), &"run", "perseguição escolhe corrida")
	for clip: StringName in [&"walk", &"run", &"attack", &"hurt"]:
		for bone: String in ["ClawBig_1.L", "ClawBig_1.R"]:
			check(_bone_span(player, skeleton, bone, clip) > 12.0, "%s articula %s" % [clip, bone])
	check(player.get_animation(&"run").length < player.get_animation(&"walk").length, "corrida tem ritmo mais rápido")


func test_attack_state_timing_and_nonlethal_reaction_are_consumed_by_the_enemy() -> void:
	var enemy := _spawn_enemy(&"scolitex")
	var visual := enemy.get_node("%Model") as CharacterVisual
	var player := visual.get_animation_player()
	enemy._set_state(Enemy.State.ATTACK)
	player.advance(0.0)
	check_eq(visual.get_current_animation(), &"attack", "a IA toca o bote")
	check_near(player.get_playing_speed() * enemy.definition.attack_windup_seconds,
		AuroraEnemyMotion.STRIKE_TIME, 0.003, "o maior avanço coincide com o instante do ataque")
	var skeleton := visual.get_skeleton()
	var root_bone := skeleton.find_bone("Root")
	player.stop()
	player.play(&"attack", 0.0)
	player.advance(0.0)
	player.seek(0.0, true)
	var at_rest := enemy.to_local(skeleton.to_global(skeleton.get_bone_global_pose(root_bone).origin))
	player.seek(AuroraEnemyMotion.STRIKE_TIME, true)
	var at_contact := enemy.to_local(skeleton.to_global(skeleton.get_bone_global_pose(root_bone).origin))
	check(at_contact.z < at_rest.z - 0.12, "bote avança rumo ao alvo apesar do giro do nó visual (%.2f -> %.2f)" % [at_rest.z, at_contact.z])
	enemy._set_state(Enemy.State.CHASE)
	enemy.get_health().apply_damage(DamageInfo.create(2.0, enemy, enemy.position))
	check_eq(visual.get_current_animation(), &"hurt", "hit interrompe a corrida com um recuo breve")
	await wait_until(func() -> bool: return visual.get_current_animation() == &"run", 50)
	check_eq(visual.get_current_animation(), &"run", "terminado o recuo, a corrida volta")
	enemy._set_state(Enemy.State.ATTACK)
	enemy.get_health().apply_damage(DamageInfo.create(2.0, enemy, enemy.position))
	check_eq(visual.get_current_animation(), &"attack", "o dano não reinicia o bote antes do contato")


func test_wolf_keeps_authored_rigid_limb_tracks_with_texture_without_source_uv() -> void:
	var enemy := _spawn_enemy(&"wolf")
	var visual := enemy.get_node("%Model") as CharacterVisual
	var player := visual.get_animation_player()
	for clip: StringName in [&"idle", &"walk", &"attack", &"hurt_heavy"]:
		check(visual.has_animation(clip), "preserva clipe do Lobo: %s" % clip)
	check(visual.has_animation(&"hurt"), "reação breve usa adaptação existente")
	check_eq(player.get_animation(&"hurt").get_track_count(),
		player.get_animation(&"hurt_heavy").get_track_count(), "continua usando os clipes rígidos do modelo")
	enemy.get_health().apply_damage(DamageInfo.create(1.0, enemy, enemy.position))
	check_eq(visual.get_current_animation(), &"hurt", "Lobo reage quando recebe dano sem morrer")
	var diffuse_path := AuroraEnemyMotion.METAL_ROOT + "_diff_1k.jpg"
	if not ResourceLoader.exists(diffuse_path):
		return
	var textured := false
	for mesh: MeshInstance3D in visual.get_meshes():
		var material := mesh.get_active_material(0) as StandardMaterial3D
		if material != null and material.uv1_triplanar and material.albedo_texture != null:
			textured = textured or (material.normal_enabled and material.normal_texture != null)
	check(textured, "armadura sem UV usa PBR triplanar sem editar o FBX")


func _bone_span(player: AnimationPlayer, skeleton: Skeleton3D, bone: String, clip: StringName) -> float:
	if skeleton == null or not player.has_animation(clip):
		return 0.0
	var index := skeleton.find_bone(bone)
	if index < 0:
		return 0.0
	player.play(clip, 0.0, 1.0)
	player.advance(0.0)
	player.seek(0.0, true)
	var baseline := skeleton.get_bone_pose_rotation(index)
	var span := 0.0
	for step in range(1, 11):
		player.seek(player.current_animation_length * float(step) / 11.0, true)
		span = maxf(span, rad_to_deg(baseline.angle_to(skeleton.get_bone_pose_rotation(index))))
	return span
