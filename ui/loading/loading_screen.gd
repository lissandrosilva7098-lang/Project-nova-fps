extends TransitionPresenter
## Autoload `LoadingScreen` — transição e tela de carregamento.
##
## Implementação concreta de `TransitionPresenter`: cobre a tela com um fade,
## mostra o progresso do carregamento em cenas de gameplay e revela a nova
## cena. Registra-se sozinha no `SceneManager`.

const _FADE_SECONDS := 0.25
## Tempo mínimo com a tela de carregamento visível, para não piscar.
const _MIN_VISIBLE_SECONDS := 0.4
const _MSEC_PER_SECOND := 1000.0

var _tween: Tween = null
var _covered_at_msec: int = 0

@onready var _cover: ColorRect = %Cover
@onready var _content: Control = %Content
@onready var _progress_bar: ProgressBar = %ProgressBar
@onready var _hint_label: Label = %Hint


func _ready() -> void:
	_cover.visible = false
	_cover.modulate.a = 0.0
	SceneManager.set_transition_presenter(self)


func cover(scene: SceneDefinition) -> void:
	_hint_label.text = scene.loading_hint
	_content.visible = scene.is_gameplay_scene()
	_progress_bar.value = 0.0
	_cover.visible = true
	await _fade_to(1.0)
	_covered_at_msec = Time.get_ticks_msec()


func update_progress(progress: float) -> void:
	_progress_bar.value = progress


func reveal() -> void:
	var elapsed := float(Time.get_ticks_msec() - _covered_at_msec) / _MSEC_PER_SECOND
	if _content.visible and elapsed < _MIN_VISIBLE_SECONDS:
		await get_tree().create_timer(_MIN_VISIBLE_SECONDS - elapsed).timeout
	await _fade_to(0.0)
	_cover.visible = false


func _fade_to(alpha: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_cover, "modulate:a", alpha, _FADE_SECONDS)
	await _tween.finished
