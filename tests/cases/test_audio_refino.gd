extends TestCase

func test_ballistic_families_use_different_recordings() -> void:
	var cues := {}
	NovaCombatProfiles.add_to(cues)
	var used: Dictionary = {}
	for id: StringName in [NovaCombatProfiles.PISTOL, NovaCombatProfiles.RIFLE, NovaCombatProfiles.SMG,
			NovaCombatProfiles.PRECISION, NovaCombatProfiles.SHOTGUN, NovaCombatProfiles.HEAVY]:
		var cue := cues.get(id) as AudioCue
		check(cue != null, "%s possui evento" % id)
		if cue == null:
			continue
		check_eq(cue.streams.size(), 3, "%s possui três registros próprios" % id)
		for stream: AudioStream in cue.streams:
			check(stream.resource_path.begins_with(NovaCombatProfiles.ORDNANCE_DIRECTORY),
				"%s usa áudio novo no lugar do fallback" % id)
			check(not used.has(stream.resource_path), "%s é uma gravação distinta" % stream.resource_path)
			used[stream.resource_path] = true
			check(stream.get_length() > 0.08 and stream.get_length() <= 0.65, "cauda curta para mobile")

func test_personal_weapon_cues_override_the_category_fallback() -> void:
	var weapon_to_profile := {
		"lumen": NovaCombatProfiles.PISTOL, "relay": NovaCombatProfiles.RIFLE,
		"vesper": NovaCombatProfiles.SMG, "meridian": NovaCombatProfiles.PRECISION,
		"caldera": NovaCombatProfiles.HEAVY
	}
	for name: String in weapon_to_profile:
		var weapon := load("res://resources/definitions/weapons/%s.tres" % name) as WeaponDefinition
		check(weapon != null, "definição presente")
		if weapon != null:
			check_eq(AudioManager.resolve_weapon_cue(weapon, WeaponSoundSet.FIRE),
				AudioCueLibrary.weapon_cue_id(weapon.id, WeaponSoundSet.FIRE),
				"toca o disparo próprio de %s" % name)
			var without_palette := weapon.duplicate() as WeaponDefinition
			without_palette.sound_set = null
			check_eq(AudioManager.resolve_weapon_cue(without_palette, WeaponSoundSet.FIRE),
				weapon_to_profile[name], "sem paleta, usa perfil da classe de %s" % name)

func test_orion_hum_uses_the_short_quiet_station_loop() -> void:
	var wave := load("res://assets/audio/ambience/hub_orion_ambience.wav") as AudioStreamWAV
	check(wave != null, "áudio do Bastião carrega")
	if wave != null:
		check_near(wave.get_length(), 8.0, 0.01, "substitui o longo ambiente de vento por um motor discreto")
		check(not wave.stereo, "laço mono leve")
