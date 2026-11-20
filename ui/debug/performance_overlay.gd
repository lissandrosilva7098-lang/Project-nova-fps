extends CanvasLayer
## Autoload `PerformanceOverlay` — painel de desempenho.
##
## Mostra FPS, tempo de quadro, draw calls, objetos, primitivas e memória.
## É ligado e desligado pela configuração `debug/performance_overlay` e serve
## para medir o jogo no próprio aparelho.

const _REFRESH_SECONDS := 0.5
const _BYTES_PER_MEGABYTE := 1048576.0
const _MSEC_PER_SECOND := 1000.0
const _PRIMITIVES_PER_THOUSAND := 1000.0

var _elapsed: float = _REFRESH_SECONDS

@onready var _stats_label: Label = %Stats


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.setting_changed.connect(_on_setting_changed)
	_apply_visibility()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < _REFRESH_SECONDS:
		return
	_elapsed = 0.0
	_stats_label.text = _build_text()


func _apply_visibility() -> void:
	visible = GameSettings.get_bool(SettingKeys.DEBUG_PERFORMANCE_OVERLAY)
	set_process(visible)


func _build_text() -> String:
	var frame_msec := Performance.get_monitor(Performance.TIME_PROCESS) * _MSEC_PER_SECOND
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objects := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var primitives := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / _PRIMITIVES_PER_THOUSAND
	var video_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / _BYTES_PER_MEGABYTE
	var static_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / _BYTES_PER_MEGABYTE
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var lines := PackedStringArray()
	lines.append("%d FPS  (%.1f ms)" % [int(Engine.get_frames_per_second()), frame_msec])
	lines.append("Draw calls: %d   Objetos: %d" % [draw_calls, objects])
	lines.append("Primitivas: %.1f mil" % primitives)
	lines.append("VRAM: %.0f MB   RAM: %.0f MB" % [video_mb, static_mb])
	lines.append("Nós: %d   Render: %s" % [nodes, RenderCapabilities.get_rendering_method()])
	lines.append("Escala 3D: %d%%" % roundi(GameSettings.get_float(SettingKeys.GRAPHICS_RENDER_SCALE) * 100.0))
	return "\n".join(lines)


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.DEBUG_PERFORMANCE_OVERLAY:
		_apply_visibility()
