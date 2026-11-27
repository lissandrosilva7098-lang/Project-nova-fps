extends Control
## Menu principal.
##
## Fluxo: Continuar / Assalto / Novo jogo (via `GameManager`), Configurações e
## Sair. Identidade da tela de entrada: fundo da ref. 1 desfocado e escurecido
## com movimento lento (`TitleBackdrop` em modo menu), o logotipo NOVA e
## botões inclinados com foco bem visível para controle e teclado.
## O painel lateral resume o perfil salvo e o aparelho; o botão de copiar
## coloca esse resumo na área de transferência, para relatos de teste.

const _SETTINGS_SCENE := preload("res://ui/settings/settings_screen.tscn")
const _CONFIRM_SECONDS := 4.0
const _COPY_FEEDBACK_SECONDS := 2.0
const _NEW_GAME_TEXT := "Novo jogo"
const _NEW_GAME_CONFIRM_TEXT := "Confirmar: apagar o progresso"
const _COPY_TEXT := "Copiar diagnóstico"
const _COPY_DONE_TEXT := "Copiado"
const _SECONDS_PER_MINUTE := 60
const _SECONDS_PER_HOUR := 3600
## Missão de assalto oferecida no menu (definição em resources/definitions/scenes).
const ASSAULT_SCENE_ID := &"assault_zenith_core"
const _LOGO_WIDTH := 400.0

var _is_new_game_armed: bool = false
var _settings_screen: Control = null

@onready var _continue_button: Button = %ContinueButton
@onready var _assault_button: Button = %AssaultButton
@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _copy_button: Button = %CopyButton
@onready var _info_label: Label = %InfoLabel
@onready var _overlay_host: Control = %OverlayHost
@onready var _confirm_timer: Timer = %ConfirmTimer
@onready var _logo_host: Control = %LogoHost
@onready var _logo: TitleLogo = %Logo
@onready var _version_label: Label = %VersionLabel


func _ready() -> void:
	_continue_button.pressed.connect(_on_continue_pressed)
	_assault_button.pressed.connect(_on_assault_pressed)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_copy_button.pressed.connect(_on_copy_pressed)
	_confirm_timer.timeout.connect(_disarm_new_game)
	_logo_host.resized.connect(_place_logo)
	_place_logo()
	_version_label.text = "%s · %s" % [TitleScreen.get_version_text(), TitleScreen.get_build_text()]
	_refresh()
	_focus_default_button()


func _refresh() -> void:
	_continue_button.visible = GameManager.has_saved_game()
	_assault_button.visible = DataRegistry.has_definition(SceneDefinition.CATEGORY, ASSAULT_SCENE_ID)
	_info_label.text = _build_info_text()


## Logotipo da entrada, reduzido e alinhado à esquerda da coluna de botões.
func _place_logo() -> void:
	var pixel_scale := _LOGO_WIDTH / TitleLayout.LOGO_RECT.size.x
	var origin := Vector2(-TitleLayout.LOGO_RECT.position.x, -TitleLayout.LOGO_RECT.position.y) * pixel_scale
	# A órbita sobe acima das letras e a linha com o losango desce abaixo delas.
	var orbit_top := (TitleLayout.LOGO_RECT.position.y - (TitleLayout.ORBIT_CENTER.y - TitleLayout.ORBIT_RADII.x * 0.7)) * pixel_scale
	origin.y += orbit_top
	_logo.place(origin, pixel_scale)


func _focus_default_button() -> void:
	if InputService.current_scheme == InputService.Scheme.TOUCH:
		return
	if _continue_button.visible:
		_continue_button.grab_focus()
	else:
		_new_game_button.grab_focus()


func _build_info_text() -> String:
	var lines := PackedStringArray()
	lines.append("PERFIL")
	if GameManager.has_saved_game():
		var header := SaveManager.get_slot_header(GameManager.ACTIVE_SLOT)
		var summary: Dictionary = {}
		var raw_summary: Variant = header.get("summary", {})
		if raw_summary is Dictionary:
			summary = raw_summary
		lines.append("Nome: %s" % str(summary.get("profile_name", "-")))
		lines.append("Tempo de jogo: %s" % _format_playtime(int(summary.get("playtime_seconds", 0))))
		lines.append("Último save: %s" % _format_timestamp(int(header.get("saved_at_unix", 0))))
	else:
		lines.append("Nenhum jogo salvo.")
	lines.append("")
	lines.append("APARELHO")
	var platform := PlatformInfo.get_summary()
	lines.append("%s · %s" % [str(platform.get("model", "?")), str(platform.get("os", "?"))])
	lines.append("GPU: %s" % str(platform.get("gpu", "?")))
	lines.append("Renderizador: %s · Classe: %s" % [
		str(platform.get("rendering_method", "?")), str(platform.get("device_tier", "?"))])
	lines.append("Memória: %s MB · Núcleos: %s" % [
		str(platform.get("memory_mb", "?")), str(platform.get("cpu_cores", "?"))])
	lines.append("")
	lines.append("PROJETO")
	lines.append("Definições: %d · Problemas: %d" % [
		DataRegistry.get_total_count(), DataRegistry.get_problem_count()])
	lines.append("Godot %s · Nova v%s" % [
		str(platform.get("engine", "?")),
		str(ProjectSettings.get_setting("application/config/version", "0.0.0"))])
	return "\n".join(lines)


@warning_ignore("integer_division")
func _format_playtime(total_seconds: int) -> String:
	var hours := total_seconds / _SECONDS_PER_HOUR
	var minutes := (total_seconds % _SECONDS_PER_HOUR) / _SECONDS_PER_MINUTE
	var seconds := total_seconds % _SECONDS_PER_MINUTE
	return "%02d:%02d:%02d" % [hours, minutes, seconds]


## Data e hora locais do aparelho a partir de um horário Unix.
func _format_timestamp(unix_seconds: int) -> String:
	if unix_seconds <= 0:
		return "-"
	var bias_minutes := int(Time.get_time_zone_from_system().get("bias", 0))
	return Time.get_datetime_string_from_unix_time(unix_seconds + bias_minutes * _SECONDS_PER_MINUTE, true)


func _disarm_new_game() -> void:
	_is_new_game_armed = false
	_confirm_timer.stop()
	_new_game_button.text = _NEW_GAME_TEXT


func _on_continue_pressed() -> void:
	_disarm_new_game()
	if not GameManager.continue_game():
		_info_label.text = "Não foi possível carregar o jogo salvo.\nInicie um novo jogo para continuar."


## Abre o assalto. Sem slot ativo, carrega o jogo salvo (ou cria um), para que
## progresso e recompensas tenham onde ser gravados.
func _on_assault_pressed() -> void:
	_disarm_new_game()
	if SaveManager.get_active_slot() < 0:
		var ready_slot := SaveManager.load_slot(GameManager.ACTIVE_SLOT) if GameManager.has_saved_game() \
			else SaveManager.create_new_slot(GameManager.ACTIVE_SLOT)
		if not ready_slot:
			_info_label.text = "Não foi possível preparar o save.\nVerifique o armazenamento do aparelho."
			return
	SceneManager.change_scene(ASSAULT_SCENE_ID)


func _on_new_game_pressed() -> void:
	# Com um save existente, o primeiro toque só pede confirmação.
	if GameManager.has_saved_game() and not _is_new_game_armed:
		_is_new_game_armed = true
		_new_game_button.text = _NEW_GAME_CONFIRM_TEXT
		_confirm_timer.start(_CONFIRM_SECONDS)
		return
	_disarm_new_game()
	if not GameManager.start_new_game():
		_info_label.text = "Não foi possível criar o save.\nVerifique o armazenamento do aparelho."


func _on_settings_pressed() -> void:
	_disarm_new_game()
	if is_instance_valid(_settings_screen):
		return
	_settings_screen = _SETTINGS_SCENE.instantiate() as Control
	_settings_screen.connect(&"closed", _on_settings_closed)
	_overlay_host.add_child(_settings_screen)


func _on_settings_closed() -> void:
	_settings_screen = null
	_refresh()
	if InputService.current_scheme != InputService.Scheme.TOUCH:
		_settings_button.grab_focus()


func _on_quit_pressed() -> void:
	GameManager.quit_game()


func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(_info_label.text)
	_copy_button.text = _COPY_DONE_TEXT
	await get_tree().create_timer(_COPY_FEEDBACK_SECONDS).timeout
	_copy_button.text = _COPY_TEXT
