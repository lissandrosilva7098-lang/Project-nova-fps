extends RefCounted
## Art-only mesh generators for the Sabiá. Explicit curved normals on every
## compound panel and shared wheel resources preserve continuous highlights.

const SIDES := 32
const RIM_SIDES := 44


## The stations are z, half-width, keel height, and crown height.
static func shell(stations: Array[Vector4], width_power := 0.66, vertical_power := 0.83, footwell := false) -> ArrayMesh:
	var profile := sampled_profile(stations)
	var sides := 48 if footwell else SIDES
	var surface := _tool()
	for i: int in range(profile.size() - 1):
		for j: int in sides:
			var a := [i, j]
			var b := [i, j + 1]
			var c := [i + 1, j + 1]
			var d := [i + 1, j]
			for index: Array in [a, b, c, a, c, d]:
				var k: int = index[0]
				var s: int = index[1]
				var angle := TAU * float(s) / sides
				var p := _body_point(profile[k], angle, width_power, vertical_power, footwell)
				var along := _body_point(profile[mini(k + 1, profile.size() - 1)], angle, width_power, vertical_power, footwell) 					- _body_point(profile[maxi(0, k - 1)], angle, width_power, vertical_power, footwell)
				var around := _body_point(profile[k], angle + 0.015, width_power, vertical_power, footwell) 					- _body_point(profile[k], angle - 0.015, width_power, vertical_power, footwell)
				_vertex(surface, p, along.cross(around).normalized(), Vector2(float(s) / sides, float(k) * 0.08))
	# Closes both short ends (panels use short near-zero cross sections).
	for end: int in [0, profile.size() - 1]:
		var v := profile[end]
		var center := Vector3(0.0, (v.z + v.w) * 0.5, v.x)
		var n := Vector3.FORWARD if end == 0 else Vector3.BACK
		for j: int in sides:
			var a := _body_point(v, TAU * float(j) / sides, width_power, vertical_power, footwell)
			var b := _body_point(v, TAU * float(j + 1) / sides, width_power, vertical_power, footwell)
			_vertex(surface, center, n, Vector2(0.5, 0.5))
			_vertex(surface, b if end == 0 else a, n, Vector2(a.x, a.y))
			_vertex(surface, a if end == 0 else b, n, Vector2(b.x, b.y))
	surface.index()
	return surface.commit()


## Raw measured rings also used by the service armor, so every decal, fastener,
## and liner is attached to the same shaped monocoque, not a tangent plane.
static func sampled_profile(stations: Array[Vector4]) -> Array[Vector4]:
	var profile: Array[Vector4] = []
	for i: int in range(stations.size() - 1):
		for j: int in 4:
			profile.append(_hermite(stations[maxi(0, i - 1)], stations[i], stations[i + 1],
				stations[mini(i + 2, stations.size() - 1)], float(j) * 0.25))
	profile.append(stations[-1])
	return profile


static func skin_frame(profile: Array[Vector4], z: float, angle: float, lift := 0.0) -> Transform3D:
	var row := _row_at(profile, z)
	var p := _body_point(row, angle, 0.71, 0.76)
	var d_z := _body_point(_row_at(profile, z + 0.004), angle, 0.71, 0.76) \
		- _body_point(_row_at(profile, z - 0.004), angle, 0.71, 0.76)
	var d_angle := _body_point(row, angle + 0.007, 0.71, 0.76) \
		- _body_point(row, angle - 0.007, 0.71, 0.76)
	var normal := d_z.cross(d_angle).normalized()
	var tangent := d_angle.normalized()
	return Transform3D(Basis(tangent, normal, tangent.cross(normal)), p + normal * lift)


static func _row_at(profile: Array[Vector4], z: float) -> Vector4:
	var low := 0
	var high := profile.size() - 1
	while high - low > 1:
		var mid := (low + high) >> 1
		if profile[mid].x < z:
			low = mid
		else:
			high = mid
	var t := clampf(inverse_lerp(profile[low].x, profile[high].x, z), 0, 1)
	return profile[low].lerp(profile[high], t)


## Rounded lozenge cut directly on the skin. Uses matching projected normals
## and a height fall-off toward the edge, leaving a genuine physical seam
## where the raised replaceable armor meets its rubber gasket.
static func skin_plate(profile: Array[Vector4], bounds: Vector4, lift: float, skew := 0.0) -> ArrayMesh:
	var tool := _tool()
	for i: int in 14:
		for j: int in 10:
			var a := Vector2i(i, j)
			var b := Vector2i(i, j + 1)
			var c := Vector2i(i + 1, j + 1)
			var d := Vector2i(i + 1, j)
			for ij: Vector2i in [a, b, c, a, c, d]:
				var u := float(ij.x) / 14.0
				var v := float(ij.y) / 10.0
				var taper := 0.19 * (1.0 - smoothstep(0.0, 0.16, u)
					+ smoothstep(0.84, 1.0, u))
				var across := lerpf(taper, 1.0 - taper, v)
				var z := lerpf(bounds.x, bounds.y, u) + skew * (v - 0.5)
				var theta := lerpf(bounds.z, bounds.w, across)
				var near_edge := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
				var height := lift * lerpf(0.45, 1.0, smoothstep(0.0, 0.12, near_edge))
				var skin := skin_frame(profile, z, theta, height)
				_vertex(tool, skin.origin, skin.basis.y, Vector2(v, u))
	tool.index()
	return tool.commit()


static func crescent_plate(side: float, z: float) -> ArrayMesh:
	var mesh := _tool()
	for i: int in 23:
		for j: int in 6:
			var a := Vector2i(i, j)
			var b := Vector2i(i, j + 1)
			var c := Vector2i(i + 1, j + 1)
			var d := Vector2i(i + 1, j)
			for index: Vector2i in ([a, b, c, a, c, d] if side < 0.0 else [a, c, b, a, d, c]):
				var u := lerpf(0.145, 0.855, float(index.x) / 23.0)
				var v := float(index.y) / 6.0
				var taper := 0.09 * absf(2.0 * float(index.x) / 23.0 - 1.0)
				var inset := lerpf(0.45 + taper, 0.87 - taper, v)
				var base := _arch_point(side, z, u, inset, false)
				var tangent_u := _arch_point(side, z, u + 0.001, inset, false) - base
				var tangent_v := _arch_point(side, z, u, inset + 0.001, false) - base
				var n := (tangent_v.cross(tangent_u) * side).normalized()
				_vertex(mesh, base + n * (0.009 + 0.011 * sin(PI * v)),
					n, Vector2(v, float(index.x) / 23.0))
	mesh.index()
	return mesh.commit()


## Ergonomic bucket back along Y: each drafted row defines mill-to-mill width
## and the FRONT/BACK faces. Side bolsters are part of its curve, never a
## loose tube laid over a second upright mesh.
static func bucket_back(profile: Array[Vector4]) -> ArrayMesh:
	var tool := _tool()
	var low := profile[0].x
	var high := profile[-1].x
	for i: int in 38:
		for j: int in SIDES:
			var a := Vector2i(i, j)
			var b := Vector2i(i, j + 1)
			var c := Vector2i(i + 1, j + 1)
			var d := Vector2i(i + 1, j)
			for ij: Vector2i in [a, b, c, a, c, d]:
				var u := float(ij.x) / 38.0
				var v := float(ij.y) / SIDES
				var seat := seat_frame(profile, lerpf(low, high, u), TAU * v)
				_vertex(tool, seat.origin, seat.basis.y, Vector2(v, u))
	for top: bool in [false, true]:
		var mask := _row_at(profile, high if top else low)
		var n := Vector3.UP if top else Vector3.DOWN
		var center := Vector3(0.0, mask.x, (mask.z + mask.w) * 0.5)
		for j: int in SIDES:
			var a := _seat_point(mask, TAU * float(j) / SIDES)
			var b := _seat_point(mask, TAU * float(j + 1) / SIDES)
			_vertex(tool, center, n, Vector2(0.5, 0.5))
			_vertex(tool, a if top else b, n, Vector2(a.x, a.z))
			_vertex(tool, b if top else a, n, Vector2(b.x, b.z))
	tool.index()
	return tool.commit()


static func seat_frame(profile: Array[Vector4], height: float, angle: float, pad := 0.0) -> Transform3D:
	var row := _row_at(profile, height)
	var point := _seat_point(row, angle)
	var up := _seat_point(_row_at(profile, height + 0.003), angle) - _seat_point(
		_row_at(profile, height - 0.003), angle)
	var across := _seat_point(row, angle + 0.005) - _seat_point(row, angle - 0.005)
	var n := up.cross(across).normalized()
	var tangent := across.normalized()
	return Transform3D(Basis(tangent, n, tangent.cross(n)), point + n * pad)


static func _seat_point(row: Vector4, angle: float) -> Vector3:
	var sx := sin(angle)
	var front := cos(angle)
	var shoulder := smoothstep(0.38, 0.87, absf(sx)) * (1.0 - smoothstep(0.90, 1.01, row.x))
	var projected := (row.z + row.w) * 0.5 - signf(front) * pow(absf(front), 0.53) * (row.w - row.z) * 0.5
	projected -= shoulder * smoothstep(-0.18, 0.30, front) * 0.052
	return Vector3(signf(sx) * pow(absf(sx), 0.74) * row.y, row.x, projected)


## Upholstered pads are cut on the same seat surface and taper into a seam.
## The hull surrounds the pad and gently captures the driver at the ribcage.
static func seat_pad(profile: Array[Vector4], bounds: Vector4, rise: float) -> ArrayMesh:
	var tool := _tool()
	for i: int in 19:
		for j: int in 14:
			var a := Vector2i(i, j)
			var b := Vector2i(i, j + 1)
			var c := Vector2i(i + 1, j + 1)
			var d := Vector2i(i + 1, j)
			for ij: Vector2i in [a, b, c, a, c, d]:
				var u := float(ij.x) / 19.0
				var v := float(ij.y) / 14.0
				var taper := 0.17 * (1.0 - smoothstep(0.0, 0.18, u) + smoothstep(0.81, 1.0, u))
				var theta := lerpf(bounds.z, bounds.w, lerpf(taper, 1.0 - taper, v))
				var edge := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
				var at := seat_frame(profile, lerpf(bounds.x, bounds.y, u), theta,
					0.005 + rise * smoothstep(0.0, 0.15, edge))
				_vertex(tool, at.origin, at.basis.y, Vector2(v, u))
	tool.index()
	return tool.commit()


## Slim die-cast steering arms. The front tapers into the BACK of the leather
## at the rim; forged plate thickness is independent of the palm surface.
static func steering_spokes() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var contour := PackedVector2Array([
		Vector2(0.044, -0.024), Vector2(0.084, -0.021), Vector2(0.135, -0.011),
		Vector2(0.169, -0.012), Vector2(0.177, -0.007), Vector2(0.177, 0.007),
		Vector2(0.169, 0.012), Vector2(0.135, 0.011), Vector2(0.084, 0.021),
		Vector2(0.044, 0.024),
	])
	for angle: float in [-1.37, 1.37, PI]:
		var along := Vector2(sin(angle), cos(angle))
		var across := Vector2(cos(angle), -sin(angle))
		var front := PackedVector3Array()
		var edge := PackedVector3Array()
		var rear := PackedVector3Array()
		for pt: Vector2 in contour:
			var xy := along * pt.x + across * pt.y
			var soft_xy := along * pt.x + across * pt.y * 0.76
			var z := lerpf(0.014, 0.004, smoothstep(0.050, 0.171, pt.x))
			front.append(Vector3(soft_xy.x, soft_xy.y, z))
			edge.append(Vector3(xy.x, xy.y, z - 0.004))
			rear.append(Vector3(soft_xy.x, soft_xy.y, z - 0.014))
		for i: int in contour.size():
			var j := (i + 1) % contour.size()
			_flat_quad(tool, edge[i], edge[j], front[j], front[i])
			_flat_quad(tool, rear[i], rear[j], edge[j], edge[i])
		for i: int in range(1, contour.size() - 1):
			_flat(tool, front[0], front[i], front[i + 1])
			_flat(tool, rear[0], rear[i + 1], rear[i])
	tool.generate_normals()
	return tool.commit()


## Tapered accent on the outer edge of the plate, not a wide racing stripe.
static func fender_crimson_inlay(side: float, z: float) -> ArrayMesh:
	var tool := _tool()
	for i: int in 21:
		for j: int in 3:
			var a := Vector2i(i, j)
			var b := Vector2i(i, j + 1)
			var c := Vector2i(i + 1, j + 1)
			var d := Vector2i(i + 1, j)
			for point: Vector2i in ([a, b, c, a, c, d] if side < 0.0 else [a, c, b, a, d, c]):
				var t := float(point.x) / 21.0
				var u := lerpf(0.24, 0.76, t)
				var width := 0.055 * smoothstep(0.0, 0.20, t) * (1.0 - smoothstep(0.80, 1.0, t))
				var v := 0.909 + lerpf(-width, width, float(point.y) / 3.0)
				var p := _arch_point(side, z, u, v, false)
				var du := _arch_point(side, z, u + 0.001, v, false) - p
				var dv := _arch_point(side, z, u, v + 0.001, false) - p
				var n := (dv.cross(du) * side).normalized()
				_vertex(tool, p + n * 0.009, n, Vector2(float(point.y) / 3.0, t))
	tool.index()
	return tool.commit()


static func _body_point(v: Vector4, a: float, wp: float, vp: float, footwell := false) -> Vector3:
	var u := sin(a)
	var c := cos(a)
	var flank := 1.0 - 0.14 * smoothstep(-0.12, 0.75, -c)
	var x := v.y * signf(u) * pow(absf(u), wp) * flank
	var y := (v.w + v.z) * 0.5 + (v.w - v.z) * 0.5 * signf(c) * pow(absf(c), vp)
	if footwell:
		# Only the upper, inward portion of the driver's bay is pressed in.
		# The high outside sills stay attached to the hood and the wheel arches.
		var along := smoothstep(-0.488, -0.389, v.x) * (1.0 - smoothstep(0.02, 0.196, v.x))
		var inner := (1.0 - smoothstep(0.182, 0.351, absf(x))) * smoothstep(0.03, 0.35, c)
		var floor := 0.352 + 0.026 * smoothstep(-0.355, 0.13, v.x)
		y = lerpf(y, floor, along * inner)
	return Vector3(x, y, v.x)


static func _hermite(a: Vector4, b: Vector4, c: Vector4, d: Vector4, t: float) -> Vector4:
	return 0.5 * ((2.0 * b) + (-a + c) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t
		+ (-a + 3.0 * b - 3.0 * c + d) * t * t * t)


## A ring profile ordered so that the outside of the tread points away from
## the axle; both tire and alloy use the same continuous X-axis lathe.
static func wheel_profile(profile: Array[Vector2], steps := RIM_SIDES) -> ArrayMesh:
	var surface := _tool()
	for i: int in range(profile.size() - 1):
		for j: int in steps:
			var a := Vector2i(i, j)
			var b := Vector2i(i, j + 1)
			var c := Vector2i(i + 1, j + 1)
			var d := Vector2i(i + 1, j)
			for index: Vector2i in [a, b, c, a, c, d]:
				var k := index.x
				var theta := TAU * float(index.y) / steps
				var p := profile[k]
				var before := profile[maxi(k - 1, 0)]
				var after := profile[mini(k + 1, profile.size() - 1)]
				var deriv := after - before
				var tangent := Vector3(0.0, -sin(theta), cos(theta))
				var along := Vector3(deriv.x, deriv.y * cos(theta), deriv.y * sin(theta))
				_vertex(surface, Vector3(p.x, p.y * cos(theta), p.y * sin(theta)),
					along.cross(tangent).normalized(), Vector2(float(index.y) / steps, p.y + p.x))
	surface.index()
	return surface.commit()


## Raised directional rubber blocks over a sculpted sidewall. One mesh for
## both staggered rows per tire, not one draw call per lug.
static func tread(radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 23:
		for side: float in [-1.0, 1.0]:
			var phase := TAU * float(i) / 23.0 + (0.035 if side > 0.0 else 0.0)
			var corners := [
				Vector2(0.020 * side, -0.085), Vector2(0.071 * side, -0.042),
				Vector2(0.147 * side, -0.105), Vector2(0.146 * side, 0.049),
				Vector2(0.064 * side, 0.102), Vector2(0.019 * side, 0.027),
			]
			if side < 0.0:
				corners.reverse()
			var base := PackedVector3Array()
			var top := PackedVector3Array()
			for c: Vector2 in corners:
				base.append(_tread_point(c, phase, radius - 0.016))
				top.append(_tread_point(c.lerp(Vector2(side * 0.077, 0), 0.17), phase, radius + 0.006))
			for j: int in corners.size():
				var k := (j + 1) % corners.size()
				_flat_quad(tool, base[j], base[k], top[k], top[j])
			for j: int in range(1, corners.size() - 1):
				_flat(tool, top[0], top[j], top[j + 1])
	tool.generate_normals()
	return tool.commit()


static func _tread_point(c: Vector2, phase: float, radius: float) -> Vector3:
	var a := phase + c.y
	var r := radius - 0.021 * smoothstep(0.10, 0.16, absf(c.x))
	return Vector3(c.x, cos(a) * r, sin(a) * r)


## Curved sheet with highlighted outer arch and a dark trim: centerline is
## at each wheel, and radius grows on the inboard shoulder.
static func fender(side: float, z: float, trim: bool) -> ArrayMesh:
	var tool := _tool()
	var rows := 4 if trim else 9
	for i: int in 23:
		for j: int in rows:
			var a := Vector2i(i, j)
			var b := Vector2i(i, j + 1)
			var c := Vector2i(i + 1, j + 1)
			var d := Vector2i(i + 1, j)
			for index: Vector2i in ([a, b, c, a, c, d] if side < 0.0 else [a, c, b, a, d, c]):
				var u := float(index.x) / 23.0
				var v := float(index.y) / rows
				var p := _arch_point(side, z, u, v, trim)
				var du := _arch_point(side, z, u + 0.001, v, trim) - p
				var dv := _arch_point(side, z, u, v + 0.001, trim) - p
				_vertex(tool, p, (dv.cross(du) * side).normalized(), Vector2(u, v))
	tool.index()
	return tool.commit()


static func fender_lip(side: float, z: float) -> ArrayMesh:
	var rim := PackedVector3Array()
	for j: int in 27:
		rim.append(_arch_point(side, z, float(j) / 26.0, 1.0, false) - Vector3.UP * 0.007)
	return tube(rim, 0.010, 8)


static func _arch_point(side: float, z: float, u: float, v: float, trim: bool) -> Vector3:
	var a := lerpf(0.13, 3.01, u)
	var tip := pow(maxf(0.0, sin(a)), 0.65)
	var radius := 0.429 + 0.044 * tip
	var x := 0.501 + 0.444 * tip
	var across := 0.391 + 0.125 * tip
	var radius_drop := 0.047 * (1.0 - v) if trim else 0.0
	var insert := lerpf(across, x, v) if not trim else x + 0.011 * sin(PI * v)
	var r := radius - radius_drop + 0.065 * (1.0 - v) * (1.0 - v) if not trim else radius - radius_drop
	return Vector3(side * insert, 0.397 + r * sin(a), z + r * cos(a))


## Smooth thin-walled tubes for the spring, yoke and routing conduits.
static func tube(path: PackedVector3Array, radius: float, sides := 8) -> ArrayMesh:
	var tool := _tool()
	var frames: Array[Basis] = []
	var last_right := Vector3.RIGHT
	for i: int in path.size():
		var forward := (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]).normalized()
		var up := forward.cross(last_right).normalized()
		if up.length_squared() < 0.95:
			up = forward.cross(Vector3.BACK).normalized()
		var right := up.cross(forward).normalized()
		frames.append(Basis(right, up, forward))
		last_right = right
	for i: int in range(path.size() - 1):
		for j: int in sides:
			var a := Vector2i(i, j)
			var b := Vector2i(i, j + 1)
			var c := Vector2i(i + 1, j + 1)
			var d := Vector2i(i + 1, j)
			for index: Vector2i in [a, c, b, a, d, c]:
				var theta := TAU * float(index.y) / sides
				var normal := frames[index.x] * Vector3(cos(theta), sin(theta), 0.0)
				_vertex(tool, path[index.x] + normal * radius, normal,
					Vector2(float(index.y) / sides, float(index.x) / (path.size() - 1)))
	tool.index()
	return tool.commit()


static func spring() -> ArrayMesh:
	var helix := PackedVector3Array()
	for k: int in 110:
		var t := float(k) / 109.0
		var a := t * TAU * 6.75
		var lead := 0.50 + 0.50 * smoothstep(0.00, 0.08, t) * (1.0 - smoothstep(0.92, 1.0, t))
		var r := 0.072 * lead + 0.019 * (1.0 - lead)
		helix.append(Vector3(cos(a) * r, t - 0.5, sin(a) * r))
	return tube(helix, 0.012, 8)


## Six open spokes, their chamfered bevel geometry built into one mesh.
static func spokes() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in 6:
		var angle := TAU * float(j) / 6.0
		var ring := PackedVector3Array()
		var bevel := PackedVector3Array()
		var corners := [Vector2(0.072, -0.022), Vector2(0.168, -0.023),
			Vector2(0.203, 0.009), Vector2(0.185, 0.042), Vector2(0.076, 0.023)]
		for v: Vector2 in corners:
			var q := Vector2(v.x, v.y).rotated(angle)
			var r := v.lerp(Vector2(0.134, 0.009), 0.18).rotated(angle)
			ring.append(Vector3(0.141, q.x, q.y))
			bevel.append(Vector3(0.159, r.x, r.y))
		for k: int in corners.size():
			var next := (k + 1) % corners.size()
			_flat_quad(tool, ring[k], ring[next], bevel[next], bevel[k])
		for k: int in range(1, corners.size() - 1):
			_flat(tool, bevel[0], bevel[k + 1], bevel[k])
	tool.generate_normals()
	return tool.commit()


static func _tool() -> SurfaceTool:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	return t


static func _vertex(t: SurfaceTool, v: Vector3, n: Vector3, uv: Vector2) -> void:
	t.set_normal(n)
	t.set_uv(uv)
	t.add_vertex(v)


static func _flat(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	t.set_smooth_group(-1)
	t.add_vertex(a)
	t.add_vertex(b)
	t.add_vertex(c)


static func _flat_quad(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_flat(t, a, b, c)
	_flat(t, a, c, d)
