extends TestCase
## Testes sem superfícies de render no CI: visibilidade e armazenamento do PNG.

const CAPTURE := preload("res://core/capture/game_capture.gd")
const STORAGE := preload("res://core/capture/capture_storage.gd")


func test_capture_layers_restore_initial_visibility() -> void:
	var shown := CanvasLayer.new()
	var hidden := CanvasLayer.new()
	var control := Control.new()
	var world := Node3D.new()
	shown.show()
	hidden.hide()
	control.show()
	add_node(shown)
	add_node(hidden)
	add_node(control)
	add_node(world)
	var layers: Array[Node] = [shown, hidden, control, world]
	var snapshot := CAPTURE.hide_capture_layers(layers)
	check_eq(snapshot.size(), 3, "só camadas e controles da interface entram na captura")
	check(not shown.visible and not hidden.visible and not control.visible and world.visible,
		"HUD, pausa ou controles somem sem suprimir a cena 3D")
	CAPTURE.restore_capture_layers(snapshot)
	check(shown.visible and not hidden.visible and control.visible, "restaura estados individuais")
	snapshot = CAPTURE.hide_capture_layers(layers)
	hidden.free()
	CAPTURE.restore_capture_layers(snapshot)
	check(shown.visible and control.visible, "não acessa camada já destruída na transição")


func test_capture_saves_lossless_png_and_rejects_paths() -> void:
	var img := Image.create_empty(36, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.9, 0.2, 0.4, 1.0))
	img.set_pixel(4, 8, Color.WHITE)
	var directory := "user://CapturasTest_%d" % Time.get_ticks_usec()
	check_eq(STORAGE.save_local(img, "../outside.png", directory), "", "rejeita caminho no nome")
	check_eq(STORAGE.save_local(Image.new(), "vazia.png", directory), "", "rejeita captura vazia")
	var path := STORAGE.save_local(img, "teste.png", directory)
	check(not path.is_empty() and FileAccess.file_exists(path), "fallback salva PNG de verdade")
	if path.is_empty():
		return
	var reloaded := Image.load_from_file(path)
	check(reloaded != null and reloaded.get_size() == Vector2i(36, 18), "arquivo abre com a resolução preservada")
	check(reloaded != null and reloaded.get_pixel(4, 8) == Color.WHITE, "não limita luminosidade no salvamento")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(directory))
