extends Node3D
## Prévia dos braços em 1ª pessoa (nova_fp_arms.glb) com a Vórtice Nêmesis no osso `fp_weapon`.
##
## Mostra a transformação que a integração (gameplay, onda B) deve repetir:
## - a raiz do modelo dos braços fica no OLHO da câmera (identidade em relação à Camera3D);
## - a arma vai num BoneAttachment3D no osso `fp_weapon`, com a `GripRight` na origem do
##   osso (posição do modelo = -GripRight), como o corpo faz com o `weapon.R`;
## - `fp_idle`/`fp_sprint` são ciclos (o importador não marca; marcados aqui);
## - na `fp_reload` o carregador segue `WeaponModelAnimator.magazine_pose` (encaixe em 68%),
##   aqui calculado pelo tempo da própria animação.

const ARMS := preload("res://assets/models/characters/nova_fp_arms.glb")
const WEAPON := preload("res://weapons/models/nemesis_vortex_model.tscn")
const LOOPS: Array[StringName] = [&"fp_idle", &"fp_sprint"]
const RELOAD := &"fp_reload"
const INSERT_FRACTION := 0.68

@export var autoplay: StringName = &"fp_idle"

var arms: Node3D = null
var weapon: Node3D = null
var animation_player: AnimationPlayer = null
var _magazine: Node3D = null
var _magazine_rest: Transform3D = Transform3D.IDENTITY


func _ready() -> void:
	arms = ARMS.instantiate() as Node3D
	arms.name = "FpArms"
	$Camera3D.add_child(arms)
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var socket := BoneAttachment3D.new()
	socket.name = "WeaponSocket"
	socket.bone_name = "fp_weapon"
	skeleton.add_child(socket)
	weapon = WEAPON.instantiate() as Node3D
	weapon.position = -(weapon.get_node("GripRight") as Node3D).position
	socket.add_child(weapon)
	_magazine = weapon.get_node_or_null("Magazine") as Node3D
	if _magazine != null:
		_magazine_rest = _magazine.transform
	for mesh: MeshInstance3D in arms.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animation_player = arms.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for loop_name in LOOPS:
		if animation_player.has_animation(loop_name):
			animation_player.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
	if not autoplay.is_empty():
		animation_player.play(autoplay)


func _process(_delta: float) -> void:
	if _magazine == null or animation_player == null:
		return
	if animation_player.current_animation != RELOAD:
		_magazine.transform = _magazine_rest
		_magazine.visible = true
		return
	var length := animation_player.get_animation(RELOAD).length
	var p := animation_player.current_animation_position / maxf(length, 0.001)
	var pose := WeaponModelAnimator.magazine_pose(p, INSERT_FRACTION)
	_magazine.transform = _magazine_rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(pose.y)), Vector3(0.0, -pose.x, 0.0))
	_magazine.visible = pose.z > 0.5
