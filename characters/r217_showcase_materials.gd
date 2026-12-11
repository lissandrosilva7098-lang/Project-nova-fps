extends RefCounted

const FINISH := preload("res://characters/r217_finish.gdshader")
# Black fabrics stay matte in daylight; white boot details are their own surface.
const SWATCH := {
	"Tecido preto": [Color(0.096,0.101,0.113),0.95,0.0,0],
	"Fita preta": [Color(0.073,0.077,0.086),0.93,0.0,0],
	"Couro preto": [Color(0.092,0.096,0.105),0.81,0.01,1],
	"Casco preto": [Color(0.112,0.119,0.132),0.54,0.48,2],
	"Placas grafite": [Color(0.117,0.122,0.137),0.59,0.24,2],
	"Metal grafite": [Color(0.128,0.137,0.152),0.68,0.44,6],
	"Viseira": [Color(0.036,0.041,0.05),0.26,0.29,4],
	"Detalhe branco": [Color(0.87,0.865,0.855),0.67,0.03,5],
	"Pele": [Color(0.51,0.34,0.29),0.74,0.0,3],
}

static func apply_to(root: Node3D) -> void:
	for child in root.find_children("*","MeshInstance3D",true,false):
		var inst := child as MeshInstance3D
		if inst.mesh == null:
			continue
		for surface in inst.mesh.get_surface_count():
			var src := inst.mesh.surface_get_material(surface)
			if src == null or not SWATCH.has(src.resource_name):
				continue
			var spec: Array = SWATCH[src.resource_name]
			var mat := ShaderMaterial.new()
			mat.shader = FINISH
			mat.set_shader_parameter("dye",spec[0])
			mat.set_shader_parameter("finish",spec[1])
			mat.set_shader_parameter("alloy",spec[2])
			mat.set_shader_parameter("kind",spec[3])
			inst.set_surface_override_material(surface,mat)
