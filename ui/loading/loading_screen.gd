extends TransitionPresenter
## Short cinematic dissolve for normal scene changes. The source and destination
## remain the focus; only unusually slow jobs get a readable inline status.

const COVER_SECONDS := 0.16
const REVEAL_SECONDS := 0.23
const SLOW_HANDOFF_MSEC := 1250

var _tween: Tween
var _status_tween: Tween
var _started_msec := 0
var _destination := ""
var _progress := -1.0

@onready var _cover: ColorRect = %Cover
@onready var _status: Control = %Status
@onready var _caption: Label = %Caption


func _ready() -> void:
	_cover.hide()
	_cover.modulate.a = 0.0
	_status.hide()
	set_process(false)
	SceneManager.set_transition_presenter(self)


func cover(scene: SceneDefinition) -> void:
	_destination = scene.display_name
	_progress = -1.0
	_started_msec = Time.get_ticks_msec()
	_status.hide()
	_cover.show()
	set_process(scene.is_gameplay_scene())
	await _fade_to(1.0, COVER_SECONDS)


func update_progress(progress: float) -> void:
	_progress = clampf(progress, 0.0, 1.0)
	if _status.visible:
		_update_caption()


func reveal() -> void:
	set_process(false)
	if _status_tween != null and _status_tween.is_valid():
		_status_tween.kill()
	_status.hide()
	if not _cover.visible:
		return
	await _fade_to(0.0, REVEAL_SECONDS)
	_cover.hide()


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() - _started_msec >= SLOW_HANDOFF_MSEC:
		_update_caption()
		_status.modulate.a = 0.0
		_status.show()
		# Avoid flashing a caption if the handoff completes just after the
		# slow threshold, without imposing a new minimum display time.
		_status_tween = create_tween().set_trans(Tween.TRANS_SINE)
		_status_tween.tween_property(_status, ^"modulate:a", 1.0, 0.16)
		set_process(false)


func _update_caption() -> void:
	if _progress >= 0.0 and _progress < 0.995:
		_caption.text = "Preparando %s  ·  %d%%" % [_destination, floori(_progress * 100.0)]
	else:
		_caption.text = "Preparando %s" % _destination


func _fade_to(alpha: float, seconds: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_cover, ^"modulate:a", alpha, seconds)
	await _tween.finished
