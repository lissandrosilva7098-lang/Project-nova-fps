extends TestCase
## Testes de áudio: catálogo de cues, reprodução (variações, intervalo mínimo,
## limite de vozes, posição 3D), separação de barramentos e volumes, ligação
## com o combate e créditos dos arquivos.
##
## O motor roda com o driver de áudio "Dummy" no CI: valida-se a LÓGICA (o
## que toca, quando e onde), não o som saindo do alto-falante. Cortes, atrasos
## e equilíbrio de volume só podem ser julgados no aparelho.

const PLAYER_SCENE := preload("res://player/player.tscn")
const SFX_DIR := "res://assets/audio/sfx/"
const EXPECTED_CUES: Array[StringName] = [
	&"weapon_pulse_fire", &"weapon_reload_start", &"weapon_reload_end", &"weapon_dry_fire",
	&"impact_world", &"impact_enemy", &"hit_marker", &"enemy_hurt", &"enemy_kill", &"player_hurt",
]
const MAX_CUE_SECONDS := 1.0

var _saved_volumes: Dictionary = {}


func _remember_volumes() -> void:
	for key: StringName in [SettingKeys.AUDIO_MASTER_VOLUME, SettingKeys.AUDIO_SFX_VOLUME, SettingKeys.AUDIO_UI_VOLUME]:
		_saved_volumes[key] = GameSettings.get_float(key)


func _restore_volumes() -> void:
	for key: StringName in _saved_volumes:
		GameSettings.set_value(key, _saved_volumes[key])
	_saved_volumes.clear()


func _spawn(target_health: float = 5000.0) -> Dictionary:
	AudioManager.reset_cue_stats()
	add_node(make_floor())
	add_node(make_block(Vector3(0.0, 2.0, 18.0), Vector3(30.0, 4.0, 1.0)))
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	var target := StaticBody3D.new()
	target.collision_layer = PhysicsLayers.ENEMIES
	target.collision_mask = 0
	target.position = Vector3(0.45, 1.0, -10.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.0, 1.0)
	shape.shape = box
	target.add_child(shape)
	var health := HealthComponent.new()
	health.max_health = target_health
	target.add_child(health)
	add_node(target)
	await wait_physics_frames(40)
	return {"player": player, "weapon": player.get_weapon(), "health": health}


## Cue que o evento da arma EQUIPADA toca (o da própria arma, desde a Fase
## 02.4; o genérico para armas sem conjunto de sons, como a Pulso Zéfiro).
func _weapon_cue(setup: Dictionary, event: StringName) -> StringName:
	return AudioManager.resolve_weapon_cue((setup["weapon"] as WeaponController).definition, event)


func _tap_fire() -> void:
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(3)
	Input.action_release(InputActions.FIRE)
	await wait_physics_frames(14)


func test_library_has_every_expected_cue_and_all_are_valid() -> void:
	for id in EXPECTED_CUES:
		check(AudioManager.has_cue(id), "o cue '%s' existe" % id)
		var cue := AudioManager.get_cue(id)
		if cue == null:
			continue
		check(cue.is_valid(), "'%s' tem variações válidas" % id)
		check(cue.get_longest_seconds() > 0.02 and cue.get_longest_seconds() <= MAX_CUE_SECONDS,
			"'%s' dura entre 0,02 s e %.1f s (%.2f)" % [id, MAX_CUE_SECONDS, cue.get_longest_seconds()])
		check(cue.max_voices >= 1 and cue.pitch_min <= cue.pitch_max, "'%s' tem regras coerentes" % id)


func test_every_sfx_file_loads_as_a_short_mono_wav() -> void:
	var count := 0
	for file_name in DirAccess.get_files_at(SFX_DIR):
		if not file_name.ends_with(".wav"):
			continue
		count += 1
		var stream := load(SFX_DIR + file_name) as AudioStreamWAV
		check(stream != null, "%s carrega como AudioStreamWAV" % file_name)
		if stream == null:
			continue
		# O importador do Godot comprime os WAV curtos (QOA) para ocupar menos; todos são aceitos.
		check([AudioStreamWAV.FORMAT_16_BITS, AudioStreamWAV.FORMAT_IMA_ADPCM, AudioStreamWAV.FORMAT_QOA].has(stream.format),
			"%s usa um formato de alta qualidade (%d)" % [file_name, stream.format])
		check(not stream.stereo, "%s é mono" % file_name)
		check(stream.get_length() <= MAX_CUE_SECONDS, "%s é curto (%.2f s)" % [file_name, stream.get_length()])
	check(count >= 14, "há ao menos 14 efeitos (%d)" % count)


func test_every_sfx_file_is_credited() -> void:
	var credits := FileAccess.get_file_as_string("res://ASSET_CREDITS.md")
	check(not credits.is_empty(), "ASSET_CREDITS.md existe")
	check(credits.contains("tools/generate_audio.py"), "a origem dos sons (gerador) está registrada")
	for file_name in DirAccess.get_files_at(SFX_DIR):
		if file_name.ends_with(".wav"):
			check(credits.contains(file_name.get_basename()), "%s está nos créditos" % file_name)


func test_play_cue_starts_sound_and_rejects_unknown_ids() -> void:
	AudioManager.reset_cue_stats()
	check(AudioManager.play_cue(&"weapon_dry_fire"), "um cue conhecido toca")
	check_eq(AudioManager.get_cue_play_count(&"weapon_dry_fire"), 1, "e é contado")
	check(not AudioManager.play_cue(&"nao_existe"), "um cue desconhecido é recusado sem travar")


func test_minimum_interval_prevents_machine_gun_stacking() -> void:
	AudioManager.reset_cue_stats()
	check(AudioManager.play_cue(&"weapon_reload_start"), "primeira execução")
	check(not AudioManager.play_cue(&"weapon_reload_start"), "a repetição imediata é ignorada")
	check_eq(AudioManager.get_cue_play_count(&"weapon_reload_start"), 1, "só a primeira execução foi contada")


func test_voice_limit_caps_simultaneous_copies() -> void:
	AudioManager.reset_cue_stats()
	var long_tone := UiToneFactory.create_tone(400.0, 300.0, 0.8, 0.3)
	var streams: Array[AudioStream] = [long_tone]
	var cue := AudioCue.create(&"teste_vozes", streams, 0.0)
	cue.max_voices = 2
	cue.min_interval_seconds = 0.0
	AudioManager._cues[&"teste_vozes"] = cue
	var started := 0
	for _i in 6:
		if AudioManager.play_cue(&"teste_vozes"):
			started += 1
	check_eq(started, 2, "só duas vozes simultâneas do mesmo cue")
	AudioManager._cues.erase(&"teste_vozes")


func test_variations_do_not_repeat_back_to_back_and_pitch_is_in_range() -> void:
	var cue := AudioManager.get_cue(&"weapon_pulse_fire")
	check(cue.streams.size() >= 2, "o disparo tem variações")
	var last: AudioStream = null
	for _i in 12:
		var picked := AudioManager._pick_variation(cue)
		check(picked != last, "a variação nunca repete em seguida")
		last = picked
	check(cue.pitch_min >= 0.9 and cue.pitch_max <= 1.1, "variação de tom discreta (sem soar como outro som)")


func test_positional_cues_play_at_the_requested_point() -> void:
	AudioManager.reset_cue_stats()
	var point := Vector3(7.0, 1.0, -12.0)
	check(AudioManager.play_cue(&"impact_world", point), "impacto posicional toca")
	var found := false
	for player: AudioStreamPlayer3D in AudioManager._cue_players_3d:
		if player.playing and player.global_position.is_equal_approx(point):
			found = true
			check_eq(player.bus, &"SFX", "no barramento de efeitos")
			check(player.max_distance > 0.0, "com alcance limitado")
	check(found, "algum player 3D está na posição do impacto")


func test_effects_and_interface_are_on_separate_buses_with_independent_volumes() -> void:
	_remember_volumes()
	for player: AudioStreamPlayer in AudioManager._cue_players:
		check_eq(player.bus, &"SFX", "cue 2D no barramento SFX")
	for player: AudioStreamPlayer in AudioManager._ui_players:
		check_eq(player.bus, &"UI", "interface no barramento UI")
	var sfx_bus := AudioServer.get_bus_index(&"SFX")
	var ui_bus := AudioServer.get_bus_index(&"UI")
	var ui_before := AudioServer.get_bus_volume_db(ui_bus)
	GameSettings.set_value(SettingKeys.AUDIO_SFX_VOLUME, 0.5)
	check_near(AudioServer.get_bus_volume_db(sfx_bus), linear_to_db(0.5), 0.05, "volume de efeitos aplicado ao barramento SFX")
	check_near(AudioServer.get_bus_volume_db(ui_bus), ui_before, 0.001, "mudar efeitos não mexe na interface")
	GameSettings.set_value(SettingKeys.AUDIO_SFX_VOLUME, 0.0)
	check(AudioServer.is_bus_mute(sfx_bus), "volume zero silencia os efeitos")
	check(not AudioServer.is_bus_mute(ui_bus), "sem silenciar a interface")
	_restore_volumes()


func test_ui_sounds_still_play() -> void:
	AudioManager.play_ui(UiToneFactory.CLICK)
	AudioManager.play_ui(UiToneFactory.CONFIRM)
	AudioManager.play_ui(UiToneFactory.BACK)
	var any_playing := false
	for player: AudioStreamPlayer in AudioManager._ui_players:
		any_playing = any_playing or player.playing
	check(any_playing, "sons de interface tocam")


func test_firing_plays_the_shot_and_world_impact_sounds() -> void:
	var setup := await _spawn()
	var player := setup["player"] as Player
	# Mira para a parede atrás (sem alvo): impacto no cenário.
	player.rotate_y(PI)
	await wait_physics_frames(5)
	await _tap_fire()
	check(AudioManager.get_cue_play_count(_weapon_cue(setup, WeaponSoundSet.FIRE)) >= 1, "o disparo toca o som do tiro")
	check(AudioManager.get_cue_play_count(_weapon_cue(setup, WeaponSoundSet.IMPACT_SURFACE)) >= 1, "o tiro na parede toca o impacto no cenário")
	check_eq(AudioManager.get_cue_play_count(_weapon_cue(setup, WeaponSoundSet.IMPACT_ENEMY)), 0, "sem inimigo atingido não toca impacto de inimigo")


func test_hitting_an_enemy_plays_impact_hit_marker_and_hurt() -> void:
	var setup := await _spawn()
	await _tap_fire()
	check(AudioManager.get_cue_play_count(_weapon_cue(setup, WeaponSoundSet.IMPACT_ENEMY)) >= 1, "impacto em inimigo")
	check(AudioManager.get_cue_play_count(&"hit_marker") >= 1, "aviso de acerto")
	# Desde a Fase 02.4 a arma com som próprio de impacto em inimigo o usa NO
	# LUGAR do 'enemy_hurt' genérico (a Zéfiro ainda toca o genérico: ver
	# test_fase02_4_weapon). Aqui vale para a arma inicial, seja qual for.
	var definition := (setup["weapon"] as WeaponController).definition
	if AudioManager.resolve_weapon_cue(definition, WeaponSoundSet.IMPACT_ENEMY) == AudioCueLibrary.IMPACT_ENEMY:
		check(AudioManager.get_cue_play_count(&"enemy_hurt") >= 1, "inimigo atingido")
	else:
		check_eq(AudioManager.get_cue_play_count(&"enemy_hurt"), 0, "inimigo atingido: o impacto da arma substitui o genérico")
	check_eq(AudioManager.get_cue_play_count(&"enemy_kill"), 0, "sem eliminação ainda")
	check_eq((setup["weapon"] as WeaponController).magazine, (setup["weapon"] as WeaponController).definition.magazine_size - 1, "um tiro")


func test_killing_an_enemy_plays_the_kill_sound() -> void:
	await _spawn(5.0)
	await _tap_fire()
	check(AudioManager.get_cue_play_count(&"enemy_kill") >= 1, "a eliminação toca o som de abate")


func test_reload_and_dry_fire_sounds() -> void:
	var setup := await _spawn()
	var weapon := setup["weapon"] as WeaponController
	weapon.magazine = 0
	weapon.reserve = 0
	await _tap_fire()
	check(AudioManager.get_cue_play_count(_weapon_cue(setup, WeaponSoundSet.DRY_FIRE)) >= 1, "gatilho vazio toca o clique")
	check_eq(AudioManager.get_cue_play_count(_weapon_cue(setup, WeaponSoundSet.FIRE)), 0, "sem munição não há som de tiro")
	weapon.refill_ammo()
	weapon.magazine = 5
	Input.action_press(InputActions.RELOAD)
	await wait_physics_frames(3)
	Input.action_release(InputActions.RELOAD)
	await wait_physics_frames(3)
	check(AudioManager.get_cue_play_count(_weapon_cue(setup, WeaponSoundSet.RELOAD_START)) >= 1, "recarga: início")
	await wait_physics_frames(int(weapon.definition.reload_seconds * 60.0) + 20)
	check(AudioManager.get_cue_play_count(_weapon_cue(setup, WeaponSoundSet.RELOAD_END)) >= 1, "recarga: fim")


func test_player_damage_plays_the_hurt_sound() -> void:
	var setup := await _spawn()
	(setup["player"] as Player).get_health().apply_damage(DamageInfo.create(10.0))
	check(AudioManager.get_cue_play_count(&"player_hurt") >= 1, "dano no jogador toca o som")


func test_haptics_are_safe_without_hardware() -> void:
	InputService.haptic(0.5, 0.5, 0.05)
	InputService.rumble(0.5, 0.5, 0.05)
	check(true, "vibração sem aparelho compatível não falha")
