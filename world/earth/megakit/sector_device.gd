extends Interactable
## Pontos de interação sobre as âncoras do MegaKit. O cofre tem volume
## próprio, mas não adiciona colisão de mundo no meio da rota.

enum Role { REACTOR, CACHE, READOUT, ARCHIVE }
const READY_COLOR := Color("#71dfec")
const LOCKED_COLOR := Color("#f1ab61")
const DONE_COLOR := Color("#88dca4")
const TITLES := ["REATOR AUXILIAR", "RESERVA DA EQUIPE AURORA", "LEITURA DE FLUXO", "ARQUIVO DE LINHAS FRIAS"]
const PROMPTS := ["Energizar o reator auxiliar", "Recolher a reserva", "Ler o fluxo de retorno", "Enviar o diagnóstico"]
const READY_DETAILS := ["MODO DE EMERGÊNCIA • LIGAR", "DESTRANCADO • RECOLHER", "INÍCIO DO DIAGNÓSTICO", "ENVIAR A LEITURA FINAL"]
const LOCKED_DETAILS := ["SEM COMANDO", "LACRADO • DEFESAS ATIVAS", "AGUARDA PULSO DE RESERVA", "AGUARDA A PRIMEIRA LEITURA"]
const DONE_DETAILS := ["ENERGIA ESTABILIZADA", "ABERTO • MATERIAL RECOLHIDO", "LEITURA REGISTRADA", "DIAGNÓSTICO ENVIADO"]

var role: Role = Role.REACTOR
var completed := false
var reward_fits := Callable()
var _readout: Label3D
var _lamp: StandardMaterial3D
var _lid: Node3D


func _ready() -> void:
	kind = KIND_PICKUP if role == Role.CACHE else KIND_TERMINAL
	prompt_text = PROMPTS[role]
	var hit := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.3
	hit.shape = sphere
	hit.position.y = 0.55
	add_child(hit)
	_build_device()
	_readout = Label3D.new()
	_readout.name = "Readout"
	_readout.position.y = 1.28 if role == Role.CACHE else 1.73
	_readout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_readout.pixel_size = 0.0041
	_readout.font_size = 32
	_readout.outline_size = 7
	_readout.visibility_range_end = 11.0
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
	return not reward_fits.is_valid() or bool(reward_fits.call())


func _on_availability_changed(_available: bool) -> void:
	refresh()


func refresh() -> void:
	if _readout == null:
		return
	var title: String = TITLES[role]
	var detail := ""
	var color := LOCKED_COLOR
	if completed:
		detail = DONE_DETAILS[role]
		color = DONE_COLOR
	elif is_available() and _has_space():
		detail = READY_DETAILS[role]
		color = READY_COLOR
	elif is_available():
		detail = "LIBERE ESPAÇO NO INVENTÁRIO"
	else:
		detail = LOCKED_DETAILS[role]
	_readout.text = "%s\n%s" % [title, detail]
	_readout.modulate = color
	_lamp.emission = color
	_lamp.emission_energy_multiplier = 0.52 if color == LOCKED_COLOR else 1.17
	if _lid != null:
		_lid.rotation_degrees.x = -72.0 if completed else 0.0


func _build_device() -> void:
	var navy := _material(Color("#263c51"))
	var shell := _material(Color("#647f8a"))
	_lamp = _material(READY_COLOR)
	_lamp.emission_enabled = true
	if role == Role.CACHE:
		_box(self, Vector3(1.04, 0.42, 0.62), Vector3(0.0, 0.22, 0.0), navy)
		_box(self, Vector3(0.42, 0.065, 0.04), Vector3(0.0, 0.29, 0.325), _lamp)
		_lid = Node3D.new()
		_lid.name = "Lid"
		_lid.position = Vector3(0.0, 0.45, -0.31)
		add_child(_lid)
		_box(_lid, Vector3(1.09, 0.08, 0.66), Vector3(0.0, 0.0, 0.31), shell)
	elif role == Role.READOUT or role == Role.ARCHIVE:
		_box(self, Vector3(0.21, 0.99, 0.24), Vector3(0.0, 0.5, 0.0), navy)
		_box(self, Vector3(0.47, 0.21, 0.36), Vector3(0.0, 1.06, 0.0), shell)
		_box(self, Vector3(0.32, 0.035, 0.24), Vector3(0.0, 1.18, 0.012), _lamp)
	else:
		_box(self, Vector3(0.37, 1.06, 0.40), Vector3(0.0, 0.54, 0.0), navy)
		_box(self, Vector3(0.76, 0.23, 0.47), Vector3(0.0, 1.11, 0.0), shell)
		_box(self, Vector3(0.57, 0.035, 0.31), Vector3(0.0, 1.24, 0.0), _lamp)


static func _material(albedo: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = albedo
	result.metallic = 0.54
	result.roughness = 0.55
	return result


static func _box(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.position = at
	parent.add_child(view)
