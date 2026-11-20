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
