extends SceneTree
## Exporta as malhas e materiais ativos do jogo, não um desenho por cima.
## godot --headless --path . --script res://tools/ui/export_weapon_icon_models.gd -- /tmp/nova-icon-models
## Opcional: --counter, para exportar apenas as ofertas/receitas com detalhes Ultra.

const COUNTER_IDS := ["vesper", "lumen", "relay", "meridian", "caldera", "crimson_katana", "vestigio_ion"]

const MODELS := {
	"nemesis_vortex": "res://weapons/models/nemesis_vortex_model.tscn",
	"zephyr_pulse": "res://weapons/models/zephyr_pulse_model.tscn",
	"vesper": "res://weapons/models/vesper_model.tscn",
	"lumen": "res://weapons/models/lumen_model.tscn",
	"relay": "res://weapons/models/relay_model.tscn",
	"meridian": "res://weapons/models/meridian_model.tscn",
	"caldera": "res://weapons/models/caldera_model.tscn",
	"crimson_katana": "res://assets/earth/crimson_katana.glb",
	"vestigio_ion": "res://assets/models/weapons/aurora/vestigio_ion.glb",
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var counter_only := args.size() == 2 and args[1] == "--counter"
	if (args.size() != 1 and not counter_only) or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		printerr("Forneça um diretório de saída.")
		quit(1)
		return
	if counter_only:
		root.get_node("GameSettings").set_value(&"graphics/ultra_textures", true)
	for id: String in MODELS:
		if counter_only and id not in COUNTER_IDS:
			continue
		var scene := load(MODELS[id]) as PackedScene
		if scene == null:
			quit(1)
			return
		var source := scene.instantiate() as Node3D
		root.add_child(source)
		var studio_mesh := Node3D.new()
		root.add_child(studio_mesh)
		for candidate: Node in source.find_children("*", "MeshInstance3D", true, false):
			var original := candidate as MeshInstance3D
			# O clarão do tiro também é uma malha, mas não faz parte da arma.
			if not original.is_visible_in_tree() or original.mesh == null:
				continue
			var copy := MeshInstance3D.new()
			var asset := original.mesh.duplicate() as Mesh
			for i in asset.get_surface_count():
				asset.surface_set_material(i, original.get_active_material(i))
			copy.mesh = asset
			copy.transform = source.global_transform.affine_inverse() * original.global_transform
			studio_mesh.add_child(copy)
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var error := document.append_from_scene(studio_mesh, state)
		if error == OK:
			error = document.write_to_filesystem(state, args[0].path_join(id + ".glb"))
		studio_mesh.free()
		source.free()
		if error != OK:
			printerr("Falha exportando %s (%d)." % [id, error])
			quit(1)
			return
		print("ÍCONE MODELO ", id)
	quit()



