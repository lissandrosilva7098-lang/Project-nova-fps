class_name WorldScore
extends MissionScore
## Exploration tracks stay on the Music bus. This mixer is a life-cycle child
## of a specific open world, never a second score layered over mission scenes.

const LUMIAR := "res://assets/audio/music/limiar/limiar_lights.ogg"
const ARGYRE := "res://assets/audio/music/argyre/red_horizon.ogg"
const HELIX_ZONE := Rect2(24.0, 35.0, 55.0, 48.0)
const HELIX_EXIT_MARGIN := 3.0
const CONTACT_RANGE_SQ := 30.0 * 30.0
const ATTACK_RANGE_SQ := 50.0 * 50.0
const RECOVERY_SECONDS := 5.0

enum Profile { HUB, EARTH, MARS }
@export var profile: Profile = Profile.HUB

var _world: WorldRoot
var _city := false
var _contact_left := 0.0
var _pending: Dictionary[String, AudioStreamPlayer] = {}
var _unrequested: Dictionary[String, AudioStreamPlayer] = {}


func _ready() -> void:
	_world = get_parent() as WorldRoot
	super._ready()
	# World generation disables its root during flight. Inherit that state
	# rather than polling and warming playback under the orbital cutscene.
	process_mode = Node.PROCESS_MODE_INHERIT
	EventBus.game_state_changed.connect(_on_game_state_changed)


func _exit_tree() -> void:
	for path: String in _pending:
		_drain_request(get_tree(), path)
	_pending.clear()


static func _drain_request(tree: SceneTree, path: String) -> void:
	# A fast mission launch may leave town before a threaded read completes.
	# Consume our request without keeping the retiring mixer/world alive.
	var status := ResourceLoader.load_threaded_get_status(path)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS and is_instance_valid(tree):
		await tree.process_frame
		status = ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		ResourceLoader.load_threaded_get(path)


func _track_paths() -> PackedStringArray:
	match profile:
		Profile.EARTH:
			return PackedStringArray([EXPLORE, BATTLE, LUMIAR])
		Profile.MARS:
			return PackedStringArray([ARGYRE, BATTLE])
		_:
			return PackedStringArray([LUMIAR])


func _request_stream(path: String, voice: AudioStreamPlayer) -> void:
	_unrequested[path] = voice


func _start_stream_request(path: String, voice: AudioStreamPlayer) -> void:
	if not ResourceLoader.exists(path, "AudioStreamOggVorbis"):
		return
	if ResourceLoader.has_cached(path):
		_assign_stream(ResourceLoader.get_cached_ref(path) as AudioStreamOggVorbis, voice)
		return
	if ResourceLoader.load_threaded_request(path, "AudioStreamOggVorbis") == OK:
		_pending[path] = voice


func _process(delta: float) -> void:
	if GameManager.state != GameState.Id.GAMEPLAY:
		return
	for path: String in _unrequested:
		_start_stream_request(path, _unrequested[path])
	_unrequested.clear()
	_contact_left = maxf(0.0, _contact_left - delta)
	if _remaining <= delta:
		# Poll before the band check, never block waiting for a disk read.
		for path: String in _pending.keys():
			match ResourceLoader.load_threaded_get_status(path):
				ResourceLoader.THREAD_LOAD_LOADED:
					_assign_stream(ResourceLoader.load_threaded_get(path) as AudioStreamOggVorbis, _pending[path])
					_pending.erase(path)
				ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					_pending.erase(path)
	super._process(delta)


func _choose_band() -> Band:
	if not is_instance_valid(_world) or not is_instance_valid(_world.player):
		return Band.QUIET
	# No parallel voices if a designer also mounts a scripted mission score.
	if _world.get_node_or_null(^"MissionScore") is MissionScore:
		return Band.QUIET
	if profile == Profile.HUB:
		return Band.EXPLORATION
	var actor := _world.player
	return _choose_world_band(actor.global_position, not actor.is_cloaked() and _has_hostile_contact(actor))


func _choose_world_band(position: Vector3, engaged: bool) -> Band:
	if engaged:
		_contact_left = RECOVERY_SECONDS
	if _contact_left > 0.0:
		return Band.COMBAT
	if profile == Profile.EARTH:
		var at := Vector2(position.x, position.z)
		_city = (HELIX_ZONE.grow(HELIX_EXIT_MARGIN) if _city else HELIX_ZONE).has_point(at)
		if _city:
			return Band.CITY
	return Band.EXPLORATION


func _has_hostile_contact(actor: Player) -> bool:
	for member: Node in get_tree().get_nodes_in_group(&"radar_hostiles"):
		var enemy := member as Enemy
		if enemy == null or enemy.is_queued_for_deletion() or enemy.target != actor or not _world.is_ancestor_of(enemy):
			continue
		var distance_sq := enemy.global_position.distance_squared_to(actor.global_position)
		if is_combat_contact(enemy.state, distance_sq):
			return true
	return false


static func is_combat_contact(state: Enemy.State, distance_sq: float) -> bool:
	# CHASE already requires AI detection, or a genuine hostile alert/hit.
	# The higher attack range preserves fights against long-range casters.
	return (state == Enemy.State.CHASE and distance_sq <= CONTACT_RANGE_SQ) \
		or (state == Enemy.State.ATTACK and distance_sq <= ATTACK_RANGE_SQ)


func _gain_for_band(band: Band) -> float:
	match band:
		Band.COMBAT: return 0.42
		Band.CITY: return 0.26
		_: return 0.25 if profile == Profile.HUB else 0.30


func _on_game_state_changed(_previous: int, next: int) -> void:
	if next != GameState.Id.CINEMATIC and next != GameState.Id.LOADING:
		return
	# The orbital scene owns its soundtrack; do not allow both to play
	# when the old world stops processing on this same frame.
	if _fade != null and _fade.is_valid():
		_fade.kill()
	for voice in _voice:
		voice.stop()
	_band = Band.QUIET
	_contact_left = 0.0
	_remaining = 0.0
