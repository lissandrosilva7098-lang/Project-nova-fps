extends Node3D
## Acabamento dos módulos de campo. Conserva emissivos, o pivô de recarga
## e os materiais originais de peças sem mapa de desgaste.

const LIGHT_NORMAL := preload("res://assets/materials/atelier_finish/field_coat_512_normal.webp")
const LIGHT_ROUGH := preload("res://assets/materials/atelier_finish/field_coat_512_rough.webp")
const METAL_NORMAL := preload("res://assets/materials/refinamento_aurora/metal012_normal.webp")
const METAL_ROUGH := preload("res://assets/materials/refinamento_aurora/metal012_rough.webp")

# cor, metalness, rugosidade, peso da normal. Carcaça de cerâmica/pintura
# em contraste com bordas usinadas, polímero e pequenos pontos de cor.
const SWATCHES := {
	"grafite óxido": ["40484e", 0.28, 0.70, 0.15],
	"cerâmica azul ardósia": ["456e79", 0.08, 0.73, 0.17],
	"titânio queimado": ["83877f", 0.59, 0.49, 0.22],
	"bronze das aletas": ["99683d", 0.52, 0.54, 0.20],
	"grafite polido a seco": ["455152", 0.28, 0.64, 0.13],
	"cerâmica porcelana zéfiro": ["a1aeb1", 0.08, 0.70, 0.16],
	"titânio polido claro": ["8b9c9f", 0.60, 0.45, 0.20],
	"pintura azul ultramar": ["394e72", 0.08, 0.66, 0.12],
	"alerta coral": ["ba613f", 0.07, 0.70, 0.12],
	"titânio cetim": ["899493", 0.48, 0.52, 0.17],
	"grafite estrutural": ["4b535a", 0.19, 0.65, 0.14],
	"cerâmica petróleo": ["486765", 0.06, 0.69, 0.17],
	"âmbar oxidado": ["af7248", 0.32, 0.62, 0.13],
	"grafite_naval": ["435157", 0.25, 0.66, 0.14],
	"grafite_basalto": ["343d44", 0.29, 0.70, 0.13],
	"ceramica_cinzapolar": ["6d797a", 0.08, 0.68, 0.16],
	"ceramica_gelo": ["a8ad9d", 0.07, 0.71, 0.15],
	"titanio_pardo": ["879090", 0.55, 0.51, 0.19],
	"esmalte_carmim": ["8c4f44", 0.12, 0.66, 0.13],
}
const CALDERA := {
	"grafite_naval": "535856",
	"ceramica_cinzapolar": "777470",
	"ceramica_gelo": "9b9185",
	"esmalte_carmim": "ad593e",
}
const MERIDIAN := {
	"grafite_naval": "485955",
	"ceramica_cinzapolar": "6e7b76",
	"ceramica_gelo": "a7b2a6",
	"esmalte_carmim": "7c4147",
}

@export_enum("relay", "zephyr_pulse", "vesper", "caldera", "meridian")
var profile := "relay"

static var _materials: Dictionary = {}
var _surfaces: Array[Dictionary] = []


func _ready() -> void:
	for branch_name in ["Core", "Magazine"]:
		var branch := get_node_or_null(branch_name)
		if branch == null:
			continue
		for node in branch.find_children("*", "MeshInstance3D", true, false):
			var part := node as MeshInstance3D
			if part.mesh == null:
				continue
			for slot in part.mesh.get_surface_count():
				var original := part.get_active_material(slot) as StandardMaterial3D
				if original == null or original.emission_enabled:
					continue
				var name_key := original.resource_name.get_slice(".", 0).to_lower()
				if not SWATCHES.has(name_key):
					continue
				_surfaces.append({"node": part, "slot": slot, "source": original, "swatch": name_key})
	if _surfaces.is_empty():
		return
	GameSettings.setting_changed.connect(_on_setting_changed)
	_apply()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_ULTRA_TEXTURES:
		_apply()


func _apply() -> void:
	var ultra := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	if not ultra:
		for key: String in _materials.keys():
			if key.ends_with("/true"):
				_materials.erase(key)
	for entry in _surfaces:
		var part: MeshInstance3D = entry["node"]
		if is_instance_valid(part):
			part.set_surface_override_material(entry["slot"], _finish(entry["source"], entry["swatch"], ultra))


func _finish(source: StandardMaterial3D, swatch_key: String, ultra: bool) -> StandardMaterial3D:
	var cache_key := "%s/%s/%s" % [profile, source.get_instance_id(), ultra]
	if _materials.has(cache_key):
		return _materials[cache_key] as StandardMaterial3D
	var mat := source.duplicate() as StandardMaterial3D
	var swatch: Array = SWATCHES[swatch_key]
	var overrides: Dictionary = CALDERA if profile == "caldera" else (MERIDIAN if profile == "meridian" else {})
	mat.albedo_color = Color.html(str(overrides.get(swatch_key, swatch[0])))
	mat.metallic = swatch[1]
	mat.roughness = swatch[2]
	mat.metallic_specular = 0.36
	var bare_metal := swatch_key.begins_with("tit") or swatch_key.begins_with("bronze")
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 6.0
	# Filme de manutenção corrido no comprimento; sem alongar lascas nas quinas.
	mat.uv1_scale = Vector3(6.0, 6.0, 5.0) if bare_metal else Vector3(4.5, 4.5, 3.8)
	mat.normal_enabled = true
	mat.normal_texture = METAL_NORMAL if bare_metal else LIGHT_NORMAL
	mat.normal_scale = swatch[3]
	mat.roughness_texture = METAL_ROUGH if bare_metal else LIGHT_ROUGH
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	# StandardMaterial3D multiplica o mapa pelo fator. Os mapas de pintura já são
	# normalizados para fornecer a maior parte da rugosidade; mantenha metal seco.
	if not bare_metal:
		mat.roughness = clampf(float(swatch[2]) / 0.70, 0.80, 1.0)
	if ultra:
		# Caminhos completos permitem validar os três mapas no CI, sem
		# pré-carregar texturas 2K quando o preset leve estiver ativo.
		mat.albedo_texture = load("res://assets/materials/refinamento_aurora/alloy_2k_color.webp" if bare_metal else "res://assets/materials/atelier_finish/field_coat_2k_color.webp") as Texture2D
		mat.normal_texture = load("res://assets/materials/refinamento_aurora/alloy_2k_normal.webp" if bare_metal else "res://assets/materials/atelier_finish/field_coat_2k_normal.webp") as Texture2D
		mat.roughness_texture = load("res://assets/materials/refinamento_aurora/alloy_2k_rough.webp" if bare_metal else "res://assets/materials/atelier_finish/field_coat_2k_rough.webp") as Texture2D
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if bare_metal:
			mat.roughness = 0.88
	_materials[cache_key] = mat
	return mat
