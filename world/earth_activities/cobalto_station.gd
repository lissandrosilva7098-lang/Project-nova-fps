extends Interactable
## Três peças da estação antiga: sensor de cheia, gravador portátil e uplink.
## A porta do coletor permanece selada; toda a operação acontece na superfície.

enum Mode { SENSOR, RECORDER, UPLINK }

const COLD := Color(0.39, 0.78, 0.92)
const WARM := Color(0.98, 0.63, 0.26)
const SALVAGE := PlayerDataService.SALVAGE_ITEM_ID
const REWARD_QUANTITY := 1
var mode: Mode = Mode.SENSOR
var _label: Label3D
var _lamp: StandardMaterial3D


func _ready() -> void:
	enabled = false
	kind = KIND_PICKUP if mode == Mode.RECORDER else KIND_TERMINAL
	prompt_text = ["Ler sensor de cheia", "Retirar o gravador 04", "Retransmitir o registro"][mode]
	var volume := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.35
	volume.shape = sphere
	volume.position.y = 0.45
	add_child(volume)
	_build_housing()
	_label = Label3D.new()
	_label.name = "Readout"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 0.85 if mode == Mode.RECORDER else 1.7
	_label.pixel_size = 0.004
	_label.font_size = 33
	_label.outline_size = 8
	_label.modulate = COLD
	_label.visibility_range_end = 11.0
	add_child(_label)
	if mode == Mode.UPLINK:
		PlayerData.inventory.item_added.connect(_on_material_change)
		PlayerData.inventory.item_removed.connect(_on_material_change)
		PlayerData.inventory.cleared.connect(_refresh_display)
		PlayerData.data_restored.connect(_refresh_display)
	super()
	_refresh_display()


func can_interact(by: Node) -> bool:
	return super.can_interact(by) and _has_reward_space()


func _on_availability_changed(_available: bool) -> void:
	_refresh_display()


func _on_material_change(_id: StringName, _amount: int) -> void:
	_refresh_display()


func _has_reward_space() -> bool:
	return mode != Mode.UPLINK or PlayerData.inventory.get_addable_amount(SALVAGE, REWARD_QUANTITY) == REWARD_QUANTITY


func _refresh_display() -> void:
	if _label == null:
		return
	visible = mode != Mode.RECORDER or enabled
	var available_now := enabled and _has_reward_space()
	_lamp.emission_energy_multiplier = 1.2 if available_now else 0.22
	_label.modulate = COLD if available_now else WARM
	match mode:
		Mode.SENSOR:
			_label.text = "SENSOR DE CHEIA\nLER OS PULSOS" if enabled else "SENSOR DE CHEIA\nCOLETOR ISOLADO"
		Mode.RECORDER:
			_label.text = "GRAVADOR 04\nREGISTRO SELADO"
		Mode.UPLINK:
			if not enabled:
				_label.text = "UPLINK DE COBALTO\nSEM REGISTRO"
			elif available_now:
				_label.text = "UPLINK DE COBALTO\nRETRANSMITIR"
			else:
				_label.text = "UPLINK DE COBALTO\nLIBERE ESPAÇO PARA O FRAGMENTO"


func _build_housing() -> void:
	var iron := _material(Color(0.12, 0.20, 0.24), false)
	var copper := _material(Color(0.38, 0.24, 0.15), false)
	_lamp = _material(WARM if mode != Mode.UPLINK else COLD, true)
	match mode:
		Mode.SENSOR:
			_box(Vector3(0.45, 0.12, 0.52), Vector3(0, 0.06, 0), copper)
			_box(Vector3(0.13, 1.12, 0.16), Vector3(0, 0.6, 0), iron)
			_box(Vector3(0.56, 0.32, 0.43), Vector3(0, 1.14, 0), iron)
			_box(Vector3(0.32, 0.055, 0.055), Vector3(0, 1.19, 0.23), _lamp)
		Mode.RECORDER:
			_box(Vector3(0.60, 0.18, 0.36), Vector3(0, 0.12, 0), iron)
			_box(Vector3(0.10, 0.22, 0.38), Vector3(-0.20, 0.13, 0), copper)
			_box(Vector3(0.17, 0.028, 0.11), Vector3(0.05, 0.225, 0), _lamp)
		Mode.UPLINK:
			_box(Vector3(0.61, 0.15, 0.67), Vector3(0, 0.08, 0), iron)
			_box(Vector3(0.36, 1.0, 0.32), Vector3(0, 0.54, 0), copper)
			_box(Vector3(0.68, 0.25, 0.52), Vector3(0, 1.05, 0), iron)
			_box(Vector3(0.52, 0.03, 0.24), Vector3(0, 1.19, 0), _lamp)


static func _material(color: Color, glowing: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.58
	material.metallic = 0.08 if glowing else 0.64
	material.emission_enabled = glowing
	material.emission = color
	return material


func _box(size: Vector3, center: Vector3, material: Material) -> void:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.position = center
	view.material_override = material
	add_child(view)
