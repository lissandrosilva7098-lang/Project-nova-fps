extends Node3D
## Superfícies compartilhadas entre as armas Aurora, usadas também na inspeção.
## A projeção é local em metros; não depende da UV automática das peças originais.

const NORMAL := preload("res://assets/materials/refinamento_aurora/metal012_normal.webp")
const ROUGH := preload("res://assets/materials/refinamento_aurora/metal012_rough.webp")
static var _finishes: Dictionary = {}


func _ready() -> void:
	var authored_core := get_node_or_null("Core") as Node3D
	if authored_core == null:
		return
	for node: Node in authored_core.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for slot in part.mesh.get_surface_count():
			var original := part.get_active_material(slot) as StandardMaterial3D
			if original == null or original.emission_enabled:
				continue
			var paint := str(original.resource_name).get_slice(".", 0).to_lower()
			if not (paint.begins_with("tit") or paint.begins_with("graf") or paint.begins_with("cer")):
				continue
			part.set_surface_override_material(slot, _finish(original, paint))


static func _finish(source: StandardMaterial3D, paint: String) -> StandardMaterial3D:
	var key := "%s/%s/%s/%s" % [paint, source.albedo_color, source.metallic, source.roughness]
	if _finishes.has(key):
		return _finishes[key] as StandardMaterial3D
	var material := source.duplicate() as StandardMaterial3D
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * (7.5 if paint.begins_with("tit") else 5.0)
	material.uv1_triplanar_sharpness = 5.0
	material.normal_enabled = true
	material.normal_texture = NORMAL
	material.normal_scale = 0.29 if paint.begins_with("tit") else 0.16
	material.roughness_texture = ROUGH
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness = maxf(source.roughness, 0.37) if paint.begins_with("tit") else 0.56
	if paint.begins_with("cer"):
		# Cerâmica revestida é dielétrica; brilho especular vem da camada de acabamento.
		material.metallic = 0.0
		material.roughness = 0.60
	_finishes[key] = material
	return material
