class_name GamepadMapping
extends RefCounted
## Mapeamento de controles no Android.
##
## No Android o Godot recebe os eixos do controle numerados pela ORDEM dos eixos
## que o aparelho informa (X, Y, Z, RX, RY, RZ, gatilhos...), e só reconhece pelo
## nome alguns modelos conhecidos. Qualquer outro cai no mapeamento "Default
## Android Gamepad", que presume: a0/a1 analógico esquerdo, a2/a3 direito e
## a4/a5 gatilhos. Controles que informam outros eixos (modo DInput, por exemplo)
## ficam com analógico e gatilhos trocados. Além disso, os gatilhos digitais
## (L2/R2) chegam como botões 15 e 16 e o mapeamento padrão os descarta.
##
## Aqui montamos mapeamentos equivalentes ao padrão (com os gatilhos digitais
## aproveitados) e alguns layouts alternativos, que o jogador escolhe nas opções
## se o automático não servir. O diagnóstico de entrada mostra o resultado.

const LAYOUT_AUTO := "auto"
const LAYOUT_SWAPPED_TRIGGERS := "swapped_triggers"
const LAYOUT_DINPUT_PS := "dinput_ps"
const LAYOUT_DINPUT_TRIGGERS_Z := "dinput_triggers_z"

const LAYOUTS: Array[String] = [
	LAYOUT_AUTO, LAYOUT_SWAPPED_TRIGGERS, LAYOUT_DINPUT_PS, LAYOUT_DINPUT_TRIGGERS_Z,
]

const _BUTTONS := "a:b0,b:b1,x:b2,y:b3,back:b4,guide:b5,start:b6,leftstick:b7,rightstick:b8," \
	+ "leftshoulder:b9,rightshoulder:b10,dpup:b11,dpdown:b12,dpleft:b13,dpright:b14," \
	+ "lefttrigger:b15,righttrigger:b16,dpup:h0.1,dpright:h0.2,dpdown:h0.4,dpleft:h0.8"

const _AXES := {
	LAYOUT_AUTO: "leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:a4,righttrigger:a5",
	LAYOUT_SWAPPED_TRIGGERS: "leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:a5,righttrigger:a4",
	LAYOUT_DINPUT_PS: "leftx:a0,lefty:a1,rightx:a2,righty:a5,lefttrigger:a3,righttrigger:a4",
	LAYOUT_DINPUT_TRIGGERS_Z: "leftx:a0,lefty:a1,rightx:a3,righty:a4,lefttrigger:a2,righttrigger:a5",
}


## Texto do mapeamento (formato SDL) para um controle.
static func build(guid: String, joy_name: String, layout: String) -> String:
	var axes: String = _AXES.get(layout, _AXES[LAYOUT_AUTO])
	var safe_name := joy_name.replace(",", " ").strip_edges()
	if safe_name.is_empty():
		safe_name = "Controle"
	return "%s,%s,%s,%s,platform:Android" % [guid, safe_name, _BUTTONS, axes]


## Instala o mapeamento no controle conectado. Só no Android. Devolve `true` se
## instalou. Com layout automático, não mexe em controles que o Godot já conhece.
static func apply_to_device(device: int, layout: String, force: bool = false) -> bool:
	if OS.get_name() != "Android" and not force:
		return false
	var guid := Input.get_joy_guid(device)
	if guid.is_empty():
		return false
	if layout == LAYOUT_AUTO and Input.is_joy_known(device):
		return false
	Input.add_joy_mapping(build(guid, Input.get_joy_name(device), layout), true)
	return true


## Nome legível de cada layout (diagnóstico).
static func describe(layout: String) -> String:
	match layout:
		LAYOUT_SWAPPED_TRIGGERS:
			return "gatilhos trocados"
		LAYOUT_DINPUT_PS:
			return "DInput estilo PlayStation"
		LAYOUT_DINPUT_TRIGGERS_Z:
			return "DInput com gatilhos em Z/RZ"
	return "automático (padrão Android)"
