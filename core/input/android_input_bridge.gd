class_name AndroidInputBridge
extends RefCounted
## Ponte com a VIEW do Godot no Android (Fase 02.4), sem plugin nem build Gradle:
## usa o plugin embutido `AndroidRuntime` e o `JavaClassWrapper` do Godot 4.7.
##
## Por que existe (código do Godot 4.7 e do Android, ver `docs/ENTRADA.md`):
## - `DisplayServerAndroid::mouse_get_mode` devolve só o modo PEDIDO
##   (`display_server_android.cpp`, `_mouse_update_mode` grava `mouse_mode` logo
##   depois de chamar `requestPointerCapture`), nunca se o Android concedeu. O
##   "capturado" do motor não prova nada;
## - o Android só concede a captura à janela com foco no monitor com foco e a
##   SOLTA sozinho quando o foco muda (`InputDispatcher::requestPointerCapture` e
##   `disablePointerCaptureForcedLocked`). Ninguém pede de novo: o motor ignora
##   um `mouse_set_mode` igual ao anterior;
## - sem captura, o motor calcula o movimento relativo pela diferença de posições
##   absolutas (`android_input_handler.cpp`, HOVER_MOVE), que param na borda da tela.
##
## Esta ponte lê o estado REAL (`View.hasPointerCapture()`, `hasWindowFocus()`,
## `isFocused()`), pede foco + captura na thread de interface do Android
## (`Activity.runOnUiThread`), aplica o ícone nulo do sistema (`PointerIcon.TYPE_NULL`)
## e, opcionalmente ("escuta bruta", experimental), instala ouvintes na view para
## ler o eixo `AXIS_RELATIVE_X/Y` do mouse (que NÃO para na borda) e as teclas de
## controle exatamente como o Android as entrega (código, fonte, dispositivo),
## inclusive as que o motor descarta.
##
## Fora do Android `is_available()` é falso e nada é chamado. Os testes trocam a
## ponte por uma subclasse que sobrescreve os métodos `_native_*` (simulação: prova
## a lógica, não o aparelho).

## `android.view.PointerIcon`.
const POINTER_TYPE_NULL := 0
const POINTER_TYPE_ARROW := 1000
## `android.view.MotionEvent`.
const AXIS_X := 0
const AXIS_Y := 1
const AXIS_Z := 11
const AXIS_RZ := 14
const AXIS_HAT_X := 15
const AXIS_HAT_Y := 16
const AXIS_LTRIGGER := 17
const AXIS_RTRIGGER := 18
const AXIS_GAS := 22
const AXIS_BRAKE := 23
const AXIS_RELATIVE_X := 27
const AXIS_RELATIVE_Y := 28
const MOTION_ACTION_MOVE := 2
const MOTION_ACTION_HOVER_MOVE := 7
const MOTION_ACTION_HOVER_ENTER := 9
const MOTION_ACTION_HOVER_EXIT := 10
const SOURCE_MOUSE_RELATIVE := 0x00020004
const SOURCE_TOUCHPAD := 0x00100008
const TOOL_TYPE_FINGER := 1
const TOOL_TYPE_MOUSE := 3
const MAX_ABSOLUTE_POINTER_STEP := 600.0
const POINTER_DEDUP_MSEC := 30
## `android.view.KeyEvent`.
const KEY_ACTION_DOWN := 0
const KEY_ACTION_UP := 1

## Depois de uma falha ao achar a view, espera antes de tentar de novo.
const LOOKUP_RETRY_MSEC := 5000
## "Relativo bruto" conta como ativo se chegou algum valor há pouco tempo.
const RAW_RELATIVE_ACTIVE_MSEC := 1500
const MAX_RAW_KEYS := 64
const MAX_RAW_LOG := 24
const JOYSTICK_LOG_MSEC := 120
## Eixos do controle registrados no diagnóstico bruto (gatilhos e HAT incluídos).
const LOGGED_JOYSTICK_AXES: Array[int] = [
	AXIS_X, AXIS_Y, AXIS_Z, AXIS_RZ, AXIS_LTRIGGER, AXIS_RTRIGGER, AXIS_GAS, AXIS_BRAKE, AXIS_HAT_X, AXIS_HAT_Y,
]
const _TAG := "AndroidInputBridge"

var _lookup_done: bool = false
var _lookup_msec: int = -LOOKUP_RETRY_MSEC
var _lookup_error: String = ""
var _runtime: Object = null
var _activity: Object = null
var _view: Object = null
var _view_class: String = ""

# --- Estado lido na thread principal ---
var _has_capture: bool = false
var _window_focus: bool = false
var _view_focused: bool = false
var _refreshes: int = 0
var _capture_changes: int = 0
var _capture_losses: int = 0
var _last_change_msec: int = -1
var _capture_requests: int = 0
var _pointer_hidden: bool = false
var _pointer_icon_sets: int = 0
var _ui_runs: int = 0

# --- Escuta bruta (ouvintes chamados na thread de interface do Android) ---
var _listeners_enabled: bool = false
var _motion_listener: Object = null
var _hover_listener: Object
var _captured_motion_listener: Object
var _key_listener: Object = null
var _mutex: Mutex = Mutex.new()
var _raw_relative: Vector2 = Vector2.ZERO
var _raw_relative_captured := false
var _raw_relative_events: int = 0
var _raw_relative_last_msec: int = -100000
var _raw_motion_calls: int = 0
var _hover_calls := 0
var _absolute_pointer_events := 0
var _absolute_pointer_device := -1
var _absolute_pointer_valid := false
var _absolute_pointer_position := Vector2.ZERO
var _last_pointer_route := "-"
var _raw_keys: Array = []
var _raw_key_total: int = 0
var _raw_log: Array[String] = []
var _joystick_log_msec: int = -100000
# Parâmetros entregues às funções que rodam na thread de interface.
var _pending_pointer_type: int = POINTER_TYPE_ARROW
var _pending_listeners: bool = false


# --- Disponibilidade ------------------------------------------------------------

## Verdadeiro se a view do Godot foi encontrada (só no Android).
func is_available() -> bool:
	return _native_available()


func get_lookup_error() -> String:
	return _lookup_error


# --- Estado real da captura -------------------------------------------------------

## Relê o estado da view (barato: três chamadas JNI). Detecta perdas de captura,
## já que o Android não avisa o GDScript de `onPointerCaptureChange(false)`.
func refresh() -> void:
	if not is_available():
		return
	_refreshes += 1
	var had_capture := _has_capture
	_has_capture = _native_has_capture()
	_window_focus = _native_window_focus()
	_view_focused = _native_view_focused()
	if had_capture != _has_capture:
		_reset_absolute_pointer()
		_capture_changes += 1
		_last_change_msec = Time.get_ticks_msec()
		if had_capture and not _has_capture:
			_capture_losses += 1


func has_pointer_capture() -> bool:
	return _has_capture


func view_has_window_focus() -> bool:
	return _window_focus


func view_is_focused() -> bool:
	return _view_focused


## Escolha inicial só numa janela externa focada com uma fonte de ponteiro.
## Uma tela de toque normal não elege mouse ao abrir a partida.
func external_pointer_window_ready() -> bool:
	return is_available() and _window_focus and _native_external_pointer_window()


func _native_external_pointer_window() -> bool:
	var display := _as_object(_view.call("getDisplay")) if _view != null else null
	var id: Variant = display.call("getDisplayId") if display != null else null
	return id is int and int(id) > 0 and AndroidInputDevices.has_mouse_pointer()


func get_capture_losses() -> int:
	return _capture_losses


func get_capture_requests() -> int:
	return _capture_requests


## Pede foco para a view do jogo e a captura do ponteiro, na thread de interface.
## Não solta a captura antes (não derruba botões do mouse pressionados).
func request_capture() -> void:
	if not is_available():
		return
	_capture_requests += 1
	_native_request_capture()
	if _pointer_hidden:
		_native_set_pointer_icon(POINTER_TYPE_NULL)
		_pointer_icon_sets += 1


## Ícone nulo do sistema no gameplay (o cursor some mesmo sem captura); seta normal nos menus.
func set_pointer_hidden(hidden: bool) -> void:
	if not is_available() or hidden == _pointer_hidden:
		return
	_pointer_hidden = hidden
	_native_set_pointer_icon(POINTER_TYPE_NULL if hidden else POINTER_TYPE_ARROW)
	_pointer_icon_sets += 1


func is_pointer_hidden() -> bool:
	return _pointer_hidden


# --- Escuta bruta -------------------------------------------------------------------

## Liga/desliga os ouvintes na view (experimental: só o aparelho confirma).
func set_raw_listeners_enabled(enabled: bool) -> bool:
	if enabled == _listeners_enabled:
		return true
	if enabled and not is_available():
		return false
	if not _native_set_listeners(enabled):
		return false
	_listeners_enabled = enabled
	if not enabled:
		_mutex.lock()
		_raw_relative = Vector2.ZERO
		_raw_relative_last_msec = -100000
		_absolute_pointer_valid = false
		_raw_keys.clear()
		_mutex.unlock()
	return true


func are_raw_listeners_enabled() -> bool:
	return _listeners_enabled


## Movimento relativo bruto do mouse (AXIS_RELATIVE_X/Y, pixels) desde a última leitura.
func consume_raw_relative(captured: bool = false) -> Vector2:
	_mutex.lock()
	var result := _raw_relative if _raw_relative_captured == captured else Vector2.ZERO
	_raw_relative = Vector2.ZERO
	_mutex.unlock()
	return result


## Amostra efetivamente aguardando processamento, não só um timestamp.
func peek_raw_relative(captured: bool = false) -> Vector2:
	_mutex.lock()
	var result := _raw_relative if _raw_relative_captured == captured else Vector2.ZERO
	_mutex.unlock()
	return result


func clear_pointer_motion() -> void:
	_mutex.lock()
	_raw_relative = Vector2.ZERO
	_raw_relative_last_msec = -100000
	_absolute_pointer_valid = false
	_mutex.unlock()


## Verdadeiro se o Android está entregando o relativo bruto do mouse agora.
func is_raw_relative_active(captured: bool = false, maximum_age_msec: int = RAW_RELATIVE_ACTIVE_MSEC) -> bool:
	if not _listeners_enabled:
		return false
	_mutex.lock()
	var last := _raw_relative_last_msec
	var matches_mode := _raw_relative_captured == captured
	_mutex.unlock()
	return matches_mode and Time.get_ticks_msec() - last <= maximum_age_msec


## Teclas recebidas pela view desde a última leitura: `[código, fonte, dispositivo, ação, repetição]`.
func drain_raw_keys() -> Array:
	_mutex.lock()
	var result := _raw_keys.duplicate()
	_raw_keys.clear()
	_mutex.unlock()
	return result


## Últimas linhas do registro bruto do Android (mais nova primeiro).
func get_raw_log() -> Array[String]:
	_mutex.lock()
	var result := _raw_log.duplicate()
	_mutex.unlock()
	return result


## Entrada dos ouvintes (também usada pelos testes). Thread-safe.
func push_raw_relative(delta: Vector2, captured: bool = false, route: String = "relativo") -> void:
	# Hover estacionário não substitui um deslocamento válido do motor.
	if delta.is_zero_approx() or not delta.is_finite():
		return
	_mutex.lock()
	if _raw_relative_captured != captured:
		_raw_relative = Vector2.ZERO
		_raw_relative_captured = captured
	_raw_relative += delta
	_raw_relative_events += 1
	_last_pointer_route = route
	_raw_relative_last_msec = Time.get_ticks_msec()
	_mutex.unlock()


## Entrada dos ouvintes (também usada pelos testes). Thread-safe.
func push_raw_key(key_code: int, source: int, device_id: int, action: int, repeat: int) -> void:
	_mutex.lock()
	_raw_key_total += 1
	if _raw_keys.size() < MAX_RAW_KEYS:
		_raw_keys.append([key_code, source, device_id, action, repeat])
	_append_log_locked("Android tecla %d (%s) fonte=%s disp=%d %s" % [
		key_code, android_key_name(key_code), AndroidInputDevices.describe_sources(source), device_id,
		"DESCE" if action == KEY_ACTION_DOWN else "sobe"])
	_mutex.unlock()


func push_raw_log(text: String) -> void:
	_mutex.lock()
	_append_log_locked(text)
	_mutex.unlock()


func _append_log_locked(text: String) -> void:
	_raw_log.push_front("%6.1fs %s" % [Time.get_ticks_msec() / 1000.0, text])
	if _raw_log.size() > MAX_RAW_LOG:
		_raw_log.resize(MAX_RAW_LOG)


## Estado para o diagnóstico (F9).
func get_info() -> Dictionary:
	_mutex.lock()
	var raw_events := _raw_relative_events
	var raw_keys := _raw_key_total
	var motion_calls := _raw_motion_calls
	var hover_calls := _hover_calls
	var absolute_events := _absolute_pointer_events
	var pointer_route := _last_pointer_route
	_mutex.unlock()
	return {
		"available": is_available(),
		"view_class": _view_class,
		"lookup_error": _lookup_error,
		"has_capture": _has_capture,
		"window_focus": _window_focus,
		"view_focused": _view_focused,
		"refreshes": _refreshes,
		"capture_changes": _capture_changes,
		"capture_losses": _capture_losses,
		"last_change_msec": _last_change_msec,
		"capture_requests": _capture_requests,
		"pointer_hidden": _pointer_hidden,
		"pointer_icon_sets": _pointer_icon_sets,
		"ui_runs": _ui_runs,
		"listeners": _listeners_enabled,
		"raw_relative_events": raw_events,
		"raw_relative_active": is_raw_relative_active(_has_capture),
		"raw_keys": raw_keys,
		"raw_motion_calls": motion_calls,
		"hover_calls": hover_calls,
		"absolute_pointer_events": absolute_events,
		"pointer_route": pointer_route,
	}


## Nome curto de um `KeyEvent.KEYCODE_*` relevante para controles.
static func android_key_name(key_code: int) -> String:
	match key_code:
		4: return "BACK"
		19: return "DPAD_UP"
		20: return "DPAD_DOWN"
		21: return "DPAD_LEFT"
		22: return "DPAD_RIGHT"
		23: return "DPAD_CENTER"
		66: return "ENTER"
		82: return "MENU"
		96: return "BUTTON_A"
		97: return "BUTTON_B"
		98: return "BUTTON_C"
		99: return "BUTTON_X"
		100: return "BUTTON_Y"
		101: return "BUTTON_Z"
		102: return "BUTTON_L1"
		103: return "BUTTON_R1"
		104: return "BUTTON_L2"
		105: return "BUTTON_R2"
		106: return "BUTTON_THUMBL"
		107: return "BUTTON_THUMBR"
		108: return "BUTTON_START"
		109: return "BUTTON_SELECT"
		110: return "BUTTON_MODE"
	if key_code >= 188 and key_code <= 203:
		return "BUTTON_%d" % (key_code - 187)
	return "?"


# --- Implementação real (Android) -------------------------------------------------
# Os métodos `_native_*` são o único ponto que toca no Java; os testes os sobrescrevem.

func _native_available() -> bool:
	return _ensure_view() != null


func _native_has_capture() -> bool:
	return _call_bool(_view, "hasPointerCapture")


func _native_window_focus() -> bool:
	return _call_bool(_view, "hasWindowFocus")


func _native_view_focused() -> bool:
	return _call_bool(_view, "isFocused")


func _native_request_capture() -> void:
	if not _run_on_ui_thread(_ui_request_capture):
		# Sem a thread de interface: o pedido de captura em si não exige a thread de
		# interface (ViewRootImpl faz uma chamada de binder); o foco exige, então fica de fora.
		_view.call("requestPointerCapture")


func _native_set_pointer_icon(pointer_type: int) -> void:
	_pending_pointer_type = pointer_type
	_run_on_ui_thread(_ui_set_pointer_icon)


func _native_set_listeners(enabled: bool) -> bool:
	if _view == null:
		return false
	if enabled and _motion_listener == null and _hover_listener == null \
			and _captured_motion_listener == null and _key_listener == null:
		# Pré-carrega as classes na thread principal: o cache do JavaClassWrapper não é
		# protegido contra acesso simultâneo pela thread de interface.
		JavaClassWrapper.wrap("android.view.MotionEvent")
		JavaClassWrapper.wrap("android.view.KeyEvent")
		JavaClassWrapper.wrap("android.view.InputDevice")
		_motion_listener = JavaClassWrapper.create_sam_callback("android.view.View$OnGenericMotionListener", _on_generic_motion)
		_hover_listener = JavaClassWrapper.create_sam_callback("android.view.View$OnHoverListener", _on_hover_motion)
		_captured_motion_listener = JavaClassWrapper.create_sam_callback("android.view.View$OnCapturedPointerListener", _on_captured_motion)
		_key_listener = JavaClassWrapper.create_sam_callback("android.view.View$OnKeyListener", _on_key)
		if _motion_listener == null and _hover_listener == null \
				and _captured_motion_listener == null and _key_listener == null:
			Log.warn(_TAG, "Não foi possível criar os ouvintes Java (create_sam_callback).")
			return false
	_pending_listeners = enabled
	return _run_on_ui_thread(_ui_set_listeners)



func _ensure_view() -> Object:
	if _view != null:
		return _view
	if OS.get_name() != "Android":
		_lookup_error = "não é Android"
		return null
	var now := Time.get_ticks_msec()
	if _lookup_done and now - _lookup_msec < LOOKUP_RETRY_MSEC:
		return null
	_lookup_done = true
	_lookup_msec = now
	if not Engine.has_singleton("AndroidRuntime"):
		_lookup_error = "plugin AndroidRuntime ausente"
		return null
	_runtime = Engine.get_singleton("AndroidRuntime")
	_activity = _as_object(_runtime.call("getActivity"))
	if _activity == null:
		_lookup_error = "AndroidRuntime.getActivity() vazio"
		return null
	# GodotActivity.getGodot() → Godot.getRenderView() → GodotRenderView.getView().
	var godot := _as_object(_activity.call("getGodot"))
	var render_view := _as_object(godot.call("getRenderView")) if godot != null else null
	var view := _as_object(render_view.call("getView")) if render_view != null else null
	if view == null:
		_lookup_error = "view do Godot não encontrada (getGodot/getRenderView)"
		return null
	_view = view
	var java_class := _as_object(_view.call("get_java_class"))
	_view_class = str(java_class.call("get_java_class_name")) if java_class != null else "?"
	_lookup_error = ""
	Log.info(_TAG, "View do Godot encontrada: %s" % _view_class)
	return _view


## Roda na thread de interface do Android (documentação do Godot: AndroidRuntime +
## `createRunnableFromGodotCallable`). O callable só faz chamadas Java.
func _run_on_ui_thread(callable: Callable) -> bool:
	if _activity == null or _runtime == null:
		return false
	var runnable := _as_object(_runtime.call("createRunnableFromGodotCallable", callable))
	if runnable == null:
		return false
	_activity.call("runOnUiThread", runnable)
	return true


## (thread de interface) Foco na view do jogo e pedido de captura. A captura só é
## concedida à janela com foco; os eventos capturados vão para a VIEW com foco.
func _ui_request_capture() -> void:
	_ui_runs += 1
	if _view == null:
		return
	if not _call_bool(_view, "hasWindowFocus"):
		return
	if not _call_bool(_view, "isFocused"):
		_view.call("requestFocus")
		if not _call_bool(_view, "isFocused"):
			_view.call("requestFocusFromTouch")
	_view.call("requestPointerCapture")


## (thread de interface) `GodotRenderView.setPointerIcon(int)`: sem ícone próprio
## para o tipo, usa `PointerIcon.getSystemIcon(contexto, tipo)` — TYPE_NULL esconde.
func _ui_set_pointer_icon() -> void:
	_ui_runs += 1
	if _view == null:
		return
	_view.call("setPointerIcon", _pending_pointer_type)
	if _pending_pointer_type == POINTER_TYPE_ARROW and _call_bool(_view, "hasPointerCapture"):
		_view.call("releasePointerCapture")


func _ui_set_listeners() -> void:
	_ui_runs += 1
	if _view == null:
		return
	if _pending_listeners:
		if _motion_listener != null:
			_view.call("setOnGenericMotionListener", _motion_listener)
		if _hover_listener != null:
			_view.call("setOnHoverListener", _hover_listener)
		if _captured_motion_listener != null:
			_view.call("setOnCapturedPointerListener", _captured_motion_listener)
		if _key_listener != null:
			_view.call("setOnKeyListener", _key_listener)
	else:
		if _motion_listener != null:
			_view.call("setOnGenericMotionListener", null)
		if _hover_listener != null:
			_view.call("setOnHoverListener", null)
		if _captured_motion_listener != null:
			_view.call("setOnCapturedPointerListener", null)
		if _key_listener != null:
			_view.call("setOnKeyListener", null)


## (thread de interface) `View.OnGenericMotionListener.onGenericMotion`. Chamado
## ANTES de `onGenericMotionEvent` do Godot; devolve sempre `false` para o motor
## receber o evento normalmente. Precisa devolver um booleano em qualquer caso.
func _on_generic_motion(_target: Variant, event: Variant) -> bool:
	if not event is Object:
		return false
	var motion := event as Object
	var source_value: Variant = motion.call("getSource")
	var action_value: Variant = motion.call("getActionMasked")
	if not (source_value is int and action_value is int):
		return false
	var source := int(source_value)
	var action := int(action_value)
	_mutex.lock()
	_raw_motion_calls += 1
	_mutex.unlock()
	if is_mouse_pointer_source(source, _pointer_tool(motion)):
		# HOVER já foi observado pelo OnHoverListener; não entregar duas vezes.
		if action == MOTION_ACTION_MOVE or (_hover_listener == null and _is_hover_action(action)):
			_record_uncaptured_motion(motion, action)
	elif AndroidInputDevices.supports(source, AndroidInputDevices.SOURCE_JOYSTICK):
		var now := Time.get_ticks_msec()
		if now - _joystick_log_msec >= JOYSTICK_LOG_MSEC:
			_joystick_log_msec = now
			var device_value: Variant = motion.call("getDeviceId")
			var parts := PackedStringArray()
			for axis: int in LOGGED_JOYSTICK_AXES:
				var value: Variant = motion.call("getAxisValue", axis)
				if (value is float or value is int) and absf(float(value)) >= 0.05:
					parts.append("%d=%+.2f" % [axis, float(value)])
			push_raw_log("Android eixos disp=%s %s" % [str(device_value), " ".join(parts) if not parts.is_empty() else "(centro)"])
	return false

## Fonte de ponteiro físico, incluindo o touchpad no modo desktop.
## O dedo num touchscreen não é reinterpretado como mouse.
static func is_mouse_pointer_source(source: int, tool_type: int = 0) -> bool:
	return tool_type == TOOL_TYPE_MOUSE \
		or AndroidInputDevices.supports(source, AndroidInputDevices.SOURCE_MOUSE) \
		or AndroidInputDevices.supports(source, SOURCE_MOUSE_RELATIVE) \
		or AndroidInputDevices.supports(source, SOURCE_TOUCHPAD)


static func _is_hover_action(action: int) -> bool:
	return action == MOTION_ACTION_HOVER_ENTER or action == MOTION_ACTION_HOVER_MOVE or action == MOTION_ACTION_HOVER_EXIT


func _pointer_tool(motion: Object) -> int:
	var value: Variant = motion.call("getToolType", 0)
	return int(value) if value is int else 0


## O Android encaminha hover ao listener dedicado antes de onHoverEvent.
func _on_hover_motion(_target: Variant, event: Variant) -> bool:
	if not event is Object:
		return false
	var motion := event as Object
	var source: Variant = motion.call("getSource")
	var action: Variant = motion.call("getActionMasked")
	var tool := _pointer_tool(motion)
	if source is int and action is int and _is_hover_action(int(action)) \
			and is_mouse_pointer_source(int(source), tool):
		_mutex.lock()
		_hover_calls += 1
		_mutex.unlock()
		_record_uncaptured_motion(motion, int(action))
		# Godot só pede captura se o último tipo visto não for dedo. Alguns
		# desktops entregam hover ao View antes de onGenericMotionEvent;
		# passar esse evento autêntico ao motor habilita a captura novamente.
		if action == MOTION_ACTION_HOVER_MOVE and tool != TOOL_TYPE_FINGER and _view != null:
			_view.call("onGenericMotionEvent", motion)
			return true
	return false


func _record_uncaptured_motion(motion: Object, action: int) -> void:
	if action == MOTION_ACTION_HOVER_EXIT:
		_reset_absolute_pointer()
		return
	var device: Variant = motion.call("getDeviceId")
	var x: Variant = motion.call("getX")
	var y: Variant = motion.call("getY")
	if not (x is float or x is int) or not (y is float or y is int):
		return
	var source: Variant = motion.call("getSource")
	var relative := _read_relative_axes(motion, source is int and
		AndroidInputDevices.supports(int(source), SOURCE_MOUSE_RELATIVE))
	push_uncaptured_pointer(int(device) if device is int else -1, action, Vector2(float(x), float(y)), relative)


func _reset_absolute_pointer() -> void:
	_mutex.lock()
	_absolute_pointer_valid = false
	_mutex.unlock()


## HOVER_MOVE pode trazer só X/Y absolutos. Deduz um passo a partir do
## movimento anterior do mesmo mouse; prefere os eixos relativos quando existem.
func push_uncaptured_pointer(device: int, action: int, position: Vector2, relative: Vector2) -> void:
	if action == MOTION_ACTION_HOVER_EXIT:
		_reset_absolute_pointer()
		return
	if not position.is_finite() or not relative.is_finite():
		return
	_mutex.lock()
	var use_absolute := relative.is_zero_approx() and action != MOTION_ACTION_HOVER_ENTER \
		and _absolute_pointer_valid and _absolute_pointer_device == device
	var step := position - _absolute_pointer_position if use_absolute else relative
	_absolute_pointer_valid = true
	_absolute_pointer_device = device
	_absolute_pointer_position = position
	if use_absolute and not step.is_zero_approx() and step.length() <= MAX_ABSOLUTE_POINTER_STEP:
		_absolute_pointer_events += 1
	_mutex.unlock()
	if action != MOTION_ACTION_HOVER_ENTER and (not use_absolute or step.length() <= MAX_ABSOLUTE_POINTER_STEP):
		push_raw_relative(step, false, "hover absoluto" if use_absolute else "hover relativo")


## No evento capturado, o Android fornece X/Y relativos, não posição de tela.
## Retornar false deixa teclas, cliques e roda continuarem no caminho do Godot.
func _on_captured_motion(_target: Variant, event: Variant) -> bool:
	if not event is Object:
		return false
	var motion := event as Object
	var action: Variant = motion.call("getActionMasked")
	if action != MOTION_ACTION_MOVE and action != MOTION_ACTION_HOVER_MOVE:
		return false
	push_raw_relative(_read_relative_axes(motion, true), true, "capturado")
	return false


## MotionEvent agrupa amostras de ponteiro no mesmo callback. Os eixos
## relativos não são acumulados pelo Android: soma também o histórico.
func _read_relative_axes(motion: Object, coordinate_is_relative: bool) -> Vector2:
	var result := _number_pair(motion.call("getAxisValue", AXIS_RELATIVE_X),
		motion.call("getAxisValue", AXIS_RELATIVE_Y))
	if coordinate_is_relative and result.is_zero_approx():
		result = _number_pair(motion.call("getX"), motion.call("getY"))
	if OS.get_name() != "Android" and not motion.has_method(&"getHistorySize"):
		return result
	var history: Variant = motion.call("getHistorySize")
	var count := int(history) if history is int else 0
	for index in count:
		var sample := _number_pair(motion.call("getHistoricalAxisValue", AXIS_RELATIVE_X, index),
			motion.call("getHistoricalAxisValue", AXIS_RELATIVE_Y, index))
		if coordinate_is_relative and sample.is_zero_approx():
			sample = _number_pair(motion.call("getHistoricalX", index), motion.call("getHistoricalY", index))
		result += sample
	return result


static func _number_pair(x: Variant, y: Variant) -> Vector2:
	return Vector2(float(x) if x is float or x is int else 0.0,
		float(y) if y is float or y is int else 0.0)


## (thread de interface) `View.OnKeyListener.onKey`. Chamado ANTES de `onKeyDown`
## do Godot; devolve `false` para o motor tratar a tecla como sempre.
func _on_key(_target: Variant, key_code: Variant, event: Variant) -> bool:
	if not (key_code is int) or not event is Object:
		return false
	var key_event := event as Object
	var source: Variant = key_event.call("getSource")
	var device_id: Variant = key_event.call("getDeviceId")
	var action: Variant = key_event.call("getAction")
	var repeat: Variant = key_event.call("getRepeatCount")
	push_raw_key(int(key_code), int(source) if source is int else 0, int(device_id) if device_id is int else -1,
		int(action) if action is int else -1, int(repeat) if repeat is int else 0)
	return false


static func _as_object(value: Variant) -> Object:
	return value as Object if value is Object else null


static func _call_bool(target: Object, method: String) -> bool:
	if target == null:
		return false
	var value: Variant = target.call(method)
	return value is bool and bool(value)
