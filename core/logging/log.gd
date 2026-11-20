class_name Log
extends RefCounted
## Logger estático do projeto.
##
## Centraliza o formato das mensagens e o nível mínimo exibido. Em builds de
## release o nível DEBUG é suprimido automaticamente.
##
## Uso:
##     Log.info("SceneManager", "Cena carregada: %s" % scene_id)

enum Level { DEBUG, INFO, WARN, ERROR }

const _LEVEL_LABELS := ["DEBUG", "INFO", "WARN", "ERROR"]

static var _min_level: Level = Level.DEBUG
static var _is_configured: bool = false


## Define manualmente o nível mínimo exibido (substitui a escolha automática).
static func set_min_level(level: Level) -> void:
	_is_configured = true
	_min_level = level


static func debug(tag: String, message: String) -> void:
	_write(Level.DEBUG, tag, message)


static func info(tag: String, message: String) -> void:
	_write(Level.INFO, tag, message)


static func warn(tag: String, message: String) -> void:
	_write(Level.WARN, tag, message)


static func error(tag: String, message: String) -> void:
	_write(Level.ERROR, tag, message)


static func _write(level: Level, tag: String, message: String) -> void:
	if not _is_configured:
		_is_configured = true
		_min_level = Level.DEBUG if OS.is_debug_build() else Level.INFO
	if level < _min_level:
		return
	var seconds := Time.get_ticks_msec() / 1000.0
	var line := "[%9.3f][%s][%s] %s" % [seconds, _LEVEL_LABELS[level], tag, message]
	match level:
		Level.ERROR:
			push_error(line)
		Level.WARN:
			push_warning(line)
		_:
			print(line)
