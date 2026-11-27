class_name NpcDefinition
extends GameDefinition
## NPC do hub, orientado a dados (`resources/definitions/npcs/*.tres`, categoria `npc`).
##
## A cena só posiciona um `HubNpc` com o `npc_id`; nome, função, fala, aparência e o
## que a interação abre vêm daqui. Trocar o modelo de um NPC (quando houver modelos
## próprios) = mudar `model_path` e `model_style`, sem tocar no código.

const CATEGORY := &"npc"
const STYLE_HOLOGRAM := &"hologram"
const STYLE_TINTED := &"tinted"

## Função exibida no marcador e na fala (ex.: "Missões e Atividades").
@export var role: String = ""
## Fala curta ao interagir.
@export_multiline var greeting: String = ""
## Painel do lobby aberto pela interação (`LobbyPanels.ID_*`).
@export var panel_id: StringName = &""
## Cena do modelo (GLB). Carregado sob demanda pelo `HubNpc`.
@export_file("*.glb", "*.tscn") var model_path: String = ""
## `hologram` (projeção: material holográfico) ou `tinted` (material próprio colorido).
@export var model_style: StringName = STYLE_TINTED
## Cor principal do material próprio (estilo `tinted`) ou do holograma.
@export var tint: Color = Color(0.85, 0.7, 0.4)
## Cor de destaque (emissiva) e do marcador.
@export var accent: Color = Color(1.0, 0.7, 0.3)
## Animação de repouso em loop (se o modelo tiver).
@export var idle_animation: StringName = &"idle"
## Escala do modelo.
@export var model_scale: float = 1.0
## Texto do aviso "Interagir" do HUD.
@export var prompt_text: String = "Conversar"


func get_category() -> StringName:
	return CATEGORY


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if display_name.is_empty():
		problems.append("display_name vazio")
	if role.is_empty():
		problems.append("role vazio")
	if panel_id == &"":
		problems.append("panel_id vazio")
	if not model_path.is_empty() and not ResourceLoader.exists(model_path):
		problems.append("modelo inexistente: %s" % model_path)
	if model_style != STYLE_HOLOGRAM and model_style != STYLE_TINTED:
		problems.append("model_style inválido: %s" % model_style)
	return problems
