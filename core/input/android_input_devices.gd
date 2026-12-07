class_name AndroidInputDevices
extends RefCounted
## Lista os dispositivos de entrada que o PRÓPRIO ANDROID enxerga (camada 1 do
## diagnóstico do controle), pela API `android.view.InputDevice`, sem plugin:
## usa o `JavaClassWrapper` do Godot.
##
## Serve para separar as camadas quando um controle "não funciona":
## 1. Android: o aparelho vê o controle? Como ele se apresenta (controle,
##    teclado, mouse)? Se o G5 Pro aparece só como teclado/mouse, ele está em um
##    modo de mapeamento para toques e nenhum jogo o recebe como controle.
## 2. Godot: o motor só registra como controle o dispositivo que o Android
##    declara com fonte GAMEPAD ou JOYSTICK (`GodotInputHandler.onInputDeviceAdded`).
##    Botões de um aparelho com fonte de jogo que NÃO foi registrado são
##    descartados em silêncio pelo motor.
## 3. Mapeamento e 4. ações do jogo: ver `InputDiagnostics`.
##
## Fora do Android devolve uma lista vazia e `is_available()` falso.

const SOURCE_KEYBOARD := 0x00000101
const SOURCE_DPAD := 0x00000201
const SOURCE_GAMEPAD := 0x00000401
const SOURCE_TOUCHSCREEN := 0x00001002
const SOURCE_MOUSE := 0x00002002
const SOURCE_STYLUS := 0x00004002
const SOURCE_TRACKBALL := 0x00010004
const SOURCE_MOUSE_RELATIVE := 0x00020004
const SOURCE_TOUCHPAD := 0x00100008
const SOURCE_JOYSTICK := 0x01000010
const SOURCE_SENSOR := 0x04000000

const KEYBOARD_TYPE_NONE := 0
const KEYBOARD_TYPE_NON_ALPHABETIC := 1
const KEYBOARD_TYPE_ALPHABETIC := 2

## Nomes que o Godot ignora mesmo com fonte de controle (leitores de digital).
const GODOT_IGNORE_LIST: Array[String] = ["uinput-fpc", "uinput-goodix", "uinput-synaptics"]

const _SOURCE_NAMES := [
	[SOURCE_JOYSTICK, "JOYSTICK"], [SOURCE_GAMEPAD, "GAMEPAD"], [SOURCE_DPAD, "DPAD"],
	[SOURCE_KEYBOARD, "TECLADO"], [SOURCE_MOUSE, "MOUSE"], [SOURCE_MOUSE_RELATIVE, "MOUSE_REL"],
	[SOURCE_TOUCHPAD, "TOUCHPAD"], [SOURCE_TOUCHSCREEN, "TELA_TOQUE"], [SOURCE_STYLUS, "CANETA"],
	[SOURCE_TRACKBALL, "TRACKBALL"], [SOURCE_SENSOR, "SENSOR"],
]


static func is_available() -> bool:
	return OS.get_name() == "Android"


## `(sources & source) == source`, como `InputDevice.supportsSource`.
static func supports(sources: int, source: int) -> bool:
	return (sources & source) == source


## Nomes legíveis das fontes de um dispositivo ("GAMEPAD|JOYSTICK|TECLADO").
static func describe_sources(sources: int) -> String:
	var names := PackedStringArray()
	for pair: Array in _SOURCE_NAMES:
		if supports(sources, int(pair[0])):
			names.append(String(pair[1]))
	if names.is_empty():
		names.append("0x%x" % sources)
	return "|".join(names)


## Verdadeiro se o Godot registraria este dispositivo como controle.
static func godot_would_register(info: Dictionary) -> bool:
	var sources := int(info.get("sources", 0))
	if not supports(sources, SOURCE_GAMEPAD) and not supports(sources, SOURCE_JOYSTICK):
		return false
	return not GODOT_IGNORE_LIST.has(String(info.get("name", "")))


## Verdadeiro se o dispositivo parece um controle (físico, externo, ou com
## fonte de jogo), para destacar no diagnóstico.
static func looks_like_gamepad(info: Dictionary) -> bool:
	var sources := int(info.get("sources", 0))
	if godot_would_register(info):
		return true
	var name := String(info.get("name", "")).to_lower()
	for hint: String in ["machenike", "gamepad", "controller", "xbox", "joy", "g5", "pad", "gamesir", "8bitdo"]:
		if name.contains(hint):
			return true
	return supports(sources, SOURCE_DPAD) and bool(info.get("external", false))


## Busca barata para o HUD: não consulta nomes de eixos nem dados de diagnóstico.
static func has_mouse_pointer() -> bool:
	if not is_available():
		return false
	var input_device: Object = JavaClassWrapper.wrap("android.view.InputDevice")
	if input_device == null:
		return false
	var ids: Variant = input_device.call("getDeviceIds")
	if ids == null:
		return false
	for id: int in ids:
		var device: Object = input_device.call("getDevice", id)
		if device == null:
			continue
		var sources := int(_safe_call(device, "getSources", 0))
		# O desktop do fabricante pode criar um touchpad virtual legítimo.
		if supports(sources, SOURCE_MOUSE) or supports(sources, SOURCE_MOUSE_RELATIVE) \
				or supports(sources, SOURCE_TOUCHPAD):
			return true
	return false


static func has_keyboard_or_gamepad() -> bool:
	if not is_available():
		return false
	var input_device: Object = JavaClassWrapper.wrap("android.view.InputDevice")
	if input_device == null:
		return false
	var ids: Variant = input_device.call("getDeviceIds")
	if ids == null:
		return false
	for id: int in ids:
		var device: Object = input_device.call("getDevice", id)
		if device == null or bool(_safe_call(device, "isVirtual", true)):
			continue
		var sources := int(_safe_call(device, "getSources", 0))
		if supports(sources, SOURCE_KEYBOARD) and int(_safe_call(device, "getKeyboardType", 0)) == KEYBOARD_TYPE_ALPHABETIC:
			return true
		if godot_would_register({"sources": sources, "name": str(_safe_call(device, "getName", ""))}):
			return true
	return false


## Lista `[{id, name, sources, sources_text, vendor, product, external, virtual,
## keyboard_type, axes, godot_registers}]`. Vazia fora do Android ou se a API
## não responder (o diagnóstico mostra o motivo).
static func list_devices() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if OS.get_name() != "Android":
		return result
	var input_device: Object = JavaClassWrapper.wrap("android.view.InputDevice")
	if input_device == null:
		return result
	var ids: Variant = input_device.call("getDeviceIds")
	if ids == null:
		return result
	for id: int in ids:
		var device: Object = input_device.call("getDevice", id)
		if device == null:
			continue
		result.append(_describe_device(id, device))
	return result


static func _describe_device(id: int, device: Object) -> Dictionary:
	var sources := int(_safe_call(device, "getSources", 0))
	var info := {
		"id": id,
		"name": str(_safe_call(device, "getName", "?")),
		"sources": sources,
		"sources_text": describe_sources(sources),
		"vendor": int(_safe_call(device, "getVendorId", 0)),
		"product": int(_safe_call(device, "getProductId", 0)),
		"external": bool(_safe_call(device, "isExternal", false)),
		"virtual": bool(_safe_call(device, "isVirtual", false)),
		"keyboard_type": int(_safe_call(device, "getKeyboardType", 0)),
		"axes": _list_axes(device),
		"joystick_axes": _list_axes(device, true),
	}
	info["godot_registers"] = godot_would_register(info)
	return info


## Eixos do dispositivo. Com `only_game_sources`, só os de fonte JOYSTICK/GAMEPAD,
## como o Godot faz ao numerar os eixos (`GodotInputHandler.onInputDeviceAdded`).
static func _list_axes(device: Object, only_game_sources: bool = false) -> PackedInt32Array:
	var axes := PackedInt32Array()
	var ranges: Variant = _safe_call(device, "getMotionRanges", null)
	if not ranges is Object:
		return axes
	var count := int(_safe_call(ranges, "size", 0))
	for index in count:
		var motion_range: Variant = _safe_call(ranges, "get", null, [index])
		if motion_range is Object:
			if only_game_sources and not bool(_safe_call(motion_range, "isFromSource", false, [SOURCE_JOYSTICK])) \
					and not bool(_safe_call(motion_range, "isFromSource", false, [SOURCE_GAMEPAD])):
				continue
			var axis := int(_safe_call(motion_range, "getAxis", -1))
			if axis >= 0 and not axes.has(axis):
				axes.append(axis)
	axes.sort()
	return axes


static func _safe_call(target: Object, method: String, fallback: Variant, args: Array = []) -> Variant:
	if target == null:
		return fallback
	var value: Variant = target.callv(method, args)
	return fallback if value == null else value


## Texto de uma linha para o diagnóstico.
static func describe_device(info: Dictionary) -> String:
	var keyboard := ["sem teclado", "teclado não alfabético", "teclado alfabético"]
	var keyboard_type := int(info.get("keyboard_type", 0))
	return "#%d '%s' fontes=%s vid=%04x pid=%04x %s%s %s eixos=%s → Godot %s" % [
		int(info.get("id", -1)), String(info.get("name", "?")), String(info.get("sources_text", "")),
		int(info.get("vendor", 0)), int(info.get("product", 0)),
		"externo" if bool(info.get("external", false)) else "interno",
		" virtual" if bool(info.get("virtual", false)) else "",
		keyboard[keyboard_type] if keyboard_type >= 0 and keyboard_type < keyboard.size() else "?",
		str(Array(info.get("axes", PackedInt32Array()))),
		"REGISTRA como controle" if bool(info.get("godot_registers", godot_would_register(info))) else "NÃO registra como controle",
	]
