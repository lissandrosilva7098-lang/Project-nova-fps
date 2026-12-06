extends Area3D

@export var ammo_kind: WeaponDefinition.AmmoKind = WeaponDefinition.AmmoKind.COMMON
var lifetime := 45.0


func _ready() -> void:
	if ammo_kind != WeaponDefinition.AmmoKind.SPECIAL:
		return
	var label := get_node_or_null(^"PickupName") as Label3D
	if label != null:
		label.text = "MUNIÇÃO ESPECIAL"
		label.modulate = Color(0.84, 0.60, 1.0)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.75, 0.40, 1.0)
	for path: NodePath in [^"IdentificationStrip", ^"CartridgeLeft", ^"CartridgeCenter", ^"CartridgeRight"]:
		var mesh := get_node_or_null(path) as MeshInstance3D
		if mesh != null:
			mesh.material_override = glow

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	rotate_y(delta)
	for body: Node3D in get_overlapping_bodies():
		if body is Player and not body.is_dead() and body.get_weapon().collect_magazine(ammo_kind):
			queue_free()
			return
