extends Node
## Autoload `GameSettings` — sistema central de configurações.
##
## Responsabilidades:
## - guardar o valor atual de cada configuração declarada em `SettingsSchema`;
## - validar valores (`SettingSpec.sanitize`);
## - persistir em `user://settings.cfg` (independente dos slots de save);
## - avisar mudanças por `setting_changed`.
##
## Este serviço não aplica nada por conta própria: quem usa uma configuração
## escuta `setting_changed` (aplicadores gráficos, áudio, câmera, HUD...).

signal setting_changed(key: StringName, value: Variant)

const SETTINGS_PATH := "user://settings.cfg"
## Versão do formato salvo. 3 (Fase 02.3): o painel de desempenho passou a vir
## desligado; valores gravados por versões anteriores para ele são descartados.
## Versão 4 atualiza presets de fábrica sem apagar perfis personalizados.
const SCHEMA_VERSION := 4
const _META_SECTION := "meta"
const _META_VERSION_KEY := "schema_version"
## Configurações cujo valor salvo antes de uma versão é descartado (volta ao padrão).
const _RESET_BEFORE_VERSION := {
	&"debug/performance_overlay": 3,
}
const _SAVE_DELAY_SECONDS := 0.75
const _GRAPHICS_SECTION := &"graphics"
const _TAG := "GameSettings"
const _TOUCH_LAYOUT_SECTION := "controls"
const _TOUCH_LAYOUT_KEY := "touch_hud_layout"
const TOUCH_LAYOUT_MIN_SCALE := 0.65
const TOUCH_LAYOUT_MAX_SCALE := 1.5
const _TOUCH_LAYOUT_IDS: Array[StringName] = [
	&"move_stick", &"fire", &"jump", &"crouch", &"reload", &"sprint", &"pause", &"fire_left", &"aim",
	&"weapon_swap", &"melee", &"pulse_grenade", &"ability_1", &"ability_2", &"interact",
]
var _touch_layout: Dictionary = {}

## chave (StringName) -> SettingSpec
var _specs: Dictionary = {}
var _ordered_specs: Array[SettingSpec] = []
## chave (StringName) -> valor atual
var _values: Dictionary = {}
var _is_first_run: bool = false
var _is_applying_preset: bool = false
var _save_timer: Timer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_specs(SettingsSchema.build(DataRegistry.get_all(GraphicsPreset.CATEGORY)))
	_load_from_disk()
	_create_save_timer()
	if _is_first_run:
		var recommended := PlatformInfo.get_recommended_preset_id()
		Log.info(_TAG, "Primeira execução: aplicando preset gráfico '%s'." % recommended)
		apply_graphics_preset(recommended)
		save_now()
	add_child(GraphicsSettingsApplier.new())


# --- Leitura ---------------------------------------------------------------

## Valor atual da configuração, ou `null` se a chave não existir.
func get_value(key: StringName) -> Variant:
	if not _values.has(key):
		Log.warn(_TAG, "Configuração desconhecida: %s" % key)
		return null
	return _values[key]


func get_bool(key: StringName) -> bool:
	var value: Variant = get_value(key)
	if value is bool:
		return value
	return false


func get_int(key: StringName) -> int:
	var value: Variant = get_value(key)
	if value is int or value is float:
		return int(value)
	return 0


func get_float(key: StringName) -> float:
	var value: Variant = get_value(key)
	if value is int or value is float:
		return float(value)
	return 0.0


func get_string(key: StringName) -> String:
	var value: Variant = get_value(key)
	if value is String or value is StringName:
		return str(value)
	return ""


## Especificações na ordem declarada em `SettingsSchema` (para montar menus).
func get_specs() -> Array[SettingSpec]:
	return _ordered_specs


func get_spec(key: StringName) -> SettingSpec:
	return _specs.get(key) as SettingSpec


## Rascunhos da tela de edição nunca compartilham objetos mutáveis com o perfil.
func get_touch_layout() -> Dictionary:
	return _touch_layout.duplicate(true)


func set_touch_layout(layout: Dictionary) -> void:
	var sanitized := sanitize_touch_layout(layout)
	if sanitized == _touch_layout:
		return
	_touch_layout = sanitized
	setting_changed.emit(SettingKeys.CONTROLS_HUD_LAYOUT, get_touch_layout())
	_schedule_save()


func reset_touch_layout() -> void:
	set_touch_layout({})


func sanitize_touch_layout(value: Variant) -> Dictionary:
	var result := {}
	if not value is Dictionary:
		return result
	var layout: Dictionary = value
	for id: StringName in _TOUCH_LAYOUT_IDS:
		var raw: Variant = layout.get(id, layout.get(String(id)))
		if not raw is Dictionary:
			continue
		var candidate: Dictionary = raw
		var entry := {}
		var position: Variant = candidate.get("position")
		if position is Vector2 and (position as Vector2).is_finite():
			entry["position"] = (position as Vector2).clamp(Vector2.ZERO, Vector2.ONE)
		var shown: Variant = candidate.get("visible")
		if shown is bool:
			entry["visible"] = shown
		var scale: Variant = candidate.get("scale")
		if (scale is int or scale is float) and is_finite(float(scale)):
			entry["scale"] = clampf(float(scale), TOUCH_LAYOUT_MIN_SCALE, TOUCH_LAYOUT_MAX_SCALE)
		if not entry.is_empty():
			result[id] = entry
	return result


# --- Escrita ---------------------------------------------------------------

## Altera uma configuração. O valor é validado; a gravação em disco é
## agendada automaticamente.
func set_value(key: StringName, value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_PRESET and not _is_applying_preset:
		var preset_id := str(value)
		if preset_id != SettingsSchema.CUSTOM_PRESET:
			apply_graphics_preset(StringName(preset_id))
			return
	_set_internal(key, value)


## Aplica um preset gráfico: preenche todas as configurações que ele controla.
func apply_graphics_preset(preset_id: StringName) -> bool:
	var preset := DataRegistry.get_definition(GraphicsPreset.CATEGORY, preset_id) as GraphicsPreset
	if preset == null:
		Log.warn(_TAG, "Preset gráfico inexistente: %s" % preset_id)
		return false
	_is_applying_preset = true
	var preset_values := preset.to_settings()
	for key: StringName in preset_values:
		_set_internal(key, preset_values[key])
	_set_internal(SettingKeys.GRAPHICS_PRESET, String(preset_id))
	_is_applying_preset = false
	return true


## Restaura os padrões de uma seção. Em "graphics" o padrão é o preset
## recomendado para o aparelho.
func reset_section(section: StringName) -> void:
	for spec: SettingSpec in _ordered_specs:
		if spec.get_section() == section:
			_set_internal(spec.key, spec.default_value)
	if section == &"controls":
		reset_touch_layout()
	if section == _GRAPHICS_SECTION:
		apply_graphics_preset(PlatformInfo.get_recommended_preset_id())


func reset_all() -> void:
	for section: StringName in SettingsSchema.SECTION_ORDER:
		reset_section(section)


## Grava imediatamente em disco (use ao fechar menus e ao sair do jogo).
func save_now() -> bool:
	if _save_timer != null:
		_save_timer.stop()
	var config := ConfigFile.new()
	config.set_value(_META_SECTION, _META_VERSION_KEY, SCHEMA_VERSION)
	for spec: SettingSpec in _ordered_specs:
		config.set_value(String(spec.get_section()), spec.get_config_key(), _values[spec.key])
	config.set_value(_TOUCH_LAYOUT_SECTION, _TOUCH_LAYOUT_KEY, _touch_layout)
	var save_error := config.save(SETTINGS_PATH)
	if save_error != OK:
		Log.error(_TAG, "Falha ao gravar %s: %s" % [SETTINGS_PATH, error_string(save_error)])
		return false
	return true


# --- Interno ---------------------------------------------------------------

func _register_specs(specs: Array[SettingSpec]) -> void:
	for spec: SettingSpec in specs:
		if _specs.has(spec.key):
			Log.warn(_TAG, "Configuração declarada duas vezes: %s" % spec.key)
			continue
		_specs[spec.key] = spec
		_ordered_specs.append(spec)
		_values[spec.key] = spec.default_value


func _load_from_disk(path: String = SETTINGS_PATH) -> void:
	_touch_layout = {}
	var config := ConfigFile.new()
	var load_error := config.load(path)
	if load_error != OK:
		_is_first_run = true
		if FileAccess.file_exists(path):
			Log.warn(_TAG, "settings.cfg ilegível (%s); usando padrões." % error_string(load_error))
		return
	_touch_layout = sanitize_touch_layout(config.get_value(_TOUCH_LAYOUT_SECTION, _TOUCH_LAYOUT_KEY, {}))
	var saved_version := int(config.get_value(_META_SECTION, _META_VERSION_KEY, 0))
	for spec: SettingSpec in _ordered_specs:
		var section := String(spec.get_section())
		var config_key := spec.get_config_key()
		if saved_version < int(_RESET_BEFORE_VERSION.get(spec.key, 0)):
			continue
		if config.has_section_key(section, config_key):
			_values[spec.key] = spec.sanitize(config.get_value(section, config_key))
	if saved_version < 4:
		_upgrade_texture_presets()


func _upgrade_texture_presets() -> void:
	var preset_id := StringName(get_string(SettingKeys.GRAPHICS_PRESET))
	if preset_id not in [&"medium", &"high", &"ultra"]:
		return
	var preset := DataRegistry.get_definition(GraphicsPreset.CATEGORY, preset_id) as GraphicsPreset
	if preset == null:
		return
	for key: StringName in [SettingKeys.GRAPHICS_RENDER_SCALE, SettingKeys.GRAPHICS_LOD_THRESHOLD, SettingKeys.GRAPHICS_DRAW_DISTANCE]:
		_values[key] = _specs[key].sanitize(preset.to_settings()[key])
	_values[SettingKeys.GRAPHICS_ULTRA_TEXTURES] = get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES) or preset.ultra_textures


func _create_save_timer() -> void:
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = _SAVE_DELAY_SECONDS
	_save_timer.timeout.connect(save_now)
	add_child(_save_timer)


func _set_internal(key: StringName, value: Variant) -> void:
	var spec := get_spec(key)
	if spec == null:
		Log.warn(_TAG, "Tentativa de alterar configuração desconhecida: %s" % key)
		return
	var sanitized: Variant = spec.sanitize(value)
	if SettingSpec.values_match(_values.get(key), sanitized):
		return
	_values[key] = sanitized
	setting_changed.emit(key, sanitized)
	# Ajuste manual de algo que o preset controla: o preset vira "Personalizado".
	if not _is_applying_preset and GraphicsPreset.get_managed_keys().has(key):
		_mark_preset_as_custom()
	_schedule_save()


func _mark_preset_as_custom() -> void:
	if get_string(SettingKeys.GRAPHICS_PRESET) == SettingsSchema.CUSTOM_PRESET:
		return
	_values[SettingKeys.GRAPHICS_PRESET] = SettingsSchema.CUSTOM_PRESET
	setting_changed.emit(SettingKeys.GRAPHICS_PRESET, SettingsSchema.CUSTOM_PRESET)


func _schedule_save() -> void:
	if _save_timer != null and _save_timer.is_inside_tree():
		_save_timer.start()
