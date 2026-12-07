extends RefCounted
## Each object occupies its intended type of station room rather than spawning
## a row of catalog samples. Collider proxy dimensions leave walkways clear.

static func mount(arq: Node3D) -> void:
	var dorm: Node3D = arq.sleep
	var cargo: Node3D = arq.cargo
	var dock: Node3D = arq.dock
	var bridge: Node3D = arq.command
	var extraction: Node3D = arq.flight
	_quarters(arq, dorm)
	_cargo(arq, cargo)
	_controls(arq, dock, bridge, extraction)
	_frames(arq, dorm, cargo, dock, bridge, extraction)


static func _quarters(arq: Node3D, hall: Node3D) -> void:
	var kit: RefCounted = arq.kit
	_place(arq, hall, &"bed-double", Vector3(-21.85, 0, -4.18), Vector3(2.18, 0.79, 2.05), 0.0)
	kit.fit(hall, &"bed-double-cover", Vector3(-21.78, 0.57, -3.95), Vector3(2.12, 0.25, 1.18), PI * 0.5)
	_place(arq, hall, &"bed-single", Vector3(-18.85, 0, -4.18), Vector3(1.12, 0.78, 2.04), 0.0)
	kit.fit(hall, &"bed-single-cover", Vector3(-18.84, 0.57, -4.01), Vector3(1.06, 0.23, 1.22), PI * 0.5)
	_place(arq, hall, &"bed-single", Vector3(-17.32, 0, -4.13), Vector3(1.12, 0.78, 2.04), 0.0)
	_place(arq, hall, &"table", Vector3(-23.06, 0, 0.05), Vector3(1.32, 0.80, 1.37), PI * 0.5)
	_place(arq, hall, &"chair", Vector3(-21.60, 0, 0.35), Vector3(0.59, 1.06, 0.66), PI * 0.5)
	_place(arq, hall, &"chair-cushion", Vector3(-19.97, 0, 2.72), Vector3(0.63, 1.06, 0.66), 0.0)
	_place(arq, hall, &"chair-armrest", Vector3(-22.92, 0, 2.70), Vector3(0.65, 1.12, 0.62), 0.0)
	_place(arq, hall, &"table-inset-small", Vector3(-21.45, 0, 3.72), Vector3(1.82, 0.88, 1.25), 0.0)
	kit.fit(hall, &"display-wall", Vector3(-24.62, 1.65, 1.28), Vector3(1.11, 0.74, 0.42), PI * 0.5)
	kit.fit(hall, &"wall-switch", Vector3(-23.98, 0.96, -4.16), Vector3(0.20, 0.38, 0.058), PI * 0.5)
	kit.fit(hall, &"floor-detail", Vector3(-16.0, -0.30, 3.85), Vector3(1.35, 0.32, 1.2))
	_build_step(arq, hall, &"stairs-small-center", Vector3(-18.2, 0, 4.44), 2.35, 0.19, 0.75, PI)
	_build_step(arq, hall, &"stairs-small-corner-inner", Vector3(-19.76, 0, 4.90), 0.67, 0.20, 0.68, PI)
	_build_step(arq, hall, &"stairs-small-corner", Vector3(-16.71, 0, 4.92), 0.66, 0.20, 0.68, PI)
	arq.project_box(hall, Vector3(-18.22, 0.09, 5.48), Vector3(3.11, 0.19, 0.66), "hull", true)
	arq._label(hall, "CAMAROTES  /  LINHA MÉDICA", Vector3(-19.65, 3.40, -5.45), Color("#b9e9f5"), 0.0065)


static func _cargo(arq: Node3D, bay: Node3D) -> void:
	var kit: RefCounted = arq.kit
	_place(arq, bay, &"container-flat-open", Vector3(17.2, 0, -4.18), Vector3(1.84, 1.10, 2.41), 0.07)
	_place(arq, bay, &"container-flat", Vector3(15.15, 0, -4.39), Vector3(1.55, 0.72, 2.25), 0.08)
	_place(arq, bay, &"container-tall", Vector3(24.38, 0, -5.19), Vector3(1.70, 2.05, 1.74), -0.13)
	_place(arq, bay, &"container-wide", Vector3(22.05, 0, -5.1), Vector3(1.77, 1.18, 1.88), 0.0)
	_place(arq, bay, &"container", Vector3(24.68, 0, 0.30), Vector3(1.13, 1.20, 1.13), 0.20)
	_place(arq, bay, &"skip", Vector3(24.05, 0, 4.73), Vector3(1.5, 1.14, 2.56), PI * 0.5)
	_place(arq, bay, &"skip-rocks", Vector3(20.90, 0, 4.7), Vector3(1.5, 1.43, 2.54), PI * 0.5)
	kit.fit(bay, &"rocks", Vector3(20.54, 0, 2.93), Vector3(1.10, 0.32, 0.98), 0.05)
	_place(arq, bay, &"structure-barrier-high", Vector3(18.49, 0, 4.72), Vector3(0.70, 1.26, 3.55), 0.0)
	_place(arq, bay, &"structure-barrier", Vector3(16.05, 0, 4.27), Vector3(2.48, 0.90, 0.76), 0.0)
	for x: float in [16.76, 19.75, 22.80]:
		kit.fit(bay, &"pipe", Vector3(x, 1.90, -6.27), Vector3(0.50, 2.27, 0.48))
		kit.fit(bay, &"pipe-bend", Vector3(x, 3.64, -6.22), Vector3(0.77, 0.88, 0.47))
		kit.fit(bay, &"pipe-ring", Vector3(x, 2.53, -6.27), Vector3(0.62, 0.38, 0.60))
	kit.fit(bay, &"pipe-end", Vector3(16.76, 1.75, -6.27), Vector3(0.59, 0.31, 0.62))
	kit.fit(bay, &"pipe-end-colored", Vector3(22.80, 1.70, -6.27), Vector3(0.59, 0.36, 0.62))
	kit.fit(bay, &"pipe-ring-colored", Vector3(19.75, 2.10, -6.27), Vector3(0.65, 0.31, 0.62))
	kit.fit(bay, &"pipe-bend-diagonal", Vector3(22.70, 3.67, -5.80), Vector3(0.79, 1.11, 0.75), PI * 0.18)
	arq._label(bay, "TRIAGEM  /  AMOSTRAS DO CINTURÃO", Vector3(20.05, 3.32, -6.54), Color("#fdc58c"), 0.0065)
	_build_step(arq, bay, &"stairs-small-edge", Vector3(24.45, 0, -3.85), 1.97, 0.19, 0.71, 0.0)
	_build_step(arq, bay, &"stairs-small-edges", Vector3(22.27, 0, -3.82), 2.20, 0.20, 0.72, 0.0)


static func _controls(arq: Node3D, dock: Node3D, bridge: Node3D, exit: Node3D) -> void:
	var kit: RefCounted = arq.kit
	var y: float = arq.ELEVATED
	_place(arq, dock, &"structure", Vector3(-8.35, 0, 6.61), Vector3(1.94, 1.42, 1.68), 0.0)
	_place(arq, dock, &"structure", Vector3(8.35, 0, 6.61), Vector3(1.94, 1.42, 1.68), 0.0)
	kit.fit(dock, &"display-wall-wide", Vector3(0.0, 2.26, 8.72), Vector3(2.9, 1.45, 0.63), PI)
	_place(arq, bridge, &"table-large", Vector3(0, y, -19.60), Vector3(3.3, 0.89, 1.63), 0.0)
	kit.fit(bridge, &"table-display-planet", Vector3(0, y + 0.80, -19.66), Vector3(1.55, 0.68, 1.35))
	_place(arq, bridge, &"table-display", Vector3(-4.05, y, -12.29), Vector3(2.0, 0.95, 1.23), PI * 0.5)
	_place(arq, bridge, &"table-inset", Vector3(4.05, y, -12.28), Vector3(2.17, 0.95, 1.23), -PI * 0.5)
	_place(arq, bridge, &"chair-armrest-headrest", Vector3(-3.01, y, -12.31), Vector3(0.68, 1.26, 0.66), -PI * 0.5)
	_place(arq, bridge, &"chair-headrest", Vector3(3.01, y, -12.31), Vector3(0.67, 1.24, 0.65), PI * 0.5)
	kit.fit(bridge, &"computer-wide", Vector3(-4.09, y + 0.91, -12.59), Vector3(1.02, 0.63, 0.55), PI * 0.5)
	kit.fit(bridge, &"computer-screen", Vector3(4.05, y + 0.91, -12.68), Vector3(1.05, 0.71, 0.64), -PI * 0.5)
	kit.fit(bridge, &"computer-system", Vector3(1.23, y + 0.84, -19.69), Vector3(0.87, 0.56, 0.56))
	_place(arq, exit, &"table-display-small", Vector3(3.83, y, -27.90), Vector3(1.69, 0.89, 1.24), -PI * 0.5)
	kit.fit(exit, &"computer", Vector3(3.85, y + 0.88, -28.04), Vector3(0.54, 0.62, 0.53), -PI * 0.5)
	_place(arq, exit, &"chair-cushion-headrest", Vector3(2.51, y, -27.94), Vector3(0.60, 1.20, 0.64), PI * 0.5)
	_prop_rail(arq, dock, &"rail", Vector3(-7.15, 0, 4.50), 2.54, 0.0)
	_prop_rail(arq, dock, &"rail-narrow", Vector3(7.17, 0, 4.50), 1.33, 0.0)
	_build_step(arq, exit, &"stairs-small-edge-handrail", Vector3(-4.37, y, -29.52), 2.02, 0.18, 0.61, 0.0)
	_build_step(arq, exit, &"stairs-small-edges-handrail", Vector3(4.35, y, -29.52), 2.0, 0.18, 0.62, 0.0)


static func _frames(arq: Node3D, dorm: Node3D, cargo: Node3D, dock: Node3D, bridge: Node3D,
		extraction: Node3D) -> void:
	var kit: RefCounted = arq.kit
	for item: Array in [
		[dorm, &"wall-corner", Vector3(-24.30, 0, -5.28), 4.69, 0.0],
		[dorm, &"wall-corner-banner", Vector3(-24.28, 0, 5.31), 4.70, PI * 0.5],
		[cargo, &"wall-corner-round", Vector3(26.21, 0, -6.26), 5.08, -PI * 0.5],
		[bridge, &"wall-corner-round-banner", Vector3(5.10, 1.75, -21.35), 4.73, 0.0],
	]:
		kit.fit(item[0], item[1], item[2], Vector3(1.36, item[3], 1.38), item[4])
	kit.fit(cargo, &"wall-detail", Vector3(26.70, 0.6, -1.85), Vector3(1.13, 2.31, 0.45), -PI * 0.5)
	kit.fit(dorm, &"wall-door-edge", Vector3(-19.22, 0, 5.78), Vector3(2.29, 4.31, 0.44), PI)
	kit.fit(dorm, &"wall-door-edge-banner", Vector3(-21.59, 0, 5.78), Vector3(2.39, 4.30, 0.44), PI)
	kit.fit(dorm, &"door-single-half", Vector3(-20.28, 0, 5.72), Vector3(2.09, 3.46, 0.35), PI)
	kit.fit(cargo, &"door-single-closed", Vector3(26.70, 0, -3.15), Vector3(2.08, 3.45, 0.37), -PI * 0.5)
	kit.fit(cargo, &"wall-door-center", Vector3(26.70, 3.34, -3.15), Vector3(2.82, 0.91, 0.65), -PI * 0.5)
	kit.fit(dock, &"wall-detail", Vector3(-9.44, 1.4, 8.75), Vector3(0.81, 2.64, 0.43), PI)
	kit.fit(extraction, &"door-double-half", Vector3(5.89, 1.75, -30.14),
		Vector3(2.42, 3.40, 0.39), -PI * 0.5)
	kit.fit(extraction, &"wall-switch", Vector3(-4.27, 2.79, -30.23), Vector3(0.22, 0.41, 0.12))


static func _place(arq: Node3D, room: Node3D, id: StringName, at: Vector3, extent: Vector3, angle: float) -> void:
	arq.kit.fit(room, id, at, extent, angle)
	var c: CollisionShape3D = arq._box_collider(room, at + Vector3.UP * extent.y * 0.47,
		extent * Vector3(0.88, 0.94, 0.82))
	c.rotation.y = angle


static func _prop_rail(arq: Node3D, room: Node3D, id: StringName, at: Vector3, width: float, angle: float) -> void:
	arq.kit.fit(room, id, at, Vector3(width, 0.84, 0.16), angle)
	var c: CollisionShape3D = arq._box_collider(room, at + Vector3.UP * 0.39, Vector3(width, 0.78, 0.13))
	c.rotation.y = angle


static func _build_step(arq: Node3D, room: Node3D, id: StringName, at: Vector3, width: float,
		rise: float, length: float, angle: float) -> void:
	arq.kit.fit(room, id, at, Vector3(width, rise, length), angle)
	var c: CollisionShape3D = arq._box_collider(room, at + Vector3.UP * rise * 0.5, Vector3(width, rise, length))
	c.rotation.y = angle
