class_name TitleScreen
extends Control
## Tela de entrada animada (ref. 1): boot -> ESTA TELA -> lobby (Bastião Órion).
##
## Abertura cinematográfica (fade, câmera assentando, estrela acendendo,
## letras, órbita, linha, reflexo), depois "TOQUE PARA COMEÇAR" pulsando
## ("PRESSIONE QUALQUER BOTÃO" com teclado/mouse ou controle). Um toque durante
## a abertura apenas a adianta; com a tela pronta, qualquer toque, clique,
## tecla ou botão do controle leva DIRETO ao lobby com uma transição (zoom +
## fade, e a tela de carregamento do Bastião). O save é preparado pelo
## `GameManager.enter_lobby()` (continuar automático ou primeira inicialização).

## Emitido quando o jogador confirma e a saída para o lobby começa.
signal proceed_requested

const SCENE_ID := &"title_screen"
const PROMPT_TOUCH := "TOQUE PARA COMEÇAR"
const PROMPT_BUTTON := "PRESSIONE QUALQUER BOTÃO"
const CAP_HEIGHT_RATIO := 0.70
const PROMPT_PULSE_SPEED := 2.6
## Duração da abertura (o último passo, o reflexo, termina aqui).
const INTRO_SECONDS := 3.7
const EXIT_SECONDS := 0.8
## Toques/cliques repetidos (ex.: o mesmo clique chegando como mouse e como
## toque) dentro deste intervalo contam uma vez só.
const ACCEPT_DEBOUNCE_MSEC := 180
const SHIP_DEPTH := 0.25
const SHIP_DRIFT := Vector2(22.0, 3.0)
const FAR_SHIP_SECONDS := 30.0
const FAR_SHIP_PAUSE := 6.0
const PARTICLE_RATIO := {&"low": 0.35, &"medium": 0.6, &"high": 1.0, &"ultra": 1.0}

var _is_ready: bool = false
var _is_leaving: bool = false
var _time: float = 0.0
var _pulse_time: float = 0.0
var _intro_tween: Tween = null
var _last_accept_msec: int = -ACCEPT_DEBOUNCE_MSEC

@onready var _backdrop: TitleBackdrop = %Backdrop
@onready var _logo: TitleLogo = %Logo
@onready var _prompt: Label = %Prompt
@onready var _brand: Control = %Brand
@onready var _version_box: Control = %VersionBox
@onready var _version_label: Label = %VersionLabel
@onready var _build_label: Label = %BuildLabel
@onready var _fade: ColorRect = %Fade
@onready var _sun: Sprite2D = %SunGlow
@onready var _ship: Sprite2D = %Ship
@onready var _ship_engine: Sprite2D = %ShipEngine
@onready var _far_ship: Sprite2D = %FarShip
@onready var _snow: GPUParticles2D = %Snow
@onready var _motes: GPUParticles2D = %Motes


func _ready() -> void:
	_version_label.text = get_version_text()
	_build_label.text = get_build_text()
	InputService.scheme_changed.connect(_on_scheme_changed)
	_on_scheme_changed(InputService.current_scheme)
	resized.connect(_layout)
	_apply_particle_quality()
	_layout()
	_show_load_error(str(SceneManager.get_scene_param(SceneManager.LOAD_ERROR_PARAM, "")))
	_start_intro()


## Aviso quando o lobby não carregou e o jogo voltou para esta tela (sem tela
## preta, sem carregamento infinito): ENTRAR tenta de novo.
func _show_load_error(text: String) -> void:
	if text.is_empty():
		return
	var label := Label.new()
	label.name = "LoadError"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override(&"font_color", Color(1.0, 0.62, 0.5))
	label.add_theme_font_size_override(&"font_size", 22)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	label.offset_top = -150.0
	label.offset_bottom = -110.0
	label.offset_left = -600.0
	label.offset_right = 600.0
	add_child(label)


## Texto do aviso de falha de carregamento (vazio sem falha).
func get_load_error_text() -> String:
	var label := get_node_or_null(^"LoadError") as Label
	return label.text if label != null else ""


func _process(delta: float) -> void:
	_time += delta
	_pulse_time += delta
	_update_world()
	if _is_ready and not _is_leaving:
		_prompt.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(_pulse_time * PROMPT_PULSE_SPEED))


func _input(event: InputEvent) -> void:
	if _is_leaving or not is_accept_event(event):
		return
	get_viewport().set_input_as_handled()
	var now := Time.get_ticks_msec()
	if now - _last_accept_msec < ACCEPT_DEBOUNCE_MSEC:
		return
	_last_accept_msec = now
	if _is_ready:
		proceed()
	else:
		skip_intro()


# --- API -------------------------------------------------------------------

## Verdadeiro para toque, clique, tecla ou botão do controle pressionados.
## Eventos emulados (mouse gerado pelo toque e vice-versa) são ignorados para
## o mesmo gesto não contar duas vezes; eixos do controle também (deriva).
static func is_accept_event(event: InputEvent) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	return false


## "v0.1.0" a partir de `application/config/version`.
static func get_version_text() -> String:
	return "v%s" % str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## Build: `application/config/build` quando o CI gravar; senão, o motor e o tipo
## de build (dados reais, nunca um número inventado).
static func get_build_text() -> String:
	var build := str(ProjectSettings.get_setting("application/config/build", ""))
	if build.is_empty():
		var engine: Dictionary = Engine.get_version_info()
		build = "Godot %s.%s %s · %s" % [engine.get("major", 4), engine.get("minor", 0),
			engine.get("status", ""), "debug" if OS.is_debug_build() else "release"]
	return "Build %s" % build


## Segundos de tela (tempo de jogo) desde a entrada.
func get_elapsed() -> float:
	return _time


func is_ready_for_input() -> bool:
	return _is_ready


func is_leaving() -> bool:
	return _is_leaving


func get_prompt_text() -> String:
	return _prompt.text


## Termina a abertura imediatamente (estado final da animação).
func skip_intro() -> void:
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	_finish_intro()


## Sai para o lobby com a transição.
func proceed() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	proceed_requested.emit()
	AudioManager.play_ui(UiToneFactory.CONFIRM)
	_prompt.modulate.a = 1.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_backdrop, "intro_zoom", 0.07, EXIT_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(_logo, "scale", _logo.scale * 1.08, EXIT_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(_logo, "modulate:a", 0.0, EXIT_SECONDS * 0.8)
	tween.tween_property(_prompt, "modulate:a", 0.0, EXIT_SECONDS * 0.4).set_delay(0.12)
	tween.tween_property(_brand, "modulate:a", 0.0, EXIT_SECONDS * 0.5)
	tween.tween_property(_version_box, "modulate:a", 0.0, EXIT_SECONDS * 0.5)
	tween.tween_property(_fade, "color:a", 1.0, EXIT_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
	GameManager.enter_lobby()


# --- Abertura --------------------------------------------------------------

func _start_intro() -> void:
	_fade.color.a = 1.0
	_backdrop.intro_zoom = 0.09
	_logo.letters_reveal = 0.0
	_logo.star_power = 0.0
	_logo.orbit_progress = 0.0
	_logo.line_progress = 0.0
	_logo.shine = -0.4
	_prompt.modulate.a = 0.0
	_brand.modulate.a = 0.0
	_version_box.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	_intro_tween = tween
	tween.tween_property(_fade, "color:a", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_backdrop, "intro_zoom", 0.0, 4.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_logo, "star_power", 1.5, 0.35).set_delay(0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(_logo, "star_power", 1.0, 0.7).set_delay(1.25).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_logo, "letters_reveal", 1.0, 1.3).set_delay(1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_logo, "orbit_progress", 1.0, 1.4).set_delay(1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_logo, "line_progress", 1.0, 0.9).set_delay(2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_logo, "shine", 1.4, 1.1).set_delay(2.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_prompt, "modulate:a", 1.0, 0.5).set_delay(2.9)
	tween.tween_property(_brand, "modulate:a", 1.0, 0.8).set_delay(2.7)
	tween.tween_property(_version_box, "modulate:a", 1.0, 0.8).set_delay(2.7)
	tween.chain().tween_callback(_finish_intro)


func _finish_intro() -> void:
	if _is_ready:
		return
	_is_ready = true
	_fade.color.a = 0.0
	_backdrop.intro_zoom = 0.0
	_logo.letters_reveal = 1.0
	_logo.star_power = 1.0
	_logo.orbit_progress = 1.0
	_logo.line_progress = 1.0
	_logo.shine = 1.4
	_brand.modulate.a = 1.0
	_version_box.modulate.a = 1.0
	_prompt.modulate.a = 1.0
	_pulse_time = PI * 0.5 / PROMPT_PULSE_SPEED


# --- Layout ----------------------------------------------------------------

## Logotipo e texto acompanham a composição (mesmo lugar da referência em
## qualquer proporção); marca e versão ficam ancoradas nos cantos.
func _layout() -> void:
	if not is_node_ready():
		return
	var art_scale := _backdrop.get_cover_scale()
	if not _is_leaving:
		_logo.place(_backdrop.src_to_screen_static(Vector2.ZERO), art_scale)
	var prompt_size := maxi(14, roundi(TitleLayout.PROMPT_CAP_HEIGHT * art_scale / CAP_HEIGHT_RATIO))
	_prompt.add_theme_font_size_override(&"font_size", prompt_size)
	_prompt.reset_size()
	var center := _backdrop.src_to_screen_static(TitleLayout.PROMPT_CENTER)
	_prompt.position = center - _prompt.size * 0.5
	var emitter_box := Vector3(size.x * 0.6, size.y * 0.5, 1.0)
	(_snow.process_material as ParticleProcessMaterial).emission_box_extents = emitter_box
	_snow.position = Vector2(size.x * 0.55, -size.y * 0.1)
	(_motes.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(size.x * 0.5, size.y * 0.2, 1.0)
	_motes.position = Vector2(size.x * 0.5, size.y * 0.85)


func _update_world() -> void:
	var sun_scale := _backdrop.scale_at_depth(0.0)
	_sun.position = _backdrop.src_to_screen(TitleLayout.SUN_CENTER, 0.0)
	_sun.scale = Vector2.ONE * sun_scale * 2.4
	_sun.modulate.a = 0.28 + 0.08 * sin(_time * 0.9) + 0.04 * sin(_time * 2.3)
	# Nave próxima: deriva lenta e balanço sobre as nuvens.
	var drift := Vector2(sin(_time * TAU / 26.0) * SHIP_DRIFT.x, sin(_time * TAU / 7.0) * SHIP_DRIFT.y)
	var ship_center := TitleLayout.SHIP_RECT.get_center() + drift
	var ship_scale := _backdrop.scale_at_depth(SHIP_DEPTH)
	_ship.position = _backdrop.src_to_screen(ship_center, SHIP_DEPTH)
	_ship.scale = Vector2.ONE * ship_scale / 2.0
	_ship.rotation = sin(_time * TAU / 9.0) * 0.008
	_ship_engine.position = _ship.position + Vector2(-60.0, -6.0) * ship_scale
	_ship_engine.scale = Vector2.ONE * ship_scale * (0.22 + 0.04 * sin(_time * 23.0))
	# Nave distante cruzando o céu sobre o horizonte, de tempos em tempos.
	var cycle := fposmod(_time + 4.0, FAR_SHIP_SECONDS + FAR_SHIP_PAUSE)
	var progress := cycle / FAR_SHIP_SECONDS
	_far_ship.visible = progress <= 1.0
	if _far_ship.visible:
		var path_x := lerpf(-120.0, TitleLayout.SOURCE_SIZE.x + 120.0, progress)
		var far_point := Vector2(path_x, 476.0 - progress * 26.0)
		_far_ship.position = _backdrop.src_to_screen(far_point, 0.08)
		_far_ship.scale = Vector2.ONE * _backdrop.scale_at_depth(0.08) * 0.13
		_far_ship.modulate.a = 0.85 * smoothstep(0.0, 0.06, progress) * (1.0 - smoothstep(0.94, 1.0, progress))


func _apply_particle_quality() -> void:
	var preset := StringName(GameSettings.get_string(SettingKeys.GRAPHICS_PRESET))
	var ratio: float = PARTICLE_RATIO.get(preset, 1.0)
	_snow.amount_ratio = ratio
	_motes.amount_ratio = ratio


func _on_scheme_changed(scheme: InputService.Scheme) -> void:
	_prompt.text = PROMPT_TOUCH if scheme == InputService.Scheme.TOUCH else PROMPT_BUTTON
	_layout()
