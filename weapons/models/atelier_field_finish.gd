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
# Folgas, quinas de encaixe e apoios: cada tipo mantém sua resposta
# sem repetir a mesma aspereza da tinta da carcaça.
const CONTACT := {
	"encaixe fosfatizado": [0.20, 0.69, 0.10],
	"friso acetinado": [0.55, 0.45, 0.19],
	"polímero de empunhadura": [0.015, 0.88, 0.08],
	"polímero texturizado": [0.015, 0.87, 0.09],
	"polímero fosco": [0.015, 0.87, 0.08],
	"elastomero_escuro": [0.012, 0.88, 0.09],
}
# Frisos em ligas distintas, mas sem tornar a cor um emissivo.
const SATIN_TINTS := {
	"relay": "928b76",        # bronze envelhecido dos contatos
	"zephyr_pulse": "899ba2", # titânio frio próximo da porcelana
	"vesper": "919d9b",       # aço níquel para separar da cerâmica petróleo
	"caldera": "9f8973",      # metal quente sem mexer nos avisos coral
	"meridian": "8c9b8f",     # liga cinza-oliva junto à aramida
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
				if not SWATCHES.has(name_key) and not CONTACT.has(name_key):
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
	var preset_key := "contact" if CONTACT.has(swatch_key) else str(ultra)
	var cache_key := "%s/%s/%s" % [profile, source.get_instance_id(), preset_key]
	if _materials.has(cache_key):
		return _materials[cache_key] as StandardMaterial3D
	var mat := source.duplicate() as StandardMaterial3D
	if CONTACT.has(swatch_key):
		_contact_finish(mat, swatch_key)
		_materials[cache_key] = mat
		return mat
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
	# Nos manípulos de liga escovada a normal quebra o brilho sem vitrificar.
	mat.normal_scale = float(swatch[3]) * (1.14 if bare_metal else 0.88)
	mat.roughness_texture = METAL_ROUGH if bare_metal else LIGHT_ROUGH
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	# StandardMaterial3D multiplica o mapa pelo fator. Os mapas de pintura já são
	# normalizados para fornecer a maior parte da rugosidade; mantenha metal seco.
	# A mediana dos mapas leves fica perto de 0,68/0,69. Normalize
	# antes do filtro para não ter a mesma peça opaca ou espelhada entre presets.
	mat.roughness = clampf(float(swatch[2]) / (0.69 if bare_metal else 0.68), 0.58, 1.0)
	if ultra:
		# Caminhos completos permitem validar os três mapas no CI, sem
		# pré-carregar texturas 2K quando o preset leve estiver ativo.
		mat.albedo_texture = load("res://assets/materials/refinamento_aurora/alloy_2k_color.webp" if bare_metal else "res://assets/materials/atelier_finish/field_coat_2k_color.webp") as Texture2D
		mat.normal_texture = load("res://assets/materials/refinamento_aurora/alloy_2k_normal.webp" if bare_metal else "res://assets/materials/atelier_finish/field_coat_2k_normal.webp") as Texture2D
		mat.roughness_texture = load("res://assets/materials/atelier_finish/field_coat_2k_rough.webp") as Texture2D
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if bare_metal:
			# O mapa anterior de liga tinha mediana ~0,35 e mascarava a
			# diferença entre titânio, bronze e tinta com reflexos de cromo.
			mat.roughness = clampf(float(swatch[2]) / 0.65, 0.61, 1.0)
	_materials[cache_key] = mat
	return mat


func _contact_finish(mat: StandardMaterial3D, swatch_key: String) -> void:
	var settings: Array = CONTACT[swatch_key]
	var is_lip := swatch_key == "friso acetinado"
	mat.metallic = settings[0]
	mat.roughness = settings[1]
	mat.metallic_specular = 0.38 if is_lip else 0.24
	if is_lip:
		mat.albedo_color = Color.html(SATIN_TINTS.get(profile, "7b8990"))
	elif swatch_key == "encaixe fosfatizado":
		# Rebaixo do aro na direção oposta ao brilho do friso; o indicador
		# separa do corpo sem adicionar outro decalque ou luz.
		mat.albedo_color = Color.html("282f35")
	# Amostra só o micro-relevo já carregado. Não adiciona mapas maiores,
	# superfícies, texturas de cor ou um segundo passe para as peças de contato.
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 7.0
	mat.uv1_scale = Vector3(12.0, 12.0, 8.0) if is_lip else Vector3(18.0, 18.0, 14.0)
	mat.normal_enabled = true
	mat.normal_texture = METAL_NORMAL if is_lip else LIGHT_NORMAL
	mat.normal_scale = settings[2]
