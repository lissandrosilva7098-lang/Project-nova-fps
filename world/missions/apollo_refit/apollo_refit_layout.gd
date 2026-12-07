extends "res://world/missions/apollo_archive_full/apollo_archive_layout.gd"
## Estaleiro manual. Módulos do Arquivista que reaparecem aqui são apenas
## passagens comuns; a cobertura adicional usa os 38 arquivos residuais.
const CROSS := [Vector4(-2, 0, -1, 0), Vector4(2, 0, 1, 0), Vector4(0, -2, 0, -1), Vector4(0, 2, 0, 1)]
var refit_doors: Dictionary = {}
var mounts: Dictionary = {}


func build() -> void:
	name = &"EstaleiroAPOLLOOriginal"
	var hub := _put(&"hub_refit", "HUB-01_Zentralhub_Glaskuppel_Y-UP", Vector3.ZERO, 0.0, HUB_PORTS, 12.46)
	rooms[&"hub_refit"] = hub
	_hub_collision(hub)
	_lamp(hub, Color("#8cb2dd"), 12.2, 1.8, 4.65)
	# Só o portão A é de serviço. B/C/D mantêm folhas nativas e física fechada,
	# em vez de expor o vazio para o jogador.
	for idx: int in [1, 2, 3]:
		var row: Vector4 = HUB_PORTS[idx]
		var normal := _port_normal(row)
		var axes := Basis(Vector3(normal.z, 0, -normal.x), Vector3.UP, normal)
		_solid(hub["root"], _port_point(row) - normal * 0.22 + Vector3.UP * 1.22,
			Vector3(2.23, 2.44, 0.34), axes)
		_guide(hub, idx, "SETOR SELADO")
	_guide(hub, 0, "A   USINA / MONTAGEM / RETORNO")

	var corridor := _corridor(&"refit_trunk", &"hub_refit", 0, "GANG_V4_GERADE_4M", 4.0, 0)
	var cross := _junction(&"refit_cross", corridor, 1, "GANG_V4_KREUZ_4M", CROSS, 0)
	# O GLTF combinado já traz o próprio teto. Nenhuma segunda casca é criada.
	var booster := _corridor(&"refit_power_path", cross, 1, "GANG_V4_GERADE_2M", 2.0, 0)
	var power := _join(&"refit_power_room", booster, 1,
		"Energieraum_PREMIUM_V01_mit_Dach_TUER_SCHILD_FIX03", [Vector4(0, 4, 0, 1)], 0, 8.0)
	_envelope(power, 8.0, 8.0, true)
	_lamp(power, Color("#f9ad76"), 8.0, 1.88, 2.48)
	_caption(power["root"], "USINA  /  CASCO FECHADO", Vector3(0, 2.58, 4.39), Color("#ffc495"), 0.0047)

	var hallway := _corridor(&"refit_factory_path", cross, 3, "GANG_V4_GERADE_4M", 4.0, 0)
	var factory := _assembly(hallway, 1)
	_cargo(factory)
	var endpath := _corridor(&"refit_end_path", cross, 2, "GANG_V4_GERADE_4M", 4.0, 0)
	var endpoint := _join(&"refit_end", endpath, 1, "GANG_V4_ENDSTUECK_4M",
		[Vector4(0, 2, 0, 1)], 0, 4.0)
	_envelope(endpoint, 4.0, 4.0, false)
	_roof(endpoint, ROOMS + "DACH_GANG_V4_4M.gltf")
	_lamp(endpoint, Color("#9de4e7"), 5.2, 1.56, 2.38)
	_natural_gate(&"dispatch", endpoint["root"], "APOLLO_Schiebetuer_V02_SAUBER_SEPARAT", Vector3(0, 0, 1.67), 2.03, 1.035)
	_caption(endpoint["root"], "RETORNO  /  DESPACHO", Vector3(0, 2.57, 2.43), Color("#a5eddf"), 0.0049)

	_prop_assemblies()
	_finish_refit()
	_used.clear()


func _assembly(previous: StringName, port: int) -> Dictionary:
	var hall := _manual(&"refit_hall", previous, port, 6.0, 16.0)
	var root := hall["root"] as Node3D
	_solid(root, Vector3(0, -0.12, 0), Vector3(16.02, 0.32, 12.02))
	_solid(root, Vector3(0, 3.13, 0), Vector3(16.02, 0.17, 12.02))
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		for z: float in [-4.0, 0.0, 4.0]:
			var floor := "Raumboden_Waben_4m" if absf(x) > 4.0 else "Boden_4m"
			if x == 2.0 and z == 0.0:
				floor = "Kreuzung_Boden_4m"
			_standard(root, floor, Vector3(x, 0, z))
			var roof := "Decke_4m"
			var rot := 0.0
			if absf(x) > 4.0:
				roof = "Decke_Aussenrand_4m" if absf(z) < 1.0 else "Decke_Aussenecke_4m"
				if x < 0.0 and z < 0.0:
					rot = PI * 0.5
				elif x > 0.0 and z > 0.0:
					rot = -PI * 0.5
				elif x > 0.0 and z <= 0.0:
					rot = PI
			_standard(root, roof, Vector3(x, 0, z), rot)
	for data: Array in [
		["Wand_Innenecke_Gehrung_4m", -8.0, -4.0, PI * 0.5],
		["Wand_mit_Leitungsanschluss_4m", -8.0, 0.0, PI * 0.5],
		["Wand_Technik_Anschluss_4m", -8.0, 4.0, PI * 0.5],
		["Wand_drehbar_4m", 8.0, -4.0, -PI * 0.5],
		["Wand_ohne_Leitungsanschluss_4m", 8.0, 0.0, -PI * 0.5],
		["Wand_mit_Leitungsanschluss_4m", 8.0, 4.0, -PI * 0.5],
	]:
		var point := Vector3(float(data[1]), 0, float(data[2]))
		_standard(root, data[0], point, data[3])
		_solid(root, point + Vector3.UP * 1.49, Vector3(0.19, 2.98, 4.03))
	for axis: float in [-1.0, 1.0]:
		_standard(root, "Eckprofil_Aussen_90", Vector3(8.0 * axis, 0, 6.0), PI if axis < 0 else 0.0)
		_standard(root, "Endwand_4m", Vector3(6.0 * axis, 0, -6.0), PI)
		var side_fill := _standard(root, "Wand_ohne_Leitungsanschluss_4m", Vector3(7.0 * axis, 0, 6.0))
		if side_fill != null:
			side_fill.scale.x *= 0.5
		_solid(root, Vector3(6.0 * axis, 1.5, -6.0), Vector3(4.0, 3.0, 0.22))
		_solid(root, Vector3(6.53 * axis, 1.5, 6.0), Vector3(2.98, 3.0, 0.22))
		# Tween-able door asset fills the central 4m; fixed native side plates
		# knit the remaining perimeter without leaving gaps.
		_standard(root, "Wand_mit_Leitungsanschluss_4m", Vector3(4.0 * axis, 0, 6.0))
		_solid(root, Vector3(3.03 * axis, 1.5, 6.0), Vector3(3.9, 3.0, 0.20))
		_solid(root, Vector3(3.06 * axis, 1.5, -6.0), Vector3(1.96, 3.0, 0.20))
	_natural_gate(&"factory", root, "Wand_Schiebetuer_4m", Vector3(0, 0, 6.0), 2.03, 1.03)
	_natural_gate(&"cargo", root, "Wand_Tor_8m", Vector3(0, 0, -6.0), 4.12, 1.99)
	_caption(root, "NAVE DE MONTAGEM", Vector3(0, 2.66, 6.39), Color("#9adce4"), 0.0059)
	_caption(root, "PORTÃO DE CARGA  /  8M", Vector3(0, 2.65, -5.63), Color("#ffc28d"), 0.0048)
	_caption(root, "BANCADA MÉDICA", Vector3(-7.59, 2.60, 2.85), Color("#8af6cf"), 0.0044, PI / 2.0)
	_caption(root, "BANCADA DE NAVEGAÇÃO", Vector3(7.62, 2.60, 2.70), Color("#9bdaf7"), 0.0044, -PI / 2.0)
	_lamp(hall, Color("#eac7a0"), 10.2, 2.0, 2.70)
	return hall


func _cargo(hall: Dictionary) -> void:
	var root := Node3D.new()
	root.name = &"refit_cargo_bay"
	add_child(root)
	var hall_root := hall["root"] as Node3D
	root.global_transform = hall_root.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -10.0))
	var sector := {"root": root, "size": 8.0, "ports": [Vector4(0, 4, 0, 1)]}
	modules[&"refit_cargo_bay"] = sector
	var seam := hall_root.to_global(Vector3(0, 0, -6))
	links.append({"from": &"refit_hall", "to": &"refit_cargo_bay", "point": seam,
		"out": -hall_root.global_basis.z, "resolved": root.to_global(Vector3(0, 0, 4)),
		"entry": root.global_basis.z})
	_solid(root, Vector3(0, -0.12, 0), Vector3(8.02, 0.32, 8.02))
	for x: float in [-2.0, 2.0]:
		_standard(root, "Endwand_4m", Vector3(x, 0, -4), PI)
		_solid(root, Vector3(x, 1.5, -4), Vector3(4.03, 3, 0.22))
		for z: float in [-2.0, 2.0]:
			_standard(root, "Boden_4m", Vector3(x, 0, z))
			_standard(root, "Decke_4m", Vector3(x, 0, z))
			_standard(root, "Wand_ohne_Leitungsanschluss_4m", Vector3(x * 2, 0, z), -signf(x) * PI / 2.0)
			_solid(root, Vector3(x * 2, 1.5, z), Vector3(0.22, 3, 4.03))
	_solid(root, Vector3(0, 3.13, 0), Vector3(8, 0.16, 8))
	_caption(root, "CARGA CERTIFICADA  /  REGISTRO", Vector3(0, 2.62, -3.68), Color("#8be7d7"), 0.0045)
	_lamp(sector, Color("#baddda"), 7.5, 1.75, 2.6)


func _manual(id: StringName, from: StringName, exit_idx: int, depth: float, width: float) -> Dictionary:
	var previous: Dictionary = modules[from]
	var root := previous["root"] as Node3D
	var port: Vector4 = previous["ports"][exit_idx]
	var point := root.to_global(_port_point(port))
	var out := root.global_basis * _port_normal(port)
	var hall := Node3D.new()
	hall.name = String(id)
	add_child(hall)
	var forward := -out
	hall.global_position = point + out * depth
	hall.global_rotation.y = atan2(forward.x, forward.z)
	var section := {"root": hall, "size": width, "ports": [Vector4(0, depth, 0, 1)]}
	modules[id] = section
	links.append({"from": from, "to": id, "point": point, "out": out,
		"resolved": hall.to_global(Vector3(0, 0, depth)), "entry": hall.global_basis.z})
	return section


func _standard(root: Node3D, part: String, pos: Vector3, angle := 0.0) -> Node3D:
	var mesh := _asset(root, STANDARD + part + ".gltf", pos)
	if mesh != null:
		mesh.rotation.y = angle
	return mesh


func _natural_gate(id: StringName, root: Node3D, asset: String, at: Vector3,
		clearance: float, travel: float) -> void:
	var gate := _standard(root, asset, at)
	var leaves: Array[Node3D] = []
	if gate != null:
		for part: Node in gate.find_children("*DOOR_LEAF*", "Node3D", true, false):
			leaves.append(part as Node3D)
	var shape := BoxShape3D.new()
	shape.size = Vector3(clearance, 2.42, 0.20)
	var barrier := _body(root, at + Vector3.UP * 1.22, shape)
	if id == &"dispatch":
		for side: float in [-1.0, 1.0]:
			var jamb := _standard(root, "Wand_ohne_Leitungsanschluss_4m", at + Vector3(side * 1.52, 0, 0))
			if jamb != null:
				jamb.scale.x *= 0.245
			_solid(root, at + Vector3(side * 1.52, 1.5, 0), Vector3(0.995, 3.0, 0.20))
		var lintel := _standard(root, "Wand_ohne_Leitungsanschluss_4m", at + Vector3.UP * 2.34)
		if lintel != null:
			lintel.scale *= Vector3(0.52, 0.22, 1.0)
		_solid(root, at + Vector3.UP * 2.71, Vector3(clearance, 0.58, 0.20))
	refit_doors[id] = {"leaves": leaves, "collider": barrier, "travel": travel, "open": false}
	for leaf: Node3D in leaves:
		BATCH.mesh_module(leaf, leaf, [])


func open_refit(id: StringName) -> void:
	var value: Dictionary = refit_doors[id]
	if bool(value["open"]):
		return
	value["open"] = true
	(value["collider"] as CollisionShape3D).set_deferred(&"disabled", true)
	for leaf: Node3D in value["leaves"]:
		var slide := create_tween()
		slide.tween_property(leaf, "position", leaf.position + _door_delta(leaf, float(value["travel"])), 0.49)


func _finish_refit() -> void:
	for key: StringName in modules:
		var module: Dictionary = modules[key]
		var geometry := module.get("source") as Node3D
		if geometry == null:
			continue
		var leaves: Array[Node3D] = []
		for node: Node in geometry.find_children("*DOOR_LEAF*", "Node3D", true, false):
			leaves.append(node as Node3D)
		if key == &"refit_power_room" and leaves.is_empty():
			leaves = _energy_leaves(geometry)
		for leaf: Node3D in leaves:
			if key != &"hub_refit" or "DOOR_A" in String(leaf.name):
				leaf.position += _door_delta(leaf, 1.025)
		if geometry.find_children("*", "MeshInstance3D", true, false).size() > 34:
			BATCH.mesh_module(module["root"], geometry, leaves)
		for leaf: Node3D in leaves:
			BATCH.mesh_module(leaf, leaf, [])


func _prop_assemblies() -> void:
	for data: Array in [
		[&"refit_hall", "Energie_Diagnoseplatz", Vector3(-3.22, 0.04, -3.70), 0.0, Vector3(1.22, 0.96, 0.73)],
		[&"refit_hall", "Energie_Verteiler", Vector3(-5.25, 0.04, -5.37), 0.0, Vector3(1.24, 2.64, 1.00)],
		[&"refit_hall", "Energie_Wartungskonsole", Vector3(3.28, 0.04, -3.65), 0.0, Vector3(1.07, 1.00, 0.70)],
		[&"refit_hall", "Energie_Wartungsmodul", Vector3(5.73, 0.04, -4.86), 0.0, Vector3(1.21, 1.34, 1.21)],
		[&"refit_hall", "Kommando_Kartentisch", Vector3(6.01, 0.04, 3.67), 0.0, Vector3(1.40, 0.91, 0.88)],
		[&"refit_hall", "Kommando_Konsole", Vector3(7.42, 0.04, -1.17), -PI / 2.0, Vector3(1.23, 1.42, 0.66)],
		[&"refit_hall", "Kommando_Navigationsterminal", Vector3(6.79, 0.04, 1.43), 0.0, Vector3(1.22, 1.00, 0.68)],
		[&"refit_hall", "Kommando_Stuhl", Vector3(7.33, 0.04, 4.50), 0.38, Vector3(0.66, 0.78, 0.60)],
		[&"refit_hall", "Medizin_Behandlungsliege", Vector3(-6.57, 0.04, 4.37), PI / 2.0, Vector3(1.03, 0.92, 1.94)],
		[&"refit_hall", "Medizin_Diagnostikgeraet", Vector3(-5.26, 0.04, 3.57), 0.31, Vector3(0.71, 1.60, 0.68)],
		[&"refit_hall", "Medizin_Dokumentationsplatz", Vector3(-6.78, 0.04, 0.66), 0.0, Vector3(1.20, 1.08, 0.71)],
		[&"refit_hall", "Medizin_Infusionsstaender", Vector3(-7.55, 0.04, 3.36), 0.0, Vector3(0.48, 2.03, 0.48)],
		[&"refit_hall", "Medizin_Materialcontainer", Vector3(-6.72, 0.04, -0.94), 0.0, Vector3(0.76, 0.80, 0.85)],
		[&"refit_hall", "Medizin_Materialschrank", Vector3(-7.21, 0.04, -2.97), PI / 2.0, Vector3(0.78, 2.14, 1.0)],
		[&"refit_cargo_bay", "Lager_Frachtcontainer", Vector3(-2.83, 0.04, 0.92), PI / 2.0, Vector3(1.32, 0.84, 1.17)],
		[&"refit_cargo_bay", "Lager_Logistikterminal", Vector3(0.75, 0.04, -2.54), 0.0, Vector3(1.23, 1.04, 0.72)],
		[&"refit_cargo_bay", "Lager_Regal", Vector3(-2.97, 0.04, -3.36), 0.0, Vector3(1.43, 2.35, 0.53)],
		[&"refit_cargo_bay", "Lager_Seitenregal", Vector3(3.36, 0.04, -1.47), -PI / 2.0, Vector3(1.49, 2.36, 0.61)],
		[&"refit_cargo_bay", "Lager_Transportkiste", Vector3(2.55, 0.04, 1.34), 0.34, Vector3(0.84, 1.20, 0.94)],
	]:
		var root := modules[data[0]]["root"] as Node3D
		var at: Vector3 = data[2]
		var new_prop := _asset(root, PROPS + data[1] + ".gltf", at)
		if new_prop == null:
			continue
		var yaw: float = data[3]
		new_prop.rotation.y = yaw
		mounts[data[1]] = new_prop
		var box: Vector3 = data[4]
		_solid(root, at + Vector3.UP * box.y * 0.5, box, Basis(Vector3.UP, yaw))
		if new_prop.find_children("*", "MeshInstance3D", true, false).size() > 30:
			BATCH.mesh_module(new_prop, new_prop, [])
