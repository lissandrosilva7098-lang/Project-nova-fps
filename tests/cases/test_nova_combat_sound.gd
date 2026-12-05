extends TestCase


func test_different_weapon_profiles_preserve_authored_weapon() -> void:
	var ids: Array[StringName] = [&"lumen", &"relay", &"vesper", &"meridian", &"zephyr_pulse", &"caldera", &"nemesis_vortex"]
	var used := {}
	for id in ids:
		var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		check(weapon != null, "arma carregada: %s" % id)
		if weapon == null:
			continue
		var cue_id := AudioManager.resolve_weapon_cue(weapon, WeaponSoundSet.FIRE)
		check(not used.has(cue_id), "perfil de disparo distinto: %s" % id)
		used[cue_id] = true
		var cue := AudioManager.get_cue(cue_id)
		check(cue != null and cue.streams.size() >= 3, "três gravações: %s" % id)
	check(used.has(&"nemesis_vortex.fire"), "preserva o conjunto original da Nêmesis")
	check(used.has(AudioCueLibrary.WEAPON_PULSE_FIRE), "preserva o disparo original do Zéfiro")
	check(AudioManager.has_cue(NovaCombatProfiles.ABILITY), "efeito de habilidade registrado")
