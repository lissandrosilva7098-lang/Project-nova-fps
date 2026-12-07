extends RefCounted
## The observatory preserves the Standard kit's three authored specimen scans.
## They are animated reconstructions, not combatants or enemy placeholders.

const CUTS := [
	preload("res://assets/thirdparty/quaternius_megakit/Aliens/Alien_Cyclop.gltf"),
	preload("res://assets/thirdparty/quaternius_megakit/Aliens/Alien_Oculichrysalis.gltf"),
	preload("res://assets/thirdparty/quaternius_megakit/Aliens/Alien_Scolitex.gltf"),
]
const TAGS := ["CÍCLOPE", "OCULICRYSALIS", "SCOLITEX"]
const CENTERS := [Vector3(-4.2, 0, -52.01), Vector3(4.0, 0, -52.03), Vector3(-4.4, 0, -55.55)]
const AQUA := Color("#81e9f1")


static func mount(architecture: Node3D, observatory: Node3D) -> void:
	var native := Node3D.new()
	native.name = &"Leituras_de_Especies"
	observatory.add_child(native)
	for i: int in CUTS.size():
		var at: Vector3 = CENTERS[i]
		architecture._box(native, at + Vector3.UP * 0.34, Vector3(1.58, 0.67, 1.58), "rib", true)
		for xi: float in [-0.73, 0.73]:
			for zi: float in [-0.73, 0.73]:
				architecture._box(native, at + Vector3(xi, 1.48, zi),
					Vector3(0.055, 1.62, 0.055), "status_open")
		architecture._box(native, at + Vector3.UP * 2.36, Vector3(1.59, 0.10, 1.59), "deck")
		var holder := Node3D.new()
		holder.name = "Amostra%d" % (i + 1)
		holder.position = at + Vector3.UP * 0.74
		holder.rotation.y = PI * 0.07 if i == 1 else -PI * 0.08
		native.add_child(holder)
		var model := CUTS[i].instantiate() as Node3D
		holder.add_child(model)
		var bounds := AABB()
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var instance := node as MeshInstance3D
			var local := holder.global_transform.affine_inverse() * instance.global_transform
			var box := local * instance.get_aabb()
			bounds = bounds.merge(box) if bounds.has_volume() else box
		var scalar := 1.38 / bounds.size.max(Vector3.ONE * 0.02).length() if i == 2 			else 1.30 / maxf(bounds.size.y, 0.02)
		model.scale *= scalar
		model.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * scalar
		var animator := model.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
		if animator != null:
			for clip: StringName in animator.get_animation_list():
				if clip != &"RESET":
					animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
					animator.play(clip)
					break
		_label(native, at, TAGS[i])


static func _label(zone: Node3D, at: Vector3, text: String) -> void:
	var tag := Label3D.new()
	tag.name = "Identificacao"
	tag.position = at + Vector3(0, 0.55, 0.826)
	tag.text = "SCAN  /  " + text
	tag.modulate = AQUA
	tag.font_size = 42
	tag.pixel_size = 0.0042
	tag.outline_size = 4
	tag.visibility_range_end = 15.0
	zone.add_child(tag, true)
