extends TestCase

const Preview := preload("res://ui/lobby/weapon_workbench_preview.gd")
const ORIGINAL_IDS := [
	&"caldera", &"challenger", &"codreanu", &"crimson_katana", &"eclipse_glaive",
	&"fio_boreal", &"hitpoints", &"lumen", &"meridian", &"nemesis_vortex", &"point",
	&"relay", &"vesper", &"vestigio_ion", &"zephyr_pulse",
]


func test_every_registered_catalog_weapon_loads_a_distinct_authored_model() -> void:
	var view := Preview.new()
	add_node(view)
	var seen: Dictionary = {}
	var loaded_ids: Array[StringName] = []
	var playable := 0
	var pending := 0
	var counts: Array[String] = []
	for entry: GameDefinition in DataRegistry.get_all(ItemDefinition.CATEGORY):
		var item := entry as ItemDefinition
		if item == null or not LoadoutSlots.is_weapon_slot(item.slot):
			continue
		var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, item.weapon_id) as WeaponDefinition
		var still_pending := item.has_tag(ItemDefinition.TAG_PENDING_WEAPON)
		if still_pending:
			pending += 1
			check(weapon == null and not item.inspection_scene_path.is_empty(),
				"%s tem só inspeção enquanto o combate estiver pendente" % item.id)
		else:
			playable += 1
			check(weapon != null, "%s tem definição jogável" % item.id)
		view.show_weapon(weapon, item)
		var root := view.find_child("InspectionModelRoot", true, false) as Node3D
		var model := root.get_child(0) as Node3D if root != null and root.get_child_count() == 1 else null
		check(model != null, "%s carrega como modelo real na prévia do Arsenal" % item.id)
		if model == null:
			continue
		check(not model.scene_file_path.is_empty() and not seen.has(model.scene_file_path),
			"%s não reutiliza o modelo genérico de outra arma" % item.id)
		seen[model.scene_file_path] = true
		loaded_ids.append(item.id)
		var authored_triangles := 0
		for mesh_node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := mesh_node.mesh as ArrayMesh
			if mesh == null:
				continue
			for surface in mesh.get_surface_count():
				if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
					continue
				var arrays := mesh.surface_get_arrays(surface)
				var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
				var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
				authored_triangles += floori(float(indices.size() if not indices.is_empty() else vertices.size()) / 3.0)
		check(authored_triangles >= 350, "%s usa malha artística, não só primitivas" % item.id)
		counts.append("%s=%d" % [item.id, authored_triangles])
	for original: StringName in ORIGINAL_IDS:
		check(loaded_ids.has(original), "%s continua no catálogo com modelo" % original)
	check_eq(pending, 0, "nenhuma arma existente continua em prévia sem uso no jogo")
	check_eq(playable, DataRegistry.get_all(WeaponDefinition.CATEGORY).size(), "todas as definições pertencem ao inventário")
	print("NOVA_CATALOGO_MODELOS ", playable, " jogáveis, ", pending, " pendentes: ", counts)


func test_all_playable_weapons_have_updated_transparent_hud_art() -> void:
	var icon_paths: Dictionary = {}
	for entry: GameDefinition in DataRegistry.get_all(WeaponDefinition.CATEGORY):
		var weapon := entry as WeaponDefinition
		var texture := GameplayHud.icon_for(weapon)
		check(texture != null and texture.resource_path == weapon.icon_path and not icon_paths.has(weapon.icon_path),
			"%s usa o próprio ícone, não o fallback do HUD" % weapon.id)
		icon_paths[weapon.icon_path] = true
		if texture != null:
			var icon := texture.get_image()
			check(icon.get_size() == Vector2i(448, 252) and icon.get_used_rect().size.x > 80 and icon.is_invisible() == false,
				"%s tem silhueta nítida e legível no formato do HUD" % weapon.id)
			check(icon.get_pixel(0, 0).a < 0.01, "sem fundo chapado de inventário")
