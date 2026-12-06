extends TestCase

const COVER := preload("res://world/earth/earth_understory.gd")


func test_bulk_transforms_match_native_per_instance_setters() -> void:
	var poses: Array[Transform3D] = [
		Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(1.4, 0.3, 2.81)), Vector3(3, 5, -6)),
		Transform3D(Basis(Vector3.RIGHT, -0.33), Vector3(-9.1, 0.2, 4)),
	]
	var colors := PackedColorArray([Color(0.25, 0.49, 0.08), Color(0.81, 0.24, 0.33, 0.7)])
	var bulk := MultiMesh.new()
	var native := MultiMesh.new()
	for model: MultiMesh in [native, bulk]:
		model.transform_format = MultiMesh.TRANSFORM_3D
		model.use_colors = true
		model.instance_count = poses.size()
	for i in poses.size():
		native.set_instance_transform(i, poses[i])
		native.set_instance_color(i, colors[i])
	bulk.buffer = COVER.pack_instances(poses, colors)
	for i in poses.size():
		check(bulk.get_instance_transform(i).is_equal_approx(native.get_instance_transform(i)), "pose idêntica após envio em lote")
		check(bulk.get_instance_color(i).is_equal_approx(native.get_instance_color(i)), "cor da vegetação preservada")
