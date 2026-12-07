extends TestCase
## Acabamento de primeira pessoa: valida as superfícies e o contrato do modelo,
## não a aparência em um dispositivo (esta depende da captura e da aprovação).

const LM := "res://weapons/models/lumen_model.tscn"
const VT := "res://weapons/models/nemesis_vortex_model.tscn"
const LM_PAINT_PREFIX := "res" + "://assets/materials/refinamento_aurora/paint_2k_"
const VT_SURFACE := "res://assets/materials/weapon_nemesis_shell.tres"


func test_field_forge_lumen_contract() -> void:
	var quality_key := SettingKeys.GRAPHICS_ULTRA_TEXTURES
	var saved_quality := GameSettings.get_bool(quality_key)
	GameSettings.set_value(quality_key, true)
	var model := _model(LM)

	if model == null:
		GameSettings.set_value(quality_key, saved_quality)
		return
	_check_marker(model, "GripRight", Vector3(0.0, -0.075, 0.015))
	_check_marker(model, "GripLeft", Vector3(-0.059, -0.087, 0.001))
	_check_marker(model, "SightAnchor", Vector3(0.0, 0.112, -0.036))
	_check_marker(model, "Muzzle", Vector3(0.0, 0.012, -0.2812))
	var tris := 0
	var surfaces := 0
	var coat: StandardMaterial3D = null
	var dynamic_slide := model.get_node_or_null("Core/Slide") as Node3D
	var magazine := model.get_node_or_null("Magazine") as Node3D
	check(dynamic_slide != null and magazine != null, "Módulo e cassete originais continuam independentes")
	if dynamic_slide == null:
		GameSettings.set_value(quality_key, saved_quality)
		return
	for node: Node in dynamic_slide.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for s in part.mesh.get_surface_count():
			surfaces += 1
			var arrays := part.mesh.surface_get_arrays(s)
			var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
			var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			tris += int((indices.size() if not indices.is_empty() else points.size()) / 3.0)
			var material := part.get_active_material(s) as StandardMaterial3D
			if material != null and material.resource_name.to_lower().contains("cerâmica resina polar lúmen"):
				coat = material
				check(not (arrays[Mesh.ARRAY_TANGENT] as PackedFloat32Array).is_empty(), "Revestimento Lúmen tem tangentes")
	check(tris >= 2500 and tris <= 4200, "Módulo móvel esculpido dentro do orçamento de malha")
	check(surfaces <= 8, "O módulo móvel limita a quantidade de superfícies")
	check(coat != null and coat.normal_enabled and coat.uv1_triplanar,
		"A cerâmica polar usa textura de relevo com projeção que acompanha os chanfros")
	if coat != null:
		for map in [coat.albedo_texture, coat.normal_texture, coat.roughness_texture]:
			check(map != null and map.resource_path.begins_with(LM_PAINT_PREFIX)
				and map.get_width() == 2048, "A cerâmica usa os mapas de acabamento compartilhados em Ultra")
	var receiver := model.get_node("Core") as Node3D
	var painted := false
	var body_tris := 0
	var body_surfaces := 0
	var found_aabb := false
	var body_bounds := AABB()
	var parts := receiver.find_children("*", "MeshInstance3D", true, false)
	if receiver is MeshInstance3D:
		parts.push_front(receiver)
	for node: Node in parts:
		var part := node as MeshInstance3D
		if part.mesh == null or dynamic_slide == part or dynamic_slide.is_ancestor_of(part):
			continue
		var aabb := (receiver.global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
		body_bounds = aabb if not found_aabb else body_bounds.merge(aabb)
		found_aabb = true
		for s in part.mesh.get_surface_count():
			body_surfaces += 1
			var material := part.get_active_material(s) as StandardMaterial3D
			painted = painted or (material != null and material.normal_enabled and material.roughness_texture != null)
			var arrays := part.mesh.surface_get_arrays(s)
			var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
			var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			body_tris += int((indices.size() if not indices.is_empty() else points.size()) / 3.0)
	check(painted, "O receptor conserva o acabamento PBR")
	check(body_tris >= 2500 and body_tris <= 3700, "O receptor afilado permanece no orçamento")
	check(body_surfaces <= 7, "O receptor limita a quantidade de superfícies")
	check(body_bounds.position.x >= -.033 and body_bounds.end.x <= .033
			and body_bounds.position.y >= -.143 and body_bounds.end.z <= .057,
			"O receptor não invade a folga da luva da Lúmen")
	GameSettings.set_value(quality_key, saved_quality)


func test_field_forge_vortex_contract() -> void:
	var model := _model(VT)
	if model == null:
		return
	_check_marker(model, "GripRight", Vector3(0.0, -0.105, 0.066))
	_check_marker(model, "GripLeft", Vector3(0.0, -0.022, -0.3))
	_check_marker(model, "SightAnchor", Vector3(0.0, 0.105, -0.07))
	_check_marker(model, "Muzzle", Vector3(0.0, 0.02, -0.572))
	var body := model.get_node("Body") as MeshInstance3D
	var arrays := body.mesh.surface_get_arrays(0)
	var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var faces := int((indices.size() if not indices.is_empty() else points.size()) / 3.0)
	check(faces >= 1800 and faces <= 4070, "As carenagens esculpidas do Vórtice mantêm o orçamento de close")
	var coat := body.get_active_material(0) as StandardMaterial3D
	check(coat != null and coat.resource_path == VT_SURFACE, "Vórtice manteve material independente")
	_check_maps(coat, "vortex")


func _model(path: String) -> Node3D:
	var scene := load(path) as PackedScene
	check(scene != null, "Cena de arma disponível: %s" % path)
	if scene == null:
		return null
	var model := scene.instantiate() as Node3D
	add_node(model)
	return model


func _check_marker(model: Node3D, marker_name: String, expected: Vector3) -> void:
	var marker := model.get_node_or_null(marker_name) as Marker3D
	check(marker != null and marker.position.is_equal_approx(expected), "%s mantém o encaixe original" % marker_name)


func _check_maps(coat: StandardMaterial3D, variant: String) -> void:
	check(coat != null, "%s carrega revestimento PBR externo" % variant)
	if coat == null:
		return
	var candidate_maps: Array[Texture2D] = [coat.albedo_texture, coat.normal_texture, coat.roughness_texture]
	for map: Texture2D in candidate_maps:
		check(map != null and map.resource_path.contains("/nova_field_forge/%s_" % variant)
				and map.get_width() == 2048 and map.get_height() == 1024,
				"%s carrega atlas PBR 2048 × 1024" % variant)
	check(coat.normal_enabled and coat.ao_enabled and not coat.uv1_triplanar,
			"%s usa relevo, oclusão e UV por painel" % variant)
	check(coat.roughness_texture == coat.metallic_texture
			and coat.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			and coat.metallic_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_BLUE,
			"%s mantém rugosidade e metal no atlas ORM empacotado" % variant)
