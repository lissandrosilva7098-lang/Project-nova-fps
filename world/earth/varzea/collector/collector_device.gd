extends Interactable
## Controles e cofre legíveis do Poço. Nenhum prêmio é concedido pela malha.

enum Role { INTAKE, MACHINERY, CHEST }
const COLD := Color(0.41, 0.84, 0.94)
const IDLE := Color(0.91, 0.62, 0.27)
const DONE := Color(0.47, 0.83, 0.64)
const TITLES := ["ADMISSÃO DO COLETOR", "QUADRO DE VÁLVULAS", "COFRE DA EQUIPE 04"]

var role: Role = Role.INTAKE
var completed := false
var reward_fits := Callable()
var _readout: Label3D
var _lit: StandardMaterial3D
var _hinge: Node3D


func _ready() -> void:
	kind = KIND_PICKUP if role == Role.CHEST else KIND_TERMINAL
	prompt_text = ["Energizar a admissão", "Calibrar as válvulas", "Recolher o material do cofre"][role]
	var detection := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.35
	detection.shape = sphere
	detection.position.y = 0.68
	add_child(detection)
	_build_prop()
	_readout = Label3D.new()
	_readout.name = "Readout"
	_readout.position.y = 1.38 if role == Role.CHEST else 1.9
	_readout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_readout.pixel_size = 0.0041
	_readout.font_size = 32
	_readout.outline_size = 7
	_readout.visibility_range_end = 11.5
	add_child(_readout)
	super()
	refresh()


func can_interact(by: Node) -> bool:
	return super.can_interact(by) and not completed and _has_space()


func set_completed(value: bool) -> void:
	completed = value
	refresh()


func get_readout() -> String:
	return _readout.text if _readout != null else ""


func _has_space() -> bool:
	return role != Role.CHEST or not reward_fits.is_valid() or bool(reward_fits.call())


func _on_availability_changed(_available: bool) -> void:
	refresh()


func refresh() -> void:
	if _readout == null:
		return
	var detail := ""
	var color := IDLE
	if completed:
		detail = ["LINHA ESTABILIZADA", "CIRCUITO CALIBRADO", "ABERTO • MATERIAL RECOLHIDO"][role]
		color = DONE
	elif is_available() and _has_space():
		detail = ["ENERGIA DE RESERVA", "ALINHAR OS REGULADORES", "DESTRANCADO • RECOLHER"][role]
		color = COLD
	elif is_available() and role == Role.CHEST:
		detail = "DESTRANCADO • LIBERE ESPAÇO NO INVENTÁRIO"
	else:
		detail = ["AGUARDE O CIRCUITO", "AGUARDANDO ADMISSÃO", "LACRADO • PRESSÃO ALTA"][role]
	_readout.text = "%s\n%s" % [TITLES[role], detail]
	_readout.modulate = color
	_lit.emission = color
	_lit.emission_energy_multiplier = 0.47 if color == IDLE else 1.15
	if _hinge != null:
		_hinge.rotation_degrees.x = -72.0 if completed else 0.0


func _build_prop() -> void:
	var metal := _material(Color(0.105, 0.17, 0.22))
	var orange := _material(Color(0.48, 0.27, 0.14))
	_lit = _material(COLD)
	_lit.emission_enabled = true
	if role == Role.CHEST:
		_box(self, Vector3(1.18, 0.17, 0.76), Vector3(0.0, 0.10, 0.0), orange)
		_box(self, Vector3(1.13, 0.37, 0.69), Vector3(0.0, 0.33, 0.0), metal)
		_box(self, Vector3(0.54, 0.072, 0.06), Vector3(0.0, 0.40, 0.36), _lit)
		_hinge = Node3D.new()
		_hinge.name = "ChestHinge"
		_hinge.position = Vector3(0.0, 0.53, -0.34)
		add_child(_hinge)
		_box(_hinge, Vector3(1.17, 0.105, 0.72), Vector3(0.0, 0.0, 0.36), orange)
	else:
		_box(self, Vector3(0.82, 0.12, 0.67), Vector3(0.0, 0.08, 0.0), metal)
		_box(self, Vector3(0.37, 1.04, 0.37), Vector3(0.0, 0.56, 0.0), orange)
		_box(self, Vector3(0.82, 0.22, 0.51), Vector3(0.0, 1.19, 0.0), metal)
		_box(self, Vector3(0.64, 0.03, 0.33), Vector3(0.0, 1.31, 0.0), _lit)


static func _material(albedo: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = albedo
	result.metallic = 0.65
	result.roughness = 0.53
	return result


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.position = at
	parent.add_child(view)
