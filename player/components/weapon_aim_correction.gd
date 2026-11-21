class_name WeaponAimCorrection
extends RefCounted
## Ajuste final da pose do corpo com a arma: gira a coluna e o peito para o cano
## (osso `weapon.R`, -Z) apontar na direção da mira da câmera.
##
## Aplicado logo depois de o `AnimationTree` escrever a pose (sinal
## `mixer_applied`), antes de o esqueleto rodar os modificadores (molas da capa,
## que reagem ao resultado) e atualizar o `BoneAttachment3D` da arma. A
## animação reescreve `spine` e `chest` a cada quadro, então a correção não acumula.
##
## Corrige o que a mistura em camadas não garante: `shoot`/`reload` foram feitas
## com o quadril parado e a locomoção gira o quadril, então o cano sai alguns
## graus de lado (medido: ~8° no tiro parado, ~13° correndo com a pose de mira);
## e a inclinação da câmera (olhar para cima/baixo), que nenhuma animação tem.
##
## Rumo (em torno do "para cima" do esqueleto) e inclinação (em torno da
## direita do cano) são separados, para a arma não rolar. Metade vai para
## `spine` e o resto para `chest`, recalculado depois do primeiro giro: com peso
## 1 o cano termina exatamente na direção pedida (dentro dos limites), sem
## iteração. Custo: 2 ossos e algumas operações de vetor por quadro.

const SPINE_BONE := "spine"
const CHEST_BONE := "chest"
const WEAPON_BONE := "weapon.R"
## Parte da correção feita na coluna (o resto vai para o peito).
const SPINE_SHARE := 0.5
## Limites da correção (graus) — o corpo não dobra além disso.
const MAX_YAW_DEGREES := 50.0
const MAX_PITCH_UP_DEGREES := 55.0
const MAX_PITCH_DOWN_DEGREES := 50.0

## Peso da correção (0 = pose da animação; 1 = cano na direção da mira).
var aim_weight: float = 0.0
## Direção desejada do cano, no espaço GLOBAL.
var aim_direction: Vector3 = Vector3.FORWARD

var _skeleton: Skeleton3D = null
var _spine: int = -1
var _chest: int = -1
var _weapon: int = -1


## Liga ao esqueleto. Devolve `false` se faltar algum osso do contrato.
func bind(skeleton: Skeleton3D) -> bool:
	_skeleton = skeleton
	_spine = skeleton.find_bone(SPINE_BONE)
	_chest = skeleton.find_bone(CHEST_BONE)
	_weapon = skeleton.find_bone(WEAPON_BONE)
	return is_bound()


func is_bound() -> bool:
	return _skeleton != null and _spine >= 0 and _chest >= 0 and _weapon >= 0


## Aplica a correção na pose atual do esqueleto.
func apply() -> void:
	if aim_weight <= 0.001 or not is_bound() or not is_instance_valid(_skeleton):
		return
	var desired := (_skeleton.global_basis.orthonormalized().inverse() * aim_direction).normalized()
	if desired.is_zero_approx():
		return
	_rotate_bone_towards(_spine, desired, aim_weight * SPINE_SHARE)
	_rotate_bone_towards(_chest, desired, aim_weight)


## Gira o osso (em torno da própria origem) para levar o cano em direção a
## `desired` (espaço do esqueleto). `amount` = fração do caminho que falta.
func _rotate_bone_towards(bone: int, desired: Vector3, amount: float) -> void:
	var barrel := -_skeleton.get_bone_global_pose(_weapon).basis.z.normalized()
	var rotation := yaw_pitch_rotation(barrel, desired, amount)
	var pose := _skeleton.get_bone_global_pose(bone)
	var parent := _skeleton.get_bone_parent(bone)
	var parent_pose := _skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
	var new_basis := rotation * pose.basis.orthonormalized()
	var local_basis := parent_pose.basis.orthonormalized().inverse() * new_basis
	_skeleton.set_bone_pose_rotation(bone, local_basis.get_rotation_quaternion())


## Rotação (espaço do esqueleto, +Y para cima) que leva a direção `from` para
## `to` na fração `amount`: primeiro o rumo em torno de +Y, depois a inclinação
## em torno da direita do cano já girado. Os ângulos são limitados.
static func yaw_pitch_rotation(from: Vector3, to: Vector3, amount: float) -> Basis:
	var from_heading := atan2(-from.x, -from.z)
	var to_heading := atan2(-to.x, -to.z)
	var max_yaw := deg_to_rad(MAX_YAW_DEGREES)
	var yaw := clampf(angle_difference(from_heading, to_heading), -max_yaw, max_yaw)
	var from_elevation := asin(clampf(from.y, -1.0, 1.0))
	var to_elevation := clampf(asin(clampf(to.y, -1.0, 1.0)), -deg_to_rad(MAX_PITCH_DOWN_DEGREES), deg_to_rad(MAX_PITCH_UP_DEGREES))
	var pitch := to_elevation - from_elevation
	var yaw_basis := Basis(Vector3.UP, yaw * amount)
	var turned := yaw_basis * from
	var right := turned.cross(Vector3.UP)
	if right.length_squared() < 0.0001:
		return yaw_basis
	return Basis(right.normalized(), pitch * amount) * yaw_basis
