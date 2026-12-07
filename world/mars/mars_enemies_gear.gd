extends RefCounted
## Variant skins of existing licensed NOVA assets. Nodes are local to the NPC;
## source scenes, meshes, weapon inventories and player materials stay shared.
const HELIUM := preload("res://weapons/models/codreanu_model.tscn")
const FLINT := preload("res://assets/models/weapons/boreal/fio_boreal.glb")
const RIFLE_SCALE := 0.66
const BLADE_SCALE := 0.50
const BLADE_GRIP := Vector3(0.0, -0.729, 0.0)


static func mount(socket: Node3D, ranged: bool, accent: Color) -> StandardMaterial3D:
	var model := (HELIUM if ranged else FLINT).instantiate() as Node3D
	model.name = &"CodreanuHelio" if ranged else &"FioDeSilex"
	if ranged:
		model.scale = Vector3.ONE * RIFLE_SCALE
		model.position = -(model.get_node(^"GripRight") as Marker3D).position * RIFLE_SCALE
		var flash := model.get_node(^"Muzzle/MuzzleFlash") as MeshInstance3D
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.albedo_color = accent
		flash.material_override = light
	else:
		# Laid over the palm: the narrow handle is at the source's lower end.
		var blade_basis := Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * BLADE_SCALE)
		model.transform = Transform3D(blade_basis, -(blade_basis * BLADE_GRIP))
	socket.add_child(model)
	var glow: StandardMaterial3D
	for child: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if part == null or part.mesh == null:
			continue
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.lod_bias = 0.72
		for index: int in part.mesh.get_surface_count():
			var original := part.get_active_material(index) as StandardMaterial3D
			if original == null or not original.emission_enabled:
				continue
			if glow == null:
				glow = original.duplicate() as StandardMaterial3D
				glow.emission = accent
				if ranged:
					glow.albedo_color = accent.darkened(0.39)
				glow.emission_energy_multiplier = 0.43
			part.set_surface_override_material(index, glow)
	return glow
