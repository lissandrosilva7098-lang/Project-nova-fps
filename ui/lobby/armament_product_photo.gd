extends Control
## Foto de bancada das mesmas malhas escolhidas pelo inventário, sem a câmera
## em tempo real. A textura possui alfa e não pinta um painel sobre a arma.

const PHOTO_FOLDER := "res://assets/ui/armament"

var _photo := TextureRect.new()
var _fallback := Label.new()
var _id: StringName


func _init() -> void:
	custom_minimum_size.y = 322.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo.name = "ProductImage"
	_photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_photo)

	_fallback.name = "ProductImageUnavailable"
	_fallback.text = "Imagem de catálogo indisponível"
	_fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fallback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fallback.add_theme_color_override(&"font_color", LobbyStyle.MUTED)
	_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback.hide()
	add_child(_fallback)


func show_weapon(id: StringName) -> void:
	if id == _id:
		return
	_id = id
	var path := "%s/%s.webp" % [PHOTO_FOLDER, String(id)]
	_photo.texture = load(path) as Texture2D if id != &"" and ResourceLoader.exists(path, "Texture2D") else null
	_fallback.visible = id != &"" and _photo.texture == null

