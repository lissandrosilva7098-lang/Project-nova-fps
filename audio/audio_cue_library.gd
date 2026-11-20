class_name AudioCueLibrary
extends RefCounted
## Catálogo dos efeitos sonoros do jogo.
##
## Todos os arquivos de `res://assets/audio/sfx/` são ORIGINAIS do projeto,
## sintetizados por `tools/generate_audio.py` (ver `ASSET_CREDITS.md`). Para
## trocar um som por outro, mude só o arquivo ou a lista aqui; quem toca usa
## apenas o id do cue.

const WEAPON_PULSE_FIRE := &"weapon_pulse_fire"
const WEAPON_RELOAD_START := &"weapon_reload_start"
const WEAPON_RELOAD_END := &"weapon_reload_end"
const WEAPON_DRY_FIRE := &"weapon_dry_fire"
const IMPACT_WORLD := &"impact_world"
const IMPACT_ENEMY := &"impact_enemy"
const HIT_MARKER := &"hit_marker"
const ENEMY_HURT := &"enemy_hurt"
const ENEMY_KILL := &"enemy_kill"
const PLAYER_HURT := &"player_hurt"

const _DIR := "res://assets/audio/sfx/"


## Monta todos os cues. Devolve { id -> AudioCue }.
static func build() -> Dictionary:
	var cues := {}
	_add(cues, WEAPON_PULSE_FIRE, ["weapon_pulse_fire_1", "weapon_pulse_fire_2", "weapon_pulse_fire_3"], {
		"volume_db": -3.0, "pitch": [0.97, 1.04], "interval": 0.06, "voices": 3})
	_add(cues, WEAPON_RELOAD_START, ["weapon_reload_start"], {
		"volume_db": -2.0, "pitch": [0.99, 1.01], "interval": 0.3, "voices": 1})
	_add(cues, WEAPON_RELOAD_END, ["weapon_reload_end"], {
		"volume_db": 2.0, "pitch": [0.99, 1.01], "interval": 0.3, "voices": 1})
	_add(cues, WEAPON_DRY_FIRE, ["weapon_dry_fire"], {
		"volume_db": 6.0, "pitch": [0.97, 1.03], "interval": 0.15, "voices": 1})
	_add(cues, IMPACT_WORLD, ["impact_world_1", "impact_world_2"], {
		"volume_db": 2.0, "pitch": [0.94, 1.08], "interval": 0.05, "voices": 3,
		"positional": true, "distance": 70.0})
	_add(cues, IMPACT_ENEMY, ["impact_enemy_1", "impact_enemy_2"], {
		"volume_db": 0.0, "pitch": [0.95, 1.06], "interval": 0.05, "voices": 3,
		"positional": true, "distance": 70.0})
	_add(cues, HIT_MARKER, ["hit_marker"], {
		"volume_db": 5.0, "pitch": [1.0, 1.0], "interval": 0.05, "voices": 2})
	_add(cues, ENEMY_HURT, ["enemy_hurt"], {
		"volume_db": -4.0, "pitch": [0.92, 1.1], "interval": 0.12, "voices": 3,
		"positional": true, "distance": 50.0})
	_add(cues, ENEMY_KILL, ["enemy_kill"], {
		"volume_db": -5.0, "pitch": [0.95, 1.05], "interval": 0.1, "voices": 3,
		"positional": true, "distance": 60.0})
	_add(cues, PLAYER_HURT, ["player_hurt"], {
		"volume_db": 0.0, "pitch": [0.97, 1.03], "interval": 0.15, "voices": 2})
	return cues


static func _add(cues: Dictionary, id: StringName, files: Array, options: Dictionary) -> void:
	var streams: Array[AudioStream] = []
	for file_name: String in files:
		streams.append(load(_DIR + file_name + ".wav") as AudioStream)
	var cue := AudioCue.create(id, streams, float(options.get("volume_db", 0.0)))
	var pitch: Array = options.get("pitch", [1.0, 1.0])
	cue.pitch_min = float(pitch[0])
	cue.pitch_max = float(pitch[1])
	cue.min_interval_seconds = float(options.get("interval", 0.0))
	cue.max_voices = int(options.get("voices", 3))
	cue.positional = bool(options.get("positional", false))
	cue.max_distance = float(options.get("distance", 60.0))
	cues[id] = cue
