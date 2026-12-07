extends WorldRoot
## Instalação de contenção independente. O layout, colisões e circuito de
## pressão pertencem à NOVA; a geometria de acabamento vem de APOLLO/MegaKit.
const APOLLO := "res://assets/thirdparty/apollo_orion/"
const KIT := "res://assets/thirdparty/quaternius_megakit/"
const AMBER := Color("#ffc579")
const CYAN := Color("#7de9e8")
const GATE_X := 2.5

var mission_runner: MissionRunner
var encounter: EncounterSpawner
var _geo: Node3D
var _devices: Node3D
var _shells: Dictionary = {}
var _model_box: Dictionary = {}
var _gates: Array[StaticBody3D] = []
var _gate_profiles: Array[CollisionShape3D] = []
var _security_lights: Array[StandardMaterial3D] = []
var _sleeping: StandardMaterial3D
var _alloy: StandardMaterial3D
var _dark: StandardMaterial3D
var _threshold: StandardMaterial3D
var _guide: StandardMaterial3D


func _ready() -> void:
	_geo = _branch("Arquitetura")
	_devices = _branch("Dispositivos")
	_sleeping = _paint(Color("#170f11"), 0.22)
	_alloy = _paint(Color("#3e444c"), 0.62)
	_dark = _paint(Color("#171c25"), 0.43)
	_threshold = _paint(AMBER, 0.22, 1.08)
	_guide = _paint(CYAN, 0.16, 0.9)
	_environment()
	_rooms()
	_spawn(&"archive_insertion", Vector3(0, 0.07, 2.1), true)
	_spawn(&"archive_cp_decon", Vector3(0, 0.07, -10.6))
	_spawn(&"archive_cp_vault", Vector3(0, 0.07, -24.85))
	_terminal(&"archive_pressure", "Equalizar pressão", "01 / ECLUSA DE SERVIÇO", Vector3(-2.97, 0, -3.72), true)
	_terminal(&"archive_seal_a", "Sincronizar selo A", "02-A / SELO DO CIRCULADOR", Vector3(-5.36, 0, -19.76))
	_terminal(&"archive_seal_b", "Sincronizar selo B", "02-B / SELO DE RETORNO", Vector3(5.38, 0, -19.76))
	_terminal(&"archive_extract", "Transmitir dossiê", "03 / TRANSMISSÃO", Vector3(0, 0, -40.32))
	_reach_trigger(&"archive_decon_entry", Vector3(0, 0.9, -13.0))
	super()
	_install_mission()


func _install_mission() -> void:
	encounter = EncounterSpawner.new()
	encounter.name = "Encounters"
	encounter.min_player_distance = 3.6
	add_child(encounter)
	for row: Array in [
		[&"archive_decon", Vector3(-4.7, 0.08, -16.9)],
		[&"archive_decon", Vector3(4.7, 0.08, -16.9)],
		[&"archive_decon_rear", Vector3(0, 0.08, -20.6)],
		[&"archive_vault_guard", Vector3(0, 0.08, -35.75)],
		[&"archive_vault_side", Vector3(-4.7, 0.08, -34.6)],
	]:
		var marker := EncounterMarker.new()
		marker.group_id = row[0]
		marker.position = row[1]
		encounter.add_child(marker)
	mission_runner = MissionRunner.new()
	mission_runner.name = "MissionRunner"
	mission_runner.mission_id = &"quarantine_archive"
	mission_runner.encounter_spawner_path = ^"../Encounters"
	mission_runner.scope_path = ^".."
	mission_runner.start_delay_seconds = 0.65
	mission_runner.return_delay_seconds = 9.0
	mission_runner.objective_started.connect(_sync_checkpoint)
	add_child(mission_runner)
	MissionScore.mount(self, self, &"quarantine_archive")


func _sync_checkpoint(index: int, _objective: ObjectiveDefinition) -> void:
	_sync_gate(0, index >= 1)
	_sync_gate(1, index >= 4)


func _sync_gate(index: int, open: bool) -> void:
	var gate := _gates[index]
	if bool(gate.get_meta(&"open", false)) == open:
		return
	gate.set_meta(&"open", open)
	_gate_profiles[index].set_deferred(&"disabled", open)
	var travel := create_tween()
	travel.tween_property(gate, "position:y", 5.0 if open else 1.67, 0.52).set_ease(Tween.EASE_IN_OUT)
	_security_lights[index].albedo_color = CYAN if open else Color("#db5a40")
	_security_lights[index].emission = _security_lights[index].albedo_color


func _rooms() -> void:
	_room(-0.8, 4.4, 4.9, 3.82, 0, true)
	_room(-15.5, 6.9, 7.8, 4.7, 1, false)
	_room(-33.8, 7.2, 8.75, 5.8, 2, false)
	_connector(-6.67)
	_connector(-23.84)
	_gate(-6.77, 0)
	_gate(-23.96, 1)
	_cover(Vector3(-2.75, 0, -14.40), Vector3(1.10, 1.22, 2.15))
	_cover(Vector3(2.75, 0, -18.66), Vector3(1.12, 1.24, 2.15))
	_cover(Vector3(-2.78, 0, -31.48), Vector3(1.10, 1.30, 2.65))
	_cover(Vector3(2.93, 0, -35.12), Vector3(1.30, 1.30, 2.20))
	_fit(_geo, APOLLO + "ServiceCart.gltf", Vector3(-2.85, 0, 1.1),
		Vector3(0.84, 0.96, 1.40), 0.0)
	_fit(_geo, APOLLO + "UtilityBulkhead.gltf", Vector3(0, 0, -42.49),
		Vector3(5.6, 4.6, 0.70), 0.0)
	_fit(_geo, KIT + "Props/Prop_Chest.gltf", Vector3(3.2, 0, -40.41),
		Vector3(1.30, 0.82, 0.84), PI)
	_fit(_geo, KIT + "Platforms/Platform_Window_Wide.gltf", Vector3(5.2, 1.27, -42.37),
		Vector3(3.35, 2.75, 0.4), 0.0)

	_sign("Q-12   EQUALIZE A PRESSÃO ANTES DE ABRIR", Vector3(0, 2.78, -6.25), AMBER)
	_sign("ALA II  /  DESCONTAMINAÇÃO", Vector3(0, 3.28, -22.99), CYAN)
	_sign("ALA III  /  ARQUIVO ISOLADO", Vector3(0, 3.30, -40.95), AMBER)
	_sign("O ARQUIVO NÃO RESPONDE. SE O SELO CAIR, ENVIE O DOSSIÊ.", Vector3(-3.77, 1.78, 2.8),
		Color("#c8e1df"), PI / 2.0, 0.0039)


func _room(z: float, half_x: float, half_z: float, roof: float, index: int, honey: bool) -> void:
	var parent := _geo
	var room := Node3D.new()
	room.name = "Ala_%02d" % (index + 1)
	parent.add_child(room)
	_geo = room
	_box(_geo, Vector3(0, -0.21, z), Vector3(half_x * 2.0, 0.42, half_z * 2.0), _dark, true)
	_box(_geo, Vector3(0, roof, z), Vector3(half_x * 2.0, 0.37, half_z * 2.0), _dark, true)
	var floor_path := APOLLO + "HoneycombFloor.gltf" if honey else KIT + (
		"Platforms/Platform_Metal2.gltf" if index == 1 else "Platforms/Platform_Squares.gltf")
	var cols := 2 if index == 0 else 4
	var rows := 3 if index == 0 else 4
	var tile_x := 2.0 * half_x / cols
	var tile_z := 2.0 * half_z / rows
	for cell_z: int in rows:
		var lz := z - half_z + (cell_z + 0.5) * tile_z
		for cell_x: int in cols:
			var lx := -half_x + (cell_x + 0.5) * tile_x
			_fit(_geo, floor_path, Vector3(lx, -0.148, lz), Vector3(tile_x, 0.16, tile_z), 0.0)
		for side: float in [-1.0, 1.0]:
			var panel := APOLLO + "UtilityBulkhead.gltf" if index == 0 else KIT + (
				"Walls/WallBand_Straight.gltf" if index == 1 else "Walls/WallAstra_Straight_Flat.gltf")
			_fit(_geo, panel, Vector3(side * (half_x - 0.13), 0, lz),
				Vector3(tile_z, roof - 0.46, 0.33), -PI * 0.5 * side)
			if cell_z % 2 == 0:
				_fit(_geo, KIT + "Columns/Column_Pipes.gltf", Vector3(side * (half_x - 0.48), 0, lz - tile_z * 0.42),
					Vector3(0.42, roof - 0.60, 0.44), 0)
				_box(_geo, Vector3(side * (half_x - 0.78), 2.76, lz), Vector3(0.055, 0.036, 1.18),
					_guide if index == 1 else _threshold)
	for side: float in [-1.0, 1.0]:
		_box(_geo, Vector3(side * (half_x + 0.13), roof * 0.49, z), Vector3(0.37, roof, half_z * 2.02), _alloy, true)
		_box(_geo, Vector3(side * 1.13, 0.013, z), Vector3(0.032, 0.022, half_z * 2.0), _guide if index == 1 else _threshold)
	for edge: int in [-1, 1]:
		var full := (index == 0 and edge == 1) or (index == 2 and edge == -1)
		_end_wall(z + half_z * edge, half_x, roof, full)
	for offset: float in [-half_z * 0.55, half_z * 0.50]:
		_fit(_geo, APOLLO + "ServiceCanopy.gltf", Vector3(0, roof - 0.86, z + offset),
			Vector3(half_x * 1.35, 0.68, 2.25), 0)
		_lamp(Vector3(0, roof - 0.94, z + offset), CYAN if index == 1 else AMBER,
			half_x * 1.56, 1.28)
	_batch_shells(room)
	_geo = parent


## Os glTF estáticos repetidos são instanciados por ala: continuidade sem custo
## de centenas de malhas idênticas. Portas, painéis e colisões ficam independentes.
func _batch_shells(room: Node3D) -> void:
	var batches: Dictionary = {}
	for child: Node in room.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null or mesh.material_override != null or mesh.skin != null or not mesh.visible:
			continue
		var id := mesh.mesh.get_instance_id()
		if not batches.has(id):
			batches[id] = []
		(batches[id] as Array).append(mesh)
	var local := room.global_transform.affine_inverse()
	for meshes: Array in batches.values():
		if meshes.size() < 2:
			continue
		var original := meshes[0] as MeshInstance3D
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = original.mesh
		instances.instance_count = meshes.size()
		for i: int in meshes.size():
			var part := meshes[i] as MeshInstance3D
			instances.set_instance_transform(i, local * part.global_transform)
			part.hide()
		var grouped := MultiMeshInstance3D.new()
		grouped.name = &"ModulosInstanciados"
		grouped.multimesh = instances
		grouped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grouped.layers = original.layers
		room.add_child(grouped, true)


func _end_wall(z: float, edge: float, height: float, solid: bool) -> void:
	if solid:
		_box(_geo, Vector3(0, height * 0.5, z), Vector3(edge * 2.0, height, 0.39), _alloy, true)
		return
	for side: float in [-1.0, 1.0]:
		var length := edge - GATE_X
		_box(_geo, Vector3(side * (GATE_X + length * 0.5), height * 0.5, z),
			Vector3(length, height, 0.44), _alloy, true)
	_box(_geo, Vector3(0, height - 0.25, z), Vector3(GATE_X * 2.0, 0.5, 0.44), _dark, true)


func _connector(z: float) -> void:
	_box(_geo, Vector3(0, -0.17, z), Vector3(5.1, 0.34, 2.74), _alloy, true)
	for side: float in [-1, 1]:
		_box(_geo, Vector3(2.54 * side, 1.85, z), Vector3(0.40, 3.7, 2.74), _alloy, true)
	_fit(_geo, KIT + "Platforms/Door_Frame_SquareTall.gltf", Vector3(0, 0, z + 0.32),
		Vector3(5.38, 4.03, 0.29), 0)
	_box(_geo, Vector3(0, 0.011, z + 0.63), Vector3(4.78, 0.018, 0.11), _threshold)


func _gate(z: float, index: int) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(0, 1.67, z)
	body.name = "Comporta%d" % (index + 1)
	_geo.add_child(body)
	_gates.append(body)
	var hit := CollisionShape3D.new()
	var profile := BoxShape3D.new()
	profile.size = Vector3(4.96, 3.35, 0.29)
	hit.shape = profile
	body.add_child(hit)
	_gate_profiles.append(hit)
	_fit(body, KIT + "Platforms/Door_DarkMetal.gltf", Vector3(0, -1.67, 0),
		Vector3(5.03, 3.35, 0.32), 0)
	var status := _paint(Color("#db5a40"), 0.2, 1.25)
	_security_lights.append(status)
	_box(_geo, Vector3(0, 3.18, z - 0.29), Vector3(2.3, 0.075, 0.096), status)


func _cover(at: Vector3, dims: Vector3) -> void:
	_box(_geo, at + Vector3.UP * dims.y * 0.5, dims * Vector3(0.96, 1, 0.94), _dark, true, false)
	_fit(_geo, KIT + "Props/Prop_Crate3.gltf", at, dims, 0.0)


func _terminal(id: StringName, prompt: String, title: String, at: Vector3, apollo := false) -> void:
	var endpoint := Interactable.new()
	endpoint.name = id
	endpoint.position = at + Vector3.UP * 1.0
	endpoint.interaction_id = id
	endpoint.prompt_text = prompt
	endpoint.enabled = false
	endpoint.kind = Interactable.KIND_TERMINAL
	_devices.add_child(endpoint)
	_collision(endpoint, Vector3.ZERO, Vector3(2.05, 1.50, 1.40))
	var terminal_path := APOLLO + "PowerDiagnosticsDesk.gltf" if apollo else KIT + "Props/Prop_Computer.gltf"
	_fit(endpoint, terminal_path, Vector3(0, -1.0, 0), Vector3(1.35, 1.30, 0.75), 0)
	var band := _box(endpoint, Vector3(0, 0.38, 0.40), Vector3(0.74, 0.04, 0.07), _sleeping)
	_sign(title, at + Vector3(0, 1.85, 0.05), AMBER)
	_beacon(id, at + Vector3.UP * 0.12)
	endpoint.availability_changed.connect(func(available: bool) -> void:
		band.material_override = _guide if available else _sleeping
	)
	endpoint.interaction_performed.connect(func(_actor: Node) -> void:
		# O sinal global do interativo ainda conclui o objetivo no runner.
		endpoint.enabled = false
	)


func _reach_trigger(id: StringName, at: Vector3) -> void:
	var trigger := MissionTrigger.new()
	trigger.area_id = id
	trigger.position = at
	_devices.add_child(trigger)
	_collision(trigger, Vector3.ZERO, Vector3(9.7, 2.3, 1.7))
	_beacon(id, at + Vector3(0, -0.8, -0.9))


func _beacon(id: StringName, at: Vector3) -> void:
	var beacon := ObjectiveBeacon.new()
	beacon.beacon_id = id
	beacon.beam_color = CYAN
	beacon.position = at
	_devices.add_child(beacon)


func _spawn(id: StringName, at: Vector3, default := false) -> void:
	var spawn := SpawnPoint.new()
	spawn.name = id
	spawn.spawn_id = id
	spawn.is_default = default
	spawn.position = at
	add_child(spawn)


func _fit(parent: Node3D, path: String, at: Vector3, extent: Vector3, angle: float) -> void:
	if not _shells.has(path):
		_shells[path] = load(path) as PackedScene
	var shell := _shells[path] as PackedScene
	if shell == null:
		return
	var pivot := Node3D.new()
	pivot.name = path.get_file().get_basename()
	parent.add_child(pivot, true)
	pivot.position = at
	pivot.rotation.y = angle
	var geometry := shell.instantiate() as Node3D
	pivot.add_child(geometry)
	if not _model_box.has(path):
		var bounds := AABB()
		for child: Node in geometry.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var box := (pivot.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
			bounds = box if not bounds.has_volume() else bounds.merge(box)
		_model_box[path] = bounds
	var bounds: AABB = _model_box[path]
	var ratio := extent / bounds.size.max(Vector3.ONE * 0.01)
	geometry.scale *= ratio
	geometry.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * ratio


func _branch(label: String) -> Node3D:
	var holder := Node3D.new()
	holder.name = label
	add_child(holder)
	return holder


func _box(parent: Node3D, at: Vector3, size: Vector3, fill: Material, solid := false, visible := true) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.material_override = fill
	part.position = at
	part.visible = visible
	parent.add_child(part)
	if solid:
		var body := StaticBody3D.new()
		part.add_child(body)
		_collision(body, Vector3.ZERO, size)
	return part


func _collision(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.position = at
	parent.add_child(node)


func _sign(title: String, at: Vector3, color: Color, yaw := 0.0, pixels := 0.006) -> void:
	var marker := Label3D.new()
	marker.text = title
	marker.modulate = color
	marker.font_size = 48
	marker.pixel_size = pixels
	marker.position = at
	marker.rotation.y = yaw
	marker.outline_size = 5
	marker.visibility_range_end = 24.0
	_geo.add_child(marker)


func _lamp(at: Vector3, hue: Color, radius: float, power: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = hue
	light.light_energy = power
	light.omni_range = radius
	light.omni_attenuation = 1.22
	light.shadow_enabled = false
	_geo.add_child(light)


func _environment() -> void:
	var volume := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0e1220")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9ab4c6")
	env.ambient_light_energy = 0.62
	volume.environment = env
	add_child(volume)


static func _paint(tint: Color, metal: float, energy := 0.0) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.roughness = 0.73
	paint.metallic = metal
	if energy > 0:
		paint.emission_enabled = true
		paint.emission = tint
		paint.emission_energy_multiplier = energy
	return paint
