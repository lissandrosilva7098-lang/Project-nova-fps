extends RefCounted
## Service landings expand the pack's modular architecture without putting any
## of the optional catwalks in the critical mission lane.

const HALF := 0.5

static func mount(arq: Node3D, entry: Node3D, hub: Node3D, cold: Node3D, power: Node3D,
		reactor: Node3D, uplink: Node3D) -> void:
	_landing(arq, cold, Vector3(-16.75, 0.0, -14.75), 2.00, 2.40, 0.76, 2.04, 1.44,
		[&"Platform_Ramp_2", &"Platform_Ramp_2Short", &"Platform_Rails_2", &"Platform_Simple_Curve",
			&"Platform_Simple2_Curve", &"Prop_Rail_Incline_Short_L", &"Prop_Rail_Incline_Short_R", &"Prop_Rail_2"])
	_landing(arq, power, Vector3(16.65, 0.0, -16.0), 2.24, 2.42, 0.81, 3.2, 2.00,
		[&"Platform_Stairs_4", &"Platform_Stairs_2", &"Platform_Rails_4", &"Platform_Metal2_Curve",
			&"Platform_Metal_Curve", &"Prop_Rail_Incline_Long_L", &"Prop_Rail_Incline_Long_R", &"Prop_Rail_3"])
	_landing(arq, reactor, Vector3(-9.25, 0.0, -34.80), 1.92, 2.85, 1.04, 3.3, 3.45,
		[&"Platform_Ramp_4", &"Platform_Stairs_4Wide", &"Platform_Rails_4Wide", &"Platform_DarkPlates_Curves",
			&"Platform_Squares_Curve", &"Prop_Rail_Incline_Long_R", &"Prop_Rail_Incline_Long_L", &"Prop_Rail_4"])
	_landing(arq, reactor, Vector3(9.70, 0.0, -34.10), 2.06, 2.72, 1.18, 4.65, 3.34,
		[&"Platform_Stairs_4WideTall", &"Platform_Ramp_4Wide", &"Platform_Rails_4WideTall",
			&"Platform_CenterPlate_Curve", &"Platform_Metal2_Curve", &"Prop_Rail_Incline_Long_L",
			&"Prop_Rail_Incline_Long_R", &"Prop_Rail_4"])
	arq.kit.fit(uplink, &"Prop_Rail_Round_Big", Vector3(-5.15, 0.05, -52.87), Vector3(1.7, 0.83, 1.7), PI * 0.5)
	arq.kit.fit(uplink, &"Prop_Rail_Round_Small", Vector3(5.15, 0.05, -52.87), Vector3(1.42, 0.83, 1.42), PI)
	_corner_envelope(arq.kit, entry, hub, cold, power, reactor, uplink)
	_parapets(arq, hub, cold, power, reactor, uplink)


static func _landing(arq: Node3D, zone: Node3D, center: Vector3, width: float, deck: float,
		rise: float, south: float, north: float, pieces: Array[StringName]) -> void:
	var kit: RefCounted = arq.kit
	arq._box(zone, center + Vector3.UP * (rise * HALF), Vector3(width, rise, deck), "deck", true)
	for side: float in [-1.0, 1.0]:
		var deck_at := center + Vector3(0, rise + 0.007, side * deck * 0.25)
		kit.fit(zone, pieces[3 if side > 0 else 4], deck_at, Vector3(width, 0.008, deck * HALF),
			PI if side < 0 else 0.0)
		var rim := center + Vector3(side * (width * HALF + 0.025), rise, 0.0)
		kit.fit(zone, pieces[7], rim, Vector3(0.10, 0.74, deck))
		arq._box(zone, rim + Vector3.UP * 0.38, Vector3(0.11, 0.76, deck), "rib", true, false)
	var approach_a := center + Vector3.BACK * (deck + south) * HALF
	var approach_b := center + Vector3.FORWARD * (deck + north) * HALF
	_slope(arq, zone, approach_a, width, rise, south, false, pieces[0])
	_slope(arq, zone, approach_b, width, rise, north, true, pieces[1])
	kit.fit(zone, pieces[2], approach_a, Vector3(width + 0.33, rise + 0.74, south * 0.95))
	for edge: float in [-1.0, 1.0]:
		var at := approach_b + Vector3.RIGHT * edge * (width * HALF + 0.09)
		kit.fit(zone, pieces[5 if edge < 0 else 6], at, Vector3(0.26, rise + 0.74, north * 0.95), PI)
		_rail_hit(arq, zone, at, rise, north, true)
		_rail_hit(arq, zone, approach_a + Vector3.RIGHT * edge * (width * HALF + 0.09), rise, south, false)


static func _slope(arq: Node3D, zone: Node3D, at: Vector3, width: float, rise: float,
		run: float, reverse: bool, model: StringName) -> void:
	arq.kit.fit(zone, model, at, Vector3(width, rise, run), PI if reverse else 0.0)
	var angle := atan2(rise, run)
	var support: MeshInstance3D = arq._box(zone, at + Vector3.UP * (rise * HALF - 0.065),
		Vector3(width, 0.13, sqrt(rise * rise + run * run)), "deck", true)
	# Collision travels with this ramp, not with the entire room's slab.
	var holder: Node = support.get_parent()
	var colliders: Node = holder.get_node(^"ShellCollisions")
	var shape := colliders.get_child(colliders.get_child_count() - 1) as CollisionShape3D
	shape.rotation.x = -angle if reverse else angle
	support.rotation.x = shape.rotation.x
	support.hide()


static func _rail_hit(arq: Node3D, zone: Node3D, at: Vector3, rise: float, run: float, reverse: bool) -> void:
	arq._box(zone, at + Vector3.UP * (rise * HALF + 0.34),
		Vector3(0.105, 0.66, sqrt(rise * rise + run * run) * 0.92), "rib", true, false)
	var colliders: Node = zone.get_node(^"ShellCollisions")
	var side_shape := colliders.get_child(colliders.get_child_count() - 1) as CollisionShape3D
	side_shape.rotation.x = -atan2(rise, run) if reverse else atan2(rise, run)


static func _corner_envelope(kit: RefCounted, entry: Node3D, hub: Node3D, cold: Node3D,
		power: Node3D, reactor: Node3D, uplink: Node3D) -> void:
	# Each tuple wraps an actual angle in the room's mechanical envelope:
	# lower kick plate, bent wall panel, and upper hood where applicable.
	for fitting: Array in [
		[entry, -3.83, 3.75, PI * 0.5, 3.19, &"BottomSimple_Corner_Square_Inner",
			&"WallBand_Corner_Square_Inner", &"TopSimple_Corner_Round_Inner"],
		[entry, 3.83, 3.75, PI, 3.19, &"BottomSimple_Corner_Square_Outer_1",
			&"WallBand_Corner_Square_Outer", &"TopSimple_Corner_Round_Outer"],
		[entry, -3.83, -7.20, 0.0, 3.19, &"BottomSimple_Corner_Square_Outer_2",
			&"WallBand_Corner_Round_Inner", &""],
		[entry, 3.83, -7.20, -PI * 0.5, 3.19, &"BottomSimple_Corner_Round_Outer",
			&"WallBand_Corner_Round_Outer", &""],
		[hub, -9.20, -8.70, PI * 0.5, 4.52, &"BottomMetal_Corner_Square_Outer_1",
			&"WallAstra_Corner_Square_Inner", &"TopAstra_Corner_Round_Inner"],
		[hub, 9.20, -8.70, PI, 4.52, &"BottomMetal_Corner_Square_Outer_2",
			&"WallAstra_Corner_Square_Outer", &"TopAstra_Curve_Round_Outer"],
		[hub, -9.12, -24.22, 0.0, 4.52, &"", &"WallAstra_Corner_Round_Inner", &""],
		[hub, 9.12, -24.22, -PI * 0.5, 4.52, &"", &"WallAstra_Corner_Round_Outer", &""],
		[cold, -22.23, -11.77, PI * 0.5, 3.80, &"BottomMetal_Corner_Round_Inner",
			&"WallWindow_Corner_Round_Inner", &""],
		[cold, -22.23, -22.73, 0.0, 3.80, &"BottomMetal_Corner_Round_Outer",
			&"WallWindow_Corner_Round_Outer", &""],
		[power, 22.23, -11.77, PI, 3.80, &"", &"WallWindow_Corner_Square_Inner", &""],
		[power, 22.23, -22.73, -PI * 0.5, 3.80, &"", &"WallWindow_Corner_Square_Outer", &""],
		[cold, -10.75, -11.77, PI, 3.80, &"", &"", &"TopPlastic_Corner_Round_Inner"],
		[power, 10.75, -22.73, 0.0, 3.80, &"", &"", &"TopPlastic_Corner_Outer"],
		[reactor, -12.23, -25.77, PI * 0.5, 5.90, &"", &"", &"TopCables_Corner_Round_Inner"],
		[reactor, 12.23, -25.77, PI, 5.90, &"", &"", &"TopCables_Corner_Square_Outer"],
	]:
		var zone: Node3D = fitting[0]
		var pitch: float = fitting[4]
		var at := Vector3(fitting[1], 0.0, fitting[2])
		var yaw: float = fitting[3]
		if fitting[5] != &"":
			kit.fit(zone, fitting[5], at, Vector3(1.32, 0.59, 1.34), yaw)
		if fitting[6] != &"":
			kit.fit(zone, fitting[6], at + Vector3.UP * 0.55, Vector3(1.36, pitch - 0.55, 1.38), yaw)
		if fitting[7] != &"":
			kit.fit(zone, fitting[7], at + Vector3.UP * (pitch - 0.03), Vector3(1.48, 1.12, 1.49), yaw)


static func _parapets(arq: Node3D, hub: Node3D, cold: Node3D, power: Node3D, reactor: Node3D,
		uplink: Node3D) -> void:
	# Continuous trim around protected benches/shafts. Matte short walls at
	# different angles follow the bay perimeter, not a freestanding sample row.
	for corner: Array in [
		[hub, -8.70, -10.00, 0.0, &"ShortWall_AccentStrip_Corner_Inner"],
		[hub, 8.70, -10.00, PI * 0.5, &"ShortWall_AccentStrip_Corner_Outer"],
		[hub, -8.72, -23.48, PI, &"ShortWall_Band2_Corner_Inner"],
		[hub, 8.72, -23.48, -PI * 0.5, &"ShortWall_Band2_Corner_Outer"],
		[hub, 0.0, -23.85, 0.0, &""], # clear route to the sectional door
		[cold, -20.82, -11.90, PI, &"ShortWall_DarkMetal2_Corner_Inner"],
		[cold, -20.82, -22.60, 0.0, &"ShortWall_DarkMetal2_Corner_Outer"],
		[power, 20.85, -11.90, PI, &"ShortWall_DarkPlastic_Corner_Inner"],
		[power, 20.85, -22.60, 0.0, &"ShortWall_Metal2_Corner_Inner"],
		[cold, -12.04, -11.84, PI, &"ShortWall_Metal2_Corner_Outer"],
		[power, 12.04, -11.84, PI * 0.5, &"ShortWall_MetalPlates_Corner_Outer"],
		[reactor, -11.81, -27.38, 0.0, &"ShortWall_Simple1_Corner_Inner"],
		[reactor, 11.81, -27.38, PI * 0.5, &"ShortWall_Simple1_Corner_Outer"],
		[reactor, -11.81, -44.79, -PI * 0.5, &"ShortWall_Simple2_Corner_Inner"],
		[reactor, 11.81, -44.79, PI, &"ShortWall_Simple2_Corner_Outer"],
		[reactor, -10.43, -46.35, PI * 0.5, &"ShortWall_Triangles_Corner_Inner"],
		[reactor, 10.43, -46.35, PI, &"ShortWall_Triangles_Corner_Outer"],
		[uplink, -5.89, -58.83, PI * 0.5, &"ShortWall_WhitePlate2_Corner_Inner"],
		[uplink, 5.89, -58.83, PI, &"ShortWall_WhitePlate2_Corner_Outer"],
	]:
		if corner[4] == &"":
			continue
		var room: Node3D = corner[0]
		var at := Vector3(corner[1], 0.0, corner[2])
		arq.kit.fit(room, corner[4], at, Vector3(1.08, 0.95, 1.08), corner[3])
		arq._box(room, at + Vector3.UP * 0.46, Vector3(0.81, 0.92, 0.81), "rib", true, false)
	for line: Array in [
		[hub, -7.91, -23.49, 0.0, 1.86, &"ShortWall_Band2_Straight"],
		[cold, -20.05, -11.90, 0.0, 1.48, &"ShortWall_MetalPlates_Straight"],
		[power, 20.10, -11.90, 0.0, 1.55, &"ShortWall_DarkPlastic_Straight"],
		[reactor, -10.85, -27.39, 0.0, 2.12, &"ShortWall_Simple1_Straight"],
		[reactor, 10.83, -46.4, 0.0, 2.04, &"ShortWall_Simple2_Straight"],
	]:
		var room: Node3D = line[0]
		var at := Vector3(line[1], 0.0, line[2])
		var wide: float = line[4]
		arq.kit.fit(room, line[5], at, Vector3(wide, 0.95, 0.49), line[3])
		arq._box(room, at + Vector3.UP * 0.46, Vector3(wide, 0.92, 0.43), "rib", true, false)
