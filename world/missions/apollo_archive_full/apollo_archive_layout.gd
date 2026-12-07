extends Node3D
## Dimensões e normais verificadas nos metadados do GLTF e no catálogo
## original. Traçado/junções, colisões, interação e iluminação são NOVA.
const NATIVE := "res://assets/thirdparty/apollo_native/"
const ROOMS := NATIVE + "02_Raummodule/"
const STANDARD := NATIVE + "01_Standard/"
const PROPS := NATIVE + "03_Objektassets/"
const BATCH := preload("res://world/missions/apollo_archive_full/apollo_material_batch.gd")
const HUB_PORTS := [
	Vector4(6.23, 0, 1, 0), Vector4(3.115, 5.395338, 0.5, 0.8660254),
	Vector4(-6.23, 0, -1, 0), Vector4(-3.115, -5.395338, -0.5, -0.8660254),
]
const TEE_PORTS := [Vector4(-2, 0, -1, 0), Vector4(2, 0, 1, 0), Vector4(0, 2, 0, 1)]
const CORNER_PORTS := [Vector4(2, 0, 1, 0), Vector4(0, 2, 0, 1)]
const DOOR_WIDTH := 2.04

var rooms: Dictionary = {}
var modules: Dictionary = {}
var links: Array[Dictionary] = []
var source_paths: Dictionary = {}
var _security: Dictionary = {}
var _used: Dictionary = {}
var _visual_tick := 0.0
var _cyan := _sign_material(Color("#89e7ee"))
var _amber := _sign_material(Color("#ffc276"))


func build() -> void:
	name = &"ArquiteturaAPOLLOOriginal"
	var dome := _put(&"cupula", "HUB-01_Zentralhub_OHNE_DACH_Y-UP", Vector3.ZERO, 0.0, HUB_PORTS, 12.46)
	rooms[&"cupula"] = dome
	_roof(dome, ROOMS + "HUB-01_GLASKUPPEL_SEPARAT_Y-UP.gltf")
	_hub_collision(dome)
	_lamp(dome, Color("#9dbddc"), 11.8, 1.8, 4.9)
	# Braço de Pressão: separa engenharia a leste e segurança a sudeste.
	var p := _corridor(&"leste", &"cupula", 0, "GANG_V4_GERADE_4M", 4.0, 0)
	p = _junction(&"pressao", p, 1, "GANG_V4_T_4M", TEE_PORTS, 1)
	var engineering_path := _corridor(&"engenharia_via", p, 0, "GANG_V4_GERADE_2M", 2.0, 0)
	_room(&"engenharia", engineering_path, 1, "Energieraum_PREMIUM_V01_ohne_Dach_TUER_SCHILD_FIX03", 8.0,
		Color("#fdc688"), "ENGENHARIA")
	var security_path := _corridor(&"seguranca_via", p, 2, "GANG_V4_GERADE_8M", 8.0, 0)
	_room(&"seguranca", security_path, 1, "Wachraum_V4_DETAILS_MITTIGE_TUER", 8.0, Color("#dad1f8"), "SEGURANÇA")
	# Enfermaria tem eclusa dupla e filtro próprio.
	var med := _corridor(&"triagem_via", &"cupula", 1, "GANG_V4_GERADE_4M", 4.0, 0)
	med = _corridor(&"dupla_eclusa", med, 1, "SCHLEUSE_V4_DOPPELTUER_4M", 4.0, 0)
	med = _corridor(&"enfermaria_via", med, 1, "GANG_V4_GERADE_8M", 8.0, 0)
	_room(&"enfermaria", med, 1, "Medizin_V4_DETAILS_MITTIGE_TUER", 8.0, Color("#adfff0"), "ENFERMARIA")
	# Logística a oeste: setor de comando e depósito são ramos diferentes.
	var west := _corridor(&"oeste", &"cupula", 2, "GANG_V4_GERADE_4M", 4.0, 0)
	west = _junction(&"logistica", west, 1, "GANG_V4_T_4M", TEE_PORTS, 1)
	var stock := _corridor(&"deposito_via", west, 0, "GANG_V4_GERADE_4M", 4.0, 0)
	_room(&"deposito", stock, 1, "Lagerraum_V4_DETAILS_MITTIGE_TUER", 8.0, Color("#fbd2ae"), "DEPÓSITO")
	var ops := _corridor(&"comando_via", west, 2, "GANG_V4_GERADE_8M", 8.0, 0)
	_room(&"comando", ops, 1, "Kommandoraum_V4_DETAILS_MITTIGE_TUER", 8.0, Color("#9fcafb"), "COMANDO")
	var clean := _corridor(&"sanitario_via_a", &"cupula", 3, "GANG_V4_GERADE_4M", 4.0, 0)
	clean = _junction(&"cotovelo", clean, 1, "GANG_V4_ECKE_4M", CORNER_PORTS, 1)
	clean = _corridor(&"sanitario_via_b", clean, 0, "GANG_V4_GERADE_2M", 2.0, 0)
	_room(&"sanitario", clean, 1, "Waschraum_V4_DETAILS_MITTIGE_TUER", 4.0, Color("#bdedec"), "SANITÁRIO")
	_guide(dome, 0, "A   ENGENHARIA / SEGURANÇA")
	_guide(dome, 1, "B   ECLUSA / ENFERMARIA")
	_guide(dome, 2, "C   COMANDO / DEPÓSITO")
	_guide(dome, 3, "D   SANITÁRIO")
	_install_security_door()
	_dress()
	_finish_visuals()
	_used.clear()


func _process(delta: float) -> void:
	_visual_tick -= delta
	if _visual_tick > 0.0:
		return
	_visual_tick = 0.25
	var world := get_parent() as WorldRoot
	if world == null or not is_instance_valid(world.player):
		return
	var eye := world.player.global_position
	# Mantém os quatro ramos imediatos visíveis; as salas distantes não
	# desenham através de paredes. Física e objetivos nunca são desativados.
	for section: Dictionary in modules.values():
		var holder := section["root"] as Node3D
		holder.visible = holder.global_position.distance_squared_to(eye) < 33.0 * 33.0


func get_point(section: StringName, local: Vector3 = Vector3.ZERO) -> Vector3:
	return (modules[section]["root"] as Node3D).to_global(local)


func get_front(section: StringName) -> Vector3:
	return (modules[section]["root"] as Node3D).global_basis.z.normalized()


func get_modules_used() -> int:
	return source_paths.size()


func open_security() -> void:
	if _security.is_empty() or bool(_security.get("open", false)):
		return
	_security["open"] = true
	(_security["collider"] as CollisionShape3D).set_deferred(&"disabled", true)
	for leaf: Node3D in _security["leaves"]:
		var travel := create_tween()
		travel.tween_property(leaf, "position", leaf.position + _door_delta(leaf, 1.01), 0.53)


func _put(id: StringName, filename: String, pos: Vector3, yaw: float, ports: Array, size: float) -> Dictionary:
	var holder := Node3D.new()
	holder.name = String(id)
	holder.position = pos
	holder.rotation.y = yaw
	add_child(holder)
	var form := _asset(holder, ROOMS + filename + ".gltf")
	var part := {"root": holder, "source": form, "ports": ports, "size": size, "file": filename,
		"leaves": []}
	modules[id] = part
	return part


func _join(id: StringName, previous: StringName, exit_index: int, filename: String, ports: Array,
		entry_index: int, size: float) -> Dictionary:
	var old: Dictionary = modules[previous]
	var root := old["root"] as Node3D
	var from_port: Vector4 = old["ports"][exit_index]
	var entry: Vector4 = ports[entry_index]
	var throat := root.to_global(_port_point(from_port))
	var direction := root.global_basis * _port_normal(from_port)
	var inward := -direction
	var rotation := atan2(inward.x, inward.z) - atan2(entry.z, entry.w)
	var world_pos := throat - _port_point(entry).rotated(Vector3.UP, rotation)
	var section := _put(id, filename, to_local(world_pos), rotation - global_rotation.y, ports, size)
	links.append({"from": previous, "to": id, "point": throat, "out": direction,
		"resolved": (section["root"] as Node3D).to_global(_port_point(entry)), "entry": inward})
	return section


func _room(id: StringName, previous: StringName, out_idx: int, model: String, size: float,
		tint: Color, title: String) -> void:
	var section := _join(id, previous, out_idx, model, [Vector4(0, size * 0.5, 0, 1)], 0, size)
	rooms[id] = section
	_envelope(section, size, size, true)
	var holder := section["root"] as Node3D
	if id == &"engenharia":
		_roof(section, ROOMS + "Energieraum_PREMIUM_V01_Dach_separat.gltf")
	else:
		var offsets: Array = [-2.0, 2.0] if size > 5.0 else [0.0]
		for x: float in offsets:
			for z: float in offsets:
				_roof(section, STANDARD + "Decke_4m.gltf", Vector3(x, 0, z))
	_lamp(section, tint, 7.7 if size > 5.0 else 4.3, 1.62, 2.45)
	_caption(holder, title, Vector3(0, 2.61, size * 0.5 + 0.435), tint, 0.0047)
	_caption(holder, "←  CÚPULA CENTRAL", Vector3(0, 2.47, size * 0.5 - 0.33), tint, 0.0043, PI)


func _corridor(id: StringName, previous: StringName, out_idx: int, model: String, length: float,
		in_idx: int) -> StringName:
	var ports := [Vector4(0, -length * 0.5, 0, -1), Vector4(0, length * 0.5, 0, 1)]
	var section := _join(id, previous, out_idx, model, ports, in_idx, length)
	_envelope(section, 4.0, length, false)
	_roof(section, ROOMS + "DACH_GANG_V4_%dM.gltf" % int(length))
	_lamp(section, Color("#b6ccd7"), maxf(4.1, length * 0.92), 0.77, 2.49)
	return id


func _junction(id: StringName, previous: StringName, out_idx: int, model: String,
		ports: Array, in_idx: int) -> StringName:
	var section := _join(id, previous, out_idx, model, ports, in_idx, 4.0)
	_envelope(section, 4.0, 4.0, false)
	_roof(section, ROOMS + "DACH_GANG_V4_4M.gltf")
	_lamp(section, Color("#b9d5ea"), 5.2, 0.90, 2.49)
	return id


func _asset(parent: Node3D, path: String, pos := Vector3.ZERO) -> Node3D:
	if not _used.has(path):
		_used[path] = load(path) as PackedScene
	var packed := _used[path] as PackedScene
	if packed == null:
		push_error("Módulo APOLLO ausente: %s" % path)
		return null
	var piece := packed.instantiate() as Node3D
	parent.add_child(piece, true)
	piece.position += pos
	source_paths[path] = true
	return piece


func _roof(module: Dictionary, path: String, pos := Vector3.ZERO) -> void:
	var root := module["root"] as Node3D
	var roof := _asset(root, path, pos)
	if roof != null and roof.find_children("*", "MeshInstance3D", true, false).size() > 40:
		BATCH.mesh_module(roof, roof, [])


func _envelope(module: Dictionary, x_dim: float, z_dim: float, room: bool) -> void:
	var root := module["root"] as Node3D
	var x_half := x_dim * 0.5
	var z_half := z_dim * 0.5
	_solid(root, Vector3(0, -0.115, 0), Vector3(x_dim + 0.022, 0.31, z_dim + 0.022))
	_solid(root, Vector3(0, 3.30, 0), Vector3(x_dim, 0.16, z_dim))
	for normal: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var at := normal * (x_half if normal.x != 0.0 else z_half)
		var across := z_half if normal.x != 0.0 else x_half
		var has_opening := false
		for port: Vector4 in module["ports"]:
			if _port_normal(port).dot(normal) > 0.95:
				has_opening = true
				break
		_wall(root, at, normal, across, has_opening, DOOR_WIDTH if room else 3.52)


func _hub_collision(dome: Dictionary) -> void:
	var root := dome["root"] as Node3D
	var shape := ConvexPolygonShape3D.new()
	var hull := PackedVector3Array()
	for i: int in 6:
		var angle := PI / 6.0 + PI * float(i) / 3.0
		var foot := Vector3(cos(angle) * 7.20, 0.038, sin(angle) * 7.20)
		hull.append(foot)
		hull.append(foot + Vector3.DOWN * 0.36)
	shape.points = hull
	_body(root, Vector3.ZERO, shape)
	for i: int in 6:
		var angle := PI * float(i) / 3.0
		var normal := Vector3(cos(angle), 0, sin(angle))
		var open := false
		for port: Vector4 in HUB_PORTS:
			if _port_normal(port).dot(normal) > 0.97:
				open = true
				break
		_wall(root, normal * 6.20, normal, 3.61, open, 2.11)


func _wall(root: Node3D, center: Vector3, outward: Vector3, half_width: float, open: bool,
		clear_width: float) -> void:
	var lateral := Vector3(outward.z, 0, -outward.x)
	var axes := Basis(lateral, Vector3.UP, outward)
	if not open:
		_solid(root, center + Vector3.UP * 1.62, Vector3(half_width * 2.0 + 0.11, 3.24, 0.23), axes)
		return
	var gap := clear_width * 0.5
	var piece := maxf(half_width - gap, 0.0)
	for side: float in [-1.0, 1.0]:
		_solid(root, center + lateral * side * (gap + piece * 0.5) + Vector3.UP * 1.62,
			Vector3(piece + 0.06, 3.24, 0.23), axes)
	_solid(root, center + Vector3.UP * 2.86, Vector3(clear_width + 0.04, 0.76, 0.23), axes)


func _finish_visuals() -> void:
	for key: StringName in modules:
		var module: Dictionary = modules[key]
		var geometry := module["source"] as Node3D
		if geometry == null:
			continue
		var leaves: Array[Node3D] = []
		for node: Node in geometry.find_children("*DOOR_LEAF*", "Node3D", true, false):
			leaves.append(node as Node3D)
		if key == &"engenharia" and leaves.is_empty():
			leaves = _energy_leaves(geometry)
		for leaf: Node3D in leaves:
			if key != &"seguranca":
				leaf.position += _door_delta(leaf, 1.025)
		module["leaves"] = leaves
		var parent := module["root"] as Node3D
		if geometry.find_children("*", "MeshInstance3D", true, false).size() > 38:
			BATCH.mesh_module(parent, geometry, leaves)
		if key == &"seguranca":
			_security["leaves"] = leaves
		for leaf: Node3D in leaves:
			if leaf.find_children("*", "MeshInstance3D", true, false).size() > 16:
				BATCH.mesh_module(leaf, leaf, [])
		parent.set_meta(&"source_path", geometry.scene_file_path)


func _energy_leaves(geometry: Node3D) -> Array[Node3D]:
	var leaves: Array[Node3D] = []
	for side: String in ["L", "R"]:
		var pieces: Array[Node3D] = []
		for node: Node in geometry.find_children("*DOOR_V2*", "MeshInstance3D", true, false):
			var label := String(node.name)
			if ("__%s__" % side) in label or (":%s:" % side) in label or ("_%s_" % side) in label:
				pieces.append(node as Node3D)
		if not pieces.is_empty():
			var leaf := Node3D.new()
			leaf.name = "DOOR_LEAF_" + side
			geometry.add_child(leaf)
			for mesh: Node3D in pieces:
				mesh.reparent(leaf, true)
			leaves.append(leaf)
	return leaves


static func _door_delta(leaf: Node3D, travel: float) -> Vector3:
	return leaf.basis.x.normalized() * travel * (-1.0 if "LEAF_L" in String(leaf.name) else 1.0)


func _install_security_door() -> void:
	var room := rooms[&"seguranca"]["root"] as Node3D
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.12, 2.53, 0.22)
	_security = {"collider": _body(room, Vector3(0, 1.24, 4.0), shape), "open": false}


func _dress() -> void:
	for row: Array in [
		[&"logistica", "Neu_Wartungswagen", Vector3(1.24, 0.045, 0.82), 0.0],
		[&"deposito", "Neu_Transportpalette", Vector3(-2.12, 0.045, 1.85), 0.0],
		[&"deposito", "Lager_Frachtkiste", Vector3(-2.18, 0.22, 1.85), PI / 2.0],
		# As duas caixas não estão no glTF decorado. Posições auditadas
		# no nível das prateleiras, sem sobrepor a via de circulação.
		[&"deposito", "Lager_Regalkiste", Vector3(0.12, 0.84, -3.355), PI * 0.5],
		[&"deposito", "Lager_Seitenregalbox", Vector3(3.34, 1.503, 0.04), 0.0],
		[&"engenharia", "Neu_Werkzeugkoffer", Vector3(-2.36, 0.045, 1.54), 0.0],
		[&"engenharia", "Neu_Fluessigkeitskanister", Vector3(-2.91, 0.045, 2.82), 0.20],
		[&"deposito_via", "Neu_Versorgungsfass", Vector3(1.39, 0.045, 0.12), 0.0],
		[&"sanitario", "Waschraum_Abfallbehaelter", Vector3(-1.37, 0.045, 1.31), 0.0],
	]:
		var parent := modules[row[0]]["root"] as Node3D
		var prop := _asset(parent, PROPS + row[1] + ".gltf", row[2])
		if prop != null:
			prop.rotation.y = row[3]
			if prop.find_children("*", "MeshInstance3D", true, false).size() > 38:
				BATCH.mesh_module(prop, prop, [])
	# Colisões de cobertura e mobiliário nas posições reais de cada ala.
	for row: Array in [
		[&"seguranca", Vector3(-2.72, 0.57, -1.44), Vector3(1.46, 1.14, 1.33)],
		[&"seguranca", Vector3(2.76, 0.60, -1.46), Vector3(1.25, 1.20, 1.30)],
		[&"deposito", Vector3(-2.12, 0.56, 1.83), Vector3(1.45, 1.12, 1.07)],
		[&"deposito", Vector3(2.76, 0.88, -2.91), Vector3(1.60, 1.76, 1.14)],
		[&"comando", Vector3(0, 0.61, -1.03), Vector3(2.11, 1.22, 1.34)],
		[&"engenharia", Vector3(0.85, 0.52, -0.46), Vector3(0.77, 1.05, 0.82)],
		[&"enfermaria", Vector3(-2.59, 0.46, -1.18), Vector3(1.02, 0.92, 1.60)],
		[&"enfermaria", Vector3(-3.20, 0.50, 1.45), Vector3(1.02, 1.0, 0.65)],
		[&"engenharia", Vector3(2.80, 0.49, -0.32), Vector3(0.96, 0.98, 0.76)],
		[&"comando", Vector3(2.75, 0.49, 1.30), Vector3(1.00, 0.98, 0.69)],
		[&"deposito", Vector3(-3.25, 0.49, -1.80), Vector3(1.00, 0.98, 0.65)],
		[&"sanitario", Vector3(-1.04, 0.45, -1.64), Vector3(0.83, 0.89, 0.59)],
		[&"engenharia", Vector3(-2.91, 0.445, 2.85), Vector3(0.40, 0.80, 0.33)],
		[&"deposito_via", Vector3(1.39, 0.51, 0.14), Vector3(0.72, 0.93, 0.69)],
	]:
		_solid(modules[row[0]]["root"] as Node3D, row[1], row[2])


func _guide(section: Dictionary, idx: int, title: String) -> void:
	var port: Vector4 = HUB_PORTS[idx]
	var outward := _port_normal(port)
	_caption(section["root"] as Node3D, title, _port_point(port) - outward * 0.49 + Vector3.UP * 2.74,
		_cyan.albedo_color, 0.0047, atan2(-outward.x, -outward.z))


func _caption(parent: Node3D, title: String, pos: Vector3, color: Color, meters: float,
		yaw := 0.0) -> void:
	var label := Label3D.new()
	label.text = title
	label.position = pos
	label.rotation.y = yaw
	label.modulate = color
	label.pixel_size = meters
	label.font_size = 46
	label.outline_size = 5
	label.visibility_range_end = 23.0
	parent.add_child(label)


func _lamp(module: Dictionary, tint: Color, reach: float, power: float, height: float) -> void:
	var root := module["root"] as Node3D
	var node := OmniLight3D.new()
	node.position.y = height
	node.light_color = tint
	node.light_energy = power
	node.omni_range = reach
	node.shadow_enabled = false
	root.add_child(node)


func _solid(parent: Node3D, pos: Vector3, wanted: Vector3, axes := Basis.IDENTITY) -> void:
	var profile := BoxShape3D.new()
	profile.size = wanted
	_body(parent, pos, profile, axes)


func _body(parent: Node3D, at: Vector3, profile: Shape3D, axes := Basis.IDENTITY) -> CollisionShape3D:
	var physics := StaticBody3D.new()
	physics.transform = Transform3D(axes, at)
	parent.add_child(physics)
	var area := CollisionShape3D.new()
	area.shape = profile
	physics.add_child(area)
	return area


static func _port_point(data: Vector4) -> Vector3:
	return Vector3(data.x, 0.0, data.y)


static func _port_normal(data: Vector4) -> Vector3:
	return Vector3(data.z, 0.0, data.w)


static func _sign_material(color: Color) -> StandardMaterial3D:
	var shader := StandardMaterial3D.new()
	shader.albedo_color = color
	shader.emission_enabled = true
	shader.emission = color
	return shader
