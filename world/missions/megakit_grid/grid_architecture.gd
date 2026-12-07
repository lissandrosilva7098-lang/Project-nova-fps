extends Node3D
## Layout: insertion -> transfer -> paired service wings -> reactor -> uplink.
## Colliders fit the architecture; kit meshes render in original PBR.
const Specimens = preload("res://world/missions/megakit_grid/grid_specimens.gd")
const Maintenance = preload("res://world/missions/megakit_grid/grid_maintenance.gd")
const NativeFinish = preload("res://world/missions/megakit_grid/grid_native_finish.gd")
const Kit = preload("res://world/missions/megakit_grid/grid_kit.gd")
const CYAN := Color("#63dcee")
const AMBER := Color("#ffb474")
const VIOLET := Color("#b4a3ff")
const RED := Color("#e8504b")
const HALF_DOOR := 2.8
const Y_FLOOR := 0.014

var kit := Kit.new()
var gates: Array[AnimatableBody3D] = []
var gate_status: Array[MeshInstance3D] = []
var gate_positions: Array[Vector3] = []
var _paints: Dictionary = {}
var _supports: Dictionary = {}


func build() -> void:
	_environment()
	var entry := _section("01_Eclusa")
	var hub := _section("02_Distribuicao")
	var coolant := _section("03_Arrefecimento")
	var switching := _section("04_Subestacao")
	var reactor := _section("05_Reator")
	var uplink := _section("06_Observatorio")
	# Wall edges are owned exactly once. The gap lists lie in world coordinates
	# and line up with the adjacent bay floor.
	_bay(entry, Rect2(-4.6, -8.0, 9.2, 12.5), 4.25, 0, {
		&"back": [Vector2(-HALF_DOOR, HALF_DOOR)], &"front": [],
		&"left": [], &"right": [],
	})
	_bay(hub, Rect2(-10.0, -25.0, 20.0, 17.0), 5.6, 1, {
		&"back": [Vector2(-HALF_DOOR, HALF_DOOR)],
		&"left": [Vector2(-20.0, -14.0)], &"right": [Vector2(-20.0, -14.0)],
	})
	_bay(coolant, Rect2(-23.0, -23.5, 13.0, 12.5), 4.9, 2, {
		&"back": [], &"front": [], &"left": [],
	})
	# The shared walls at x=±10 belong to the distribution hall. Fill the
	# non-opening portions of the taller hall above the wing's ceiling.
	_bay(switching, Rect2(10.0, -23.5, 13.0, 12.5), 4.9, 3, {
		&"back": [], &"front": [], &"right": [],
	})
	_bay(reactor, Rect2(-13.0, -48.0, 26.0, 23.0), 7.0, 4, {
		&"back": [Vector2(-HALF_DOOR, HALF_DOOR)],
		&"left": [], &"right": [],
	})
	_front_extension(hub, -8.0, 4.6, 10.0, 4.25, 5.6, 1)
	_front_extension(reactor, -25.0, 10.0, 13.0, 5.6, 7.0, 4)
	_bay(uplink, Rect2(-7.0, -60.0, 14.0, 12.0), 5.1, 5, {
		&"back": [], &"left": [], &"right": [],
	})
	_gate(hub, -8.0, 4.25, false)
	_gate(reactor, -25.0, 5.6, true)
	_gate(uplink, -48.0, 5.1, false)
	_branch_header(hub, -10.0, -17.0, "03  /  ARREFECIMENTO", CYAN)
	_branch_header(hub, 10.0, -17.0, "04  /  SUBESTAÇÃO", AMBER)
	_organize(entry, hub, coolant, switching, reactor, uplink)
	NativeFinish.fit(self, entry, hub, coolant, switching, reactor, uplink)
	Maintenance.mount(self, entry, hub, coolant, switching, reactor, uplink)
	Specimens.mount(self, uplink)


func flush() -> void:
	kit.flush()


func _section(label: String) -> Node3D:
	var zone := Node3D.new()
	zone.name = label
	add_child(zone)
	return zone


func _bay(zone: Node3D, rect: Rect2, roof: float, style: int, openings: Dictionary) -> void:
	var center := Vector3(rect.get_center().x, 0, rect.get_center().y)
	_box(zone, center + Vector3.DOWN * 0.22, Vector3(rect.size.x + 0.025, 0.44, rect.size.y + 0.025),
		"slab", true, false)
	_box(zone, center + Vector3.UP * (roof + 0.12), Vector3(rect.size.x, 0.24, rect.size.y), "deck", true)
	var nx := ceili(rect.size.x / 4.65)
	var nz := ceili(rect.size.y / 4.6)
	var cell := rect.size / Vector2(nx, nz)
	var surfaces: Array[StringName] = [&"Platform_Simple", &"Platform_Metal2", &"Platform_Simple2",
		&"Platform_Squares", &"Platform_DarkPlates", &"Platform_CenterPlate"]
	for ix: int in nx:
		for iz: int in nz:
			var tile := surfaces[style]
			if style == 1 and (ix == 0 or ix == nx - 1):
				tile = &"Platform_Squares"
			elif style == 4 and (ix == 0 or ix == nx - 1):
				tile = &"Platform_X"
			elif style == 5 and iz == nz - 1:
				tile = &"Platform_Metal2"
			var x := rect.position.x + (ix + 0.5) * cell.x
			var z := rect.position.y + (iz + 0.5) * cell.y
			kit.fit(zone, tile, Vector3(x, Y_FLOOR, z), Vector3(cell.x + 0.006, 0.006, cell.y + 0.006))
			if (ix + iz + style) % 3 == 0:
				kit.fit(zone, &"Platform_DarkPlates", Vector3(x, roof - 0.16, z),
					Vector3(cell.x, 0.16, cell.y))
		if ix % 2 == 0:
			var x := rect.position.x + (ix + 0.5) * cell.x
			_ceiling_rib(zone, x, roof, rect.position.y, rect.end.y, style)
	for edge: StringName in openings:
		var cross := edge in [&"back", &"front"]
		var start := rect.position.x if cross else rect.position.y
		var finish := rect.end.x if cross else rect.end.y
		var fixed := rect.position.y if edge == &"back" else rect.end.y
		if not cross:
			fixed = rect.position.x if edge == &"left" else rect.end.x
		_wall(zone, start, finish, fixed, roof, edge, style, openings[edge])
	var rows := 1 if rect.size.y < 15.0 else 2
	for i: int in rows:
		var z := rect.position.y + (i + 0.5) * rect.size.y / rows
		var tone := _tone(style)
		_lamp(zone, Vector3(center.x, roof - 0.75, z), tone, rect.size.x * 0.64 + 3.8, 2.45)
		if style in [1, 4]:
			var fill := 0.25 * rect.size.x
			for x: float in [-fill, fill]:
				_lamp(zone, Vector3(center.x + x, 3.1, z - 2.0), Color("#eceeff"), 8.4, 0.64)


func _wall(zone: Node3D, start: float, finish: float, fixed: float, roof: float,
		edge: StringName, style: int, gaps: Array) -> void:
	var cursor := start
	for gap: Vector2 in gaps:
		_segment(zone, cursor, gap.x, fixed, roof, edge, style)
		var span := gap.y - gap.x
		var point := _wall_point(edge, fixed, gap.x + span * 0.5)
		var lintel_y := 3.85 if edge in [&"left", &"right"] else 3.60
		if lintel_y < roof:
			var height := roof - lintel_y
			_box(zone, point + Vector3.UP * (lintel_y + 0.5 * height),
				_wall_size(edge, span, height, 0.37), "rib", true)
		cursor = gap.y
	_segment(zone, cursor, finish, fixed, roof, edge, style)


func _front_extension(zone: Node3D, z: float, inner: float, outer: float, lower: float, upper: float, style: int) -> void:
	_segment(zone, -outer, -inner, z, upper, &"front", style)
	_segment(zone, inner, outer, z, upper, &"front", style)
	_box(zone, Vector3(0, (lower + upper) * 0.5, z), Vector3(inner * 2.0, upper - lower, 0.47), "rib", true)


func _segment(zone: Node3D, start: float, finish: float, fixed: float, roof: float,
		edge: StringName, style: int) -> void:
	var span := finish - start
	if span < 0.01:
		return
	var p := _wall_point(edge, fixed, start + span * 0.5)
	_box(zone, p + Vector3.UP * roof * 0.5, _wall_size(edge, span, roof, 0.34), "rib", true, false)
	var count := ceili(span / 4.0)
	var width := span / count
	var yaw := _wall_angle(edge)
	var lower_variants: Array[StringName] = [&"WallBand_Straight", &"WallAstra_Straight_Flat",
		&"WallWindow_Straight", &"WallBand_Straight", &"WallAstra_Straight_Flat", &"WallWindow_Straight"]
	var top_variants: Array[StringName] = [&"TopSimple_Straight", &"TopCables_Straight",
		&"TopWindow_Straight", &"TopPlastic_Straight", &"TopCables_Straight", &"TopWindow_Straight"]
	var column_variants: Array[StringName] = [&"Column_Simple", &"Column_Astra", &"Column_Pipes",
		&"Column_Simple", &"Column_Round", &"Column_Astra"]
	for i: int in count:
		var ledge := _wall_point(edge, fixed, start + width * (i + 0.5))
		var lower := minf(3.0, roof - 1.28)
		kit.fit(zone, &"BottomMetal_Straight", ledge, Vector3(width, 0.61, 0.42), yaw)
		kit.fit(zone, lower_variants[style], ledge + Vector3.UP * 0.56, Vector3(width, lower, 0.34), yaw)
		kit.fit(zone, top_variants[style], ledge + Vector3.UP * (0.56 + lower),
			Vector3(width, roof - 0.56 - lower, 0.35), yaw)
		if i > 0:
			var rail := _wall_point(edge, fixed, start + width * i)
			kit.fit(zone, column_variants[style], rail, Vector3(0.44, roof - 0.06, 0.46), yaw)


func _wall_point(edge: StringName, fixed: float, along: float) -> Vector3:
	return Vector3(along, 0, fixed) if edge in [&"front", &"back"] else Vector3(fixed, 0, along)


func _wall_size(edge: StringName, span: float, height: float, depth: float) -> Vector3:
	return Vector3(span, height, depth) if edge in [&"front", &"back"] else Vector3(depth, height, span)


func _wall_angle(edge: StringName) -> float:
	match edge:
		&"front": return PI
		&"left": return PI * 0.5
		&"right": return -PI * 0.5
		_: return 0.0


func _gate(zone: Node3D, z: float, roof: float, tall: bool) -> void:
	var arch := &"Door_Frame_SquareTall" if tall else &"Door_Frame_Square"
	kit.fit(zone, arch, Vector3(0, 0, z), Vector3(6.45, minf(roof, 4.25), 0.58))
	var slide := AnimatableBody3D.new()
	slide.name = "Comporta%02d" % (gates.size() + 1)
	slide.position = Vector3(0, 1.8, z)
	slide.collision_layer = PhysicsLayers.WORLD
	slide.collision_mask = 0
	zone.add_child(slide)
	_shape(slide, Vector3.ZERO, Vector3(HALF_DOOR * 2.0 + 0.1, 3.6, 0.32))
	kit.fit(slide, &"Door_DarkMetal", Vector3(0, -1.8, 0.0), Vector3(5.7, 3.60, 0.43))
	gates.append(slide)
	gate_positions.append(slide.position)
	gate_status.append(_box(zone, Vector3(0, 3.70, z + 0.37), Vector3(2.4, 0.06, 0.08), "status_closed"))
	_sign(zone, ["01  /  DISTRIBUIÇÃO", "05  /  REATOR", "06  /  OBSERVATÓRIO"][gates.size() - 1],
		Vector3(0, 4.02, z + 0.28), CYAN)


func set_gate(index: int, unlocked: bool) -> void:
	var slide := gates[index]
	if unlocked == bool(slide.get_meta(&"unlocked", false)):
		return
	slide.set_meta(&"unlocked", unlocked)
	gate_status[index].material_override = _paint("status_open" if unlocked else "status_closed")
	var target := gate_positions[index] + Vector3.UP * (3.74 if unlocked else 0.0)
	var old := slide.get_meta(&"motor") as Tween if slide.has_meta(&"motor") else null
	if old != null and old.is_valid():
		old.kill()
	var tween := slide.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(slide, "position", target, 0.48).set_trans(Tween.TRANS_CUBIC)
	var profile := slide.get_child(0) as CollisionShape3D
	tween.tween_callback(func() -> void:
		profile.set_deferred(&"disabled", unlocked)
		slide.remove_meta(&"motor")
	)
	slide.set_meta(&"motor", tween)


func _branch_header(zone: Node3D, x: float, z: float, text: String, tint: Color) -> void:
	var yaw := -PI * 0.5 if x > 0.0 else PI * 0.5
	kit.fit(zone, &"Door_Frame_Square", Vector3(x, 0, z), Vector3(6.85, 4.01, 0.48), yaw)
	_sign(zone, text, Vector3(x - signf(x) * 0.27, 4.14, z), tint, yaw)


func _organize(entry: Node3D, hub: Node3D, coolant: Node3D, switching: Node3D, reactor: Node3D, uplink: Node3D) -> void:
	_sign(entry, "REDE MERIDIANA   /   ACESSO 06", Vector3(0, 2.42, -6.94), CYAN)
	_sign(reactor, "FLUXO DE RESSONÂNCIA", Vector3(0, 5.15, -46.9), VIOLET)
	_sign(uplink, "TRANSMISSÃO  /  ESTAÇÃO LIMIAR", Vector3(0, 2.85, -59.6), CYAN)
	_cover(entry, &"Prop_Crate4", Vector3(3.63, 0, -2.2), Vector3(1.05, 1.1, 1.8))
	for x: float in [-6.4, 6.4]:
		_cover(hub, &"Prop_Crate3", Vector3(x, 0, -12.25), Vector3(2.0, 1.08, 1.43))
		_cover(hub, &"Prop_Barrel_Large", Vector3(x, 0, -19.9), Vector3(1.05, 1.42, 1.05))
	for z: float in [-12.7, -21.6]:
		kit.fit(coolant, &"Column_Pipes", Vector3(-20.0, 0, z), Vector3(1.22, 4.7, 1.02))
		kit.fit(coolant, &"Prop_Vent_Big", Vector3(-22.75, 1.40, z), Vector3(2.8, 1.4, 0.4), PI * 0.5)
		_cover(switching, &"Prop_Chest", Vector3(20.15, 0, z), Vector3(1.8, 0.94, 1.2))
	for x: float in [-8.0, 8.0]:
		for z: float in [-32.5, -42.2]:
			_cover(reactor, &"Column_Round", Vector3(x * 0.63, 0, z), Vector3(1.46, 4.45, 1.46))
			kit.fit(reactor, &"Prop_Light_Small", Vector3(x * 0.63, 4.49, z),
				Vector3(1.60, 0.45, 1.60))
			_box(reactor, Vector3(x * 0.63, 4.50, z), Vector3(0.18, 0.2, 1.37), "violet")
		_cover(reactor, &"Prop_Crate4", Vector3(x * 0.56, 0, -37.5), Vector3(2.05, 1.24, 1.48))
	for x: float in [-1.05, 1.05]:
		_box(reactor, Vector3(x, 0.019, -36.0), Vector3(0.033, 0.028, 21.0), "violet")
		_box(entry, Vector3(x, 0.016, -1.3), Vector3(0.037, 0.025, 12.2), "status_open")
	kit.fit(uplink, &"Prop_ItemHolder", Vector3(-4.60, 0, -58.12), Vector3(1.46, 1.42, 1.25))
	# Planted as a shielded inspection window, not a glass floor or blocking prop.
	kit.fit(uplink, &"Platform_Window_Wide", Vector3(0, 1.98, -59.77), Vector3(8.2, 2.18, 0.44))
	_cover(uplink, &"Prop_Chest", Vector3(4.58, 0, -56.1), Vector3(1.48, 0.80, 1.0))


func _ceiling_rib(zone: Node3D, x: float, roof: float, low_z: float, high_z: float, style: int) -> void:
	var z := (low_z + high_z) * 0.5
	_box(zone, Vector3(x, roof - 0.19, z), Vector3(0.19, 0.22, high_z - low_z), "rib")
	for t: float in [0.28, 0.72]:
		var at := Vector3(x, roof - 0.40, lerpf(low_z, high_z, t))
		kit.fit(zone, &"Prop_Light_Wide", at, Vector3(1.0, 0.25, 0.48), PI * 0.5)
		_box(zone, at + Vector3.DOWN * 0.018, Vector3(0.49, 0.04, 0.075),
			"violet" if style == 4 else ("amber" if style == 3 else "status_open"))


func _cover(zone: Node3D, model: StringName, at: Vector3, extent: Vector3) -> void:
	kit.fit(zone, model, at, extent)
	_box(zone, at + Vector3.UP * extent.y * 0.5, extent * Vector3(0.94, 1.0, 0.93), "rib", true, false)


func stage_console(zone: Node3D, at: Vector3, screen: MeshInstance3D, index: int) -> void:
	kit.fit(zone, &"Prop_AccessPoint" if index == 0 else &"Prop_Computer", at, Vector3(1.45, 1.27, 0.82))
	_box(zone, at + Vector3.UP * 0.52, Vector3(1.33, 1.04, 0.72), "rib", true, false)
	screen.material_override = _paint("status_closed")


func console_lamp(holder: Node3D) -> MeshInstance3D:
	return _box(holder, Vector3(0, 0.29, 0.34), Vector3(0.63, 0.048, 0.045), "status_closed")


func set_console_lamp(lamp: MeshInstance3D, live: bool) -> void:
	lamp.material_override = _paint("status_open" if live else "status_closed")


func _box(zone: Node3D, center: Vector3, extents: Vector3, finish: String, solid := false,
		visible := true) -> MeshInstance3D:
	var mesh: MeshInstance3D = null
	if visible:
		mesh = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = extents
		mesh.mesh = box
		mesh.position = center
		mesh.material_override = _paint(finish)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(mesh)
	if solid:
		if not _supports.has(zone):
			var body := StaticBody3D.new()
			body.name = &"ShellCollisions"
			body.collision_layer = PhysicsLayers.WORLD
			body.collision_mask = 0
			zone.add_child(body)
			_supports[zone] = body
		_shape(_supports[zone], center, extents)
	return mesh


static func _shape(owner: Node3D, center: Vector3, extents: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = extents
	hit.shape = shape
	hit.position = center
	owner.add_child(hit)


static func _tone(style: int) -> Color:
	return [CYAN, Color("#d6e4ff"), CYAN, AMBER, VIOLET, Color("#e5e7ff")][style]


func _paint(id: String) -> StandardMaterial3D:
	if not _paints.has(id):
		var tone: Color = {
			"slab": Color("#202630"), "deck": Color("#2b313a"), "rib": Color("#303844"),
			"status_open": CYAN, "status_closed": RED, "amber": AMBER, "violet": VIOLET,
		}.get(id, Color.GRAY)
		var m := StandardMaterial3D.new()
		m.albedo_color = tone
		m.roughness = 0.76
		m.metallic = 0.57
		if id.begins_with("status_") or id in ["amber", "violet"]:
			m.emission_enabled = true
			m.emission = tone
			m.emission_energy_multiplier = 1.1
		_paints[id] = m
	return _paints[id] as StandardMaterial3D


func _environment() -> void:
	var surroundings := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0c1017")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d6ddeb")
	env.ambient_light_energy = 0.66
	surroundings.environment = env
	add_child(surroundings)


static func _lamp(zone: Node3D, at: Vector3, tint: Color, radius: float, power: float) -> void:
	var lantern := OmniLight3D.new()
	lantern.position = at
	lantern.light_color = tint
	lantern.light_energy = power
	lantern.omni_range = radius
	lantern.omni_attenuation = 1.24
	lantern.shadow_enabled = false
	zone.add_child(lantern)


static func _sign(zone: Node3D, text: String, at: Vector3, tint: Color, yaw := 0.0) -> void:
	var sign := Label3D.new()
	sign.text = text
	sign.position = at
	sign.rotation.y = yaw
	sign.font_size = 53
	sign.pixel_size = 0.0063
	sign.modulate = tint
	sign.outline_size = 5
	sign.visibility_range_end = 30.0
	zone.add_child(sign)
