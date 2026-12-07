extends TestCase
## Fase 02.4 (tarefa 2A, parte 1): a Vórtice Nêmesis integrada ao combate.
##
## Prova: arma inicial, Zéfiro ainda carregável, munição/recarga/dano com a arma
## nova, conjunto de sons por arma (cue certo por evento, fallback genérico,
## nenhum arquivo faltando, mistura de pior caso sem saturar), efeitos com a cor
## da arma, pulso do `Core`, saída/volta do `Magazine`, `Muzzle` alinhado com o
## tiro, enquadramento em 1ª pessoa e os sinais para o corpo (parte 2).
##
## Tudo aqui é LÓGICA com eventos simulados e driver de áudio "Dummy": não prova
## a sensação, o som no alto-falante nem o desempenho no aparelho.

const PLAYER_SCENE := preload("res://player/player.tscn")
const NEMESIS := &"nemesis_vortex"
const ZEPHYR := &"zephyr_pulse"
const NEMESIS_SCENE := "res://weapons/models/nemesis_vortex_model.tscn"
const NEMESIS_SFX_DIR := "res://assets/audio/sfx/weapons/nemesis_vortex/"
const CORE_MATERIAL := "res://assets/materials/weapon_nemesis_core.tres"
const TARGET_DISTANCE := 10.0
const TARGET_HEALTH := 5000.0
const TICK := 1.0 / 60.0
## Variações esperadas por evento no pacote da arte (1C).
const EXPECTED_VARIATIONS := {
	&"fire": 4, &"fire_energy": 3, &"impact_projectile": 2, &"impact_metal": 3, &"impact_enemy": 3,
	&"reload_start": 1, &"reload_mid": 1, &"reload_end": 1, &"equip": 1, &"dry_fire": 1,
}
## Pico máximo aceito na mistura de pior caso (-0,5 dBFS).
const MAX_MIX_PEAK := 0.944
const MIX_SECONDS := 2.2


func _nemesis() -> WeaponDefinition:
	return DataRegistry.get_definition(WeaponDefinition.CATEGORY, NEMESIS) as WeaponDefinition


func _zephyr() -> WeaponDefinition:
	return DataRegistry.get_definition(WeaponDefinition.CATEGORY, ZEPHYR) as WeaponDefinition


## Câmera na origem (1,6 m) olhando para -Z, socket na posição de 1ª pessoa,
## atirador e um alvo com vida.
func _make_rig(definition: WeaponDefinition, with_audio: bool = false) -> Dictionary:
	var shooter := CharacterBody3D.new()
	shooter.collision_layer = PhysicsLayers.PLAYER
	shooter.collision_mask = 0
	add_node(shooter)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.6, 0.0)
	camera.near = 0.05
	shooter.add_child(camera)
	var socket := Node3D.new()
	socket.position = _first_person_socket()
	camera.add_child(socket)
	var weapon := WeaponController.new()
	weapon.auto_advance = false
	shooter.add_child(weapon)
	weapon.rng.seed = 2024
	weapon.setup(shooter, camera, socket)
	var health := HealthComponent.new()
	shooter.add_child(health)
	var audio: CombatAudio = null
	if with_audio:
		audio = CombatAudio.new()
		shooter.add_child(audio)
		audio.bind(weapon, health)
	weapon.equip(definition)
	var target := _make_target(Vector3(0.0, 1.0, -TARGET_DISTANCE))
	await wait_physics_frames(2)
	return {"shooter": shooter, "camera": camera, "socket": socket, "weapon": weapon, "target": target}


func _first_person_socket() -> Vector3:
	var profile := DataRegistry.get_definition(CameraProfile.CATEGORY, &"first_person") as CameraProfile
	return profile.view_socket_offset if profile != null else Vector3(0.22, -0.2, -0.5)


func _make_target(center: Vector3, size: Vector3 = Vector3(2.0, 2.0, 1.0)) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.ENEMIES
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var health := HealthComponent.new()
	health.max_health = TARGET_HEALTH
	body.add_child(health)
	add_node(body)
	return body


func _run_seconds(weapon: WeaponController, seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		weapon.advance(TICK)
		elapsed += TICK


## Um toque no gatilho (o tempo avança à mão).
func _tap(weapon: WeaponController) -> void:
	weapon.set_trigger(true)
	weapon.advance(TICK)
	weapon.set_trigger(false)
	_run_seconds(weapon, weapon.definition.get_fire_interval() + TICK)


func _spawn_player() -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(30)
	return player


# --- Definição e arma inicial ---------------------------------------------------

func test_the_starter_weapon_is_the_challenger() -> void:
	check_eq(WeaponController.DEFAULT_WEAPON_ID, &"challenger", "id padrão da arma inicial")
	var starters := DataRegistry.find_by_tag(WeaponDefinition.CATEGORY, WeaponController.STARTER_TAG)
	check_eq(starters.size(), 1, "uma única arma com a tag 'starter'")
	check(starters.size() == 1 and starters[0].id == &"challenger", "a tag vai para a Challenger")
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	check(weapon.definition != null and weapon.definition.id == &"challenger", "o jogador surge com a Challenger")
	check(weapon.get_model() != null and weapon.get_model().name == "ChallengerModel", "com a cena licenciada encaixada")
	check_eq(weapon.magazine, weapon.definition.magazine_size, "carregador cheio ao surgir")


func test_nemesis_definition_is_valid_and_balanced() -> void:
	var definition := _nemesis()
	check(definition != null, "a Vórtice Nêmesis está no DataRegistry")
	if definition == null:
		return
	check_eq(definition.validate().size(), 0, "definição válida (%s)" % ", ".join(definition.validate()))
	check_eq(definition.display_name, "Vórtice Nêmesis", "nome no jogo")
	check_eq(definition.model_scene_path, NEMESIS_SCENE, "cena do modelo novo")
	check_eq(definition.weapon_category, WeaponDefinition.Category.PULSE_RIFLE, "fuzil de pulso")
	check_eq(definition.fire_mode, WeaponDefinition.FireMode.SEMI_AUTO, "um pulso por toque (preserva a proteção de toque/gatilho)")
	var zephyr := _zephyr()
	if zephyr != null:
		check(definition.damage > zephyr.damage, "cada pulso bate mais que a Zéfiro")
		check(definition.fire_rate_rpm < zephyr.fire_rate_rpm, "e é mais lenta")
		check(definition.magazine_size < zephyr.magazine_size, "com pente menor")
		var nemesis_dps := definition.damage * definition.fire_rate_rpm / 60.0
		var zephyr_dps := zephyr.damage * zephyr.fire_rate_rpm / 60.0
		check(nemesis_dps <= zephyr_dps * 1.4, "dano por segundo no teto sem ser absurdo (%.0f vs %.0f)" % [nemesis_dps, zephyr_dps])
	# Cor do rastro violeta (núcleo) e impacto ciano (célula do carregador).
	check(definition.tracer_color.b > 0.9 and definition.tracer_color.r > definition.tracer_color.g, "rastro violeta")
	check(definition.get_impact_color().g > 0.7 and definition.get_impact_color().b > 0.9, "impacto ciano")
	check(definition.sound_set != null, "tem conjunto de sons próprio")


func test_zephyr_still_loads_without_being_the_starter() -> void:
	var zephyr := _zephyr()
	check(zephyr != null, "a Pulso Zéfiro continua no catálogo")
	if zephyr == null:
		return
	check_eq(zephyr.validate().size(), 0, "e continua válida")
	check(not zephyr.has_tag(WeaponController.STARTER_TAG), "sem a tag 'starter'")
	check(zephyr.sound_set != null, "tem a própria paleta de áudio sem mudar o equipamento padrão")
	var rig := await _make_rig(zephyr)
	var weapon := rig["weapon"] as WeaponController
	check(weapon.equip_by_id(ZEPHYR), "equipa pelo id")
	check(weapon.get_muzzle() != null, "com o cano do modelo")
	_tap(weapon)
	check_eq(weapon.magazine, zephyr.magazine_size - 1, "e dispara")


# --- Munição, dano e recarga com a arma nova ------------------------------------

func test_nemesis_ammo_damage_and_reload_work() -> void:
	var definition := _nemesis()
	var rig := await _make_rig(definition)
	var weapon := rig["weapon"] as WeaponController
	var health := HealthComponent.find_on(rig["target"] as StaticBody3D)
	check_eq(weapon.magazine, definition.magazine_size, "pente cheio")
	check_eq(weapon.reserve, definition.reserve_ammo, "reserva cheia")
	_tap(weapon)
	check_eq(weapon.magazine, definition.magazine_size - 1, "um toque = um disparo")
	check_near(health.current_health, TARGET_HEALTH - definition.damage, 0.01, "o dano da definição chega ao alvo")
	weapon.set_trigger(true)
	_run_seconds(weapon, 1.0)
	weapon.set_trigger(false)
	check_eq(weapon.magazine, definition.magazine_size - 2, "novo toque dispara; segurar não repete (semiautomática)")
	check(weapon.request_reload(), "recarga aceita")
	_run_seconds(weapon, definition.reload_seconds * 0.5)
	check(weapon.is_reloading(), "ainda recarregando na metade")
	_run_seconds(weapon, definition.reload_seconds * 0.5 + 0.1)
	check(not weapon.is_reloading(), "recarga terminou no tempo da definição")
	check_eq(weapon.magazine, definition.magazine_size, "pente completo")
	check_eq(weapon.reserve, definition.reserve_ammo, "a reserva infinita da primária não é consumida")
	# Esvaziar: gatilho vazio e recarga automática continuam valendo.
	weapon.magazine = 1
	weapon.reserve = 0
	_tap(weapon)
	var dry: Array[int] = [0]
	weapon.dry_fired.connect(func() -> void: dry[0] += 1)
	_tap(weapon)
	check_eq(weapon.magazine, 0, "pente vazio")
	check_eq(dry[0], 1, "gatilho vazio avisa uma vez")


# --- Sinais para o corpo (parte 2) ----------------------------------------------

func test_signals_for_body_animation() -> void:
	var definition := _nemesis()
	var rig := await _make_rig(definition)
	var weapon := rig["weapon"] as WeaponController
	var log: Array[String] = []
	weapon.fired.connect(func(fired_definition: WeaponDefinition) -> void: log.append("fired:%s" % fired_definition.id))
	weapon.reload_started.connect(func(duration: float) -> void: log.append("start:%.2f" % duration))
	weapon.reload_inserted.connect(func() -> void: log.append("insert:%.2f" % weapon.get_reload_progress()))
	weapon.reload_finished.connect(func() -> void: log.append("finish"))
	weapon.reload_cancelled.connect(func() -> void: log.append("cancel"))
	weapon.weapon_equipped.connect(func(equipped: WeaponDefinition) -> void: log.append("equip:%s" % equipped.id))
	_tap(weapon)
	check_eq(log, ["fired:nemesis_vortex"] as Array[String], "um 'fired' por disparo, com a definição")
	log.clear()
	weapon.request_reload()
	_run_seconds(weapon, definition.reload_seconds + 0.1)
	check_eq(log.size(), 3, "início, encaixe e fim da recarga (%s)" % str(log))
	if log.size() == 3:
		check_eq(log[0], "start:%.2f" % definition.reload_seconds, "início com a duração da definição")
		check(log[1].begins_with("insert:"), "encaixe no meio")
		var insert_at := float(log[1].trim_prefix("insert:"))
		check_near(insert_at, definition.reload_insert_fraction, TICK / definition.reload_seconds + 0.01, "encaixe na fração da definição")
		check_eq(log[2], "finish", "fim depois do encaixe")
	log.clear()
	_tap(weapon)
	weapon.request_reload()
	weapon.refill_ammo()
	check_eq(log, ["fired:nemesis_vortex", "start:%.2f" % definition.reload_seconds, "cancel"] as Array[String],
		"reabastecer no meio da recarga avisa o cancelamento")
	log.clear()
	weapon.equip(_zephyr())
	check_eq(log, ["equip:zephyr_pulse"] as Array[String], "trocar de arma avisa o 'equip'")
	# Escopeta: vários projéteis, um único 'fired'.
	var shotgun := definition.duplicate() as WeaponDefinition
	shotgun.pellets = 5
	weapon.equip(shotgun)
	var pellets: Array[int] = [0]
	weapon.shot_fired.connect(func(_o: Vector3, _e: Vector3, _h: bool) -> void: pellets[0] += 1)
	log.clear()
	_tap(weapon)
	check_eq(pellets[0], 5, "cinco projéteis")
	check_eq(log, ["fired:nemesis_vortex"] as Array[String], "mas um só 'fired'")


# --- Sons por arma -------------------------------------------------------------

func test_weapon_sound_set_has_every_event_without_missing_files() -> void:
	var definition := _nemesis()
	var sound_set := definition.sound_set
	var used_files: Array[String] = []
	for event: StringName in WeaponSoundSet.EVENTS:
		var files := sound_set.list_files(event)
		check_eq(files.size(), int(EXPECTED_VARIATIONS.get(event, 0)), "variações de '%s'" % event)
		for path: String in files:
			check(ResourceLoader.exists(path), "%s existe" % path)
			used_files.append(path.get_file())
		var cue_id := AudioCueLibrary.weapon_cue_id(definition.id, event)
		check(AudioManager.has_cue(cue_id), "cue '%s' registrado" % cue_id)
		var cue := AudioManager.get_cue(cue_id)
		if cue == null:
			continue
		check(cue.is_valid(), "'%s' carregou todos os arquivos" % cue_id)
		check_eq(cue.streams.size(), files.size(), "'%s' usa todas as variações" % cue_id)
		check(cue.pitch_min >= 0.9 and cue.pitch_max <= 1.1, "'%s' com variação de tom discreta" % cue_id)
	# Nenhum arquivo da pasta fica de fora (o pacote da arte é usado inteiro).
	for file_name in DirAccess.get_files_at(NEMESIS_SFX_DIR):
		if file_name.ends_with(".wav"):
			check(used_files.has(file_name), "%s é usado por algum cue" % file_name)
	check(AudioManager.get_cue(AudioCueLibrary.weapon_cue_id(NEMESIS, WeaponSoundSet.IMPACT_ENEMY)).positional, "impacto em inimigo é posicional")
	check(not AudioManager.get_cue(AudioCueLibrary.weapon_cue_id(NEMESIS, WeaponSoundSet.FIRE)).positional, "o disparo é do próprio jogador (sem posição)")


func test_resolve_uses_the_weapon_set_and_falls_back_to_generic() -> void:
	var nemesis := _nemesis()
	var zephyr := _zephyr()
	check_eq(AudioManager.resolve_weapon_cue(nemesis, WeaponSoundSet.FIRE), &"nemesis_vortex.fire", "Nêmesis: disparo próprio")
	check_eq(AudioManager.resolve_weapon_cue(nemesis, WeaponSoundSet.IMPACT_SURFACE), &"nemesis_vortex.impact_metal", "Nêmesis: impacto no cenário próprio")
	check_eq(AudioManager.resolve_weapon_cue(zephyr, WeaponSoundSet.FIRE), &"zephyr_pulse.fire", "Zéfiro: disparo próprio")
	check_eq(AudioManager.resolve_weapon_cue(zephyr, WeaponSoundSet.IMPACT_SURFACE), AudioCueLibrary.IMPACT_WORLD, "Zéfiro: impacto genérico")
	check_eq(AudioManager.resolve_weapon_cue(zephyr, WeaponSoundSet.RELOAD_START), &"zephyr_pulse.reload_start", "Zéfiro: recarga própria")
	check_eq(AudioManager.resolve_weapon_cue(zephyr, WeaponSoundSet.FIRE_ENERGY), &"", "Zéfiro: sem camada de energia")
	# Arma nova com pasta incompleta: o que falta cai no genérico, sem travar.
	var partial := nemesis.duplicate() as WeaponDefinition
	partial.id = &"teste_conjunto_parcial"
	partial.sound_set = WeaponSoundSet.new()
	partial.sound_set.folder = "user://pasta_de_sons_inexistente"
	check(partial.validate().size() > 0, "conjunto sem 'fire' é apontado na validação")
	check_eq(AudioManager.resolve_weapon_cue(partial, WeaponSoundSet.FIRE), partial.fire_cue, "sem arquivos: disparo genérico")
	check_eq(AudioManager.resolve_weapon_cue(partial, WeaponSoundSet.DRY_FIRE), AudioCueLibrary.WEAPON_DRY_FIRE, "sem arquivos: clique genérico")


func _count(cue_id: StringName) -> int:
	return AudioManager.get_cue_play_count(cue_id)


func test_each_event_plays_the_right_cue_of_the_weapon() -> void:
	var rig := await _make_rig(_zephyr(), true)
	var weapon := rig["weapon"] as WeaponController
	AudioManager.reset_cue_stats()
	weapon.equip(_nemesis())
	check_eq(_count(&"nemesis_vortex.equip"), 1, "equipar toca 'equip'")
	AudioManager.reset_cue_stats()
	_tap(weapon)
	check_eq(_count(&"nemesis_vortex.fire"), 1, "disparo: 'fire'")
	check_eq(_count(&"nemesis_vortex.fire_energy"), 1, "disparo: camada 'fire_energy' junto")
	check_eq(_count(&"nemesis_vortex.impact_enemy"), 1, "acerto em alvo com vida: 'impact_enemy'")
	check_eq(_count(&"nemesis_vortex.impact_projectile"), 0, "em inimigo a detonação não soma camada")
	check_eq(_count(AudioCueLibrary.HIT_MARKER), 1, "aviso de acerto continua")
	check_eq(_count(AudioCueLibrary.ENEMY_HURT), 0, "o impacto da arma substitui o 'enemy_hurt' genérico")
	check_eq(_count(&"nemesis_vortex.impact_metal"), 0, "sem impacto de cenário")
	check_eq(_count(&"zephyr_pulse.fire"), 0, "nenhum som da Zéfiro")
	check_eq(_count(AudioCueLibrary.IMPACT_ENEMY), 0, "nem o impacto genérico")
	# Tiro na parede: impacto de superfície.
	(rig["target"] as Node).queue_free()
	add_node(make_block(Vector3(0.0, 1.6, -6.0), Vector3(6.0, 4.0, 0.5)))
	await wait_physics_frames(2)
	AudioManager.reset_cue_stats()
	_tap(weapon)
	check_eq(_count(&"nemesis_vortex.impact_metal"), 1, "parede: 'impact_metal'")
	check_eq(_count(&"nemesis_vortex.impact_projectile"), 1, "parede: detonação do projétil")
	check_eq(_count(&"nemesis_vortex.impact_enemy"), 0, "parede: sem impacto de inimigo")
	# Recarga sincronizada: início, encaixe (na fração da definição) e fim.
	AudioManager.reset_cue_stats()
	check(weapon.request_reload(), "recarga")
	check_eq(_count(&"nemesis_vortex.reload_start"), 1, "recarga: 'reload_start' no início")
	_run_seconds(weapon, weapon.definition.reload_seconds * (weapon.definition.reload_insert_fraction - 0.05))
	check_eq(_count(&"nemesis_vortex.reload_mid"), 0, "antes do encaixe ainda não tocou 'reload_mid'")
	_run_seconds(weapon, weapon.definition.reload_seconds * 0.1)
	check_eq(_count(&"nemesis_vortex.reload_mid"), 1, "no encaixe: 'reload_mid'")
	check_eq(_count(&"nemesis_vortex.reload_end"), 0, "ainda sem 'reload_end'")
	_run_seconds(weapon, weapon.definition.reload_seconds * 0.4)
	check_eq(_count(&"nemesis_vortex.reload_end"), 1, "ao terminar: 'reload_end'")
	# Pente vazio: clique próprio.
	weapon.magazine = 0
	weapon.reserve = 0
	AudioManager.reset_cue_stats()
	_tap(weapon)
	check_eq(_count(&"nemesis_vortex.dry_fire"), 1, "gatilho vazio: 'dry_fire'")
	check_eq(_count(&"nemesis_vortex.fire"), 0, "sem som de disparo")


func test_zephyr_personal_sounds_keep_generic_impact_feedback() -> void:
	var rig := await _make_rig(_nemesis(), true)
	var weapon := rig["weapon"] as WeaponController
	weapon.equip(_zephyr())
	AudioManager.reset_cue_stats()
	_tap(weapon)
	check_eq(_count(&"zephyr_pulse.fire"), 1, "Zéfiro: disparo próprio")
	check_eq(_count(AudioCueLibrary.IMPACT_ENEMY), 1, "Zéfiro: impacto genérico em inimigo")
	check_eq(_count(AudioCueLibrary.ENEMY_HURT), 1, "Zéfiro: 'enemy_hurt' como antes")
	check_eq(_count(AudioCueLibrary.HIT_MARKER), 1, "Zéfiro: aviso de acerto")
	check_eq(_count(&"nemesis_vortex.fire"), 0, "nenhum som da Nêmesis")
	check_eq(_count(&"nemesis_vortex.fire_energy"), 0, "nem a camada de energia")
	AudioManager.reset_cue_stats()
	weapon.request_reload()
	_run_seconds(weapon, weapon.definition.reload_seconds + 0.1)
	check_eq(_count(&"zephyr_pulse.reload_start"), 1, "Zéfiro: recarga própria (início)")
	check_eq(_count(&"zephyr_pulse.reload_mid"), 1, "Zéfiro: encaixe do carregador")
	check_eq(_count(&"zephyr_pulse.reload_end"), 1, "Zéfiro: recarga própria (fim)")


## Amostras (mono, -1..1) de um arquivo WAV PCM de 16 bits.
func _decode(path: String) -> PackedFloat32Array:
	var stream := AudioStreamWAV.load_from_file(path)
	var samples := PackedFloat32Array()
	if stream == null or stream.format != AudioStreamWAV.FORMAT_16_BITS:
		return samples
	var data := stream.data
	var step := 4 if stream.stereo else 2
	var count := data.size() / step
	samples.resize(count)
	for index in count:
		samples[index] = float(data.decode_s16(index * step)) / 32768.0
	return samples


## Mistura offline o pior caso real: cadência máxima da arma, todas as camadas
## de cada disparo no mesmo instante, impactos à queima-roupa (sem atenuação 3D),
## barramentos em 100 %, respeitando vozes e intervalo de cada cue. Devolve o pico.
func _worst_case_peak(definition: WeaponDefinition, impact_events: Array[StringName], extra_cues: Array[StringName]) -> float:
	var rate := 48000
	var mix := PackedFloat32Array()
	mix.resize(int(MIX_SECONDS * rate) + rate)
	var layers: Array[StringName] = [
		AudioCueLibrary.weapon_cue_id(definition.id, WeaponSoundSet.FIRE),
		AudioCueLibrary.weapon_cue_id(definition.id, WeaponSoundSet.FIRE_ENERGY),
	]
	for event: StringName in impact_events:
		layers.append(AudioCueLibrary.weapon_cue_id(definition.id, event))
	layers.append_array(extra_cues)
	var decoded := {}
	var rates := {}
	var voices := {}
	var next_variation := {}
	var interval := definition.get_fire_interval()
	var shot_time := 0.0
	while shot_time < MIX_SECONDS:
		for cue_id: StringName in layers:
			var cue := AudioManager.get_cue(cue_id)
			if cue == null:
				continue
			var ends: Array = voices.get(cue_id, [])
			ends = ends.filter(func(end_time: float) -> bool: return end_time > shot_time)
			if ends.size() >= cue.max_voices:
				voices[cue_id] = ends
				continue
			var variation := int(next_variation.get(cue_id, 0)) % cue.streams.size()
			next_variation[cue_id] = variation + 1
			var path := cue.streams[variation].resource_path
			if not decoded.has(path):
				decoded[path] = _decode(path)
				var source := AudioStreamWAV.load_from_file(path)
				rates[path] = source.mix_rate if source != null else rate
				check(not (decoded[path] as PackedFloat32Array).is_empty(), "decodificou %s" % path)
			var samples := decoded[path] as PackedFloat32Array
			var gain := db_to_linear(cue.volume_db)
			var start := int(shot_time * rate)
			# Arquivos de 44,1 kHz são reamostrados (vizinho mais próximo) para 48 kHz.
			var source_rate := float(rates.get(path, rate))
			var length := int(samples.size() * rate / source_rate)
			for index in length:
				if start + index < mix.size():
					mix[start + index] += samples[mini(int(index * source_rate / rate), samples.size() - 1)] * gain
			ends.append(shot_time + float(length) / rate)
			voices[cue_id] = ends
		shot_time += interval
	var peak := 0.0
	for value in mix:
		peak = maxf(peak, absf(value))
	return peak


func test_worst_case_mix_does_not_clip() -> void:
	var definition := _nemesis()
	var wav := AudioStreamWAV.load_from_file(NEMESIS_SFX_DIR + "fire_1.wav")
	check(wav != null and wav.format == AudioStreamWAV.FORMAT_16_BITS, "o arquivo de origem é PCM de 16 bits (decodificável no teste)")
	if wav == null:
		return
	check(not wav.stereo, "mono")
	var world: Array[StringName] = [WeaponSoundSet.IMPACT_PROJECTILE, WeaponSoundSet.IMPACT_SURFACE]
	var world_peak := _worst_case_peak(definition, world, [])
	check(world_peak > 0.2, "a mistura tem som de verdade (%.2f)" % world_peak)
	check(world_peak < MAX_MIX_PEAK, "disparos seguidos na parede sem saturar (pico %.2f dBFS)" % linear_to_db(world_peak))
	# Em inimigo ainda soa o aviso de acerto (genérico, sem posição).
	var enemy: Array[StringName] = [WeaponSoundSet.IMPACT_ENEMY]
	var extra: Array[StringName] = [AudioCueLibrary.HIT_MARKER]
	var enemy_peak := _worst_case_peak(definition, enemy, extra)
	check(enemy_peak < MAX_MIX_PEAK, "disparos seguidos em inimigo sem saturar (pico %.2f dBFS)" % linear_to_db(enemy_peak))
	# Perto da fonte o 3D não pode passar do volume do cue (era +3 dB acima).
	check(AudioManager.play_cue(AudioCueLibrary.weapon_cue_id(definition.id, WeaponSoundSet.IMPACT_SURFACE), Vector3(0.0, 1.0, -0.5)), "impacto 3D toca")
	var capped := false
	for player: AudioStreamPlayer3D in AudioManager._cue_players_3d:
		if player.playing and player.global_position.is_equal_approx(Vector3(0.0, 1.0, -0.5)):
			capped = is_equal_approx(player.max_db, player.volume_db)
	check(capped, "teto 3D = volume do cue")
	print("MIX_PICO parede=%.2f dBFS inimigo=%.2f dBFS" % [linear_to_db(world_peak), linear_to_db(enemy_peak)])


# --- Efeitos visuais e peças animadas ------------------------------------------

func test_effects_use_the_weapon_colors_and_pool() -> void:
	var definition := _nemesis()
	var rig := await _make_rig(definition)
	var weapon := rig["weapon"] as WeaponController
	var flash := weapon.get_model().find_child("MuzzleFlash", true, false) as MeshInstance3D
	check(flash != null and not flash.visible, "clarão escondido em repouso")
	check(flash != null and flash.get_node_or_null("MuzzleJet") is MeshInstance3D, "jato do clarão criado uma vez")
	var flash_material := flash.material_override as ShaderMaterial
	var flash_tint: Color = flash_material.get_shader_parameter(&"tint") if flash_material != null else Color.WHITE
	check(flash_material != null and flash_tint.b > flash_tint.g, "clarão na cor da arma (violeta)")
	check(weapon.get_model().find_children("*", "Light3D", true, false).is_empty(), "nenhuma luz dinâmica por tiro")
	var nodes_before := tree.get_node_count()
	weapon.set_trigger(true)
	weapon.advance(TICK)
	weapon.set_trigger(false)
	check(flash.visible, "o clarão acende no disparo")
	var effects := weapon.get_effects()
	var tracer_found := false
	for child in effects.get_children():
		var mesh := child as MeshInstance3D
		if mesh != null and mesh.visible and mesh.mesh is BoxMesh:
			var tracer_material := mesh.material_override as ShaderMaterial
			if tracer_material != null:
				var tracer_tint: Color = tracer_material.get_shader_parameter(&"tint")
				tracer_found = tracer_found or tracer_tint.is_equal_approx(definition.tracer_color)
	check(tracer_found, "rastro na cor da definição")
	# Tiro na parede: faíscas ciano → violeta.
	(rig["target"] as Node).queue_free()
	add_node(make_block(Vector3(0.0, 1.6, -6.0), Vector3(6.0, 4.0, 0.5)))
	await wait_physics_frames(2)
	nodes_before = tree.get_node_count()
	_run_seconds(weapon, 0.3)
	_tap(weapon)
	var emitters := effects.get_spark_emitters()
	var found_colors := false
	for index in emitters.size():
		if emitters[index].emitting:
			var colors := effects.get_spark_colors(index)
			found_colors = found_colors or (colors[0].is_equal_approx(definition.get_impact_color()) and colors[1].b > colors[1].g)
	check(found_colors, "faíscas do cenário começam ciano e terminam violeta")
	for _i in 6:
		_tap(weapon)
	check_eq(tree.get_node_count(), nodes_before, "disparar não cria nós (pools)")
	await tree.create_timer(0.5).timeout
	check(not flash.visible, "o clarão apaga sozinho")


func test_core_pulses_on_each_shot_and_recovers() -> void:
	var rig := await _make_rig(_nemesis())
	var weapon := rig["weapon"] as WeaponController
	var animator := weapon.get_model_animator()
	var core := weapon.get_model().get_node("Core") as MeshInstance3D
	check(animator.has_core(), "o animador achou o Core")
	check(core.material_override != load(CORE_MATERIAL), "material do núcleo copiado por modelo (o arquivo não pulsa)")
	var rest := animator.get_core_rest_energy()
	check(rest > 0.0, "núcleo emissivo em repouso (%.2f)" % rest)
	check(not animator.is_processing(), "parado antes do disparo")
	_tap(weapon)
	check(animator.get_core_energy() > rest * 2.0, "o disparo acende o núcleo (%.2f > %.2f)" % [animator.get_core_energy(), rest * 2.0])
	check(core.scale.x > 1.1, "e o núcleo cresce (%.2f)" % core.scale.x)
	await wait_physics_frames(4)
	var mid := animator.get_core_energy()
	check(mid < rest * (1.0 + WeaponModelAnimator.CORE_PULSE_GAIN) and mid > rest, "recupera suavemente, não de uma vez (%.2f)" % mid)
	await tree.create_timer(1.0).timeout
	check_near(animator.get_core_energy(), rest, 0.001, "volta exatamente ao brilho de repouso")
	check(core.scale.is_equal_approx(Vector3.ONE), "e ao tamanho de repouso")
	check(not animator.is_processing(), "e dorme")


func test_magazine_leaves_and_returns_during_reload() -> void:
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var animator := weapon.get_model_animator()
	var magazine := weapon.get_model().find_child("Magazine", true, false) as Node3D
	var rest := magazine.transform
	check(animator.has_magazine(), "o animador achou o Magazine")
	weapon.magazine = 3
	check(weapon.request_reload(), "recarga")
	var fraction := weapon.definition.reload_insert_fraction
	await wait_until(func() -> bool: return weapon.get_reload_progress() >= 0.2, 240)
	check(animator.get_magazine_offset().y < -0.03, "o carregador desce (%.3f)" % animator.get_magazine_offset().y)
	await wait_until(func() -> bool: return weapon.get_reload_progress() >= 0.38, 240)
	check(not animator.is_magazine_visible(), "e sai (fica escondido fora da arma)")
	await wait_until(func() -> bool: return weapon.get_reload_progress() >= fraction - 0.08, 240)
	check(animator.is_magazine_visible() and animator.get_magazine_offset().y < -0.005, "o novo volta subindo")
	await wait_until(func() -> bool: return weapon.get_reload_progress() >= fraction + 0.1, 240)
	check(absf(animator.get_magazine_offset().y) < 0.004, "encaixado depois do instante de encaixe (%.4f)" % animator.get_magazine_offset().y)
	await wait_until(func() -> bool: return not weapon.is_reloading(), 240)
	await wait_frames(30)
	check(magazine.transform.is_equal_approx(rest), "volta exatamente ao lugar")
	check(magazine.visible, "visível")
	# A curva encaixa exatamente no instante do som/sinal e não dá saltos
	# enquanto o carregador está visível.
	var last := WeaponModelAnimator.magazine_pose(0.0, fraction)
	var biggest_jump := 0.0
	for step in range(1, 401):
		var pose := WeaponModelAnimator.magazine_pose(step / 400.0, fraction)
		if pose.z > 0.5 and last.z > 0.5:
			biggest_jump = maxf(biggest_jump, absf(pose.x - last.x))
		last = pose
	check(biggest_jump < 0.01, "movimento contínuo (maior salto %.4f m por 1/400 da recarga)" % biggest_jump)
	check_near(WeaponModelAnimator.magazine_pose(fraction, fraction).x, 0.0, 0.0001, "encaixa no instante 'reload_insert_fraction'")


func test_cancelled_reload_restores_the_parts() -> void:
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var animator := weapon.get_model_animator()
	var magazine := weapon.get_model().find_child("Magazine", true, false) as Node3D
	var rest := magazine.transform
	var feedback := player.get_node("ViewmodelFeedback") as ViewmodelFeedback
	weapon.magazine = 3
	weapon.request_reload()
	await wait_until(func() -> bool: return weapon.get_reload_progress() >= 0.4, 240)
	weapon.refill_ammo()
	await wait_frames(40)
	check(magazine.transform.is_equal_approx(rest) and magazine.visible, "cancelar devolve o carregador")
	check(not animator.is_processing(), "o animador dorme")
	check(not feedback.is_processing(), "o viewmodel dorme (não fica preso na pose de recarga)")


# --- Cano, enquadramento e câmera ----------------------------------------------

func test_muzzle_is_aligned_with_the_shot() -> void:
	var rig := await _make_rig(_nemesis())
	var weapon := rig["weapon"] as WeaponController
	var camera := rig["camera"] as Camera3D
	(rig["target"] as Node).queue_free()
	var far_target := _make_target(Vector3(0.0, 1.6, -40.0), Vector3(4.0, 4.0, 1.0))
	await wait_physics_frames(2)
	var shots: Array[Dictionary] = []
	weapon.shot_fired.connect(func(origin: Vector3, end_point: Vector3, did_hit: bool) -> void:
		shots.append({"origin": origin, "end": end_point, "hit": did_hit}))
	_tap(weapon)
	check_eq(shots.size(), 1, "um projétil")
	if shots.is_empty():
		return
	var muzzle := weapon.get_muzzle()
	check((shots[0]["origin"] as Vector3).is_equal_approx(muzzle.global_position), "o tiro sai do Muzzle")
	check(shots[0]["hit"], "acerta o alvo no centro da mira")
	var shot_direction := ((shots[0]["end"] as Vector3) - (shots[0]["origin"] as Vector3)).normalized()
	var muzzle_forward := -muzzle.global_basis.z.normalized()
	var angle := rad_to_deg(muzzle_forward.angle_to(shot_direction))
	check(angle < 1.5, "o cano aponta para onde o tiro vai (%.2f°)" % angle)
	var to_camera := rad_to_deg(muzzle_forward.angle_to(-camera.global_basis.z))
	check(to_camera < 0.5, "cano paralelo à mira da câmera (%.2f°)" % to_camera)
	check(HealthComponent.find_on(far_target).current_health < TARGET_HEALTH, "o dano chega a 40 m")


## Cantos da AABB do modelo (sem o clarão) no espaço da câmera.
func _model_corners_in_camera(model: Node3D, camera: Camera3D) -> PackedVector3Array:
	var corners := PackedVector3Array()
	var to_camera := camera.global_transform.affine_inverse()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or not part.is_visible_in_tree() or part.name == "MuzzleFlash" or part.name == "MuzzleJet":
			continue
		var box := part.mesh.get_aabb()
		for corner_index in 8:
			corners.append(to_camera * (part.global_transform * box.get_endpoint(corner_index)))
	return corners


## AABB dá um limite conservador. Só consulta a geometria real nas peças
## cujos cantos vazios chegam perto do plano da câmera.
func _nearest_rendered_depth(model: Node3D, camera: Camera3D) -> float:
	var nearest := -INF
	var inverse := camera.global_transform.affine_inverse()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or not part.is_visible_in_tree() or part.name in [&"MuzzleFlash", &"MuzzleJet"]:
			continue
		var xf := inverse * part.global_transform
		var bound := part.mesh.get_aabb()
		var limit := -INF
		for j in 8:
			limit = maxf(limit, (xf * bound.get_endpoint(j)).z)
		if limit <= nearest:
			continue
		if limit < -camera.near - 0.05:
			nearest = maxf(nearest, limit)
			continue
		var vertices := part.mesh.get_faces()
		if vertices.is_empty():
			nearest = maxf(nearest, limit)
		for v in vertices:
			nearest = maxf(nearest, (xf * v).z)
	return nearest


## Fração da tela (largura, altura) coberta pela projeção da arma numa câmera
## com o campo de visão do jogo, em 16:9.
func _screen_coverage(corners: PackedVector3Array, fov_degrees: float, aspect: float) -> Vector4:
	var tan_half_v := tan(deg_to_rad(fov_degrees) * 0.5)
	var tan_half_h := tan_half_v * aspect
	var min_x := 1.0
	var max_x := -1.0
	var min_y := 1.0
	var max_y := -1.0
	for corner in corners:
		var depth := -corner.z
		var ndc_x := corner.x / (depth * tan_half_h)
		var ndc_y := corner.y / (depth * tan_half_v)
		min_x = minf(min_x, ndc_x)
		max_x = maxf(max_x, ndc_x)
		min_y = minf(min_y, ndc_y)
		max_y = maxf(max_y, ndc_y)
	return Vector4(min_x, max_x, min_y, max_y)


func test_first_person_framing_stays_in_front_of_the_camera() -> void:
	var player := await _spawn_player()
	await wait_physics_frames(30)
	var weapon := player.get_weapon()
	var camera := player.get_camera_rig().get_camera()
	var model := weapon.get_model()
	var fov := GameSettings.get_float(SettingKeys.CAMERA_FOV)
	var rest := _screen_coverage(_model_corners_in_camera(model, camera), fov, 16.0 / 9.0)
	var width := (minf(rest.y, 1.0) - maxf(rest.x, -1.0)) * 0.5
	var height := (minf(rest.w, 1.0) - maxf(rest.z, -1.0)) * 0.5
	print("ENQUADRAMENTO x=[%.2f, %.2f] y=[%.2f, %.2f] largura=%.2f altura=%.2f" % [rest.x, rest.y, rest.z, rest.w, width, height])
	# O novo repouso deixa o cano subir à esquerda da coronha sem cobrir a mira.
	check(rest.x > 0.03, "silhueta à direita, fora do centro da mira (borda esquerda em %.2f)" % rest.x)
	check(width <= 0.5 and height < 0.63, "arma em destaque sem dominar a visão (%.0f%% × %.0f%%)" % [width * 100.0, height * 100.0])
	check(width > 0.12, "e é bem visível (%.0f%% da largura)" % (width * 100.0))
	# Durante disparo e recarga nada atravessa o plano próximo da câmera.
	var nearest := -1000.0
	weapon.magazine = 5
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(2)
	Input.action_release(InputActions.FIRE)
	for _i in 6:
		await wait_frames(1)
		nearest = maxf(nearest, _nearest_rendered_depth(model, camera))
	weapon.request_reload()
	while weapon.is_reloading():
		await wait_frames(2)
		nearest = maxf(nearest, _nearest_rendered_depth(model, camera))
	check(nearest < -camera.near - 0.05, "a arma fica à frente do plano próximo (ponto mais perto z = %.3f)" % nearest)


func test_tracer_starts_at_the_muzzle_and_ends_at_the_hit() -> void:
	# Regressão: `Basis.scaled` escalava o Z do MUNDO e puxava a ponta de trás
	# do rastro para o meio (o rastro "nascia" ~0,5 m abaixo do cano, visto na
	# captura em 1ª pessoa). Agora a escala é local.
	var effects := ShotEffects.new()
	add_node(effects)
	await wait_frames(1)
	var from := Vector3(0.21, 1.81, 10.9)
	var to := Vector3(-0.22, 0.66, -31.1)
	effects.show_tracer(from, to, Color.RED)
	var found := false
	for child in effects.get_children():
		var tracer := child as MeshInstance3D
		if tracer == null or not tracer.visible or not (tracer.mesh is BoxMesh):
			continue
		found = true
		check((tracer.transform * Vector3(0.0, 0.0, 0.5)).distance_to(from) < 0.01, "a ponta de trás fica no cano")
		check((tracer.transform * Vector3(0.0, 0.0, -0.5)).distance_to(to) < 0.01, "a ponta da frente fica no ponto atingido")
		var thickness := (tracer.transform.basis * Vector3(ShotEffects.TRACER_THICKNESS, 0.0, 0.0)).length()
		check_near(thickness, ShotEffects.TRACER_THICKNESS, 0.001, "a espessura não estica com o comprimento")
	check(found, "um rastro visível")
