extends TestCase
## Confere os modelos reais usados pela câmera e pelo Arsenal.

const INSPECTION := preload("res://ui/lobby/weapon_workbench_preview.gd")
const IDS: Array[StringName] = [&"lumen", &"vesper", &"relay", &"zephyr_pulse", &"caldera", &"meridian", &"nemesis_vortex"]
const ATLAS := "res://assets/models/weapons/atelier_marks/marcas.svg"


func test_seven_fictional_models_show_distinct_workshop_marks_in_game_and_arsenal() -> void:
	var marks := {}
	var preview := INSPECTION.new() as PanelContainer
	add_node(preview)
	preview.size = Vector2(600, 212)
	var prior_detail := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	for id: StringName in IDS:
		var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		check(weapon != null, "definição de " + String(id))
		if weapon == null:
			continue
		var scene := load(weapon.model_scene_path) as PackedScene
		check(scene != null, "cena do modelo de " + String(id))
		if scene == null:
			continue
		var live := scene.instantiate() as Node3D
		add_node(live)
		var mark := live.get_node_or_null("MarcaAtelie") as MeshInstance3D
		check(mark != null and mark.mesh != null and mark.visible, "marca integrada em " + String(id))
		if mark == null or mark.mesh == null:
			continue
		check(not marks.has(mark.mesh.resource_path), "a malha de marca não é compartilhada: " + String(id))
		marks[mark.mesh.resource_path] = true
		check(mark.mesh.get_aabb().size.y < 0.04, "placa externa fina")
		var surface := mark.get_active_material(0) as StandardMaterial3D
		check(surface != null and surface.albedo_texture != null and surface.albedo_texture.resource_path == ATLAS,
			"usa o atlas pequeno de marcação")
		check(live.get_node_or_null("SightAnchor") is Marker3D and live.get_node_or_null("GripRight") is Marker3D
			and live.get_node_or_null("Muzzle") is Marker3D, "a decóracao não substitui os três encaixes")
		for state: bool in [false, true]:
			GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, state)
			check(mark.get_active_material(0) == surface, "o acabamento Standard/Ultra mantém o contraste da marca")
		preview.show_weapon(weapon)
		var inspect := preview.find_child("MarcaAtelie", true, false) as MeshInstance3D
		check(inspect != null and inspect.mesh == mark.mesh, "Arsenal carrega o mesmo acabamento real")
		live.queue_free()
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, prior_detail)
	check_eq(marks.size(), 7, "cada um de sete modelos tem acabamento próprio")
	var atlas := load(ATLAS) as Texture2D
	check(atlas != null and atlas.get_width() == 1024 and atlas.get_height() == 256, "atlas otimizado para Android")

