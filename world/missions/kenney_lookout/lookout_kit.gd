extends RefCounted
## Original Kenney Space Station Kit GLBs; one texture set per original kit.
## Per-zone instancing retains imported materials and avoids hundreds of drawables.

const PARTS := {
	&"balcony-floor-center": preload("res://assets/thirdparty/kenney_station_native/balcony-floor-center.glb"),
	&"balcony-floor-corner": preload("res://assets/thirdparty/kenney_station_native/balcony-floor-corner.glb"),
	&"balcony-floor": preload("res://assets/thirdparty/kenney_station_native/balcony-floor.glb"),
	&"balcony-rail-center": preload("res://assets/thirdparty/kenney_station_native/balcony-rail-center.glb"),
	&"balcony-rail-corner": preload("res://assets/thirdparty/kenney_station_native/balcony-rail-corner.glb"),
	&"balcony-rail": preload("res://assets/thirdparty/kenney_station_native/balcony-rail.glb"),
	&"bed-double-cover": preload("res://assets/thirdparty/kenney_station_native/bed-double-cover.glb"),
	&"bed-double": preload("res://assets/thirdparty/kenney_station_native/bed-double.glb"),
	&"bed-single-cover": preload("res://assets/thirdparty/kenney_station_native/bed-single-cover.glb"),
	&"bed-single": preload("res://assets/thirdparty/kenney_station_native/bed-single.glb"),
	&"chair-armrest-headrest": preload("res://assets/thirdparty/kenney_station_native/chair-armrest-headrest.glb"),
	&"chair-armrest": preload("res://assets/thirdparty/kenney_station_native/chair-armrest.glb"),
	&"chair-cushion-headrest": preload("res://assets/thirdparty/kenney_station_native/chair-cushion-headrest.glb"),
	&"chair-cushion": preload("res://assets/thirdparty/kenney_station_native/chair-cushion.glb"),
	&"chair-headrest": preload("res://assets/thirdparty/kenney_station_native/chair-headrest.glb"),
	&"chair": preload("res://assets/thirdparty/kenney_station_native/chair.glb"),
	&"computer-screen": preload("res://assets/thirdparty/kenney_station_native/computer-screen.glb"),
	&"computer-system": preload("res://assets/thirdparty/kenney_station_native/computer-system.glb"),
	&"computer-wide": preload("res://assets/thirdparty/kenney_station_native/computer-wide.glb"),
	&"computer": preload("res://assets/thirdparty/kenney_station_native/computer.glb"),
	&"container-flat-open": preload("res://assets/thirdparty/kenney_station_native/container-flat-open.glb"),
	&"container-flat": preload("res://assets/thirdparty/kenney_station_native/container-flat.glb"),
	&"container-tall": preload("res://assets/thirdparty/kenney_station_native/container-tall.glb"),
	&"container-wide": preload("res://assets/thirdparty/kenney_station_native/container-wide.glb"),
	&"container": preload("res://assets/thirdparty/kenney_station_native/container.glb"),
	&"display-wall-wide": preload("res://assets/thirdparty/kenney_station_native/display-wall-wide.glb"),
	&"display-wall": preload("res://assets/thirdparty/kenney_station_native/display-wall.glb"),
	&"door-double-closed": preload("res://assets/thirdparty/kenney_station_native/door-double-closed.glb"),
	&"door-double-half": preload("res://assets/thirdparty/kenney_station_native/door-double-half.glb"),
	&"door-double": preload("res://assets/thirdparty/kenney_station_native/door-double.glb"),
	&"door-single-closed": preload("res://assets/thirdparty/kenney_station_native/door-single-closed.glb"),
	&"door-single-half": preload("res://assets/thirdparty/kenney_station_native/door-single-half.glb"),
	&"door-single": preload("res://assets/thirdparty/kenney_station_native/door-single.glb"),
	&"floor-corner": preload("res://assets/thirdparty/kenney_station_native/floor-corner.glb"),
	&"floor-detail": preload("res://assets/thirdparty/kenney_station_native/floor-detail.glb"),
	&"floor-panel-corner": preload("res://assets/thirdparty/kenney_station_native/floor-panel-corner.glb"),
	&"floor-panel-end": preload("res://assets/thirdparty/kenney_station_native/floor-panel-end.glb"),
	&"floor-panel-straight": preload("res://assets/thirdparty/kenney_station_native/floor-panel-straight.glb"),
	&"floor-panel": preload("res://assets/thirdparty/kenney_station_native/floor-panel.glb"),
	&"floor": preload("res://assets/thirdparty/kenney_station_native/floor.glb"),
	&"pipe-bend-diagonal": preload("res://assets/thirdparty/kenney_station_native/pipe-bend-diagonal.glb"),
	&"pipe-bend": preload("res://assets/thirdparty/kenney_station_native/pipe-bend.glb"),
	&"pipe-end-colored": preload("res://assets/thirdparty/kenney_station_native/pipe-end-colored.glb"),
	&"pipe-end": preload("res://assets/thirdparty/kenney_station_native/pipe-end.glb"),
	&"pipe-ring-colored": preload("res://assets/thirdparty/kenney_station_native/pipe-ring-colored.glb"),
	&"pipe-ring": preload("res://assets/thirdparty/kenney_station_native/pipe-ring.glb"),
	&"pipe": preload("res://assets/thirdparty/kenney_station_native/pipe.glb"),
	&"rail-narrow": preload("res://assets/thirdparty/kenney_station_native/rail-narrow.glb"),
	&"rail": preload("res://assets/thirdparty/kenney_station_native/rail.glb"),
	&"rocks": preload("res://assets/thirdparty/kenney_station_native/rocks.glb"),
	&"skip-rocks": preload("res://assets/thirdparty/kenney_station_native/skip-rocks.glb"),
	&"skip": preload("res://assets/thirdparty/kenney_station_native/skip.glb"),
	&"stairs-corner-inner": preload("res://assets/thirdparty/kenney_station_native/stairs-corner-inner.glb"),
	&"stairs-corner": preload("res://assets/thirdparty/kenney_station_native/stairs-corner.glb"),
	&"stairs-handrail-single": preload("res://assets/thirdparty/kenney_station_native/stairs-handrail-single.glb"),
	&"stairs-handrail": preload("res://assets/thirdparty/kenney_station_native/stairs-handrail.glb"),
	&"stairs-ramp": preload("res://assets/thirdparty/kenney_station_native/stairs-ramp.glb"),
	&"stairs-small-center": preload("res://assets/thirdparty/kenney_station_native/stairs-small-center.glb"),
	&"stairs-small-corner-inner": preload("res://assets/thirdparty/kenney_station_native/stairs-small-corner-inner.glb"),
	&"stairs-small-corner": preload("res://assets/thirdparty/kenney_station_native/stairs-small-corner.glb"),
	&"stairs-small-edge-handrail": preload("res://assets/thirdparty/kenney_station_native/stairs-small-edge-handrail.glb"),
	&"stairs-small-edge": preload("res://assets/thirdparty/kenney_station_native/stairs-small-edge.glb"),
	&"stairs-small-edges-handrail": preload("res://assets/thirdparty/kenney_station_native/stairs-small-edges-handrail.glb"),
	&"stairs-small-edges": preload("res://assets/thirdparty/kenney_station_native/stairs-small-edges.glb"),
	&"stairs": preload("res://assets/thirdparty/kenney_station_native/stairs.glb"),
	&"structure-barrier-high": preload("res://assets/thirdparty/kenney_station_native/structure-barrier-high.glb"),
	&"structure-barrier": preload("res://assets/thirdparty/kenney_station_native/structure-barrier.glb"),
	&"structure-panel": preload("res://assets/thirdparty/kenney_station_native/structure-panel.glb"),
	&"structure": preload("res://assets/thirdparty/kenney_station_native/structure.glb"),
	&"table-display-planet": preload("res://assets/thirdparty/kenney_station_native/table-display-planet.glb"),
	&"table-display-small": preload("res://assets/thirdparty/kenney_station_native/table-display-small.glb"),
	&"table-display": preload("res://assets/thirdparty/kenney_station_native/table-display.glb"),
	&"table-inset-small": preload("res://assets/thirdparty/kenney_station_native/table-inset-small.glb"),
	&"table-inset": preload("res://assets/thirdparty/kenney_station_native/table-inset.glb"),
	&"table-large": preload("res://assets/thirdparty/kenney_station_native/table-large.glb"),
	&"table": preload("res://assets/thirdparty/kenney_station_native/table.glb"),
	&"wall-banner": preload("res://assets/thirdparty/kenney_station_native/wall-banner.glb"),
	&"wall-corner-banner": preload("res://assets/thirdparty/kenney_station_native/wall-corner-banner.glb"),
	&"wall-corner-round-banner": preload("res://assets/thirdparty/kenney_station_native/wall-corner-round-banner.glb"),
	&"wall-corner-round": preload("res://assets/thirdparty/kenney_station_native/wall-corner-round.glb"),
	&"wall-corner": preload("res://assets/thirdparty/kenney_station_native/wall-corner.glb"),
	&"wall-detail": preload("res://assets/thirdparty/kenney_station_native/wall-detail.glb"),
	&"wall-door-banner": preload("res://assets/thirdparty/kenney_station_native/wall-door-banner.glb"),
	&"wall-door-center": preload("res://assets/thirdparty/kenney_station_native/wall-door-center.glb"),
	&"wall-door-edge-banner": preload("res://assets/thirdparty/kenney_station_native/wall-door-edge-banner.glb"),
	&"wall-door-edge": preload("res://assets/thirdparty/kenney_station_native/wall-door-edge.glb"),
	&"wall-door-wide-banner": preload("res://assets/thirdparty/kenney_station_native/wall-door-wide-banner.glb"),
	&"wall-door-wide": preload("res://assets/thirdparty/kenney_station_native/wall-door-wide.glb"),
	&"wall-door": preload("res://assets/thirdparty/kenney_station_native/wall-door.glb"),
	&"wall-pillar-banner": preload("res://assets/thirdparty/kenney_station_native/wall-pillar-banner.glb"),
	&"wall-pillar": preload("res://assets/thirdparty/kenney_station_native/wall-pillar.glb"),
	&"wall-switch": preload("res://assets/thirdparty/kenney_station_native/wall-switch.glb"),
	&"wall-window-banner": preload("res://assets/thirdparty/kenney_station_native/wall-window-banner.glb"),
	&"wall-window-frame": preload("res://assets/thirdparty/kenney_station_native/wall-window-frame.glb"),
	&"wall-window-shutters": preload("res://assets/thirdparty/kenney_station_native/wall-window-shutters.glb"),
	&"wall-window": preload("res://assets/thirdparty/kenney_station_native/wall-window.glb"),
	&"wall": preload("res://assets/thirdparty/kenney_station_native/wall.glb"),
}

var placed: Dictionary = {}
var _profiles: Dictionary = {}
var _groups: Dictionary = {}


func fit(zone: Node3D, id: StringName, at: Vector3, extent: Vector3, yaw: float = 0.0) -> void:
	if not _profiles.has(id):
		_measure(id)
	var profile: Dictionary = _profiles[id]
	var units: AABB = profile.bounds
	var ratio := extent / units.size.max(Vector3.ONE * 0.001)
	var center := Vector3(units.get_center().x, units.position.y, units.get_center().z)
	var scaled := Transform3D(Basis.from_scale(ratio), -center * ratio)
	var pivot := Transform3D(Basis(Vector3.UP, yaw), at)
	if not _groups.has(zone):
		_groups[zone] = {}
	var bucket: Dictionary = _groups[zone]
	for piece: Dictionary in profile.meshes:
		var model: Mesh = piece.mesh
		var hash := model.get_instance_id()
		if not bucket.has(hash):
			bucket[hash] = {"id": id, "mesh": model, "placements": []}
		var placements: Array = bucket[hash].placements
		placements.append(pivot * scaled * (piece.transform as Transform3D))
	placed[id] = int(placed.get(id, 0)) + 1


func _measure(id: StringName) -> void:
	var shell := PARTS[id] as PackedScene
	var root := shell.instantiate() as Node3D
	var meshes: Array[Dictionary] = []
	var candidates: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		candidates.push_front(root)
	var total := AABB()
	for candidate: Node in candidates:
		var source := candidate as MeshInstance3D
		if source.mesh == null:
			continue
		var pose := source.transform
		var ancestor := source.get_parent() as Node3D
		while ancestor != null:
			pose = ancestor.transform * pose
			ancestor = ancestor.get_parent() as Node3D
		var box := pose * source.get_aabb()
		total = box if meshes.is_empty() else total.merge(box)
		meshes.append({"mesh": source.mesh, "transform": pose})
	root.free()
	assert(not meshes.is_empty(), "Kenney sem malha: %s" % id)
	_profiles[id] = {"bounds": total, "meshes": meshes}


func flush() -> void:
	for zone: Node3D in _groups:
		for group: Dictionary in (_groups[zone] as Dictionary).values():
			var placement: Array = group.placements
			var cloud := MultiMesh.new()
			cloud.transform_format = MultiMesh.TRANSFORM_3D
			cloud.mesh = group.mesh
			cloud.instance_count = placement.size()
			for i: int in placement.size():
				cloud.set_instance_transform(i, placement[i])
			var shell := MultiMeshInstance3D.new()
			shell.name = String(group.id)
			shell.set_meta(&"kit_module", group.id)
			shell.multimesh = cloud
			shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			zone.add_child(shell, true)
	_groups.clear()
