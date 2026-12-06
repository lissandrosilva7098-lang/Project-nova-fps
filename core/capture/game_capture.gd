extends Node
## Captura o framebuffer do próprio jogo, sem a composição do Android.
## HUD/menus voltam ao estado anterior; não despausa a simulação.
signal capture_finished(success: bool, message: String)

const CAPTURE_GROUP := &"capture_ui"
const _STORAGE := preload("res://core/capture/capture_storage.gd")
const _BUSY := "Já há uma captura em andamento."
const _FAILED := "Não foi possível salvar a captura."

var _busy := false
var _toast: PanelContainer
var _toast_text: Label
var _toast_timer: Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_toast()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F12 \
			and GameManager.is_in_gameplay():
		get_viewport().set_input_as_handled()
		request_capture()


func request_capture() -> bool:
	if _busy:
		capture_finished.emit(false, _BUSY)
		return false
	if not GameManager.is_in_gameplay() or DisplayServer.get_name() == "headless":
		capture_finished.emit(false, _FAILED)
		return false
	_busy = true
	_capture_frame.call_deferred()
	return true


func _capture_frame() -> void:
	var tree := get_tree()
	var viewport := get_viewport()
	var scene := tree.current_scene
	var focus := viewport.gui_get_focus_owner()
	var hidden := hide_capture_layers(tree.get_nodes_in_group(CAPTURE_GROUP))
	_toast.hide()
	# A imagem só é lida depois do primeiro frame completo sem as camadas.
	await tree.process_frame
	await RenderingServer.frame_post_draw
	var image: Image = null
	if is_instance_valid(scene) and tree.current_scene == scene and GameManager.is_in_gameplay():
		image = viewport.get_texture().get_image()
	restore_capture_layers(hidden)
	if is_instance_valid(focus) and focus.is_visible_in_tree():
		focus.grab_focus()
	if image == null or image.is_empty():
		_finish(false, _FAILED)
		return
	var timestamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var filename := "NOVA_%s_%d.png" % [timestamp, Time.get_ticks_msec()]
	var result := _STORAGE.save(image, filename)
	if result.is_empty():
		_finish(false, _FAILED)
		return
	var location := String(result["location"])
	if not OS.has_feature("android") and not bool(result["gallery"]):
		location = ProjectSettings.globalize_path(location)
	var text := "PNG %d × %d salvo em %s" % [image.get_width(), image.get_height(), location]
	if bool(result["gallery"]):
		text += "\n" + filename
	elif OS.has_feature("android"):
		text = "Galeria indisponível. PNG guardado na pasta privada do NOVA.\n" + filename
	_finish(true, text)


func _finish(success: bool, text: String) -> void:
	_busy = false
	capture_finished.emit(success, text)
	_toast_text.text = text
	_toast.show()
	_toast_timer.start()


## Guarda inclusive camadas que já estavam invisíveis, sem mudar seus filhos.
static func hide_capture_layers(layers: Array[Node]) -> Array[Dictionary]:
	var snapshot: Array[Dictionary] = []
	for node: Node in layers:
		if node is CanvasLayer or node is CanvasItem:
			snapshot.append({"layer": weakref(node), "visible": bool(node.get(&"visible"))})
			node.set(&"visible", false)
	return snapshot


static func restore_capture_layers(snapshot: Array[Dictionary]) -> void:
	for previous: Dictionary in snapshot:
		var node: Object = previous.layer.get_ref()
		if is_instance_valid(node):
			node.set(&"visible", bool(previous.visible))


func _create_toast() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 250
	add_child(layer)
	_toast = PanelContainer.new()
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.position = Vector2(24, 26)
	_toast.hide()
	layer.add_child(_toast)
	var padding := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		padding.add_theme_constant_override(StringName("margin_" + side), 11)
	padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_child(padding)
	_toast_text = Label.new()
	_toast_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_text.add_theme_font_size_override(&"font_size", 16)
	_toast_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_text.custom_minimum_size = Vector2(380, 0)
	padding.add_child(_toast_text)
	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.wait_time = 4.2
	_toast_timer.timeout.connect(_toast.hide)
	add_child(_toast_timer)
