extends WorldRoot
## Poço de Calibração: setor descendente com rota de inspeção lateral.
const MAIN: Array[Vector3] = [Vector3(0,0,2), Vector3(0,0,-4), Vector3(0,-4,-20), Vector3(0,-4,-38), Vector3(0,-6,-48), Vector3(0,-6,-66), Vector3(0,-8,-76), Vector3(0,-8,-94)]
const SIDE: Array[Vector3] = [Vector3(5,-4,-34), Vector3(10.4,-4,-34), Vector3(10.4,-6,-52), Vector3(10.4,-6,-58), Vector3(7,-6,-58)]
const PADS := {
	&"RelayIntake": Vector3(-4,-4,-27), &"RelayMachinery": Vector3(7.1,-6,-54),
	&"Finale": Vector3(0,-8,-84), &"RewardChest": Vector3(-5.4,-8,-90), &"ReturnExit": Vector3(6.5,-8,-92),
	&"EnemyGalleryA": Vector3(4,-4,-25), &"EnemyGalleryB": Vector3(4.5,-4,-34),
	&"EnemyMachineryA": Vector3(-4,-6,-55), &"EnemyMachineryB": Vector3(4,-6,-62),
	&"EnemyFinaleA": Vector3(-5.7,-8,-81), &"EnemyFinaleB": Vector3(5.7,-8,-84)}
var _anchors: Node3D
var _art: Node3D
var _rock: Material
var _deck: Material
var _steel: StandardMaterial3D
var _cold: StandardMaterial3D
var _amber: StandardMaterial3D
var _boxes: Dictionary = {}

func _ready() -> void:
	_rock = _pbr("concrete_outpost", Color(0.27,0.32,0.34))
	_deck = preload("res://assets/earth/varzea/industrial/collector_floor_steel.tres")
	_steel = _mat(Color(0.11,0.23,0.29))
	_cold = _mat(Color(0.19,0.68,0.81), true)
	_amber = _mat(Color(0.93,0.52,0.17), true)
	_art = Node3D.new()
	_art.name = "Arquitetura"
	add_child(_art)
	_anchors = Node3D.new()
	_anchors.name = "Anchors"
	add_child(_anchors)
	for id: StringName in PADS:
		var marker := Marker3D.new()
		marker.name = id
		marker.position = PADS[id]
		_anchors.add_child(marker)
	var spawn := SpawnPoint.new()
	spawn.name = "CollectorEntry"
	spawn.spawn_id = &"varzea_collector_entry"
	spawn.is_default = true
	spawn.position = Vector3(0,0.10,1)
	add_child(spawn)
	if ActivityLaunch.selected_id() == ActivityLaunch.COLLECTOR_CALIBRATION:
		var insertion := SpawnPoint.new()
		insertion.name = "ActivityInsertion"
		insertion.spawn_id = ActivityLaunch.INSERTION
		insertion.position = Vector3(-1.8, -3.85, -25.0)
		add_child(insertion)
		insertion.look_at(get_anchor(&"RelayIntake").global_position + Vector3.UP * 0.15)
	_build()
	super()
	const GATE := "res://world/earth/varzea/collector_gate.gd"
	if ResourceLoader.exists(GATE, "Script"):
		var gate: Variant = load(GATE)
		gate.mount(self, get_anchor(&"ReturnExit").global_transform, true)
	const OBJECTIVES := "res://world/earth/varzea/collector/collector_objectives.gd"
	if ResourceLoader.exists(OBJECTIVES, "Script"):
		var controller := Node3D.new()
		controller.name = "CollectorObjectives"
		controller.set_script(load(OBJECTIVES))
		const GUARDIAN := "res://enemies/terra_coletor_guardiao/terra_coletor_guardiao.tscn"
		if ResourceLoader.exists(GUARDIAN, "PackedScene"):
			controller.set(&"guardian_scene", load(GUARDIAN))
		add_child(controller)

func get_anchor(id: StringName) -> Marker3D:
	return _anchors.get_node_or_null(NodePath(String(id))) as Marker3D

func _build() -> void:
	_hall(Vector3(0,0,4), MAIN[1], 6.7)
	_hall(MAIN[1], MAIN[2], 6.7)
	_chamber(-20,-38,-4,16,6.0, -34.0, 4.0)
	_hall(MAIN[3], MAIN[4], 6.7)
	_chamber(-48,-66,-6,19,7.0, -58.0, 5.0)
	_hall(MAIN[5], MAIN[6], 6.7)
	_chamber(-76,-96,-8,20,7.8, 0.0, 0.0)
	for i: int in range(SIDE.size() - 1):
		_floor(SIDE[i], SIDE[i+1], 3.6)
	_box(Vector3(12.22,-2.8,-43.5), Vector3(0.35,6.0,24.5), _rock)
	_box(Vector3(8.52,-2.65,-42.2), Vector3(0.24,3.5,11.7), _steel)
	_box(Vector3(10,-0.05,-44.8), Vector3(5.1,0.40,24), _rock)
	_box(Vector3(10,-3.80,-59.9), Vector3(4.8,4.6,0.30), _rock)
	_box(Vector3(0,1.8,4.2), Vector3(7,3.95,0.45), _rock)
	_box(Vector3(0,-4.0,-96), Vector3(20.0,8.2,0.45), _rock)
	# A coluna de inspeção aparece assim que termina a descida. Mantém o
	# meio livre e divide a galeria em circulação/diagnóstico.
	_ring(Vector3(-4.25,-1.40,-30.0), 2.01, 0.16, _steel, false)
	_ring(Vector3(-4.25,-1.40,-29.82), 1.81, 0.075, _cold, false)
	_duct(Vector3(-4.25,-1.40,-30.0), 0.51, 3.04, _deck, false)
	_sign("01  INSPEÇÃO", Vector3(2.3,-0.86,-26.5), _cold.albedo_color)
	# Centrais laterais: dutos, aros e faixas de manutenção são volumes
	# diferentes, mas deixam o eixo principal e os suportes de relé livres.
	for x: float in [-5.2, 5.2]:
		_duct(Vector3(x,-1.6,-56.5), 0.84, 10.4, _steel, false)
		for z: float in [-52.4,-55.0,-57.6,-61.2]:
			_ring(Vector3(x,-1.6,z), 0.93, 0.15, _deck, false)
		_duct(Vector3(x,-2.92,-60.0), 0.36, 5.0, _steel, true)
	_sign("02  CALIBRAÇÃO", Vector3(0,-2.14,-64.0), _cold.albedo_color)
	_sign("VIA DE SERVIÇO", Vector3(9.65,-1.1,-35.7), _amber.albedo_color)
	for z: float in [-39.0,-44.5,-50.0,-55.2]:
		_lamp(Vector3(11.2,-0.6,z), _amber.albedo_color, 0.72, 6.5)
	# O arquivo enquadra o limite do poço, sem reservar a mesma posição
	# que a saída, o baú ou as áreas da missão.
	_ring(Vector3(0,-4.63,-93.45), 3.22, 0.26, _steel, false)
	_ring(Vector3(0,-4.63,-93.20), 2.91, 0.11, _amber, false)
	_duct(Vector3(0,-4.63,-94.65), 1.45, 1.6, _steel, false)
	for x: float in [-7.5, 7.5]:
		for z: float in [-79.5,-83.0,-86.5,-90.0]:
			_box(Vector3(x, -6.11, z), Vector3(0.58,3.7,1.08), _deck)
			_box(Vector3(x*0.96,-4.5,z), Vector3(0.044,0.31,0.77), _amber, false)
	_sign("03  ARQUIVO DO COLETOR", Vector3(0,-2.55,-87), _amber.albedo_color)
	_mount_service_panel("Inspeção lateral", Vector3(-7.78, -3.96, -24.7), PI * 0.5)
	_mount_service_panel("Arquivo lateral", Vector3(9.78, -7.96, -86.8), -PI * 0.5)


func _mount_service_panel(label: String, at: Vector3, angle: float) -> void:
	const SERVICE_PANEL := preload("res://world/earth/varzea/props/varzea_service_seal.glb")
	var decoration := SERVICE_PANEL.instantiate() as Node3D
	decoration.name = label
	decoration.position = at
	decoration.rotation.y = angle
	_art.add_child(decoration)

func _floor(a: Vector3, b: Vector3, width: float) -> void:
	var basis := Basis.looking_at(b-a)
	_piece(Transform3D(basis, (a+b)*0.5 - basis.y*0.18), Vector3(width,0.36,a.distance_to(b)+0.22), _deck, true)

func _hall(a: Vector3, b: Vector3, width: float) -> void:
	_floor(a,b,width)
	var basis := Basis.looking_at(b-a)
	var middle := (a+b)*0.5
	var length := a.distance_to(b)
	_piece(Transform3D(basis, middle + basis.y*4.1), Vector3(width,0.36,length+0.15), _rock, true)
	for side: float in [-1.0,1.0]:
		var edge := basis.x*side*(width*0.5-0.13)
		_piece(Transform3D(basis, middle+edge+basis.y*2.0), Vector3(0.32,4.1,length+0.13), _rock, true)
		_piece(Transform3D(basis, middle+edge*0.91+basis.y*0.23), Vector3(0.045,0.045,length-0.12), _cold, false)
	_lamp(middle + basis.y*3.35, _cold.albedo_color, 1.5, 10)

func _chamber(z0: float, z1: float, y: float, wide: float, height: float, gap_z: float, gap_width: float) -> void:
	var center := (z0+z1)*0.5
	var length := z0-z1
	_box(Vector3(0,y-0.18,center), Vector3(wide,0.36,length+0.22), _deck)
	_box(Vector3(0,y+height,center), Vector3(wide,0.44,length+0.22), _rock)
	_box(Vector3(-wide*0.5,y+height*0.5,center), Vector3(0.38,height,length), _rock)
	if gap_width == 0.0:
		_box(Vector3(wide*0.5,y+height*0.5,center), Vector3(0.38,height,length), _rock)
	else:
		for segment: Vector2 in [Vector2(z0,gap_z+gap_width*0.5), Vector2(gap_z-gap_width*0.5,z1)]:
			_box(Vector3(wide*0.5,y+height*0.5,(segment.x+segment.y)*0.5), Vector3(0.38,height,segment.x-segment.y), _rock)
	for z: float in [z0,z1]:
		for sign_x: float in [-1.0,1.0]:
			var flank := (wide - 6.4)*0.5
			_box(Vector3(sign_x*(3.2+flank*0.5),y+height*0.5,z), Vector3(flank,height,0.35), _rock)
		_arch(Vector3(0,y,z))
	for z: float in [z0-4.0, z1+4.0]:
		_lamp(Vector3(0,y+height-0.75,z), _amber.albedo_color if y <= -8.0 else _cold.albedo_color, 2.4, 15.0)

func _arch(base: Vector3) -> void:
	# Aro facetado com inclinações independentes: nenhuma caixa sobre o jogador.
	var profile: Array[Vector2] = [Vector2(-3.07,0.1),Vector2(-3.07,2.75),
		Vector2(-2.30,3.76),Vector2(2.30,3.76),Vector2(3.07,2.75),Vector2(3.07,0.1)]
	for i: int in range(profile.size()-1):
		var a := base + Vector3(profile[i].x,profile[i].y,0)
		var b := base + Vector3(profile[i+1].x,profile[i+1].y,0)
		var up := Vector3.FORWARD if absf((b-a).normalized().dot(Vector3.UP)) > 0.95 else Vector3.UP
		_piece(Transform3D(Basis.looking_at(b-a,up),(a+b)*0.5), Vector3(0.35,0.37,a.distance_to(b)+0.16), _steel, false)
	_box(base + Vector3(0,3.59,0.21), Vector3(1.75,0.045,0.10), _amber, false)

func _piece(at: Transform3D, size: Vector3, material: Material, solid: bool) -> void:
	var key := str(size)
	if not _boxes.has(key):
		var shape_mesh := BoxMesh.new()
		shape_mesh.size = size
		_boxes[key] = shape_mesh
	var view := MeshInstance3D.new()
	view.transform = at
	view.mesh = _boxes[key]
	view.material_override = material
	_art.add_child(view)
	if solid:
		var body := StaticBody3D.new()
		var hit := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		hit.shape = shape
		body.add_child(hit)
		view.add_child(body)

func _box(at: Vector3, size: Vector3, material: Material, solid: bool = true) -> void:
	_piece(Transform3D(Basis.IDENTITY,at),size,material,solid)

func _duct(at: Vector3, radius: float, length: float, mat: Material, vertical: bool) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius*0.91
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 16
	mesh.rings = 1
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	if not vertical:
		view.rotation.x = PI*0.5
	_art.add_child(view)

func _ring(at: Vector3, radius: float, thick: float, mat: Material, vertical: bool) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius-thick
	mesh.outer_radius = radius
	mesh.rings = 20
	mesh.ring_segments = 8
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	if not vertical:
		view.rotation.x = PI*0.5
	_art.add_child(view)

func _lamp(at: Vector3, color: Color, energy: float, dist: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = dist
	light.shadow_enabled = false
	_art.add_child(light)

func _sign(title: String, at: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = title
	label.position = at
	label.modulate = color
	label.outline_size = 5
	label.font_size = 37
	label.pixel_size = 0.012
	label.visibility_range_end = 30
	_art.add_child(label)

func _pbr(asset: String, fallback: Color) -> Material:
	var path := "res://assets/thirdparty/terra_library/%s.tres" % asset
	return load(path) as Material if ResourceLoader.exists(path, "Material") else _mat(fallback)

func _mat(color: Color, emissive: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.69
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.34
	return mat
