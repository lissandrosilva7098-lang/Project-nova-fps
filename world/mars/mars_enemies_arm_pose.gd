extends SkeletonModifier3D
## Camada de combate original. Não altera as animações de flutuação do pacote.
## Usa os comprimentos vivos da hierarquia e mistura uma direção de braço
## durante o gesto, em vez de deslocar a mão solta pelo espaço.
var upper := -1
var forearm := -1
var wrist := -1
var goal := Vector3.ZERO
var blend := 0.0


func _process_modification() -> void:
	var rig := get_skeleton()
	if rig == null or upper < 0 or forearm < 0 or wrist < 0 or blend < 0.001:
		return
	_turn_bone(rig, upper, forearm, goal, blend * 0.78)
	_turn_bone(rig, forearm, wrist, goal, blend * 0.94)


func _turn_bone(rig: Skeleton3D, index: int, child_index: int, destination: Vector3, strength: float) -> void:
	var pivot := rig.get_bone_global_pose(index).origin
	var direction := rig.get_bone_global_pose(child_index).origin - pivot
	var desired := destination - pivot
	if direction.length_squared() < 0.00001 or desired.length_squared() < 0.00001:
		return
	var parent_idx := rig.get_bone_parent(index)
	var frame := rig.get_bone_global_pose(parent_idx).basis.orthonormalized() if parent_idx >= 0 else Basis.IDENTITY
	var correction := Quaternion((frame.inverse() * direction).normalized(), (frame.inverse() * desired).normalized())
	var local := rig.get_bone_pose_rotation(index)
	rig.set_bone_pose_rotation(index, (Quaternion.IDENTITY.slerp(correction, strength) * local).normalized())
