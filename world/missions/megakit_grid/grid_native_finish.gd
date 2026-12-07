extends RefCounted
## Restored Standard modules are assigned to actual architectural jobs:
## vents service the cooling wing, markings guide walkable lanes, inspection
## ledges have continuous support, and window seams close the viewing gallery.

const NUMBERS: Array[StringName] = [
	&"Decal_0", &"Decal_1", &"Decal_2", &"Decal_3", &"Decal_4", &"Decal_5", &"Decal_6",
	&"Decal_7", &"Decal_8", &"Decal_9",
]


static func fit(architecture: Node3D, entry: Node3D, hub: Node3D, cold: Node3D, power: Node3D,
		reactor: Node3D, uplink: Node3D) -> void:
	var kit: RefCounted = architecture.kit
	_lane_marks(kit, entry, hub, cold, power, reactor, uplink)
	_utilities(kit, entry, hub, cold, power, reactor, uplink)
	_structure(architecture, entry, hub, cold, power, reactor, uplink)


static func _lane_marks(kit: RefCounted, entry: Node3D, hub: Node3D, cold: Node3D, power: Node3D,
		reactor: Node3D, uplink: Node3D) -> void:
	# Identifiers at the nose of each aisle; contrasting code letters identify
	# the side services. No transparent floors or collisions on marking meshes.
	_pair(kit, entry, 0, 1, Vector3(0, 0.025, 0.75))
	_pair(kit, hub, 0, 2, Vector3(0, 0.025, -12.05))
	_pair(kit, cold, 0, 3, Vector3(-13.6, 0.025, -17.25))
	_pair(kit, power, 0, 4, Vector3(13.6, 0.025, -17.25))
	_pair(kit, reactor, 0, 5, Vector3(0, 0.025, -28.15))
	_pair(kit, uplink, 0, 6, Vector3(0, 0.025, -51.8))
	_pair(kit, reactor, 0, 7, Vector3(-7.9, 0.025, -30.15))
	_pair(kit, reactor, 0, 8, Vector3(7.9, 0.025, -30.15))
	_pair(kit, uplink, 0, 9, Vector3(0, 0.025, -54.8))
	kit.fit(entry, &"Decal_Logo", Vector3(0, 0.026, -2.05), Vector3(1.95, 0.004, 1.17))
	kit.fit(entry, &"Decal_Logo_Letters", Vector3(0, 0.026, -3.00), Vector3(2.32, 0.004, 0.42))
	kit.fit(uplink, &"Decal_Logo_Small", Vector3(0, 0.026, -56.1), Vector3(0.68, 0.004, 0.44))
	kit.fit(cold, &"Decal_A", Vector3(-19.58, 0.026, -17.60), Vector3(0.60, 0.004, 0.80))
	kit.fit(power, &"Decal_K", Vector3(19.58, 0.026, -17.60), Vector3(0.60, 0.004, 0.80))
	kit.fit(reactor, &"Decal_V", Vector3(-8.7, 0.026, -44.4), Vector3(0.66, 0.004, 0.9))
	kit.fit(reactor, &"Decal_Z", Vector3(8.7, 0.026, -44.4), Vector3(0.66, 0.004, 0.9))
	kit.fit(reactor, &"Decal_X", Vector3(0, 0.026, -39.20), Vector3(0.78, 0.004, 1.12))
	kit.fit(reactor, &"Decal_XSign", Vector3(0, 0.026, -36.2), Vector3(0.85, 0.004, 0.85))
	kit.fit(power, &"Decal_Sign", Vector3(18.15, 0.026, -19.3), Vector3(0.80, 0.004, 0.76))
	for z: float in [-14.2, -18.2, -22.25]:
		kit.fit(hub, &"Decal_Dashes", Vector3(0.0, 0.026, z), Vector3(1.25, 0.004, 0.36))
	for side: float in [-1.0, 1.0]:
		kit.fit(hub, &"Decal_Line_Straight", Vector3(side * 2.05, 0.025, -16.0), Vector3(0.14, 0.004, 4.25))
		kit.fit(hub, &"Decal_Line_90", Vector3(side * 2.90, 0.025, -18.95), Vector3(1.9, 0.004, 2.01),
			PI * 0.5 if side < 0 else 0.0)
	kit.fit(cold, &"Decal_Line_Bend1_L", Vector3(-16.8, 0.025, -16.85), Vector3(1.9, 0.004, 3.6), PI * 0.5)
	kit.fit(power, &"Decal_Line_Bend1_R", Vector3(16.8, 0.025, -16.85), Vector3(1.9, 0.004, 3.6), -PI * 0.5)
	kit.fit(cold, &"Decal_Line_Bend2_L", Vector3(-18.55, 0.025, -15.20), Vector3(0.96, 0.004, 3.56))
	kit.fit(power, &"Decal_Line_Bend2_R", Vector3(18.55, 0.025, -15.20), Vector3(0.96, 0.004, 3.56))
	kit.fit(reactor, &"Decal_Line_90_Round_Large", Vector3(-3.4, 0.025, -44.82), Vector3(2.55, 0.004, 2.74), PI)
	kit.fit(uplink, &"Decal_Line_90_Round", Vector3(2.55, 0.025, -54.20), Vector3(1.70, 0.004, 1.71))


static func _pair(kit: RefCounted, zone: Node3D, left: int, right: int, center: Vector3) -> void:
	kit.fit(zone, NUMBERS[left], center + Vector3.LEFT * 0.34, Vector3(0.52, 0.003, 0.92))
	kit.fit(zone, NUMBERS[right], center + Vector3.RIGHT * 0.34, Vector3(0.52, 0.003, 0.92))


static func _utilities(kit: RefCounted, entry: Node3D, hub: Node3D, cold: Node3D, power: Node3D,
		reactor: Node3D, uplink: Node3D) -> void:
	# Floor lamps frame entrance. Their silhouettes sit in fitted edge channels,
	# off the movement line; the flush painted strips remain navigable.
	for side: float in [-1.0, 1.0]:
		kit.fit(entry, &"Prop_Light_Floor", Vector3(side * 3.82, -0.07, -5.35), Vector3(0.92, 0.17, 0.42))
		kit.fit(hub, &"Prop_Light_Corner", Vector3(side * 8.76, 5.14, -22.9), Vector3(1.3, 0.20, 1.36),
			PI if side > 0.0 else -PI * 0.5)
		kit.fit(reactor, &"Prop_PipeHolder", Vector3(side * 11.9, 5.94, -35.2), Vector3(4.3, 0.88, 0.86), PI * 0.5)
		kit.fit(reactor, &"Prop_Vent_Wide", Vector3(side * 11.94, 5.28, -35.2), Vector3(2.35, 0.29, 1.12), PI * 0.5)
	kit.fit(power, &"Prop_Cable_3", Vector3(21.3, 0.02, -17.24), Vector3(1.38, 0.12, 5.0))
	kit.fit(power, &"Prop_Cable_1", Vector3(20.72, 0.02, -21.42), Vector3(0.94, 0.18, 1.62))
	for z: float in [-15.2, -17.6, -19.9]:
		kit.fit(power, &"Prop_Clamp", Vector3(21.56, 0.05, z), Vector3(0.62, 0.14, 0.46))
	for z: float in [-15.2, -20.5]:
		kit.fit(cold, &"Prop_Fan_Small", Vector3(-16.4, 4.55, z), Vector3(1.45, 0.34, 1.45))
		kit.fit(cold, &"Prop_Fan_Small_Propeller", Vector3(-16.4, 4.50, z), Vector3(1.02, 0.24, 1.02))
		kit.fit(cold, &"Prop_Vent_Small", Vector3(-21.4, 4.62, z), Vector3(2.13, 0.26, 1.31))
	kit.fit(uplink, &"Column_MetalSupport_Curve", Vector3(3.15, 4.66, -57.45), Vector3(3.40, 0.27, 3.40))
	kit.fit(uplink, &"Column_MetalSupport", Vector3(-3.45, 4.67, -55.0), Vector3(0.50, 0.24, 8.2))


static func _structure(architecture: Node3D, entry: Node3D, hub: Node3D, cold: Node3D, power: Node3D,
		reactor: Node3D, uplink: Node3D) -> void:
	var kit: RefCounted = architecture.kit
	# Existing sealed corridors are physically retained. Recessed retired access
	# doors are deliberately NOT interactable or an extra objective.
	kit.fit(entry, &"Door_Simple", Vector3(-1.7, 0, 4.24), Vector3(2.28, 3.7, 0.27), PI)
	kit.fit(power, &"Door_Frame_Square_Blocked", Vector3(22.72, 0, -16.5), Vector3(3.38, 4.2, 0.43), -PI * 0.5)
	kit.fit(power, &"Door_Metal", Vector3(22.59, 0, -16.5), Vector3(2.45, 3.75, 0.25), -PI * 0.5)
	kit.fit(cold, &"Door_Frame_A", Vector3(-22.74, 0, -16.5), Vector3(3.62, 4.46, 0.54), PI * 0.5)
	kit.fit(cold, &"Door_DarkMetal", Vector3(-22.67, 0, -16.5), Vector3(2.5, 3.85, 0.27), PI * 0.5)
	# Floors of these extra components match the deck, no fake step at the seams.
	kit.fit(cold, &"Platform_3Plates", Vector3(-16.75, 0.018, -16.95), Vector3(4.25, 0.006, 3.25))
	kit.fit(power, &"Platform_Metal", Vector3(16.75, 0.018, -16.95), Vector3(4.25, 0.006, 3.25))
	kit.fit(uplink, &"Platform_Round1", Vector3(0, -0.038, -53.35), Vector3(5.14, 0.062, 5.14))
	kit.fit(uplink, &"Platform_Window_Thin", Vector3(-5.41, 2.0, -59.66), Vector3(2.45, 2.12, 0.42))
	kit.fit(uplink, &"WallWindow_Cap_A", Vector3(-6.86, 0.62, -59.34), Vector3(1.18, 3.38, 0.36), PI * 0.5)
	kit.fit(uplink, &"WallWindow_Cap_B", Vector3(6.86, 0.62, -59.34), Vector3(1.18, 3.38, 0.36), -PI * 0.5)
	for side: float in [-1.0, 1.0]:
		var x := side * 11.50
		architecture._cover(reactor, &"Column_Hollow", Vector3(x, 0, -42.4), Vector3(1.06, 6.85, 1.08))
		architecture._cover(reactor, &"Column_Large_Straight", Vector3(x, 0, -31.52), Vector3(1.11, 6.84, 1.24))
		kit.fit(reactor, &"TopCables_Straight_Hanging", Vector3(side * 10.95, 5.38, -39.05),
			Vector3(5.1, 1.35, 0.48), -PI * 0.5 * side)
		kit.fit(hub, &"TopAstra_Straight", Vector3(side * 8.7, 4.51, -22.22),
			Vector3(2.21, 1.07, 0.43), PI * 0.5 * side)
	# Intact panels back mechanically broken facades so the scar is visible
	# without creating unseen escape routes through a damaged bay.
	kit.fit(reactor, &"WallAstra_Straight_Broken", Vector3(12.74, 0.75, -44.3), Vector3(3.18, 2.85, 0.45), -PI * 0.5)
	kit.fit(cold, &"WallBand_Straight_Broken", Vector3(-22.76, 0.65, -20.85), Vector3(2.35, 2.92, 0.43), PI * 0.5)
	kit.fit(power, &"WallAstra_Straight_Divided", Vector3(22.74, 0.71, -12.5), Vector3(2.38, 2.93, 0.43), -PI * 0.5)
	kit.fit(uplink, &"WallAstra_Straight_Flat_Window", Vector3(-6.78, 0.70, -55.1), Vector3(2.60, 2.82, 0.42), PI * 0.5)
	kit.fit(uplink, &"WallAstra_Straight_Window", Vector3(6.78, 0.70, -55.1), Vector3(2.60, 2.82, 0.42), -PI * 0.5)
	kit.fit(cold, &"WallAstra_Straight", Vector3(-22.71, 0.66, -13.45), Vector3(2.2, 2.91, 0.42), PI * 0.5)
	for row: Array in [
		[entry, &"BottomSimple_Straight", Vector3(-4.36, 0, -1.33), Vector3(4.8, 0.48, 0.37), PI * 0.5],
		[cold, &"BottomSimple_Corner_Round_Inner", Vector3(-22.25, 0, -22.82), Vector3(1.12, 0.51, 1.12), 0.0],
		[power, &"BottomMetal_Corner_Square_Inner", Vector3(22.22, 0, -22.75), Vector3(1.12, 0.55, 1.12), -PI * 0.5],
		[hub, &"TopCables_Corner_Square_Inner", Vector3(-9.12, 4.31, -24.16), Vector3(1.35, 1.20, 1.35), 0.0],
		[hub, &"TopCables_Corner_Round_Outer", Vector3(9.12, 4.32, -24.15), Vector3(1.36, 1.18, 1.38), -PI * 0.5],
		[cold, &"TopWindow_Corner_Curve_Inner", Vector3(-22.24, 3.74, -11.89), Vector3(1.33, 1.10, 1.33), PI * 0.5],
		[power, &"TopPlastic_Corner_Round_Outer", Vector3(22.24, 3.74, -11.89), Vector3(1.33, 1.10, 1.33), PI],
		[uplink, &"TopWindow_Corner_Curve_Outer", Vector3(6.22, 3.81, -59.2), Vector3(1.30, 1.12, 1.30), -PI * 0.5],
	]:
		kit.fit(row[0], row[1], row[2], row[3], row[4])
	for bay: Array in [
		[cold, &"ShortWall_Metal2_Straight", -20.35, -15.35, 1.9, PI * 0.5],
		[cold, &"ShortWall_MetalPlates_Corner_Inner", -21.55, -14.52, 1.75, PI * 0.5],
		[power, &"ShortWall_AccentStrip_Straight", 20.18, -15.4, 1.9, -PI * 0.5],
		[power, &"ShortWall_DarkPlastic_Corner_Outer", 21.42, -14.6, 1.8, -PI * 0.5],
		[reactor, &"ShortWall_Triangles_Straight", -10.26, -39.46, 3.0, PI * 0.5],
		[reactor, &"ShortWall_DarkMetal2_Straight", 10.26, -39.46, 3.0, -PI * 0.5],
		[uplink, &"ShortWall_WhitePlate2_Straight", 5.3, -58.15, 1.78, -PI * 0.5],
	]:
		kit.fit(bay[0], bay[1], Vector3(bay[2], 0, bay[3]), Vector3(bay[4], 0.98, 0.72), bay[5])
		architecture._box(bay[0], Vector3(bay[2], 0.49, bay[3]),
			Vector3(0.68, 0.98, bay[4] - 0.08), "rib", true, false)
