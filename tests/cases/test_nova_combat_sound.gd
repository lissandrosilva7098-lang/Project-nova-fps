extends TestCase


func test_all_nine_weapon_audio_palettes_are_imported_and_distinct() -> void:
	var ids: Array[StringName] = [&"lumen", &"relay", &"vesper", &"meridian", &"zephyr_pulse",
		&"caldera", &"nemesis_vortex", &"crimson_katana", &"vestigio_ion"]
	var samples := {}
	for id in ids:
		var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		check(weapon != null and weapon.sound_set != null, "paleta cadastrada: %s" % id)
		if weapon == null or weapon.sound_set == null:
			continue
		var events: Array[StringName] = [WeaponSoundSet.FIRE, WeaponSoundSet.EQUIP]
		if weapon.is_melee():
			events.append_array([WeaponSoundSet.IMPACT_ENEMY, WeaponSoundSet.IMPACT_SURFACE])
		else:
			events.append_array([WeaponSoundSet.RELOAD_START, WeaponSoundSet.RELOAD_MID,
				WeaponSoundSet.RELOAD_END, WeaponSoundSet.DRY_FIRE])
		for event in events:
			var expected := AudioCueLibrary.weapon_cue_id(id, event)
			var actual := AudioManager.resolve_weapon_cue(weapon, event)
			check_eq(actual, expected, "cue exclusivo de %s" % expected)
			var cue := AudioManager.get_cue(actual)
			check(cue != null and cue.is_valid(), "amostras utilizáveis de %s" % expected)
			if cue == null or not cue.is_valid():
				continue
			if event == WeaponSoundSet.FIRE:
				check(cue.streams.size() >= (2 if weapon.is_melee() else 3), "tomadas distintas: %s" % id)
				for stream in cue.streams:
					check(not samples.has(stream.resource_path), "amostra não compartilhada: %s" % stream.resource_path)
					samples[stream.resource_path] = true
	check(AudioManager.has_cue(NovaCombatProfiles.ABILITY), "efeito de habilidade preservado")


func test_melee_controller_triggers_draw_attack_and_contact_for_each_blade() -> void:
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
	var blades := player.get_node("Katana") as PlayerKatana
	# Provide a fixture for source-sharing builds without licensed Katana art.
	if not PlayerKatana.model_is_available():
		var fixture := PackedScene.new()
		var node := Node3D.new()
		fixture.pack(node)
		node.free()
		blades.model_override = fixture
	var target := make_block(Vector3(0, 1.21, -0.95), Vector3(0.45, 1.30, 0.30))
	target.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	health.max_health = 250.0
	target.add_child(health)
	add_node(target)
	await wait_physics_frames(5)
	var previous := PlayerData.loadout.get_equipped(LoadoutSlots.GLAIVE)
	for id: StringName in [PlayerKatana.ID, PlayerKatana.DAGGER_ID]:
		PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, id)
		AudioManager.reset_cue_stats()
		check(blades.toggle_drawn(), "%s: saca pelo controlador real" % id)
		check(blades.try_swing() > 0.0, "%s: ataca pelo controlador real" % id)
		await wait_physics_frames(38)
		for event: StringName in [WeaponSoundSet.EQUIP, WeaponSoundSet.FIRE, WeaponSoundSet.IMPACT_ENEMY]:
			var cue_id := AudioCueLibrary.weapon_cue_id(id, event)
			check_eq(AudioManager.get_cue_play_count(cue_id), 1, "tocou uma vez: %s" % cue_id)
		blades.cancel()
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)
