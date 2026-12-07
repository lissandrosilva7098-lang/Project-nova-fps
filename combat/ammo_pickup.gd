extends Area3D

@export var ammo_kind: WeaponDefinition.AmmoKind = WeaponDefinition.AmmoKind.HEAVY
var lifetime := 45.0


func _ready() -> void:
	var special := ammo_kind == WeaponDefinition.AmmoKind.SPECIAL
	var tint := Color(0.82, 0.57, 1.0) if special else Color(1.0, 0.74, 0.29)
	var label := get_node_or_null(^"PickupName") as Label3D
	if label != null:
		label.text = "MUNIÇÃO ESPECIAL" if special else "MUNIÇÃO PESADA"
		label.modulate = tint
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = tint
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
