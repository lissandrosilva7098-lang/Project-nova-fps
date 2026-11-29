class_name LobbyTestSupport
extends RefCounted
## Apoio dos testes que passam pelo ENTRAR/lobby: o caminho real cria ou carrega o
## save do slot ativo, então os testes guardam os arquivos do slot (o save real de
## quem roda os testes) e os devolvem intactos no fim.

const SLOT := 1


static func slot_file_paths() -> PackedStringArray:
	var base := SaveManager.get_slot_path(SLOT)
	return PackedStringArray([base, base + SaveFileIO.BACKUP_SUFFIX, base + SaveFileIO.TEMP_SUFFIX])


## {caminho: bytes} dos arquivos do slot que existem agora, e o slot ativo.
static func backup() -> Dictionary:
	var files := {}
	for path: String in slot_file_paths():
		if FileAccess.file_exists(path):
			files[path] = FileAccess.get_file_as_bytes(path)
	return {"files": files, "active": SaveManager.get_active_slot()}


static func restore(saved: Dictionary) -> void:
	for path: String in slot_file_paths():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	var files: Dictionary = saved.get("files", {})
	for path: String in files:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(files[path])
			file.close()
	# Volta o estado em memória ao do save restaurado (ou ao de "sem slot ativo").
	if int(saved.get("active", -1)) == SLOT and FileAccess.file_exists(SaveManager.get_slot_path(SLOT)):
		SaveManager.load_slot(SLOT)
	else:
		deactivate_slot()


## Esquece o slot ativo sem apagar nada (simula o jogo recém-aberto).
static func deactivate_slot() -> void:
	SaveManager.set(&"_active_slot", -1)
	SaveManager.set(&"_raw_sections", {})


## Apaga os arquivos do slot (primeira inicialização) e esquece o slot ativo.
static func remove_slot_files() -> void:
	for path: String in slot_file_paths():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	deactivate_slot()


## Tira a cena atual (os testes seguintes rodam sem cena, como antes) e despausa.
static func leave_current_scene(tree: SceneTree) -> void:
	tree.paused = false
	var current := tree.current_scene
	if current != null:
		tree.root.remove_child(current)
		current.queue_free()
	tree.current_scene = null
	SceneManager.set(&"_current_scene_id", &"")
	SceneManager.set(&"_current_params", {})
	# Estado de "fora do mundo", como ao fim do antigo fluxo de entrada.
	GameManager.call(&"_set_state", GameState.Id.MAIN_MENU)
