class_name MissionScore
extends Node
## Mix contínuo de exploração e combate. A fase vem do encontro real do
## mundo, não de um temporizador de ameaça ou do último disparo do jogador.

const EXPLORE := "res://assets/audio/music/aurora/electric_city_exploration.ogg"
const BATTLE := "res://assets/audio/music/aurora/electric_city_combat.ogg"
const MUSIC_BUS := &"Music"
const FADE_SECONDS := 0.85
const SILENT := 0.0001
const MAX_VOLUME := 0.49
const POLL_INTERVAL := 0.10

enum Band { QUIET = -1, EXPLORATION = 0, COMBAT = 1 }

var _director: Node
var _mission_id: StringName
var _voice: Array[AudioStreamPlayer] = []
var _fade: Tween
var _remaining := 0.0
var _band := Band.QUIET


static func mount(world: Node, director: Node, mission_id: StringName) -> Node:
	var node := MissionScore.new()
	node.name = &"MissionScore"
	node._director = director
	node._mission_id = mission_id
	world.add_child(node)
	return node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for path: String in [EXPLORE, BATTLE]:
		var player := AudioStreamPlayer.new()
		player.name = &"ExplorationMusic" if _voice.is_empty() else &"CombatMusic"
		player.bus = MUSIC_BUS
		player.volume_db = linear_to_db(SILENT)
		if ResourceLoader.exists(path, "AudioStreamOggVorbis"):
			var stream := load(path) as AudioStreamOggVorbis
			# The actual imported loop is already configured; use a local
			# resource as a safeguard against mutations by future scenes.
			if stream != null:
				var loop := stream.duplicate() as AudioStreamOggVorbis
				loop.loop = true
				player.stream = loop
		add_child(player)
		_voice.append(player)


func get_band() -> Band:
	return _band


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining > 0.0:
		return
	_remaining = POLL_INTERVAL
	_play_band(_choose_band())


func _choose_band() -> Band:
	if GameManager.state != GameState.Id.GAMEPLAY or not is_instance_valid(_director):
		return Band.QUIET
	var runner := _director.get("mission_runner") as MissionRunner
	var encounter := _director.get("encounter") as EncounterSpawner
	if runner == null or encounter == null or not runner.is_running() or runner.mission == null \
			or runner.mission.id != _mission_id:
		return Band.EXPLORATION
	var objective := runner.get_current_objective()
	if objective == null or objective.type not in [ObjectiveDefinition.Type.KILL_COUNT,
			ObjectiveDefinition.Type.KILL_BOSS, ObjectiveDefinition.Type.DEFEND]:
		return Band.EXPLORATION
	# Alinhe a subida à primeira sentinela real e não corte o tema no pequeno
	# intervalo entre ondas. A caixa e os terminais seguintes já são exploração.
	return Band.COMBAT if encounter.get_alive_count() > 0 or _band == Band.COMBAT else Band.EXPLORATION


func _play_band(next: Band) -> void:
	if _band == next or _voice.size() != 2:
		return
	if next != Band.QUIET and _voice[int(next)].stream == null:
		next = Band.EXPLORATION if _voice[0].stream != null else Band.QUIET
		if _band == next:
			return
	_band = next
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if _band != Band.QUIET:
		var entering := _voice[int(_band)]
		if not entering.playing:
			entering.volume_db = linear_to_db(SILENT)
			entering.play()
	_fade = create_tween().set_parallel(true)
	for i in _voice.size():
		var player := _voice[i]
		if not player.playing:
			continue
		var end := MAX_VOLUME if i == int(_band) else SILENT
		_fade.tween_method(_apply_gain.bind(player), db_to_linear(player.volume_db), end, FADE_SECONDS)
	_fade.chain().tween_callback(_stop_inactive_voices)


func _apply_gain(gain: float, voice: AudioStreamPlayer) -> void:
	voice.volume_db = linear_to_db(maxf(gain, SILENT))


func _stop_inactive_voices() -> void:
	for i in _voice.size():
		if i != int(_band):
			_voice[i].stop()
