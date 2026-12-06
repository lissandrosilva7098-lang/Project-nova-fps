class_name HubAmbience
extends Node
## Ambiência sonora do Bastião Órion (tools/generate_hub_audio.py, síntese original):
## um laço 2D discreto (motor/ventilação da estação, sem ondas ou vento) e o zumbido 3D da esfera holográfica.
## Os WAV são laços sem emenda; o laço é ligado aqui (não depende do .import, que não
## é versionado). Barramento SFX (o volume segue as configurações). Continua tocando
## atrás do menu do lobby (process_mode ALWAYS na cena).

@export var ambience: AudioStream = null
@export var sphere_hum: AudioStream = null
@export var sphere_position: Vector3 = Vector3.ZERO
@export var ambience_db: float = -14.0
@export var sphere_db: float = -6.0

var _ambience_player: AudioStreamPlayer = null
var _sphere_player: AudioStreamPlayer3D = null


func _ready() -> void:
	if ambience != null:
		_ambience_player = AudioStreamPlayer.new()
		_ambience_player.name = "AmbiencePlayer"
		_ambience_player.stream = _looped(ambience)
		_ambience_player.volume_db = ambience_db
		_ambience_player.bus = AudioManager.BUS_SFX
		add_child(_ambience_player)
		_ambience_player.play()
	if sphere_hum != null:
		_sphere_player = AudioStreamPlayer3D.new()
		_sphere_player.name = "SphereHum"
		_sphere_player.stream = _looped(sphere_hum)
		_sphere_player.volume_db = sphere_db
		_sphere_player.unit_size = 6.0
		_sphere_player.max_distance = 45.0
		_sphere_player.bus = AudioManager.BUS_SFX
		add_child(_sphere_player)
		_sphere_player.global_position = sphere_position
		_sphere_player.play()


func is_playing() -> bool:
	return _ambience_player != null and _ambience_player.playing


func _looped(stream: AudioStream) -> AudioStream:
	var wav := stream as AudioStreamWAV
	if wav == null:
		return stream
	var copy := wav.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	# Em amostras (vale também para o WAV comprimido na importação).
	copy.loop_end = int(copy.get_length() * copy.mix_rate)
	return copy
