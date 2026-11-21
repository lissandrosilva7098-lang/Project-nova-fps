extends CanvasLayer
## Autoload `PerformanceOverlay` — painel de desempenho.
##
## Mostra o FPS REAL medido pelo motor, o tempo de quadro (médio e pior do
## intervalo), o que está limitando os quadros (limite das opções, taxa da
## tela, sincronização vertical), tempos de CPU/GPU de renderização, draw
## calls, memória e resolução. É ligado e desligado pela configuração
## `debug/performance_overlay` (Opções → Depuração, ou F10) e serve para medir
## o jogo no próprio aparelho. Vem DESLIGADO: não aparece no gameplay normal.
##
## Observação: "Tempo de quadro" inclui a espera pela sincronização vertical;
## por isso um jogo travado em 60 Hz mostra ~16,7 ms mesmo sobrando folga.
## Os tempos de CPU/GPU de renderização mostram o trabalho real.

const _REFRESH_SECONDS := 0.5
const _BYTES_PER_MEGABYTE := 1048576.0
const _MSEC_PER_SECOND := 1000.0
const _PRIMITIVES_PER_THOUSAND := 1000.0

var _elapsed: float = _REFRESH_SECONDS
var _worst_frame_msec: float = 0.0

@onready var _stats_label: Label = %Stats


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.setting_changed.connect(_on_setting_changed)
	_apply_visibility()


func _process(delta: float) -> void:
	_worst_frame_msec = maxf(_worst_frame_msec, delta * _MSEC_PER_SECOND)
	_elapsed += delta
	if _elapsed < _REFRESH_SECONDS:
		return
	_elapsed = 0.0
	_stats_label.text = _build_text()
	_worst_frame_msec = 0.0


func _apply_visibility() -> void:
	visible = GameSettings.get_bool(SettingKeys.DEBUG_PERFORMANCE_OVERLAY)
	set_process(visible)
	# Medir o tempo de renderização custa um pouco: só enquanto o painel está visível.
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), visible)


func _build_text() -> String:
	var viewport_rid := get_tree().root.get_viewport_rid()
	var cpu_msec := RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
	var gpu_msec := RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objects := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var primitives := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / _PRIMITIVES_PER_THOUSAND
	var video_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / _BYTES_PER_MEGABYTE
	var static_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / _BYTES_PER_MEGABYTE
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var fps := Engine.get_frames_per_second()
	var average_msec := _MSEC_PER_SECOND / maxf(fps, 1.0)
	var limit := GameSettings.get_int(SettingKeys.GRAPHICS_FPS_LIMIT)
	var vsync := GameSettings.get_bool(SettingKeys.GRAPHICS_VSYNC)
	var refresh := FramePacing.get_display_refresh_rate()
	var window_size := DisplayServer.window_get_size()
	var lines := PackedStringArray()
	lines.append("%d FPS reais  (%.1f ms, pior %.1f ms)" % [int(fps), average_msec, _worst_frame_msec])
	lines.append("Tela: %s   Limite: %s   VSync: %s" % [
		"%d Hz" % roundi(refresh) if refresh > 0.0 else "? Hz",
		FramePacing.describe_limit(limit), "sim" if vsync else "não"])
	lines.append(FramePacing.explain(limit, refresh, vsync))
	lines.append("Render CPU %.1f ms   GPU %s" % [cpu_msec, "%.1f ms" % gpu_msec if gpu_msec > 0.0 else "n/d"])
	lines.append("Draw calls: %d   Objetos: %d   Prim.: %.1f mil" % [draw_calls, objects, primitives])
	lines.append("VRAM: %.0f MB   RAM: %.0f MB   Nós: %d" % [video_mb, static_mb, nodes])
	lines.append("Janela: %dx%d   3D: %d%%   UI: %d%%" % [
		window_size.x, window_size.y,
		roundi(GameSettings.get_float(SettingKeys.GRAPHICS_RENDER_SCALE) * 100.0),
		roundi(GameSettings.get_float(SettingKeys.GRAPHICS_UI_SCALE) * 100.0)])
	lines.append("%s   Entrada: %s" % [RenderCapabilities.get_rendering_method(), InputService.get_scheme_label()])
	return "\n".join(lines)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F10:
		GameSettings.set_value(SettingKeys.DEBUG_PERFORMANCE_OVERLAY, not GameSettings.get_bool(SettingKeys.DEBUG_PERFORMANCE_OVERLAY))
		get_viewport().set_input_as_handled()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.DEBUG_PERFORMANCE_OVERLAY:
		_apply_visibility()
