class_name MenuPalette
extends RefCounted
## Cores da interface, sem afetar raridade, alertas ou o HUD de combate.

const BLACK := Color.BLACK
const TEXT := Color.WHITE
const MUTED := Color("#c2c2c2")
const SURFACE := Color("#0b0b0b")
const HOVER := Color("#181818")
const PRESSED := Color("#242424")
const EDGE := Color("#454545")
const RED := Color("#ff535f")
const ICON_COLORS := {
	"red": RED,
	"cyan": Color("#63ddec"),
	"green": Color("#91e592"),
	"purple": Color("#d0a4ff"),
	"amber": Color("#ffc473"),
	"white": TEXT,
}


static func accent() -> Color:
	if GameSettings.get_spec(SettingKeys.INTERFACE_ICON_ACCENT) == null:
		return RED
	return color_for(GameSettings.get_string(SettingKeys.INTERFACE_ICON_ACCENT))


static func color_for(id: String) -> Color:
	return ICON_COLORS.get(id, RED) as Color


static func style_icon(button: Button, tone: Color) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
		button.add_theme_color_override("icon_%s_color" % state, tone)
	button.add_theme_color_override(&"icon_disabled_color", Color(tone, 0.45))
