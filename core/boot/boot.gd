extends Control
## Cena de entrada do jogo (`run/main_scene`).
##
## Quando esta cena fica pronta todos os autoloads já foram inicializados, na
## ordem declarada em Project Settings > Autoload. O boot apenas confere se o
## mínimo necessário existe e abre a tela de entrada (`TitleScreen`); o ENTRAR
## dela leva direto ao lobby (Estação Limiar). Sem a definição da tela de
## entrada, vai direto ao lobby.

const _MIN_SPLASH_SECONDS := 0.8
const _TAG := "Boot"

@onready var _status_label: Label = %Status
@onready var _version_label: Label = %Version


func _ready() -> void:
	_version_label.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	Log.info(_TAG, "Ambiente: %s" % JSON.stringify(PlatformInfo.get_summary()))
	await get_tree().create_timer(_MIN_SPLASH_SECONDS).timeout
	var problems := _collect_startup_problems()
	if not problems.is_empty():
		for problem: String in problems:
			Log.error(_TAG, problem)
		_status_label.text = "Falha na inicialização:\n%s" % "\n".join(problems)
		return
	if DataRegistry.has_definition(SceneDefinition.CATEGORY, SceneIds.TITLE):
		SceneManager.change_scene(SceneIds.TITLE)
	else:
		GameManager.enter_lobby()


## Problemas que impedem o jogo de continuar. Vazio quando está tudo certo.
func _collect_startup_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if not DataRegistry.has_definition(SceneDefinition.CATEGORY, SceneIds.LOBBY):
		problems.append("Lobby (Estação Limiar) não registrado em resources/definitions/scenes.")
	if DataRegistry.get_count(GraphicsPreset.CATEGORY) == 0:
		problems.append("Nenhum preset gráfico em resources/definitions/graphics_presets.")
	return problems
