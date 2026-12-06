class_name GamepadMapping
extends RefCounted
## Mapeamento de controles: a TABELA ÚNICA de botões/eixos → ações do jogo e o
## mapeamento SDL instalado no Android.
##
## Tabela de ações (Fase 02.4): `ACTION_BUTTONS`, `ACTION_AXES` e `UI_BUTTONS` são
## o único lugar onde o controle é ligado às ações; `InputActions.register_defaults`
## lê daqui. Uma futura tela de remapeamento só precisa trocar estes dados.
##
## No Android o Godot recebe os eixos do controle numerados pela ORDEM CRESCENTE dos
## ids de eixo que o aparelho informa (`GodotInputHandler.onInputDeviceAdded`:
## `Collections.sort(joystick.axes)`, HAT fora da lista), e só reconhece pelo nome
## alguns modelos (o GUID no Android é o nome em hexadecimal: `Input::joy_connection_changed`
## recebe o GUID vazio). Qualquer outro cai no "Default Android Gamepad", que presume
## a0/a1 analógico esquerdo, a2/a3 direito e a4/a5 gatilhos. Controles que informam
## outros eixos (DInput, gatilhos em BRAKE/GAS...) ficam com analógico e gatilhos
## trocados. Além disso, os gatilhos digitais (L2/R2) chegam como botões 15 e 16 e o
## mapeamento padrão os descarta.
##
## Aqui montamos mapeamentos equivalentes ao padrão (com os gatilhos digitais
## aproveitados), um mapeamento AUTOMÁTICO calculado a partir dos eixos que o próprio
## Android informa e alguns layouts alternativos escolhidos nas opções.

const LAYOUT_AUTO := "auto"
const LAYOUT_SWAPPED_TRIGGERS := "swapped_triggers"
const LAYOUT_DINPUT_PS := "dinput_ps"
const LAYOUT_DINPUT_TRIGGERS_Z := "dinput_triggers_z"

const LAYOUTS: Array[String] = [
	LAYOUT_AUTO, LAYOUT_SWAPPED_TRIGGERS, LAYOUT_DINPUT_PS, LAYOUT_DINPUT_TRIGGERS_Z,
]

# --- Tabela de ações (dados) ------------------------------------------------------

## Botões do controle de cada ação de jogo.
const ACTION_BUTTONS := {
	&"jump": [JOY_BUTTON_A],
	&"crouch": [JOY_BUTTON_B],
	&"melee": [JOY_BUTTON_DPAD_RIGHT],
	&"pulse_grenade": [JOY_BUTTON_DPAD_DOWN],
	&"reload": [JOY_BUTTON_X],
	&"interact": [JOY_BUTTON_DPAD_UP],
	# R3 é o principal; L3 cobre layouts Android que invertem os cliques.
	&"sprint_toggle": [JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_LEFT_STICK],
	# A câmera continua acessível sem competir com R3; os eixos de mira não mudam.
	&"pause": [JOY_BUTTON_START],
	&"options": [JOY_BUTTON_BACK],
	&"ability_1": [JOY_BUTTON_LEFT_SHOULDER],
	&"ability_2": [JOY_BUTTON_RIGHT_SHOULDER],
	# Y curto alterna armas; Y longo saca a katana, sem disparar o gesto curto.
	&"weapon_gesture": [JOY_BUTTON_Y],
}
## Enquanto não há habilidades, LB/RB também servem de reserva para mirar/atirar
## (Fase 02.2), caso o gatilho analógico não chegue. Desligar quando houver poderes.
const SHOULDER_FIRE_AIM_FALLBACK := true
const FALLBACK_BUTTONS := {
	&"aim": [JOY_BUTTON_LEFT_SHOULDER],
	&"fire": [JOY_BUTTON_RIGHT_SHOULDER],
}
## Eixos `[eixo, sentido]` de cada ação.
const ACTION_AXES := {
	&"move_forward": [[JOY_AXIS_LEFT_Y, -1.0]],
	&"move_back": [[JOY_AXIS_LEFT_Y, 1.0]],
	&"move_left": [[JOY_AXIS_LEFT_X, -1.0]],
	&"move_right": [[JOY_AXIS_LEFT_X, 1.0]],
	&"look_up": [[JOY_AXIS_RIGHT_Y, -1.0]],
	&"look_down": [[JOY_AXIS_RIGHT_Y, 1.0]],
	&"look_left": [[JOY_AXIS_RIGHT_X, -1.0]],
	&"look_right": [[JOY_AXIS_RIGHT_X, 1.0]],
	&"fire": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	&"aim": [[JOY_AXIS_TRIGGER_LEFT, 1.0]],
}
## Menus: A confirma, B volta/cancela, D-pad navega (o padrão do motor varia por sistema).
const UI_BUTTONS := {
	&"ui_accept": [JOY_BUTTON_A],
	&"ui_cancel": [JOY_BUTTON_B],
	&"ui_up": [JOY_BUTTON_DPAD_UP],
	&"ui_down": [JOY_BUTTON_DPAD_DOWN],
	&"ui_left": [JOY_BUTTON_DPAD_LEFT],
	&"ui_right": [JOY_BUTTON_DPAD_RIGHT],
}

## Botões de cada ação (tabela + reserva LB/RB).
static func buttons_for(action: StringName) -> Array:
	var result: Array = []
	result.append_array(ACTION_BUTTONS.get(action, []))
	if SHOULDER_FIRE_AIM_FALLBACK:
		result.append_array(FALLBACK_BUTTONS.get(action, []))
	return result


static func axes_for(action: StringName) -> Array:
	return ACTION_AXES.get(action, [])


# --- Teclas de controle do Android -------------------------------------------------

## `KeyEvent.KEYCODE_*` dos controles → botão do Godot (mesma tabela de
## `GodotInputHandler.getGodotButton`). L2/R2 viram eixo de gatilho (ver `KEYCODE_TRIGGERS`).
const ANDROID_KEYCODE_BUTTONS := {
	96: JOY_BUTTON_A, 97: JOY_BUTTON_B, 99: JOY_BUTTON_X, 100: JOY_BUTTON_Y,
	102: JOY_BUTTON_LEFT_SHOULDER, 103: JOY_BUTTON_RIGHT_SHOULDER,
	106: JOY_BUTTON_LEFT_STICK, 107: JOY_BUTTON_RIGHT_STICK,
	108: JOY_BUTTON_START, 109: JOY_BUTTON_BACK, 110: JOY_BUTTON_GUIDE,
	19: JOY_BUTTON_DPAD_UP, 20: JOY_BUTTON_DPAD_DOWN, 21: JOY_BUTTON_DPAD_LEFT, 22: JOY_BUTTON_DPAD_RIGHT,
}
const KEYCODE_TRIGGERS := {104: JOY_AXIS_TRIGGER_LEFT, 105: JOY_AXIS_TRIGGER_RIGHT}
const KEYCODE_DPAD_FIRST := 19
const KEYCODE_DPAD_LAST := 22
## Dispositivo usado nos eventos de controle criados pela ponte (o Godot numera de 0 em diante).
const BRIDGE_DEVICE := 30


## Verdadeiro se o código é um botão de controle (KEYCODE_BUTTON_*), não D-pad.
static func is_gamepad_button_keycode(key_code: int) -> bool:
	return (key_code >= 96 and key_code <= 110) or (key_code >= 188 and key_code <= 203)


## Mesma regra de `GodotInputHandler.isKeyEventGameDevice`: o motor trata a tecla
## como botão de controle se a fonte do EVENTO for de jogo (teclado+DPAD puro não conta).
static func is_game_key_source(source: int) -> bool:
	if source == (AndroidInputDevices.SOURCE_KEYBOARD | AndroidInputDevices.SOURCE_DPAD):
		return false
	return AndroidInputDevices.supports(source, AndroidInputDevices.SOURCE_JOYSTICK) \
		or AndroidInputDevices.supports(source, AndroidInputDevices.SOURCE_DPAD) \
		or AndroidInputDevices.supports(source, AndroidInputDevices.SOURCE_GAMEPAD)


## O que o Godot 4.7 faz com uma tecla do Android: "joypad" (vira botão de controle),
## "descartada" (fonte de jogo de um dispositivo não registrado: some em silêncio),
## "tecla" (vira `InputEventKey`; KEYCODE_BUTTON_* viram KEY_UNKNOWN e perdem a identidade).
static func godot_key_fate(source: int, device_id: int, registered_device_ids: Array) -> String:
	if is_game_key_source(source):
		return "joypad" if registered_device_ids.has(device_id) else "descartada"
	return "tecla"


## Evento de controle equivalente a uma tecla do Android que o motor NÃO entregou
## como controle (descartada, ou KEYCODE_BUTTON_* que virou tecla desconhecida).
## Devolve `null` quando o motor já cuidou dela ou quando não há equivalente.
static func bridge_event_for_android_key(key_code: int, source: int, device_id: int, action: int,
		repeat: int, registered_device_ids: Array) -> InputEvent:
	if repeat > 0 or (action != AndroidInputBridge.KEY_ACTION_DOWN and action != AndroidInputBridge.KEY_ACTION_UP):
		return null
	var fate := godot_key_fate(source, device_id, registered_device_ids)
	if fate == "joypad":
		return null
	var is_dpad := key_code >= KEYCODE_DPAD_FIRST and key_code <= KEYCODE_DPAD_LAST
	# Como tecla, o D-pad já vira seta (menus e movimento continuam funcionando).
	if fate == "tecla" and is_dpad:
		return null
	if fate == "tecla" and not is_gamepad_button_keycode(key_code):
		return null
	var pressed := action == AndroidInputBridge.KEY_ACTION_DOWN
	if KEYCODE_TRIGGERS.has(key_code):
		var motion := InputEventJoypadMotion.new()
		motion.device = BRIDGE_DEVICE
		motion.axis = KEYCODE_TRIGGERS[key_code]
		motion.axis_value = 1.0 if pressed else 0.0
		return motion
	if not ANDROID_KEYCODE_BUTTONS.has(key_code):
		return null
	var button := InputEventJoypadButton.new()
	button.device = BRIDGE_DEVICE
	button.button_index = ANDROID_KEYCODE_BUTTONS[key_code]
	button.pressed = pressed
	button.pressure = 1.0 if pressed else 0.0
	return button


# --- Mapeamento SDL (Android) -------------------------------------------------------

const _BUTTONS := "a:b0,b:b1,x:b2,y:b3,back:b4,guide:b5,start:b6,leftstick:b7,rightstick:b8," \
	+ "leftshoulder:b9,rightshoulder:b10,dpup:b11,dpdown:b12,dpleft:b13,dpright:b14," \
	+ "lefttrigger:b15,righttrigger:b16,dpup:h0.1,dpright:h0.2,dpdown:h0.4,dpleft:h0.8"

const _AXES := {
	LAYOUT_AUTO: "leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:a4,righttrigger:a5",
	LAYOUT_SWAPPED_TRIGGERS: "leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:a5,righttrigger:a4",
	LAYOUT_DINPUT_PS: "leftx:a0,lefty:a1,rightx:a2,righty:a5,lefttrigger:a3,righttrigger:a4",
	LAYOUT_DINPUT_TRIGGERS_Z: "leftx:a0,lefty:a1,rightx:a3,righty:a4,lefttrigger:a2,righttrigger:a5",
}

## Ids de eixo do Android (`MotionEvent.AXIS_*`).
const ANDROID_AXIS_X := 0
const ANDROID_AXIS_Y := 1
const ANDROID_AXIS_Z := 11
const ANDROID_AXIS_RX := 12
const ANDROID_AXIS_RY := 13
const ANDROID_AXIS_RZ := 14
const ANDROID_AXIS_HAT_X := 15
const ANDROID_AXIS_HAT_Y := 16
const ANDROID_AXIS_LTRIGGER := 17
const ANDROID_AXIS_RTRIGGER := 18
const ANDROID_AXIS_GAS := 22
const ANDROID_AXIS_BRAKE := 23

## Último mapeamento instalado por controle (diagnóstico): `{device: texto}`.
static var _applied: Dictionary = {}


## Texto do mapeamento (formato SDL) para um controle.
static func build(guid: String, joy_name: String, layout: String) -> String:
	var axes: String = _AXES.get(layout, _AXES[LAYOUT_AUTO])
	return _compose(guid, joy_name, axes)


static func _compose(guid: String, joy_name: String, axes: String) -> String:
	var safe_name := joy_name.replace(",", " ").strip_edges()
	if safe_name.is_empty():
		safe_name = "Controle"
	return "%s,%s,%s,%s,platform:Android" % [guid, safe_name, _BUTTONS, axes]


## Índices dos eixos como o Godot os numera no Android: ids crescentes, sem HAT.
static func godot_axis_order(android_axes: PackedInt32Array) -> PackedInt32Array:
	var order := PackedInt32Array()
	for axis: int in android_axes:
		if axis != ANDROID_AXIS_HAT_X and axis != ANDROID_AXIS_HAT_Y and not order.has(axis):
			order.append(axis)
	order.sort()
	return order


## Eixos do mapeamento SDL calculados a partir dos eixos que o Android informa:
## esquerdo X/Y; direito Z/RZ (ou RX/RY); gatilhos LTRIGGER/RTRIGGER, senão
## BRAKE/GAS, senão RX/RY (DInput estilo PlayStation). "" se faltar algum analógico.
static func axes_from_android(android_axes: PackedInt32Array) -> String:
	var order := godot_axis_order(android_axes)
	var used := {}
	var roles := {
		"leftx": [ANDROID_AXIS_X], "lefty": [ANDROID_AXIS_Y],
		"rightx": [ANDROID_AXIS_Z, ANDROID_AXIS_RX], "righty": [ANDROID_AXIS_RZ, ANDROID_AXIS_RY],
		"lefttrigger": [ANDROID_AXIS_LTRIGGER, ANDROID_AXIS_BRAKE, ANDROID_AXIS_RX],
		"righttrigger": [ANDROID_AXIS_RTRIGGER, ANDROID_AXIS_GAS, ANDROID_AXIS_RY],
	}
	var parts := PackedStringArray()
	for role: String in ["leftx", "lefty", "rightx", "righty", "lefttrigger", "righttrigger"]:
		var chosen := -1
		for candidate: int in roles[role]:
			if order.has(candidate) and not used.has(candidate):
				chosen = candidate
				break
		if chosen < 0:
			if role.ends_with("trigger"):
				continue
			return ""
		used[chosen] = true
		parts.append("%s:a%d" % [role, order.find(chosen)])
	return ",".join(parts)


## Mapeamento automático pelos eixos do Android ("" se não der para calcular).
static func build_from_android_axes(guid: String, joy_name: String, android_axes: PackedInt32Array) -> String:
	var axes := axes_from_android(android_axes)
	if axes.is_empty():
		return ""
	return _compose(guid, joy_name, axes)


## Instala o mapeamento no controle conectado. Só no Android. Devolve `true` se
## instalou. Com layout automático, não mexe em controles que o Godot já conhece;
## se os eixos do Android forem conhecidos (`android_axes`), o automático usa-os.
static func apply_to_device(device: int, layout: String, force: bool = false,
		android_axes: PackedInt32Array = PackedInt32Array()) -> bool:
	if OS.get_name() != "Android" and not force:
		return false
	var guid := Input.get_joy_guid(device)
	if guid.is_empty():
		return false
	if layout == LAYOUT_AUTO and Input.is_joy_known(device):
		return false
	var mapping := ""
	if layout == LAYOUT_AUTO and not android_axes.is_empty():
		mapping = build_from_android_axes(guid, Input.get_joy_name(device), android_axes)
	if mapping.is_empty():
		mapping = build(guid, Input.get_joy_name(device), layout)
	Input.add_joy_mapping(mapping, true)
	_applied[device] = mapping
	return true


## Mapeamento instalado pelo NOVA neste controle ("" se nenhum).
static func get_applied_mapping(device: int) -> String:
	return String(_applied.get(device, ""))


static func forget_device(device: int) -> void:
	_applied.erase(device)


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
