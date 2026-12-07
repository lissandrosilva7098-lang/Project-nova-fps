class_name AudioCueLibrary
extends RefCounted
## Catálogo dos efeitos sonoros do jogo.
##
## Os efeitos genéricos ficam em `res://assets/audio/sfx/`; os específicos
## também usam amostras de terceiros licenciadas sob CC0 (ver `ASSET_CREDITS.md`).
## Para trocar um som, mude o arquivo ou a lista de amostras.
##
## Sons POR ARMA: uma `WeaponDefinition` com `sound_set` ganha um cue por
## evento encontrado na pasta da arma (`build_weapon_cues`), com id
## `<id_da_arma>.<evento>` (ex.: `nemesis_vortex.fire`). As regras de volume,
## vozes e intervalo de cada evento ficam em `WEAPON_EVENT_RULES` (iguais para
## todas as armas; o conjunto só soma `volume_offset_db`). Evento que a arma não
## tem cai no cue genérico de `generic_weapon_cue`.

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
const AURORA_REACTOR_ENGAGE := &"aurora_reactor_engage"
const AURORA_READOUT_CONFIRM := &"aurora_readout_confirm"

const _DIR := "res://assets/audio/sfx/"

## Regras por evento de arma. Volumes pensados para as camadas de um disparo
## somadas não saturarem o barramento SFX (que não tem limitador), com os
## volumes do jogo em 100 %: o disparo fica em -6,5 dB, a camada de energia
## bem abaixo (-14 dB) e os impactos, posicionais, nunca passam do próprio
## volume (o `AudioManager` limita o `max_db` 3D ao volume do cue).
## `test_fase02_4_weapon` mistura o pior caso com os arquivos reais (cadência
## máxima, todas as camadas juntas, impacto à queima-roupa) e confere o pico.
const WEAPON_EVENT_RULES := {
	&"fire": {"volume_db": -6.5, "pitch": [0.97, 1.03], "interval": 0.05, "voices": 3},
	&"fire_energy": {"volume_db": -14.0, "pitch": [0.98, 1.02], "interval": 0.05, "voices": 2},
	&"impact_projectile": {"volume_db": -11.0, "pitch": [0.95, 1.05], "interval": 0.05, "voices": 2,
		"positional": true, "distance": 70.0},
	&"impact_metal": {"volume_db": -6.0, "pitch": [0.94, 1.06], "interval": 0.05, "voices": 3,
		"positional": true, "distance": 60.0},
	&"impact_enemy": {"volume_db": -8.0, "pitch": [0.95, 1.05], "interval": 0.05, "voices": 3,
		"positional": true, "distance": 70.0},
	&"reload_start": {"volume_db": -6.0, "pitch": [0.99, 1.01], "interval": 0.3, "voices": 1},
	&"reload_mid": {"volume_db": -6.0, "pitch": [0.99, 1.01], "interval": 0.2, "voices": 1},
	&"reload_end": {"volume_db": -6.0, "pitch": [0.99, 1.01], "interval": 0.3, "voices": 1},
	&"equip": {"volume_db": -7.0, "pitch": [1.0, 1.0], "interval": 0.3, "voices": 1},
	&"dry_fire": {"volume_db": -4.0, "pitch": [0.97, 1.03], "interval": 0.15, "voices": 1},
}


# Recorded shots already have real take variation. Keep their pitch intact and
# enough concurrent voices for the recorded tails at each weapon's cadence.
const _RECORDED_FIRE_VOICES := {
	&"lumen": 3, &"relay": 4, &"vesper": 4, &"meridian": 3, &"caldera": 5,
}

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
	_add_paths(cues, AURORA_REACTOR_ENGAGE, PackedStringArray([_DIR + "aurora_devices/reactor_engage.ogg"]), {
		"volume_db": -7.0, "interval": 0.35, "voices": 1, "positional": true, "distance": 24.0})
	_add_paths(cues, AURORA_READOUT_CONFIRM, PackedStringArray([_DIR + "aurora_devices/readout_confirm.ogg"]), {
		"volume_db": -11.0, "interval": 0.35, "voices": 1, "positional": true, "distance": 15.0})
	return cues


## Id do cue de um evento de uma arma (ex.: `nemesis_vortex.fire`).
static func weapon_cue_id(weapon_id: StringName, event: StringName) -> StringName:
	return StringName("%s.%s" % [weapon_id, event])


## Monta os cues de uma arma a partir do seu `sound_set`. Devolve
## { id -> AudioCue } só com os eventos que têm arquivo (vazio sem conjunto).
static func build_weapon_cues(definition: WeaponDefinition) -> Dictionary:
	var cues := {}
	if definition == null or definition.sound_set == null:
		return cues
	var sound_set := definition.sound_set
	for event: StringName in WeaponSoundSet.EVENTS:
		var paths := sound_set.list_files(event)
		if paths.is_empty():
			continue
		var options: Dictionary = (WEAPON_EVENT_RULES.get(event, {}) as Dictionary).duplicate()
		if event == WeaponSoundSet.FIRE and _RECORDED_FIRE_VOICES.has(definition.id):
			options["pitch"] = [1.0, 1.0]
			options["voices"] = _RECORDED_FIRE_VOICES[definition.id]
		options["volume_db"] = float(options.get("volume_db", 0.0)) + sound_set.volume_offset_db
		_add_paths(cues, weapon_cue_id(definition.id, event), paths, options)
	return cues


## Cue genérico usado quando a arma não tem som próprio para o evento
## (`&""` = o evento fica em silêncio, como a camada de energia da Zéfiro).
static func generic_weapon_cue(definition: WeaponDefinition, event: StringName) -> StringName:
	match event:
		WeaponSoundSet.FIRE:
			if definition != null and not definition.fire_cue.is_empty():
				return definition.fire_cue
			return WEAPON_PULSE_FIRE
		WeaponSoundSet.IMPACT_SURFACE:
			return IMPACT_WORLD
		WeaponSoundSet.IMPACT_ENEMY:
			return IMPACT_ENEMY
		WeaponSoundSet.RELOAD_START:
			return WEAPON_RELOAD_START
		WeaponSoundSet.RELOAD_END:
			return WEAPON_RELOAD_END
		WeaponSoundSet.DRY_FIRE:
			return WEAPON_DRY_FIRE
	return &""


static func _add(cues: Dictionary, id: StringName, files: Array, options: Dictionary) -> void:
	var paths := PackedStringArray()
	for file_name: String in files:
		paths.append(_DIR + file_name + ".wav")
	_add_paths(cues, id, paths, options)


static func _add_paths(cues: Dictionary, id: StringName, paths: PackedStringArray, options: Dictionary) -> void:
	var streams: Array[AudioStream] = []
	for path: String in paths:
		streams.append(load(path) as AudioStream)
	var cue := AudioCue.create(id, streams, float(options.get("volume_db", 0.0)))
	var pitch: Array = options.get("pitch", [1.0, 1.0])
	cue.pitch_min = float(pitch[0])
	cue.pitch_max = float(pitch[1])
	cue.min_interval_seconds = float(options.get("interval", 0.0))
	cue.max_voices = int(options.get("voices", 3))
	cue.positional = bool(options.get("positional", false))
	cue.max_distance = float(options.get("distance", 60.0))
	cues[id] = cue
