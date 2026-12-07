extends TestCase


func test_two_pulse_weapons_load_independent_laser_audio_cues() -> void:
	var seen := {}
	for id: StringName in [&"zephyr_pulse", &"nemesis_vortex"]:
		var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		check(definition != null and definition.sound_set != null, "definição carregada e paleta própria")
		if definition == null or definition.sound_set == null:
			continue
		var fire_id := AudioManager.resolve_weapon_cue(definition, WeaponSoundSet.FIRE)
		check_eq(fire_id, AudioCueLibrary.weapon_cue_id(id, WeaponSoundSet.FIRE), "disparo laser próprio")
		var cue := AudioManager.get_cue(fire_id)
		check(cue != null and cue.is_valid(), "variações importadas no motor")
		if cue == null:
			continue
		check_eq(cue.streams.size(), 3 if id == &"zephyr_pulse" else 4, "tomadas exclusivas")
		for stream: AudioStream in cue.streams:
			check(not seen.has(stream.resource_path), "arquivo independente")
			seen[stream.resource_path] = true
			check(stream.get_length() <= 0.34, "cauda compacta")
		AudioManager.reset_cue_stats()
		check(AudioManager.play_weapon_cue(definition, WeaponSoundSet.FIRE), "reproduz o disparo pelo mixer")
		check_eq(AudioManager.get_cue_play_count(fire_id), 1, "playback registrado")
		if id == &"nemesis_vortex":
			check(definition.sound_set.energy_layer_on_every_shot, "camada grave secundária da Nêmesis")
			check(AudioManager.play_weapon_cue(definition, WeaponSoundSet.FIRE_ENERGY), "toca a própria cauda")
		else:
			check(not definition.sound_set.energy_layer_on_every_shot, "o laser Zéfiro já vem mixado")
	await tree.create_timer(0.5).timeout
