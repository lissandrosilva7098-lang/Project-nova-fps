extends Node
## Autoload `AudioManager` — barramentos, volumes e reprodução básica.
##
## Responsabilidades:
## - garantir os barramentos do projeto (Music, SFX, Voice, UI);
## - aplicar os volumes de `GameSettings` aos barramentos;
## - tocar sons de interface e efeitos não posicionais com um pequeno pool de
##   players (sem criar nós a cada som);
## - tocar música com fade.
##
## Som posicional 3D (tiros, passos, inimigos) entra junto com o combate, em
## fase posterior, reutilizando os mesmos barramentos.

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_VOICE := &"Voice"
const BUS_UI := &"UI"

const _SFX_POOL_SIZE := 8
const _UI_POOL_SIZE := 4
const _CUE_POOL_SIZE := 12
const _CUE_POOL_3D_SIZE := 12
## Tamanho de referência da atenuação 3D dos cues posicionais.
const _UNIT_SIZE_3D := 8.0
const _SILENCE_THRESHOLD := 0.001
const _SILENT_DB := -60.0
const _MIN_FADE_SECONDS := 0.01
const _TAG := "AudioManager"

## barramento (StringName) -> chave de configuração do volume (StringName)
var _volume_keys: Dictionary = {}
## id do som de interface (StringName) -> AudioStream
var _ui_sounds: Dictionary = {}
var _music_player: AudioStreamPlayer = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_players: Array[AudioStreamPlayer] = []
var _next_sfx_index: int = 0
var _next_ui_index: int = 0
var _music_tween: Tween = null
## id do cue (StringName) -> AudioCue
var _cues: Dictionary = {}
var _cue_players: Array[AudioStreamPlayer] = []
var _cue_players_3d: Array[AudioStreamPlayer3D] = []
var _next_cue_index: int = 0
var _next_cue_3d_index: int = 0
## id do cue -> instante (ms) da última execução
var _cue_last_ms: Dictionary = {}
## id do cue -> última variação usada (para não repetir seguida)
var _cue_last_variation: Dictionary = {}
## Quantas vezes cada cue foi realmente tocado (diagnóstico e testes).
var _cue_play_counts: Dictionary = {}
## Player -> id do cue que ele está tocando (para contar vozes).
var _player_cue: Dictionary = {}
## id da arma -> verdadeiro quando os cues do seu conjunto já foram montados.
var _registered_weapons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_volume_keys = {
		BUS_MASTER: SettingKeys.AUDIO_MASTER_VOLUME,
		BUS_MUSIC: SettingKeys.AUDIO_MUSIC_VOLUME,
		BUS_SFX: SettingKeys.AUDIO_SFX_VOLUME,
		BUS_VOICE: SettingKeys.AUDIO_VOICE_VOLUME,
		BUS_UI: SettingKeys.AUDIO_UI_VOLUME,
	}
	_ensure_buses()
	_create_players()
	_ui_sounds = UiToneFactory.create_default_set()
	_cues = AudioCueLibrary.build()
	NovaCombatProfiles.add_to(_cues)
	EventBus.ability_used.connect(_on_ability_audio)
	for definition: GameDefinition in DataRegistry.get_all(WeaponDefinition.CATEGORY):
		register_weapon_sounds(definition as WeaponDefinition)
	GameSettings.setting_changed.connect(_on_setting_changed)
	apply_all_volumes()


# --- Volumes ---------------------------------------------------------------

## Reaplica aos barramentos todos os volumes guardados em `GameSettings`.
func apply_all_volumes() -> void:
	for bus_name: StringName in _volume_keys:
		var setting_key: StringName = _volume_keys[bus_name]
		set_bus_volume_linear(bus_name, GameSettings.get_float(setting_key))


## Define o volume de um barramento em escala linear (0.0 a 1.0).
func set_bus_volume_linear(bus_name: StringName, linear_volume: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		Log.warn(_TAG, "Barramento inexistente: %s" % bus_name)
		return
	var clamped := clampf(linear_volume, 0.0, 1.0)
	AudioServer.set_bus_mute(bus_index, clamped <= _SILENCE_THRESHOLD)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(clamped, _SILENCE_THRESHOLD)))


# --- Reprodução ------------------------------------------------------------

## Toca um som de interface (ids em `UiToneFactory`).
func play_ui(sound_id: StringName) -> void:
	var stream := _ui_sounds.get(sound_id) as AudioStream
	if stream == null:
		Log.warn(_TAG, "Som de interface desconhecido: %s" % sound_id)
		return
	var player := _ui_players[_next_ui_index]
	_next_ui_index = (_next_ui_index + 1) % _ui_players.size()
	player.stream = stream
	player.play()


## Toca um cue do `AudioCueLibrary`. `position` (Vector3) só vale para cues
## posicionais. Devolve verdadeiro se o som foi realmente iniciado; falso se
## o cue não existe, foi limitado pelo intervalo mínimo ou pelas vozes.
func play_cue(cue_id: StringName, position: Variant = null) -> bool:
	var cue := _cues.get(cue_id) as AudioCue
	if cue == null or not cue.is_valid():
		Log.warn(_TAG, "Cue de áudio desconhecido ou inválido: %s" % cue_id)
		return false
	var now_ms := Time.get_ticks_msec()
	var interval_ms := cue.min_interval_seconds * 1000.0
	if _cue_last_ms.has(cue_id) and float(now_ms - int(_cue_last_ms[cue_id])) < interval_ms:
		return false
	if _count_voices(cue_id) >= cue.max_voices:
		return false
	var stream := _pick_variation(cue)
	var pitch := randf_range(cue.pitch_min, cue.pitch_max)
	var started := false
	if cue.positional and position is Vector3:
		started = _play_cue_3d(cue, stream, pitch, position as Vector3)
	else:
		started = _play_cue_2d(cue, stream, pitch)
	if started:
		_cue_last_ms[cue_id] = now_ms
		_cue_play_counts[cue_id] = int(_cue_play_counts.get(cue_id, 0)) + 1
	return started


## Monta (uma vez por id de arma) os cues do conjunto de sons da arma.
## Devolve quantos cues foram acrescentados.
func register_weapon_sounds(definition: WeaponDefinition) -> int:
	if definition == null or _registered_weapons.has(definition.id):
		return 0
	_registered_weapons[definition.id] = true
	var weapon_cues := AudioCueLibrary.build_weapon_cues(definition)
	for cue_id: StringName in weapon_cues:
		_cues[cue_id] = weapon_cues[cue_id]
	return weapon_cues.size()


## Cue que toca o evento da arma: o da própria arma quando ela tem o som,
## senão o genérico (`&""` = silêncio). Só consulta dicionários (barato a
## cada disparo).
func resolve_weapon_cue(definition: WeaponDefinition, event: StringName) -> StringName:
	if definition != null and definition.sound_set != null:
		var own := AudioCueLibrary.weapon_cue_id(definition.id, event)
		if not _registered_weapons.has(definition.id):
			register_weapon_sounds(definition)
		if _cues.has(own):
			return own
	var category_cue := &""
	if definition != null:
		match event:
			WeaponSoundSet.FIRE:
				if definition.fire_cue == AudioCueLibrary.WEAPON_PULSE_FIRE and definition.id in [&"lumen", &"relay", &"vesper", &"meridian", &"caldera"]:
					category_cue = NovaCombatProfiles.fire_profile(definition)
			WeaponSoundSet.FIRE_ENERGY:
				if definition.id == &"caldera":
					category_cue = NovaCombatProfiles.HEAVY_TAIL
			WeaponSoundSet.IMPACT_PROJECTILE:
				if definition.id == &"caldera":
					category_cue = NovaCombatProfiles.BLAST
			WeaponSoundSet.RELOAD_MID:
				category_cue = NovaCombatProfiles.RELOAD_ACTION
			WeaponSoundSet.EQUIP:
				category_cue = NovaCombatProfiles.DRAW
	if _cues.has(category_cue):
		return category_cue
	return AudioCueLibrary.generic_weapon_cue(definition, event)


## Toca o evento da arma (ver `resolve_weapon_cue`). Falso se não tocou.
func play_weapon_cue(definition: WeaponDefinition, event: StringName, position: Variant = null) -> bool:
	var cue_id := resolve_weapon_cue(definition, event)
	if cue_id.is_empty():
		return false
	return play_cue(cue_id, position)


func has_cue(cue_id: StringName) -> bool:
	return _cues.has(cue_id)


func get_cue(cue_id: StringName) -> AudioCue:
	return _cues.get(cue_id) as AudioCue


func get_cue_ids() -> Array:
	return _cues.keys()


## Quantas vezes o cue foi tocado desde o início (ou desde `reset_cue_stats`).
func get_cue_play_count(cue_id: StringName) -> int:
	return int(_cue_play_counts.get(cue_id, 0))


func reset_cue_stats() -> void:
	_cue_play_counts.clear()
	_cue_last_ms.clear()
	_cue_last_variation.clear()


## Vozes de cues tocando agora (todos os cues).
func get_active_cue_voices() -> int:
	var total := 0
	for player: Node in _player_cue:
		if is_instance_valid(player) and _is_player_busy(player):
			total += 1
	return total


## Toca um efeito não posicional no barramento SFX.
func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if stream == null:
		return
	var player := _sfx_players[_next_sfx_index]
	_next_sfx_index = (_next_sfx_index + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


## Troca a música atual, com fade de entrada.
func play_music(stream: AudioStream, fade_seconds: float = 1.0) -> void:
	if stream == null:
		return
	if _music_player.stream == stream and _music_player.playing:
		return
	_stop_music_tween()
	_music_player.stream = stream
	_music_player.volume_db = _SILENT_DB
	_music_player.play()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", 0.0, maxf(fade_seconds, _MIN_FADE_SECONDS))


## Encerra a música atual, com fade de saída.
func stop_music(fade_seconds: float = 1.0) -> void:
	if not _music_player.playing:
		return
	_stop_music_tween()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", _SILENT_DB, maxf(fade_seconds, _MIN_FADE_SECONDS))
	_music_tween.tween_callback(_music_player.stop)


func is_music_playing() -> bool:
	return _music_player.playing


# --- Interno ---------------------------------------------------------------

## O layout em `res://audio/default_bus_layout.tres` já define os barramentos.
## Se algum estiver ausente (layout alterado ou não carregado), ele é criado
## aqui para que o jogo nunca toque som em um barramento inexistente.
func _ensure_buses() -> void:
	for bus_name: StringName in [BUS_MUSIC, BUS_SFX, BUS_VOICE, BUS_UI]:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var bus_index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_index, bus_name)
		AudioServer.set_bus_send(bus_index, BUS_MASTER)
		Log.warn(_TAG, "Barramento '%s' ausente no layout; criado em tempo de execução." % bus_name)


func _create_players() -> void:
	_music_player = _create_player("MusicPlayer", BUS_MUSIC)
	for index in _CUE_POOL_SIZE:
		var cue_player := _create_player("CuePlayer%d" % index, BUS_SFX)
		_cue_players.append(cue_player)
	for index in _CUE_POOL_3D_SIZE:
		var player_3d := AudioStreamPlayer3D.new()
		player_3d.name = "CuePlayer3D%d" % index
		player_3d.bus = BUS_SFX
		player_3d.unit_size = _UNIT_SIZE_3D
		player_3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(player_3d)
		_cue_players_3d.append(player_3d)
	for index in _SFX_POOL_SIZE:
		_sfx_players.append(_create_player("SfxPlayer%d" % index, BUS_SFX))
	for index in _UI_POOL_SIZE:
		_ui_players.append(_create_player("UiPlayer%d" % index, BUS_UI))


func _create_player(player_name: String, bus_name: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus_name
	add_child(player)
	return player


func _is_player_busy(player: Node) -> bool:
	if player is AudioStreamPlayer:
		return (player as AudioStreamPlayer).playing
	if player is AudioStreamPlayer3D:
		return (player as AudioStreamPlayer3D).playing
	return false


func _count_voices(cue_id: StringName) -> int:
	var count := 0
	for player: Node in _player_cue:
		if _player_cue[player] == cue_id and is_instance_valid(player) and _is_player_busy(player):
			count += 1
	return count


func _pick_variation(cue: AudioCue) -> AudioStream:
	if cue.streams.size() == 1:
		return cue.streams[0]
	var last := int(_cue_last_variation.get(cue.id, -1))
	var index := randi() % cue.streams.size()
	if index == last:
		index = (index + 1) % cue.streams.size()
	_cue_last_variation[cue.id] = index
	return cue.streams[index]


func _play_cue_2d(cue: AudioCue, stream: AudioStream, pitch: float) -> bool:
	var player := _find_free_player(_cue_players, _next_cue_index) as AudioStreamPlayer
	_next_cue_index = (_cue_players.find(player) + 1) % _cue_players.size()
	player.stream = stream
	player.volume_db = cue.volume_db
	player.pitch_scale = pitch
	player.play()
	_player_cue[player] = cue.id
	return true


func _play_cue_3d(cue: AudioCue, stream: AudioStream, pitch: float, position: Vector3) -> bool:
	var player := _find_free_player(_cue_players_3d, _next_cue_3d_index) as AudioStreamPlayer3D
	_next_cue_3d_index = (_cue_players_3d.find(player) + 1) % _cue_players_3d.size()
	player.stream = stream
	player.volume_db = cue.volume_db
	player.pitch_scale = pitch
	player.max_distance = cue.max_distance
	# Perto da fonte (menos de `unit_size`) a atenuação inversa AUMENTARIA o
	# volume (até o `max_db` padrão de +3 dB); o teto no volume do cue mantém a
	# mistura previsível e sem saturar com várias vozes.
	player.max_db = cue.volume_db
	player.global_position = position
	player.play()
	_player_cue[player] = cue.id
	return true


## Primeiro player livre a partir de `start`; se todos estiverem tocando,
## reaproveita o que está em `start` (o mais antigo no revezamento).
func _find_free_player(pool: Array, start: int) -> Node:
	for offset in pool.size():
		var candidate := pool[(start + offset) % pool.size()] as Node
		if not _is_player_busy(candidate):
			return candidate
	return pool[start % pool.size()] as Node


func _stop_music_tween() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = null


func _on_setting_changed(key: StringName, value: Variant) -> void:
	for bus_name: StringName in _volume_keys:
		var setting_key: StringName = _volume_keys[bus_name]
		if setting_key == key and (value is float or value is int):
			set_bus_volume_linear(bus_name, float(value))
			return


func _on_ability_audio(_ability_id: StringName, _slot: int) -> void:
	if has_cue(NovaCombatProfiles.ABILITY):
		play_cue(NovaCombatProfiles.ABILITY)
