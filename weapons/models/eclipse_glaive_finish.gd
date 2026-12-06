extends Node3D
## Instance-local materials for Armory and inventory; original two GLB parts,
## texture maps, UVs, scale and preview transform are never modified.

const FINISHES := {
	"Grafite anodizado": [Color(0.78, 0.82, 0.93), 0.61, -1.0, 0.27, 0.0, 0.43],
	"Titânio acetinado": [Color(0.87, 0.90, 0.96), 0.69, -1.0, 0.35, 0.0, 0.28],
	"Empunhadura de fibra": [Color(0.025, 0.034, 0.048), 0.0, 0.84, 0.22, 0.0, 0.0],
	"Liga violeta oxidada": [Color(0.128, 0.075, 0.163), 0.58, 0.51, 0.29, 0.0, 0.0],
	"Cerâmica cinza lunar": [Color(0.36, 0.41, 0.51), 0.15, 0.65, 0.31, 0.0, 0.0],
	"Cristal de fase violeta": [Color(0.27, 0.044, 0.60), 0.16, 0.44, 0.28, 0.86, 0.0],
	"Canal carbono escuro": [Color(0.026, 0.032, 0.047), 0.27, 0.66, 0.27, 0.0, 0.0],
	"Filete violeta pulsado": [Color(0.35, 0.095, 0.76), 0.08, 0.42, 0.30, 1.36, 0.0],
}


func _ready() -> void:
	var materials := {}
	for instance: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var local_mesh := instance.mesh.duplicate() as ArrayMesh
		if local_mesh == null:
			continue
		for surface: int in local_mesh.get_surface_count():
			var source := instance.get_active_material(surface) as StandardMaterial3D
			if source == null or not FINISHES.has(source.resource_name):
				continue
			var id := source.resource_name
			if not materials.has(id):
				var values: Array = FINISHES[id]
				var finish := source.duplicate() as StandardMaterial3D
				finish.albedo_color = values[0]
				finish.metallic = values[1]
				if values[2] >= 0.0:
					finish.roughness = values[2]
				finish.metallic_specular = values[3]
				if finish.emission_enabled:
					finish.emission_energy_multiplier = values[4]
				if finish.normal_enabled:
					finish.normal_scale = values[5]
				materials[id] = finish
			local_mesh.surface_set_material(surface, materials[id])
		instance.mesh = local_mesh
