extends Node3D
## Superfícies compartilhadas entre as armas Aurora e a inspeção.
## A projeção é local em metros e preserva as tintas e emissivos do modelo.

const DIR := "res://assets/materials/refinamento_aurora/"
const NORMAL := preload("res://assets/materials/refinamento_aurora/metal012_normal.webp")
const ROUGH := preload("res://assets/materials/refinamento_aurora/metal012_rough.webp")
@export var compact_magazine_finish := false

static var _finishes: Dictionary = {}
var _surfaces: Array[Dictionary] = []


func _ready() -> void:
	var authored_core := get_node_or_null(^"Core") as Node3D
	if authored_core == null:
		return
	_collect(authored_core)
	if compact_magazine_finish:
		var magazine := get_node_or_null(^"Magazine") as Node3D
		if magazine != null:
			_collect(magazine, true)
	if not _surfaces.is_empty():
		GameSettings.setting_changed.connect(_on_setting_changed)
		_apply()


func _collect(root: Node3D, is_magazine: bool = false) -> void:
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.push_front(root)
	for node: Node in meshes:
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for slot in part.mesh.get_surface_count():
			var original := part.get_active_material(slot) as StandardMaterial3D
			if original == null or original.emission_enabled:
				continue
			var paint := str(original.resource_name).get_slice(".", 0).to_lower()
			if is_magazine and paint.begins_with("graf"):
				paint = "grafite carregador lúmen"
			elif compact_magazine_finish and part.name == &"Receiver" and paint.begins_with("cer"):
				paint = "cerâmica ranhura lúmen"
			if paint.begins_with("tit") or paint.begins_with("graf") or paint.begins_with("cer") or _has_field_palette(paint):
				_surfaces.append({"part": part, "slot": slot, "source": original, "paint": paint})


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_ULTRA_TEXTURES:
		_apply()


func _apply() -> void:
	var detailed := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	# Não mantenha os mapas 2K na VRAM quando os jogadores voltam ao preset baixo.
	if not detailed:
		for key: String in _finishes.keys():
			if key.ends_with("/true"):
				_finishes.erase(key)
	for entry: Dictionary in _surfaces:
		var part: MeshInstance3D = entry["part"]
		if is_instance_valid(part):
			part.set_surface_override_material(entry["slot"], _finish(entry["source"], entry["paint"], detailed))


static func _has_field_palette(paint: String) -> bool:
	return paint in ["grafite polido a seco", "cerâmica porcelana zéfiro",
		"alerta coral", "pintura azul ultramar", "grafite óxido",
		"cerâmica azul ardósia", "registro ambar"]


static func _finish(source: StandardMaterial3D, paint: String, detailed: bool) -> StandardMaterial3D:
	var key := "%s/%s/%s" % [source.get_instance_id(), paint, detailed]
	if _finishes.has(key):
		return _finishes[key] as StandardMaterial3D
	var material := source.duplicate() as StandardMaterial3D
	var alloy := paint.begins_with("tit")
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * (5.8 if alloy else 4.2)
	material.uv1_triplanar_sharpness = 5.0
	material.normal_enabled = true
	material.normal_texture = NORMAL
	material.normal_scale = 0.29 if alloy else 0.16
	material.roughness_texture = ROUGH
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness = maxf(source.roughness, 0.49) if alloy else 0.58
	# Metal acetinado espalha o reflexo sem trocar a cor de identificação.
	# Cerâmica clara continua clara, mas não vira branco estourado em inspeção.
	var base := source.albedo_color
	var light_value := base.get_luminance()
	var glaze := lerpf(0.98, 0.77, smoothstep(0.17, 0.62, light_value))
	if paint.begins_with("cer"):
		material.metallic = 0.0
		material.roughness = 0.68
		material.metallic_specular = 0.27
		glaze = minf(glaze, 0.87)
	elif alloy:
		material.metallic = minf(source.metallic, 0.66)
		material.metallic_specular = 0.36
	else:
		material.metallic_specular = 0.33
	material.albedo_color = Color(base.r * glaze, base.g * glaze, base.b * glaze, base.a)
	# Keep the original NOVA pieces but improve separation of their materials
	# in the actual first-person view. Indicators remain painted, not emissive.
	match paint:
		"grafite carregador lúmen":
			# Aço escurecido com ranhuras visíveis, não brilho plástico.
			material.albedo_color = Color(0.31, 0.35, 0.40)
			material.metallic = 0.28
			material.metallic_specular = 0.35
		"cerâmica ranhura lúmen":
			material.albedo_color = Color(0.28, 0.34, 0.41)
			material.metallic = 0.0
		"grafite polido a seco", "grafite óxido":
			material.albedo_color = Color(0.24, 0.29, 0.35)
			material.metallic = 0.16
		"cerâmica porcelana zéfiro":
			material.albedo_color = Color(0.57, 0.66, 0.73)
		"cerâmica azul ardósia":
			material.albedo_color = Color(0.24, 0.41, 0.51)
		"pintura azul ultramar":
			material.albedo_color = Color(0.26, 0.39, 0.56)
		"alerta coral", "registro ambar":
			material.albedo_color = Color(0.77, 0.35, 0.16)
			material.metallic = 0.04
			material.roughness = 0.69
	if detailed:
		var prefix := DIR + ("alloy" if alloy else "paint") + "_2k_"
		material.albedo_texture = load(prefix + "color.webp") as Texture2D
		material.normal_texture = load(prefix + "normal.webp") as Texture2D
		material.roughness_texture = load(prefix + "rough.webp") as Texture2D
		material.roughness = 1.0
		material.normal_scale = 0.27 if alloy else 0.17
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_finishes[key] = material
	return material

