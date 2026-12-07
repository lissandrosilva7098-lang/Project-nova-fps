extends RefCounted
## Distinct meshes from Niko's original city, with independent exterior collision.
const CITY := preload("res://assets/thirdparty/niko_city/district_buildings.glb")
const LAYOUT := {
	&"CivicTower": Vector3(66, 0, 72),
	&"TransitAnnexe": Vector3(36, 0, 43),
	&"Clinic": Vector3(37, 0, 57),
	&"Workshop": Vector3(66, 0, 46),
	&"Residential": Vector3(65, 0, 59),
	&"Dispatch": Vector3(39, 0, 73),
}

func install(parent: Node3D, ground_y: float) -> Node3D:
	var district := CITY.instantiate() as Node3D
	district.name = "DistritoHelix"
	parent.add_child(district)
	for child in district.get_children():
		var building := child as MeshInstance3D
		if building == null or not LAYOUT.has(building.name):
			continue
		building.position = LAYOUT[building.name] + Vector3.UP * ground_y
		building.visibility_range_end = 240.0
		building.visibility_range_end_margin = 30.0
		building.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		var bounds := building.get_aabb()
		var shell := StaticBody3D.new()
		shell.name = "ExteriorCollision"
		shell.collision_layer = PhysicsLayers.WORLD
		shell.collision_mask = 0
		var shape := BoxShape3D.new()
		shape.size = bounds.size * Vector3(0.88, 0.67, 0.87)
		var hitbox := CollisionShape3D.new()
		hitbox.position = Vector3(bounds.get_center().x, bounds.size.y * 0.335, bounds.get_center().z)
		hitbox.shape = shape
		shell.add_child(hitbox)
		building.add_child(shell)
	return district
