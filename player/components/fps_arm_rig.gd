class_name FpsArmRig
extends Node3D
## Apresentação local, sem hitbox e sem autoridade sobre munição ou dano.
## Usa os braços MakeHuman já adaptados ao NOVA (malha, materiais e seis
## clipes próprios). Os eventos e tempos são do mesmo WeaponController que
## controla a arma: a recarga visual não consegue inventar outro relógio.

const ARMS := preload("res://assets/models/characters/nova_fp_arms.glb")
const CHALLENGER_ID := &"challenger"
# Fingertip contact points sampled from the two unchanged meshes in bind pose.
const R217_FINGERTIPS := [
	[&"thumb.02.L", &"thumb.01.L", Vector3(0.00283, 0.03169, -0.00447), Vector3(-0.00092, 0.01152, 0.05054)],
	[&"index.03.L", &"index.02.L", Vector3(0.00486, 0.02803, 0.00150), Vector3(-0.01574, 0.01534, 0.04871)],
	[&"middle.03.L", &"middle.02.L", Vector3(0.00356, 0.02728, -0.00233), Vector3(0.01211, 0.02763, 0.03379)],
	[&"ring.03.L", &"ring.02.L", Vector3(-0.00479, 0.02930, 0.00269), Vector3(0.01366, 0.03654, 0.00158)],
	[&"pinky.03.L", &"pinky.02.L", Vector3(-0.00333, 0.02232, -0.00318), Vector3(0.02609, 0.01825, -0.00233)],
	[&"thumb.02.R", &"thumb.01.R", Vector3(-0.00283, 0.03169, -0.00447), Vector3(0.00092, 0.01152, 0.05054)],
	[&"index.03.R", &"index.02.R", Vector3(-0.00498, 0.02791, 0.00167), Vector3(0.01574, 0.01534, 0.04871)],
	[&"middle.03.R", &"middle.02.R", Vector3(-0.00356, 0.02728, -0.00233), Vector3(-0.01211, 0.02763, 0.03379)],
	[&"ring.03.R", &"ring.02.R", Vector3(0.00276, 0.02965, 0.00282), Vector3(-0.01402, 0.03650, 0.00161)],
	[&"pinky.03.R", &"pinky.02.R", Vector3(0.00333, 0.02232, -0.00318), Vector3(-0.02549, 0.01844, -0.00249)],
]
const R217_ARMS_MATERIALS := preload("res://characters/r217_showcase_materials.gd")
const R218_ARMOR := preload("res://characters/fps/r218_armor.gd")
const R217_ARMS := "res://assets/models/characters/nova_r217_fps.glb"
const VORTEX_ID := &"nemesis_vortex"
# O visual pertence ao personagem, não à definição da arma. Os nomes Pilot*
# são identificadores do GLB aprovado, usados por todas as poses do rig.
const CHARACTER_ARM_MATERIALS := {
	&"PilotSleeveCuff": preload("res://assets/materials/protagonist_fp_vortex_draped_sleeve.tres"),
	&"PilotKnitCuff": preload("res://assets/materials/protagonist_fp_vortex_knit_cuff.tres"),
	&"PilotWristSkin": preload("res://assets/materials/protagonist_fp_vortex_wrist_skin.tres"),
	&"PilotAnatomicalGlove": preload("res://assets/materials/protagonist_fp_vortex_anatomical_leather.tres"),
	&"PilotLeatherPanels": preload("res://assets/materials/protagonist_fp_vortex_anatomical_panels.tres"),
}
# No visor ficam apenas a manga de moletom, o punho exposto e a luva.
# A manopla rígida antiga continua no arquivo-fonte para outras vistas,
# mas não deve cobrir a manga em nenhuma pose de primeira pessoa.
const LEGACY_ARM_PARTS := [&"Gloves", &"GloveTextile", &"Suit", &"Armor", &"Lights"]
# One rigid adjustment of the visible body around the existing dominant grip.
# Weapon nodes used for the hand, sight and shot stay at their original pose.
const VORTEX_READY_SEAT := -0.076
const VORTEX_DRAW_PARTS := [&"Body", &"Frame", &"Barrel", &"Stock", &"Grip", &"Sight",
	&"Accent", &"Core", &"Magazine", &"MarcaAtelie", &"FieldTabs", &"ChargeReadout"]
const IDLE := &"fp_idle"
const FIRE := &"fp_fire"
const RELOAD := &"fp_reload"
const EQUIP := &"fp_equip"
const SPRINT := &"fp_sprint"
const MELEE := &"fp_melee"
const RIGHT_PALM := Vector3(0.0, 0.05, -0.030)
const LEFT_PALM := Vector3(0.0, 0.05, -0.026)
const MIN_VIEW_DISTANCE := 0.14
# Pequenas correções locais, medidas contra as superfícies das armas equipadas.
# Não são os pontos do cano/mira; atuam só na figura da mão.
## Após calibrar as falanges contra as malhas reais (não só o marcador da palma).
## X/Y: flexão proximal/distal, Z: ajuste lateral da base, em graus.
const WEAPON_FINGER_FIT := {
	&"lumen": {
		&"middle.R": Vector3(0.0, 9.0, 18.0),
		&"pinky.R": Vector3(9.0, 9.0, 0.0), &"ring.L": Vector3(-9.0, -4.0, 0.0),
		&"ring.R": Vector3(0.0, 20.0, 0.0), &"pinky.L": Vector3(13.0, 16.0, 3.0),
		&"thumb.R": Vector3(-18.0, -12.0, 0.0),
	},
	&"nemesis_vortex": {
		&"index.L": Vector3(0.0, -28.0, 0.0), &"index.R": Vector3(0.0, -9.0, 0.0),
		&"middle.L": Vector3(0.0, 9.0, 0.0), &"middle.R": Vector3(0.0, 9.0, 0.0),
		&"ring.R": Vector3(0.0, 14.0, 0.0), &"thumb.R": Vector3(-18.0, 0.0, -18.0),
	},
	&"vesper": {
		&"index.L": Vector3(0.0, 0.0, 18.0), &"middle.L": Vector3(-28.0, -28.0, -18.0),
		&"middle.R": Vector3(0.0, 9.0, 18.0), &"pinky.R": Vector3(9.0, 9.0, 0.0),
		&"ring.L": Vector3(0.0, -28.0, 0.0), &"ring.R": Vector3(0.0, 20.0, 0.0),
		&"thumb.R": Vector3(0.0, -20.0, -18.0),
	},
	&"caldera": {
		&"index.L": Vector3(-28.0, 0.0, 0.0), &"index.R": Vector3(0.0, 0.0, 25.0),
		&"middle.L": Vector3(9.0, 11.0, 0.0), &"middle.R": Vector3(28.0, 0.0, 0.0),
		&"pinky.L": Vector3(28.0, 21.0, 0.0), &"pinky.R": Vector3(-28.0, 0.0, 0.0),
		&"ring.L": Vector3(7.0, 21.0, 0.0), &"ring.R": Vector3(18.0, 15.0, 0.0),
		&"thumb.L": Vector3(0.0, 0.0, 9.0), &"thumb.R": Vector3(-28.0, -34.0, 25.0),
	},
	&"zephyr_pulse": {
		&"index.R": Vector3(0.0, 7.0, 0.0), &"middle.L": Vector3(-21.0, 21.0, 21.0),
		&"middle.R": Vector3(9.0, 21.0, 0.0), &"pinky.L": Vector3(0.0, -21.0, 0.0),
		&"pinky.R": Vector3(-12.0, -21.0, 0.0), &"ring.L": Vector3(-21.0, -21.0, -21.0),
		&"ring.R": Vector3(18.0, 21.0, 0.0), &"thumb.R": Vector3(-28.0, 0.0, 18.0),
	},
	&"relay": {
		&"index.L": Vector3(0.0, 0.0, 25.0), &"index.R": Vector3(0.0, 21.0, 0.0),
		&"middle.L": Vector3(-12.0, 21.0, 6.0), &"middle.R": Vector3(-21.0, -21.0, -3.0),
		&"pinky.L": Vector3(0.0, -21.0, 0.0), &"pinky.R": Vector3(9.0, -21.0, 0.0),
		&"ring.L": Vector3(-21.0, -21.0, -21.0), &"ring.R": Vector3(-21.0, -21.0, -21.0),
		&"thumb.R": Vector3(0.0, -21.0, -25.0),
	},
	&"meridian": {
		&"index.L": Vector3(9.0, 32.0, 0.0), &"index.R": Vector3(0.0, 0.0, 9.0),
		&"middle.L": Vector3(-11.0, 28.0, 0.0), &"middle.R": Vector3(28.0, 0.0, 0.0),
		&"pinky.R": Vector3(-9.0, 0.0, 0.0), &"ring.L": Vector3(0.0, -14.0, 0.0),
		&"ring.R": Vector3(18.0, 20.0, 0.0), &"thumb.R": Vector3(-28.0, 0.0, 9.0),
	},
}
# Ajustes pequenos medidos no volume real destas duas empunhaduras.
# São dobras por articulação, separadas da compensação do pulso.
const SUPPORT_FINE_FOLD := {
	&"lumen": {&"index.01.L": -28.0, &"index.02.L": -13.0, &"middle.01.L": -10.0, &"middle.02.L": -6.0, &"ring.01.L": -14.0, &"ring.02.L": -9.0},
	&"nemesis_vortex": {&"index.01.L": -11.0, &"index.02.L": -5.0},
}
const LUMEN_CELL_FOLD := {&"middle.01.L": -10.0, &"middle.02.L": -9.0, &"ring.01.L": -11.0, &"ring.02.L": -10.0}

# Palma apoiada na superfície externa do guarda-mão. Os pontos do polegar
# vêm da lateral real das malhas, em espaço visual e sem mover a arma ou a mira.
const FOREGRIP_THUMB_LANDINGS := {
	CHALLENGER_ID: Vector3(-0.052, 0.074, -0.278),
	&"caldera": Vector3(-0.061, -0.037, -0.390),
	&"vesper": Vector3(-0.044, -0.025, -0.288),
	&"relay": Vector3(-0.049, -0.028, -0.286),
	&"meridian": Vector3(-0.055, -0.037, -0.309),
	&"zephyr_pulse": Vector3(-0.049, -0.030, -0.272),
}

# Guias da face externa nos modelos mais estreitos. Não alteram a torção
# do antebraço nem os ajustes de mira; só aproximam o polegar de apoio.
const NARROW_THUMB_LANDINGS := {
	&"codreanu": Vector3(-0.061, 0.031, -0.644),
	&"quaternius_indice": Vector3(-0.097, 0.110, -0.260),
	&"quaternius_pulsar": Vector3(-0.032, 0.082, -0.056),
	&"quaternius_rubra": Vector3(-0.028, 0.101, -0.380),
	&"quaternius_siroco": Vector3(-0.025, 0.107, -0.268),
	&"quaternius_vertice": Vector3(-0.029, 0.102, -0.317),
	&"quaternius_vigilia": Vector3(-0.027, 0.135, -0.245),
}

# Sem o gatilho, o indicador acompanha os outros dedos ao redor do cabo.
# Os clipes ainda dirigem punho, cotovelo e trajetória de ataque.
const BLADE_HANDLE_CURL := {
	&"thumb.01.R": -22.0, &"thumb.02.R": -14.0,
	&"index.01.R": -46.0, &"index.02.R": -28.0, &"index.03.R": -13.0,
	&"middle.01.R": -12.0, &"middle.02.R": -7.0,
	&"ring.01.R": -11.0, &"ring.02.R": -6.0,
	&"pinky.01.R": -10.0, &"pinky.02.R": -6.0,
}

const GRIP_FINGER_OPEN := {
	&"index.01.L": 6.0, &"index.02.L": 15.0, &"middle.02.L": 14.0, &"ring.02.L": 10.0,
	&"thumb.02.R": 13.0, &"index.02.R": 13.0, &"middle.02.R": 19.0, &"ring.02.R": 7.0,
}

# Da passada para a parada, a manga não deve aparecer de repente no meio da tela.
const RUN_ANCHOR_RESPONSE := 18.0
# Frações do clipe nas quais começa/termina a transferência do apoio.
# O gesto central da troca de carregador não é retocado por esta transição.
const SUPPORT_RELOAD_BLEND_IN := 0.12
const SUPPORT_RELOAD_BLEND_OUT := 0.84

# Pilot glove local rotations, fitted against the Sabiá rim's real skinned
# leather surfaces. Preset applies only on the driver's wheel; hand scale and
# weapon curves stay untouched. The thumb pad opposes the other fingers
# rising along the face of the wheel, with a gently curved final joint.
const WHEEL_DIGIT_POSE := {
	&"thumb.01.L": Quaternion(-0.2979682, 0.1124821, -0.3937698, 0.8622691),
	&"thumb.02.L": Quaternion(0.3175400, -0.1914206, 0.0928352, 0.9240715),
	&"index.01.L": Quaternion(-0.3284623, 0.0026984, 0.1716487, 0.9287852),
	&"index.02.L": Quaternion(-0.4110821, -0.0000000, -0.0000000, 0.9115983),
	&"index.03.L": Quaternion(-0.3071693, -0.0000000, -0.0000000, 0.9516549),
	&"middle.01.L": Quaternion(-0.3088715, 0.0064080, -0.0632223, 0.9489785),
	&"middle.02.L": Quaternion(-0.5787703, 0.0000000, -0.0000000, 0.8154906),
	&"middle.03.L": Quaternion(-0.3798463, 0.0000000, -0.0000000, 0.9250496),
	&"ring.01.L": Quaternion(-0.3009516, 0.0531730, -0.1486253, 0.9404846),
	&"ring.02.L": Quaternion(-0.5746142, 0.0000000, -0.0000000, 0.8184244),
	&"ring.03.L": Quaternion(-0.4203217, 0.0000000, -0.0000000, 0.9073752),
	&"pinky.01.L": Quaternion(-0.3560823, 0.0524001, -0.2825502, 0.8891710),
	&"pinky.02.L": Quaternion(-0.5415455, -0.0000000, 0.0000000, 0.8406714),
	&"pinky.03.L": Quaternion(-0.4137353, 0.0000000, -0.0000000, 0.9103972),
	&"thumb.01.R": Quaternion(0.1534483, -0.6304042, 0.3126478, 0.6937546),
	&"thumb.02.R": Quaternion(0.2386583, -0.0824743, 0.1018012, 0.9622249),
	&"index.01.R": Quaternion(-0.3546753, -0.0027116, -0.1693933, 0.9195129),
	&"index.02.R": Quaternion(-0.4215302, -0.0000000, 0.0000000, 0.9068143),
	&"index.03.R": Quaternion(-0.3105340, 0.0000000, 0.0000000, 0.9505623),
	&"middle.01.R": Quaternion(-0.3165064, -0.0142552, 0.0400689, 0.9476365),
	&"middle.02.R": Quaternion(-0.5985076, -0.0000000, 0.0000000, 0.8011171),
	&"middle.03.R": Quaternion(-0.3873369, 0.0000000, 0.0000000, 0.9219382),
	&"ring.01.R": Quaternion(-0.3188246, -0.0505848, 0.1641008, 0.9321282),
	&"ring.02.R": Quaternion(-0.5738231, -0.0000000, 0.0000000, 0.8189792),
	&"ring.03.R": Quaternion(-0.4086661, 0.0000000, 0.0000000, 0.9126840),
	&"pinky.01.R": Quaternion(-0.3821821, -0.0356792, 0.3258932, 0.8639777),
	&"pinky.02.R": Quaternion(-0.5112357, 0.0000000, -0.0000000, 0.8594406),
	&"pinky.03.R": Quaternion(-0.3878206, 0.0000000, 0.0000000, 0.9217349),
}
# Move the calibrated grips around the circular rim toward 9 and 3 o'clock.
# The wheel still carries both hands as a unit; no individual bone is slid to
# fake the higher grip.
const WHEEL_GRIP_RISE := 0.57
const WHEEL_WRIST_OFFSET_L := Vector3(0.0008232, 0.0007995, 0.0006607)
const WHEEL_WRIST_OFFSET_R := Vector3(-0.0025773, 0.0009331, -0.0018963)
const WHEEL_WRIST_ANGLES_L := Vector2(-4.5150199, -11.0321840)
const WHEEL_WRIST_ANGLES_R := Vector2(-5.9836796, 7.7515864)


var _body: Node
var _run_anchor := 0.0
var _driving_left: Node3D
var _driving_right: Node3D
var _wheel_digit_bones := PackedInt32Array()
var _wheel_digit_rotations: Array[Quaternion] = []
var _weapon: WeaponController
var _katana: PlayerKatana
var _rig: CameraRig
var _skeleton: Skeleton3D
var _animation: AnimationPlayer
var _weapon_bone := -1
var _upper_l := -1
var _lower_l := -1
var _hand_l := -1
var _upper_r := -1
var _lower_r := -1
var _hand_r := -1
var _is_sidearm := false
var _right_fit_offset := Vector3.ZERO
var _right_fit_rotation := Basis.IDENTITY
var _left_fit_offset := Vector3.ZERO
var _left_fit_angles := Vector3.ZERO
var _support_thumb: Array[int] = []
var _dominant_thumb := -1
var _dominant_thumb_tip := -1
var _support_index := Vector3i(-1, -1, -1)
var _support_index_base_before_pose := Vector3.ZERO
var _has_support_index_pose := false
var _dominant_index := Vector3i(-1, -1, -1)
var _support_grip_weight := 0.0
var _thumb_base_before_pose := Vector3.ZERO
var _has_thumb_pose := false
var _mag_contact_weight := 0.0
var _r220_finger_open := 0.0
var _lumen_wrap_weight := 0.0
var _lumen_thumb_pad := Vector3.ZERO
var _left_finger_chains: Array[Vector3i] = []
var _fine_bones_left := PackedInt32Array()
var _fine_bends_left := PackedFloat32Array()
var _cell_bones_left := PackedInt32Array()
var _cell_bends_left := PackedFloat32Array()
var _blade_curl_bones := PackedInt32Array()
var _blade_curl_radians := PackedFloat32Array()
var _phase := 0.0
var _fire_age := INF
var _model: Node3D
var _right_grip: Node3D
var _left_grip: Node3D
var _magazine: Node3D
var _magazine_contact := Vector3.ZERO
var _magazine_rest_contact := Vector3.ZERO
var _magazine_bounds := AABB()
var _support_bones: Array[int] = []
var _uncorrected_support: Array[Quaternion] = []
var _left_shoulder_before_pose := Vector3.ZERO
var _right_shoulder_before_pose := Vector3.ZERO
var _has_authored_left_shoulder := false
var _has_authored_right_shoulder := false
var _mantle_digits: Array[int] = []
var _mantle_digit_flex := PackedFloat32Array()
var _grip_clearance_bones: Array[int] = []
var _grip_clearance_radians := PackedFloat32Array()
var _grip_clearance_is_left: Array[bool] = []
var _weapon_finger_bones: Array[Vector3i] = []
var _weapon_finger_angles: Array[Vector3] = []
var _weapon_finger_is_left: Array[bool] = []
var _mantle_hidden: Dictionary = {}
var _mantle_weapon: Node3D
var _mantle_blade: Node3D
var _blade_ribbon: BladeMotionRibbon
var _vortex_draw_nodes: Array[Node3D] = []
var _vortex_draw_offsets: Array[Transform3D] = []
var _vortex_draw_seat := Transform3D.IDENTITY
var _vortex_draw_weight := 0.0


var _r217_visual: Node3D
var _r217_skeleton: Skeleton3D
var _r217_remap: Array[int] = []
var _r217_basis: Array[Basis] = []
var _r217_driver: Node3D
var _r217_tip_source: Array[int] = []
var _r217_tip_target: Array[int] = []
var _r217_wrist := Vector4.ZERO
var _active_grip_profile: FpsGripProfile
var _r217_base_positions := PackedVector3Array()
var _r217_digit_labels := PackedStringArray()
var _r217_left_motion: Vector3
var _r217_has_left_motion := false


func _show_r217_viewmodel(enabled: bool) -> void:
	if enabled and not is_instance_valid(_r217_visual):
		var prefab := load(R217_ARMS) as PackedScene
		if prefab == null:
			return
		var visual := prefab.instantiate() as Node3D
		var sk := visual.find_children("*", "Skeleton3D", true, false)
		if sk.is_empty():
			visual.free()
			return
		visual.name = &"R217Viewmodel"
		add_child(visual)
		R217_ARMS_MATERIALS.apply_to(visual)
		_r217_visual = visual
		_r217_skeleton = sk[0] as Skeleton3D
		R218_ARMOR.attach(visual, _r217_skeleton)
		for child in visual.find_children("*", "AnimationPlayer", true, false):
			(child as AnimationPlayer).active = false
		for child in visual.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			mesh.layers = 1 << 2
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.lod_bias = 64.0
			mesh.custom_aabb = mesh.get_aabb().grow(0.72)
		for i in _r217_skeleton.get_bone_count():
			var label := String(_r217_skeleton.get_bone_name(i))
			var source := _skeleton.find_bone(label)
			_r217_digit_labels.append(label if label.count(".") == 2 else "")
			_r217_base_positions.append(_r217_skeleton.get_bone_rest(i).origin)
			_r217_remap.append(source)
			var correction := Basis.IDENTITY
			if source >= 0:
				correction = _skeleton.get_bone_global_rest(source).basis.inverse() \
					* _r217_skeleton.get_bone_global_rest(i).basis
			_r217_basis.append(correction)
		for tip: Array in R217_FINGERTIPS:
			_r217_tip_source.append(_skeleton.find_bone(tip[0]))
			_r217_tip_target.append(_r217_skeleton.find_bone(tip[1]))
	if is_instance_valid(_r217_visual):
		_r217_visual.visible = enabled
		_r217_driver.visible = not enabled
	if not enabled:
		_r217_has_left_motion = false


# Use the final pose from the historical controller, including IK and the
# contact with the magazine. Never edit R217's skin, weights or rest transforms.
func _sync_r217_viewmodel(refine := false, switching := false, delta := 0.0) -> void:
	if not is_instance_valid(_r217_visual) or not _r217_visual.visible:
		return
	_skeleton.force_update_all_bone_transforms()
	for i in _r217_remap.size():
		var source := _r217_remap[i]
		if source < 0:
			continue
		var pose := _skeleton.get_bone_global_pose(source)
		var digit := not _r217_digit_labels[i].is_empty()
		var parent := _r217_skeleton.get_bone_parent(i)
		var parent_pose := _r217_skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
		var target_basis := pose.basis * _r217_basis[i]
		var local_basis := parent_pose.basis.inverse() * target_basis
		_r217_skeleton.set_bone_pose_rotation(i, local_basis.orthonormalized().get_rotation_quaternion())
		_r217_skeleton.set_bone_pose_position(i, _r217_base_positions[i] \
			if digit else parent_pose.affine_inverse() * pose.origin)
	refine = refine and _active_grip_profile != null
	if refine:
		_r217_smooth_support_transition(switching, delta)
		var left := _r217_align_forearm(&"L", _active_grip_profile.elbow_guide_left)
		var right := _r217_align_forearm(&"R", _active_grip_profile.elbow_guide_right)
		_r217_wrist = Vector4(left.x, left.y, right.x, right.y)
		for i in _r217_remap.size():
			var part := _r217_digit_labels[i]
			if not part.is_empty():
				_r217_limit_digit(i, part)
	# R217 has fewer animated phalanges than the source. Align the distal
	# geometry with the animated source contact; do not stretch its bones.
	for k in _r217_tip_source.size():
		var source := _r217_tip_source[k]
		var target := _r217_tip_target[k]
		if source < 0 or target < 0:
			continue
		var tip: Array = R217_FINGERTIPS[k]
		var bone_pose := _r217_skeleton.get_bone_global_pose(target)
		var goal := _skeleton.get_bone_global_pose(source) * (tip[2] as Vector3)
		if refine:
			goal = _r217_profile_contact(tip[1] as StringName, k < 5, goal)
		var mark := tip[3] as Vector3
		var is_thumb := String(tip[1]).begins_with("thumb")
		var weight := _support_grip_weight if k < 5 else 1.0
		if k < 5:
			weight = maxf(weight, _mag_contact_weight)
		if refine and not is_thumb and weight > 0.001:
			_r217_guide_knuckle(target, goal, mark, weight * 0.60)
			bone_pose = _r217_skeleton.get_bone_global_pose(target)
		var to_tip := goal - bone_pose.origin
		var from_tip := bone_pose.basis * mark
		if minf(from_tip.length_squared(), to_tip.length_squared()) < 0.000001:
			continue
		var turn := _shortest_rotation(from_tip.normalized(), to_tip.normalized())
		var gain := minf(1.0, 1.5 / maxf(0.01, Quaternion.IDENTITY.angle_to(turn)))
		var parent_basis := _r217_skeleton.get_bone_global_pose(_r217_skeleton.get_bone_parent(target)).basis
		var local_basis := parent_basis.inverse() * Basis(Quaternion.IDENTITY.slerp(turn, gain)) * bone_pose.basis
		_r217_skeleton.set_bone_pose_rotation(target, local_basis.orthonormalized().get_rotation_quaternion())
		if refine:
			_r217_limit_digit(target, String(tip[1]))
			if is_thumb:
				var distal_thumb := _r217_skeleton.find_bone(String(tip[1]).replace(".01.", ".02."))
				if distal_thumb >= 0:
					_r217_limit_digit(distal_thumb, _r217_skeleton.get_bone_name(distal_thumb))
	if refine and _r220_finger_open > 0.01 and not switching and _weapon.is_reloading():
		_r220_apply_open_fingers()
	_r217_skeleton.force_update_all_bone_transforms()


func _r220_apply_open_fingers() -> void:
	for i in _r217_remap.size():
		var label := _r217_digit_labels[i]
		if not label.ends_with(".L"):
			continue
		var amount := 0.46 if label.contains(".02.") else 1.0
		if label.begins_with("thumb"):
			amount *= 0.53
		elif label.begins_with("pinky"):
			amount *= 0.80
		var pose := _r217_skeleton.get_bone_pose_rotation(i)
		var open := Quaternion(Vector3.RIGHT, deg_to_rad(_r220_finger_open * amount))
		_r217_skeleton.set_bone_pose_rotation(i, (pose * open).normalized())
		_r217_limit_digit(i, label)


# A few R217 tips are longer or curve differently from the animation source.
# Use marks outside the rendered receiver, not the old fingertip's position
# inside its silhouette. Coordinates are in the weapon mesh's own frame.
func _r217_profile_contact(label: StringName, support: bool, authored: Vector3) -> Vector3:
	if not is_instance_valid(_model):
		return authored
	var profile := _active_grip_profile
	var point := authored
	if profile.finger_contacts.has(label):
		var mark: Vector3 = profile.finger_contacts[label]
		var weight := _support_grip_weight * (1.0 - _mag_contact_weight) if support else 1.0
		point = point.lerp(_r217_skeleton.to_local(_model.to_global(mark)), clampf(weight, 0.0, 1.0))
	# Only use the actual moving mesh while the support hand is attached.
	# Open/empty travel and the post-insertion return retain their authored poses.
	if support and _mag_contact_weight > 0.002 and _magazine_bounds.has_volume() \
			and is_instance_valid(_magazine) \
			and (_magazine.is_visible_in_tree() or profile.reload_motion != null) \
			and profile.magazine_contacts.has(label):
		var uv: Vector3 = profile.magazine_contacts[label]
		var contact := _magazine.to_global(_magazine_bounds.position + uv * _magazine_bounds.size)
		var offset := (_r217_skeleton.to_local(contact) - point).limit_length(profile.max_magazine_tip_shift)
		point += offset * (_mag_contact_weight * profile.magazine_tip_blend)
	return point


# Keep the old clip's contact when the hand is holding. While separated,
# cap the free-hand travel in camera space, then solve both arm bones back
# to that wrist. Do not move the weapon or drag a hand off its anchor.
func _r217_smooth_support_transition(switching: bool, delta: float) -> void:
	var hand := _r217_skeleton.find_bone(&"hand.L")
	var view := get_parent() as Node3D
	var palm := _r217_skeleton.get_bone_global_pose(hand)
	var current := view.to_local(_r217_skeleton.to_global(palm.origin))
	if switching and _r217_has_left_motion:
		# Accelerate gradually to catch the incoming grip. A binary release
		# threshold merely postponed the jump to the first recontact frame.
		var grasp := smoothstep(0.25, 1.0, _support_grip_weight)
		var travel := current - _r217_left_motion
		var limit := lerpf(2.8, 5.3, grasp) * maxf(delta, 1.0 / 180.0)
		var target := _r217_left_motion + travel.limit_length(limit)
		if target.distance_squared_to(current) > 0.000001:
			var flex := deg_to_rad(48.0 + 30.0 * grasp)
			_r217_reach_support(_r217_skeleton.to_local(view.to_global(target)), palm.basis, flex)
			current = view.to_local(_r217_skeleton.to_global(_r217_skeleton.get_bone_global_pose(hand).origin))
	_r217_left_motion = current
	_r217_has_left_motion = true


func _r217_reach_support(target: Vector3, hand_basis: Basis, flex_limit: float) -> void:
	var arm := _r217_skeleton.find_bone(&"upperarm.L")
	var forearm := _r217_skeleton.find_bone(&"forearm.L")
	var hand := _r217_skeleton.find_bone(&"hand.L")
	var shoulder := _r217_skeleton.get_bone_global_pose(arm)
	var elbow := _r217_skeleton.get_bone_global_pose(forearm)
	var wrist := _r217_skeleton.get_bone_global_pose(hand)
	var from_shoulder := target - shoulder.origin
	var a := shoulder.origin.distance_to(elbow.origin)
	var b := elbow.origin.distance_to(wrist.origin)
	if minf(a, minf(b, from_shoulder.length())) < 0.001:
		return
	var axis := from_shoulder.normalized()
	var line := elbow.origin - shoulder.origin
	var pole := (line - axis * line.dot(axis)).normalized()
	if pole.is_zero_approx():
		return
	var reach := clampf(from_shoulder.length(), absf(a - b) + 0.002, a + b - 0.002)
	var offset := (a * a - b * b + reach * reach) / (2.0 * reach)
	var new_elbow := axis * offset + pole * sqrt(maxf(0.0, a * a - offset * offset))
	_r217_set_global_rotation(arm, Basis(_shortest_rotation(line, new_elbow)) * shoulder.basis)
	elbow = _r217_skeleton.get_bone_global_pose(forearm)
	wrist = _r217_skeleton.get_bone_global_pose(hand)
	var goal := shoulder.origin + axis * reach - elbow.origin
	_r217_set_global_rotation(forearm, Basis(_shortest_rotation(wrist.origin - elbow.origin, goal)) * elbow.basis)
	_r217_set_global_rotation(hand, _limit_wrist_flex(hand_basis, goal, flex_limit))


# Keep shoulder and wrist fixed. Rotate the elbow on the existing reach
# circle towards the palm's axis, then distribute twist into the forearm.
# No new skeleton, no length/scale changes or physics queries.
func _r217_align_forearm(side: StringName, weight: float) -> Vector2:
	var upper := _r217_skeleton.find_bone("upperarm." + side)
	var forearm := _r217_skeleton.find_bone("forearm." + side)
	var hand := _r217_skeleton.find_bone("hand." + side)
	var up := _r217_skeleton.get_bone_global_pose(upper)
	var low := _r217_skeleton.get_bone_global_pose(forearm)
	var palm := _r217_skeleton.get_bone_global_pose(hand)
	var forward := palm.basis.y.normalized()
	var axis := (palm.origin - up.origin).normalized()
	var initial := rad_to_deg((palm.origin - low.origin).angle_to(forward))
	var radial := low.origin - up.origin
	var flat := radial - axis * radial.dot(axis)
	var preferred := -forward + axis * forward.dot(axis)
	if flat.length_squared() < 0.00001 or preferred.length_squared() < 0.00001:
		return Vector2(initial, initial)
	var angle := flat.signed_angle_to(preferred, axis)
	var turn := clampf(angle, -0.85, 0.85) * weight * smoothstep(16.0, 60.0, initial) * (1.0 - smoothstep(2.52, PI, absf(angle)))
	var elbow_goal := low.origin + flat.rotated(axis, turn) - flat
	_r217_set_global_rotation(upper, Basis(_shortest_rotation(radial, elbow_goal - up.origin)) * up.basis)
	low = _r217_skeleton.get_bone_global_pose(forearm)
	var animated_hand := _r217_skeleton.get_bone_global_pose(hand)
	var wrist_axis := (palm.origin - low.origin).normalized()
	var corrected := Basis(_shortest_rotation(animated_hand.origin - low.origin, wrist_axis)) * low.basis
	var seam := Basis(_shortest_rotation(forward, wrist_axis)) * palm.basis
	var twist := corrected.z.signed_angle_to(seam.z, wrist_axis)
	var correction := clampf(twist * 0.48, -0.49, 0.49) * (1.0 - smoothstep(2.50, PI, absf(twist)))
	_r217_set_global_rotation(forearm, Basis(wrist_axis, correction) * corrected)
	_r217_set_global_rotation(hand, palm.basis)
	return Vector2(initial, rad_to_deg(wrist_axis.angle_to(forward)))


# Retarget the bend first, not just the point. Preserve the R217 finger
# segment lengths and follow the established curl plane when both fit.
func _r217_guide_knuckle(distal: int, goal: Vector3, mark: Vector3, weight: float) -> void:
	var proximal := _r217_skeleton.get_bone_parent(distal)
	var top := _r217_skeleton.get_bone_global_pose(proximal)
	var next := _r217_skeleton.get_bone_global_pose(distal)
	var first := next.origin - top.origin
	var to_goal := goal - top.origin
	var a := first.length()
	var b := mark.length()
	if minf(a, minf(b, to_goal.length())) < 0.001:
		return
	var axis := to_goal.normalized()
	var pole := first - axis * first.dot(axis)
	if pole.length_squared() < 0.000001:
		return
	var distance := clampf(to_goal.length(), absf(a - b) + 0.0005, a + b - 0.0005)
	var dot := (a * a - b * b + distance * distance) / (2.0 * distance)
	var middle := axis * dot + pole.normalized() * sqrt(maxf(a * a - dot * dot, 0.0))
	var turn := _shortest_rotation(first, middle)
	var blend := minf(weight, 0.68 / maxf(0.01, Quaternion.IDENTITY.angle_to(turn)))
	_r217_set_global_rotation(proximal, Basis(Quaternion.IDENTITY.slerp(turn, blend)) * top.basis)
	_r217_limit_digit(proximal, _r217_skeleton.get_bone_name(proximal))



# Use limits in each R217 joint's bind frame rather than copying thumb
# abduction/twist from a hand with longer phalanges and different axes.
func _r217_limit_digit(bone: int, label: String) -> void:
	var rest := _r217_skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	var q := (rest.inverse() * _r217_skeleton.get_bone_pose_rotation(bone)).normalized()
	if q.w < 0.0:
		q = -q
	var radians := q.get_angle()
	if radians < 0.0001:
		return
	var v := q.get_axis() * radians
	var thumb := label.begins_with("thumb")
	var distal := label.contains(".02.")
	var open_limit := deg_to_rad(33.0 if label == "thumb.01.R" else (16.0 if thumb else 12.0))
	if label == "thumb.02.L" and _active_grip_profile != null and _active_grip_profile.reload_motion != null:
		open_limit = deg_to_rad(7.0)
	var bend := deg_to_rad((44.0 if distal else 58.0) if thumb else (88.0 if distal else 76.0))
	var twist := deg_to_rad(30.0 if label == "thumb.01.R" else (15.0 if thumb else 12.0))
	var lateral := deg_to_rad((19.0 if distal else 30.0) if thumb else (26.0 if label.begins_with("index") else 19.0))
	v = v.clamp(Vector3(-bend, -twist, -lateral), Vector3(open_limit, twist, lateral))
	var amount := v.length()
	_r217_skeleton.set_bone_pose_rotation(bone, rest * Quaternion(v / amount, amount) if amount > 0.0001 else rest)


func _r217_set_global_rotation(bone: int, basis: Basis) -> void:
	var parent := _r217_skeleton.get_bone_parent(bone)
	var frame := _r217_skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	_r217_skeleton.set_bone_pose_rotation(bone, (frame.transposed() * basis).orthonormalized().get_rotation_quaternion())


func bind(weapon: WeaponController, katana: PlayerKatana, rig: CameraRig) -> void:
	_weapon = weapon
	_katana = katana
	_rig = rig
	_body = rig.get_parent()
	# Câmera, arma/recuo e carregador atualizam antes da correção das mãos.
	process_priority = 30
	var arms := ARMS.instantiate() as Node3D
	arms.name = &"Arms"
	_r217_driver = arms
	add_child(arms)
	var skeletons := arms.find_children("*", "Skeleton3D", true, false)
	var animations := arms.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or animations.is_empty():
		hide()
		set_process(false)
		Log.warn("FpsArmRig", "Braços sem esqueleto ou clipes importados.")
		return
	_skeleton = skeletons[0] as Skeleton3D
	_animation = animations[0] as AnimationPlayer
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_weapon_bone = _skeleton.find_bone(&"fp_weapon")
	_upper_l = _skeleton.find_bone(&"upperarm.L")
	_lower_l = _skeleton.find_bone(&"forearm.L")
	_hand_l = _skeleton.find_bone(&"hand.L")
	_upper_r = _skeleton.find_bone(&"upperarm.R")
	_lower_r = _skeleton.find_bone(&"forearm.R")
	_hand_r = _skeleton.find_bone(&"hand.R")
	_dominant_thumb = _skeleton.find_bone(&"thumb.01.R")
	_dominant_thumb_tip = _skeleton.find_bone(&"thumb.02.R")
	_dominant_index = Vector3i(_skeleton.find_bone(&"index.01.R"),
		_skeleton.find_bone(&"index.02.R"), _skeleton.find_bone(&"index.03.R"))
	_support_index = Vector3i(_skeleton.find_bone(&"index.01.L"),
		_skeleton.find_bone(&"index.02.L"), _skeleton.find_bone(&"index.03.L"))
	if mini(_upper_l, mini(_lower_l, _hand_l)) >= 0:
		_support_bones = [_upper_l, _lower_l, _hand_l]
	if mini(_upper_r, mini(_lower_r, _hand_r)) >= 0:
		_support_bones.append_array([_upper_r, _lower_r, _hand_r])
	for bone_name in [&"thumb.01.L", &"thumb.02.L"]:
		var thumb_bone := _skeleton.find_bone(bone_name)
		if thumb_bone >= 0:
			_support_thumb.append(thumb_bone)
			_support_bones.append(thumb_bone)
	for digit in ["index", "middle", "ring", "pinky"]:
		var chain := Vector3i(-1, -1, -1)
		for part in 3:
			chain[part] = _skeleton.find_bone("%s.0%d.L" % [digit, part + 1])
		if mini(chain.x, mini(chain.y, chain.z)) >= 0:
			_left_finger_chains.append(chain)
	for side: String in ["L", "R"]:
		for digit: String in ["thumb", "index", "middle", "ring", "pinky"]:
			for joint: int in [1, 2, 3]:
				var index := _skeleton.find_bone("%s.0%d.%s" % [digit, joint, side])
				if index >= 0:
					_mantle_digits.append(index)
					_mantle_digit_flex.append([0.72, 1.0, 0.44][joint - 1])
					if index not in _support_bones:
						_support_bones.append(index)
	for name_key: StringName in BLADE_HANDLE_CURL:
		var blade_finger := _skeleton.find_bone(name_key)
		if blade_finger >= 0:
			_blade_curl_bones.append(blade_finger)
			_blade_curl_radians.append(deg_to_rad(float(BLADE_HANDLE_CURL[name_key])))
	for bone_name: StringName in WHEEL_DIGIT_POSE:
		var bone_id := _skeleton.find_bone(bone_name)
		if bone_id >= 0:
			_wheel_digit_bones.append(bone_id)
			_wheel_digit_rotations.append(WHEEL_DIGIT_POSE[bone_name])
	for name_key: StringName in GRIP_FINGER_OPEN:
		var bone_id := _skeleton.find_bone(name_key)
		if bone_id >= 0:
			_grip_clearance_bones.append(bone_id)
			_grip_clearance_is_left.append(name_key.ends_with(".L"))
			_grip_clearance_radians.append(deg_to_rad(float(GRIP_FINGER_OPEN[name_key])))
	for child: Node in arms.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.layers = 1 << 2
		# A topologia dos dedos e da manga não deve trocar a centímetros da câmera.
		mesh.lod_bias = 64.0
		# As pontas da malha do GLB são estáticas, mas o carregador leva
		# o braço para fora do volume de repouso. Não deixe o culling da
		# malha inteira apagar o antebraço enquanto o punho ainda está visível.
		if mesh.skin != null and CHARACTER_ARM_MATERIALS.has(mesh.name):
			mesh.custom_aabb = mesh.get_aabb().grow(0.72)
		if mesh.name in LEGACY_ARM_PARTS:
			mesh.hide()
		elif CHARACTER_ARM_MATERIALS.has(mesh.name):
			mesh.set_surface_override_material(0, CHARACTER_ARM_MATERIALS[mesh.name])
			mesh.show()
	_weapon.shot_fired.connect(_on_shot)
	_weapon.weapon_equipped.connect(_on_equip)
	_on_equip(_weapon.definition)
	visible = _weapon_bone >= 0 and _animation.has_animation(IDLE)
	set_process(visible)


func get_clip() -> StringName:
	return _animation.current_animation if _animation != null else &""


func get_clip_position() -> float:
	return _animation.current_animation_position if _animation != null else 0.0


func _on_equip(definition: WeaponDefinition) -> void:
	_active_grip_profile = definition.fps_grip_profile if definition != null else null
	_show_r217_viewmodel(_active_grip_profile != null and not _katana.is_blade_active())
	_restore_vortex_draw_seat()
	_vortex_draw_nodes.clear()
	_vortex_draw_weight = 0.0
	_is_sidearm = definition != null and definition.weapon_category == WeaponDefinition.Category.SIDEARM
	_model = _weapon.get_view_model()
	if is_instance_valid(_model) and definition != null and definition.id == VORTEX_ID:
		for label: StringName in VORTEX_DRAW_PARTS:
			var element := _model.get_node_or_null(NodePath(label)) as Node3D
			if element != null:
				_vortex_draw_nodes.append(element)
	_right_grip = _resolve_grip_node(_active_grip_profile.dominant_anchor if _active_grip_profile != null else ^"GripRight", ^"GripRight")
	_left_grip = _resolve_grip_node(_active_grip_profile.support_anchor if _active_grip_profile != null else ^"GripLeft", ^"GripLeft")
	_magazine = _model.find_child("Magazine", true, false) as Node3D if _model != null else null
	_magazine_contact = _find_magazine_contact()
	if _magazine != null:
		_magazine_rest_contact = _model.to_local(_magazine.to_global(_magazine_contact))
	_fire_age = INF
	_weapon_finger_bones.clear()
	_weapon_finger_angles.clear()
	_weapon_finger_is_left.clear()
	if definition == null or _skeleton == null:
		return
	_right_fit_offset = _dominant_contact_clearance(definition.id)
	_right_fit_rotation = _dominant_grip_rotation(definition.id)
	_left_fit_offset = _support_contact_clearance(definition.id)
	_left_fit_angles = _support_grip_angles(definition.id)
	_fine_bones_left.clear()
	_fine_bends_left.clear()
	_cell_bones_left.clear()
	_cell_bends_left.clear()
	var hold_fold: Dictionary = SUPPORT_FINE_FOLD.get(definition.id, {})
	for name_key: StringName in hold_fold:
		var id := _skeleton.find_bone(name_key)
		if id >= 0:
			_fine_bones_left.append(id)
			_fine_bends_left.append(deg_to_rad(float(hold_fold[name_key])))
	if definition.id == &"lumen":
		for name_key: StringName in LUMEN_CELL_FOLD:
			var id := _skeleton.find_bone(name_key)
			if id >= 0:
				_cell_bones_left.append(id)
				_cell_bends_left.append(deg_to_rad(float(LUMEN_CELL_FOLD[name_key])))
	var fit: Dictionary = WEAPON_FINGER_FIT.get(definition.id, {})
	for key: StringName in fit:
		var parts := key.split(".")
		var b1 := _skeleton.find_bone("%s.01.%s" % [parts[0], parts[1]])
		var b2 := _skeleton.find_bone("%s.02.%s" % [parts[0], parts[1]])
		var b3 := _skeleton.find_bone("%s.03.%s" % [parts[0], parts[1]])
		if mini(b1, b2) >= 0:
			_weapon_finger_bones.append(Vector3i(b1, b2, b3))
			_weapon_finger_angles.append(fit[key] * (PI / 180.0))
			_weapon_finger_is_left.append(parts[1] == "L")


## Sample the installed mag mesh once when equipping. The reload hand can then
## move with the actual magazine transform instead of a generic rifle offset.
func _resolve_grip_node(path: NodePath, fallback: NodePath) -> Node3D:
	if not is_instance_valid(_model):
		return null
	var target := _model.get_node_or_null(path) as Node3D
	return target if target != null else _model.get_node_or_null(fallback) as Node3D


func _find_magazine_contact() -> Vector3:
	_magazine_bounds = AABB()
	_lumen_thumb_pad = Vector3.ZERO
	if _magazine == null:
		return Vector3.ZERO
	var parts := _magazine.find_children("*", "MeshInstance3D", true, false)
	if _magazine is MeshInstance3D:
		parts.push_front(_magazine)
	var inv := _magazine.global_transform.affine_inverse()
	var found := false
	var bounds := AABB()
	for node: Node in parts:
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		var shape: AABB = (inv * part.global_transform) * part.get_aabb()
		bounds = bounds.merge(shape) if found else shape
		found = true
	if not found:
		return Vector3.ZERO
	_magazine_bounds = bounds
	if _weapon.definition != null and _weapon.definition.id == &"lumen":
		var seed := Vector3(bounds.position.x - 0.033, bounds.position.y + bounds.size.y * 0.73,
			bounds.end.z - bounds.size.z * 0.29)
		_lumen_thumb_pad = _lumen_contact_from_mesh(parts, seed, bounds.position.x)
		return Vector3(bounds.position.x - 0.014, bounds.position.y + bounds.size.y * 0.71, bounds.end.z + 0.016)
	var grip_height := minf(0.017, bounds.size.y * 0.18) if _is_sidearm else -0.008
	var x_clearance := 0.026 if _is_sidearm else 0.008
	return Vector3(bounds.position.x - x_clearance, bounds.position.y + grip_height,
		bounds.get_center().z - (0.004 if _is_sidearm else 0.0))


## Probe the actual art on equip, not a marker or a per-frame physics cast.
func _lumen_contact_from_mesh(parts: Array[Node], from: Vector3, fallback_x: float) -> Vector3:
	var hit := Vector3(fallback_x, from.y, from.z)
	var distance := INF
	for part: Node in parts:
		var mesh_node := part as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		var local := _magazine.global_transform.affine_inverse() * mesh_node.global_transform
		var faces := mesh_node.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var intersection: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.RIGHT,
				local * faces[i], local * faces[i + 1], local * faces[i + 2])
			if intersection is Vector3:
				var d := from.distance_to(intersection)
				if d < distance:
					distance = d
					hit = intersection
	# Centro do osso fica para fora da face, a almofada de couro encosta nela.
	return hit - Vector3(0.0034, 0.0, 0.0)


func _on_shot(_origin: Vector3, _end: Vector3, _did_hit: bool) -> void:
	_fire_age = 0.0


## Os pontos representam o centro de cada palma, no aro real da direção.
## Os dois marcadores são filhos do volante; não copiar apenas seu ângulo.
func set_driving_pose(left: Node3D, right: Node3D) -> void:
	_driving_left = left
	_driving_right = right


func clear_driving_pose() -> void:
	_driving_left = null
	_driving_right = null
	transform = Transform3D.IDENTITY
	_restore_mantle_layers()


func _pose_driving(blade: Node3D) -> void:
	# A arma e a lâmina nunca acompanham as mãos para dentro do cockpit.
	if not is_same(_mantle_weapon, _model) or not is_same(_mantle_blade, blade):
		_restore_mantle_layers()
		_mantle_weapon = _model
		_mantle_blade = blade
		_hide_mantle_geometry(_model)
		_hide_mantle_geometry(blade)
	if mini(_upper_l, mini(_lower_l, _hand_l)) < 0 or mini(_upper_r, mini(_lower_r, _hand_r)) < 0:
		return
	var steering := _driving_left.get_parent_node_3d()
	if steering == null:
		return
	_run_anchor = 0.0
	_sample(IDLE, 0.0)
	# Basing the torso on the non-rotating seat keeps the shoulders fixed under
	# free-look; only the wrists and elbows follow the steering input.
	var driver_back := steering.global_basis.z.slide(Vector3.UP).normalized()
	if driver_back.is_zero_approx():
		return
	var cockpit_basis := Basis(Vector3.UP.cross(driver_back), Vector3.UP, driver_back)
	global_transform = Transform3D(cockpit_basis, steering.global_position + cockpit_basis * Vector3(0.0, 0.20, 0.405))
	_pose_driving_hand(_driving_left, true)
	_pose_driving_hand(_driving_right, false)
	_close_driving_fingers()


func _close_driving_fingers() -> void:
	for i in _wheel_digit_bones.size():
		_skeleton.set_bone_pose_rotation(_wheel_digit_bones[i], _wheel_digit_rotations[i])


func _pose_driving_hand(marker: Node3D, is_left: bool) -> void:
	var wheel := marker.get_parent_node_3d()
	var side := -1.0 if is_left else 1.0
	var up_the_rim := Basis(Vector3.BACK, side * WHEEL_GRIP_RISE)
	var finger_axis := Vector3(-side * 0.04, 0.46, -0.887).normalized()
	var back_of_knuckles := Vector3(side, 0.08, 0.07).slide(finger_axis).normalized()
	var wheel_wrist := Basis(finger_axis.cross(back_of_knuckles), finger_axis, back_of_knuckles)
	var wheel_to_skeleton := _skeleton.global_basis.orthonormalized().inverse() * wheel.global_basis.orthonormalized()
	var raised_frame := wheel_to_skeleton * up_the_rim
	var palm_basis := raised_frame * wheel_wrist
	var upper := _upper_l if is_left else _upper_r
	var lower := _lower_l if is_left else _lower_r
	var hand := _hand_l if is_left else _hand_r
	var palm_offset := LEFT_PALM if is_left else RIGHT_PALM
	var clearance := WHEEL_WRIST_OFFSET_L if is_left else WHEEL_WRIST_OFFSET_R
	var fine_angles := WHEEL_WRIST_ANGLES_L if is_left else WHEEL_WRIST_ANGLES_R
	var fitted_basis := palm_basis * Basis(Vector3.RIGHT, deg_to_rad(fine_angles.x)) \
			* Basis(Vector3.UP, deg_to_rad(fine_angles.y))
	var fitted_contact := up_the_rim * (marker.position + Vector3(side * 0.032, 0.0, -0.019))
	var wrist_goal := _skeleton.to_local(wheel.to_global(fitted_contact)) - palm_basis * palm_offset + raised_frame * clearance
	var palm := wrist_goal + fitted_basis * palm_offset
	# The combat clip intentionally offsets the shoulders for the firearm.
	# Re-seat them symmetrically behind the column before solving the arms.
	var column := wheel.get_parent_node_3d()
	var seated_shoulder := _skeleton.to_local(column.to_global(Vector3(side * 0.168, -0.18, 0.43)))
	var shoulder_parent := _skeleton.get_bone_parent(upper)
	var socket := _skeleton.get_bone_global_pose(shoulder_parent).affine_inverse()
	_skeleton.set_bone_pose_position(upper, socket * seated_shoulder)
	var shoulder := _skeleton.get_bone_global_pose(upper).origin
	var elbow := _skeleton.get_bone_global_pose(lower).origin
	var forearm := elbow.distance_to(_skeleton.get_bone_global_pose(hand).origin)
	# Select the elbow on the IK circle closest to a forearm that leads
	# straight in from behind the rim. A fixed "down" pole bends the wrist
	# back into itself once the wheel moves the grips lower during a turn.
	var column_to_skeleton := _skeleton.global_basis.orthonormalized().inverse() * column.global_basis.orthonormalized()
	# A referência do cotovelo vai para baixo e para dentro da cabine,
	# sem deslocar as palmas do aro nem alterar as proporções dos ossos.
	var elbow_under := column_to_skeleton * Vector3(-side * 0.21, -0.65, 0.76).normalized()
	var wanted_elbow := wrist_goal + (-fitted_basis.y).slerp(elbow_under, 0.73).normalized() * forearm
	var authored_bend := (elbow - shoulder).normalized()
	var wrist_axis := (wrist_goal - shoulder).normalized()
	var turn_pole := (wanted_elbow - shoulder).slide(wrist_axis).normalized()
	var tucked_pole := (column_to_skeleton * Vector3(side * 0.10, -1.0, 0.29)).slide(wrist_axis).normalized()
	# In a straight line the upper arms point down near the torso. Ease to
	# the turning pose before the high and low palms approach their limits.
	var release := smoothstep(0.06, 0.55, absf(wheel.rotation.z))
	var elbow_pole := turn_pole
	if release < 1.0 and not tucked_pole.is_zero_approx() and not turn_pole.is_zero_approx():
		elbow_pole = tucked_pole.slerp(turn_pole, release)
	_solve_arm(upper, lower, hand, palm, palm_offset, fitted_basis, 1.0,
		elbow_pole - authored_bend, PI, deg_to_rad(24.0))


func _process(delta: float) -> void:
	_restore_vortex_draw_seat()
	if _rig.perspective == CameraRig.Perspective.THIRD_PERSON and _weapon.is_third_person():
		_clear_blade_ribbon()
		_restore_mantle_layers()
		hide()
		return
	var blade := _katana.get_fps_blade()
	# A lâmina não é uma nova escolha do WeaponController: a definição
	# da carabina continua equipada enquanto a katana está na mão.
	# Substitua a visualização, não o áudio/relógio de troca da arma.
	var use_r217 := _active_grip_profile != null \
		and not _katana.is_blade_active() and not is_instance_valid(_driving_left)
	if use_r217 != (is_instance_valid(_r217_visual) and _r217_visual.visible):
		_show_r217_viewmodel(use_r217)
	if is_instance_valid(_driving_left) and is_instance_valid(_driving_right):
		show()
		_clear_blade_ribbon()
		_pose_driving(blade)
		_sync_r217_viewmodel()
		return
	if _driving_left != null or _driving_right != null:
		clear_driving_pose()
	var mantle := -1.0
	if is_instance_valid(_body) and _body.has_method(&"get_mantle_animation_progress"):
		mantle = float(_body.call(&"get_mantle_animation_progress"))
	if mantle >= 0.0 and mantle < 0.78:
		show()
		_clear_blade_ribbon()
		_pose_mantle(mantle, blade)
		_sync_r217_viewmodel()
		return
	_restore_mantle_layers()
	visible = (is_instance_valid(_model) and _model.is_visible_in_tree()) or (blade != null and blade.is_visible_in_tree())
	if not visible:
		_clear_blade_ribbon()
		return

	_fire_age += delta
	_phase = fposmod(_phase + delta * (1.25 if _rig.is_ground_sprinting() else 0.55), 1.0)
	var clip := IDLE
	var time := _phase
	var punch := -1.0
	if is_instance_valid(_body) and _body.has_method(&"get_punch_animation_progress"):
		punch = float(_body.call(&"get_punch_animation_progress"))
	if blade != null and blade.is_visible_in_tree():
		clip = MELEE
		time = _katana.get_swing_progress() if _katana.is_swinging() else 0.20
	elif punch >= 0.0:
		clip = MELEE
		time = punch
	elif mantle >= 0.78:
		clip = EQUIP
		time = inverse_lerp(0.78, 1.0, mantle)
	elif _weapon.is_swapping():
		clip = EQUIP
		time = _weapon.get_swap_progress()
	elif _weapon.is_reloading():
		clip = RELOAD
		time = _weapon.get_reload_progress()
		if _uses_continuous_reload():
			# Mesma fase sub-tick usada pela animação do carregador.
			time = FpsReloadChoreography.phase(time, _weapon.definition.reload_seconds)
	elif _fire_age < 0.19:
		clip = FIRE
		time = _fire_age / 0.19
	elif _rig.is_ground_sprinting() and not _rig.is_aiming():
		clip = SPRINT
	_run_anchor = lerpf(_run_anchor, 1.0 if clip == SPRINT else 0.0, 1.0 - exp(-RUN_ANCHOR_RESPONSE * delta))
	_sample(clip, time)

	# O osso fp_weapon foi produzido com o mesmo eixo dos modelos de arma.
	# Alinhar este osso (e não arrastar a arma para a mão) mantém miras,
	# posição do cano, partículas e traços compatíveis com o sistema existente.
	if blade != null and blade.is_visible_in_tree():
		_pose_katana(blade, time)
		if _katana.is_swinging():
			if _blade_ribbon == null:
				_blade_ribbon = BladeMotionRibbon.new()
				_blade_ribbon.name = &"BladeMotionRibbon"
				add_child(_blade_ribbon)
			_blade_ribbon.sample(blade, time, _katana.is_dagger_active(), delta)
		else:
			_clear_blade_ribbon()
	else:
		_clear_blade_ribbon()
		var main_grip := _model.to_local(_right_grip.global_position) if _right_grip != null else Vector3(0.0, -0.09, 0.04)
		main_grip += _right_fit_offset
		_fit_to(_model, main_grip, _right_fit_rotation, clip, time)
		if punch < 0.0:
			_place_support_hand(clip, time)
			_fit_fingers_on_grip(clip, time)
		else:
			# O encaixe da mão direita fica com a arma; não prender o punho
			# esquerdo ao guarda-mão durante o golpe do clipe fp_melee.
			_pass_punch_back_to_grip(time)
		_update_vortex_draw_seat(clip, time, delta)
	_sync_r217_viewmodel(blade == null or not blade.is_visible_in_tree(), _weapon.is_swapping(), delta)


func _restore_vortex_draw_seat() -> void:
	if _vortex_draw_offsets.is_empty():
		return
	var undo := _vortex_draw_seat.affine_inverse()
	for i in _vortex_draw_nodes.size():
		var part := _vortex_draw_nodes[i]
		if not is_instance_valid(part):
			continue
		var applied := _vortex_draw_offsets[i]
		# The magazine animator may already have written a fresh absolute
		# transform. Core pulse only changes scale; preserve that scale.
		if part.position.is_equal_approx(applied.origin) and part.basis.orthonormalized().is_equal_approx(applied.basis.orthonormalized()):
			part.transform = undo * part.transform
	_vortex_draw_offsets.clear()


func _update_vortex_draw_seat(clip: StringName, phase: float, delta: float) -> void:
	if _vortex_draw_nodes.is_empty() or not is_instance_valid(_right_grip):
		return
	var target := 0.0
	if not _rig.is_aiming():
		match clip:
			IDLE, SPRINT:
				target = 1.0
			RELOAD:
				# Recover the visual fit only when the support hand returns
				# to the foregrip; do not shift the visible magazine in transit.
				target = 1.0 - smoothstep(0.0, 0.10, phase) + smoothstep(0.85, 0.99, phase)
	_vortex_draw_weight = lerpf(_vortex_draw_weight, target, 1.0 - exp(-26.0 * delta))
	var weight := _vortex_draw_weight
	if _rig.is_aiming() or clip == FIRE:
		weight = 0.0 # keep the drawn muzzle aligned with the sight and shot FX
	elif clip == RELOAD:
		weight = minf(target, weight)
	if weight < 0.001:
		return
	var pivot := _right_grip.position
	var rotation := Basis(Vector3.RIGHT, VORTEX_READY_SEAT * weight)
	_vortex_draw_seat = Transform3D(rotation, pivot - rotation * pivot)
	for part: Node3D in _vortex_draw_nodes:
		var pose := _vortex_draw_seat * part.transform if is_instance_valid(part) else Transform3D.IDENTITY
		_vortex_draw_offsets.append(pose)
		if is_instance_valid(part):
			part.transform = pose


## Physical ledge contact comes from the player, not from the weapon. Keep camera
## hands close enough to read even with a very wide fisheye or a head pitched away.
func _pose_mantle(phase: float, blade: Node3D) -> void:
	if not is_same(_mantle_weapon, _model) or not is_same(_mantle_blade, blade):
		_restore_mantle_layers()
		_mantle_weapon = _model
		_mantle_blade = blade
		_hide_mantle_geometry(_model)
		_hide_mantle_geometry(blade)
	if mini(_upper_l, mini(_lower_l, _hand_l)) < 0 or mini(_upper_r, mini(_lower_r, _hand_r)) < 0:
		return
	_run_anchor = 0.0
	_sample(IDLE, 0.0)
	transform = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.015, -0.022))
	var center := Vector3(0.0, -0.20, -0.47)
	var right := Vector3.RIGHT
	# The idle component intentionally has no contact. Do not project its inactive
	# zero position into a forced pose (e.g. a preview or a late frame).
	if is_instance_valid(_body) and _body.has_method(&"get_mantle_animation_progress") \
			and _body.has_method(&"get_mantle_visual_contact") and _body.has_method(&"get_mantle_visual_right") \
			and float(_body.call(&"get_mantle_animation_progress")) >= 0.0:
		center = to_local(_body.call(&"get_mantle_visual_contact") as Vector3)
		var tangent: Vector3 = _body.call(&"get_mantle_visual_right")
		right = (global_basis.inverse() * tangent).normalized()
		if right.length_squared() < 0.5:
			right = Vector3.RIGHT
	center = center.clamp(Vector3(-0.12, -0.28, -0.62), Vector3(0.12, 0.13, -0.40))
	# Stay readable when the head is up or the ledge is right against the lens.
	center.y = maxf(center.y, center.z * 0.47)
	# Approach, catch and push down. Near release the hands follow the edge
	# below the image before the firearm rises with its normal equip animation.
	var reach := smoothstep(0.0, 0.11, phase)
	var release := smoothstep(0.44, 0.78, phase)
	center += Vector3(0.0, -0.16 * (1.0 - reach) - 0.20 * release, 0.10 * (1.0 - reach))
	var forward := Vector3.FORWARD - right * Vector3.FORWARD.dot(right)
	if forward.length_squared() < 0.1:
		forward = Vector3.FORWARD
	var finger_dir := (forward.normalized() + Vector3.UP * 0.14).normalized()
	var across := (right - finger_dir * right.dot(finger_dir)).normalized()
	if across.length_squared() < 0.1:
		across = Vector3.RIGHT
	var wrist := Basis(across, finger_dir, across.cross(finger_dir)).orthonormalized()
	var rig_basis := _skeleton.global_basis.inverse() * global_basis
	var orientation := (rig_basis * wrist).orthonormalized()
	var left_goal := _skeleton.to_local(to_global(center - right * (0.14 + 0.035 * release)))
	var right_goal := _skeleton.to_local(to_global(center + right * (0.14 + 0.035 * release)))
	_solve_arm(_upper_l, _lower_l, _hand_l, left_goal, LEFT_PALM, orientation, 1.0, Vector3(-0.55, -1, 0))
	_solve_arm(_upper_r, _lower_r, _hand_r, right_goal, RIGHT_PALM, orientation, 1.0, Vector3(0.55, -1, 0))
	var hook := deg_to_rad(-9.0 - 29.0 * reach * (1.0 - release))
	for i in _mantle_digits.size():
		_skeleton.set_bone_pose_rotation(_mantle_digits[i], Quaternion(Vector3.RIGHT, hook * _mantle_digit_flex[i]))


func _hide_mantle_geometry(model: Node3D) -> void:
	if not is_instance_valid(model):
		return
	var meshes := model.find_children("*", "GeometryInstance3D", true, false)
	if model is GeometryInstance3D:
		meshes.append(model)
	for mesh: GeometryInstance3D in meshes:
		if not _mantle_hidden.has(mesh):
			_mantle_hidden[mesh] = mesh.layers
			mesh.layers = 0


func _restore_mantle_layers() -> void:
	for mesh: Variant in _mantle_hidden.keys():
		if is_instance_valid(mesh):
			mesh.layers = int(_mantle_hidden[mesh])
	_mantle_hidden.clear()
	_mantle_weapon = null
	_mantle_blade = null


func _sample(clip: StringName, phase: float) -> void:
	# O importador descarta canais constantes. Retirar a correção anterior antes
	# de amostrar impede que um canal ausente herde a IK do quadro anterior.
	for i in _uncorrected_support.size():
		_skeleton.set_bone_pose_rotation(_support_bones[i], _uncorrected_support[i])
	_uncorrected_support.clear()
	if _has_authored_left_shoulder and _upper_l >= 0:
		_skeleton.set_bone_pose_position(_upper_l, _left_shoulder_before_pose)
	if _has_authored_right_shoulder and _upper_r >= 0:
		_skeleton.set_bone_pose_position(_upper_r, _right_shoulder_before_pose)
	if _has_thumb_pose and _dominant_thumb >= 0:
		_skeleton.set_bone_pose_position(_dominant_thumb, _thumb_base_before_pose)
	if _has_support_index_pose:
		_skeleton.set_bone_pose_position(_support_index.x, _support_index_base_before_pose)
		_has_support_index_pose = false
	var name_to_play := clip if _animation.has_animation(clip) else IDLE
	var reload_weight := _reload_pose_blend(clip, phase)
	if _active_grip_profile != null:
		var authored: StringName = _active_grip_profile.clip_overrides.get(clip, name_to_play)
		if _animation.has_animation(authored):
			name_to_play = authored
		if clip == EQUIP:
			reload_weight = smoothstep(0.0, 0.16, phase) * (1.0 - smoothstep(0.72, 1.0, phase))
	var ready_poses: Array[Transform3D] = []
	if reload_weight < 1.0:
		_seek_pose(IDLE, _phase)
		for bone in _skeleton.get_bone_count():
			ready_poses.append(_skeleton.get_bone_pose(bone))
	_seek_pose(name_to_play, phase)
	if not ready_poses.is_empty():
		for bone in _skeleton.get_bone_count():
			var ready := ready_poses[bone]
			var reload := _skeleton.get_bone_pose(bone)
			var pose := ready.interpolate_with(reload, reload_weight)
			_skeleton.set_bone_pose(bone, pose)
	if _upper_l >= 0:
		_left_shoulder_before_pose = _skeleton.get_bone_pose_position(_upper_l)
		_has_authored_left_shoulder = true
	if _upper_r >= 0:
		_right_shoulder_before_pose = _skeleton.get_bone_pose_position(_upper_r)
		_has_authored_right_shoulder = true
	if _dominant_thumb >= 0:
		_thumb_base_before_pose = _skeleton.get_bone_pose_position(_dominant_thumb)
		_has_thumb_pose = true
	for bone: int in _support_bones:
		_uncorrected_support.append(_skeleton.get_bone_pose_rotation(bone))


func _seek_pose(name_to_play: StringName, phase: float) -> void:
	if _animation.current_animation != name_to_play:
		_animation.play(name_to_play)
		_animation.advance(0.0)
	var length := _animation.get_animation(name_to_play).length
	_animation.seek(clampf(phase, 0.0, 0.999) * length, true)


func _uses_continuous_reload() -> bool:
	# A Lúmen e a Vórtice mantêm as trajetórias de pinça próprias;
	# para as outras, a mesma transição suave vale em todas as escalas.
	return _weapon.definition.id != &"lumen" and _weapon.definition.id != VORTEX_ID


func _reload_pose_blend(clip: StringName, phase: float) -> float:
	if clip != RELOAD or not _uses_continuous_reload():
		return 1.0
	return smoothstep(0.0, SUPPORT_RELOAD_BLEND_IN, phase) * (1.0 - smoothstep(SUPPORT_RELOAD_BLEND_OUT, 1.0, phase))


func _fit_to(target: Node3D, grip: Vector3, fit: Basis, clip: StringName, phase: float) -> void:
	var camera_pivot := get_parent() as Node3D
	var target_transform := camera_pivot.global_transform.affine_inverse() * target.global_transform
	var grip_point := target_transform * grip
	grip_point.z = minf(grip_point.z, -MIN_VIEW_DISTANCE)
	var in_root := global_transform.affine_inverse() * _skeleton.global_transform
	var authored_grip := in_root * _skeleton.get_bone_global_pose(_weapon_bone)
	if not grip_point.is_finite() or not authored_grip.origin.is_finite():
		return
	var expected := Transform3D(target_transform.basis.orthonormalized() * fit, grip_point)
	var authored_frame := Transform3D(authored_grip.basis.orthonormalized(), authored_grip.origin)
	var free_rig := expected * authored_frame.inverse()
	# Rotacionar os dois braços junto com a arma na corrida expõe a tampa
	# da manga esquerda diante da câmera. Na corrida, fixe a raiz do rig:
	# o ombro fica no quadro da câmera e só punho/cotovelo seguem a pega.
	var hip := not _rig.is_aiming() and _has_authored_right_shoulder
	transform = free_rig
	# Apresente o braço a partir da lateral do corpo também ao andar/parado.
	# A mão continua resolvida pelo encaixe da arma; não mova o ponto de mira.
	var rest_anchor := 0.46 if hip and (clip == IDLE or clip == SPRINT or clip == FIRE) else 0.0
	if hip and clip == RELOAD and _uses_continuous_reload():
		rest_anchor = 0.46 * (1.0 - _reload_pose_blend(clip, phase))
	if hip and clip == EQUIP and _active_grip_profile != null:
		# Do not drop the shoulder anchor at the exact frame a swap starts.
		var split := WeaponController.SWAP_LOWER_SECONDS / (WeaponController.SWAP_LOWER_SECONDS + WeaponController.SWAP_RAISE_SECONDS)
		rest_anchor = 0.46 - 0.14 * ViewmodelFeedback.swap_weight(phase, split)
	var torso_weight := _run_anchor + (1.0 - _run_anchor) * rest_anchor
	if torso_weight > 0.002:
		var torso_offset := Vector3(0.018 * (1.0 - _run_anchor), -0.018, 0.018)
		transform = free_rig.interpolate_with(Transform3D(Basis.IDENTITY, torso_offset), torso_weight)
	# Do not rotate the whole person with a lifted weapon on reload.
	# The hand is still solved to its socket; the shoulders stay at the POV.
	if clip == RELOAD:
		var lock := smoothstep(0.035, 0.18, phase) * (1.0 - smoothstep(0.75, 0.98, phase))
		var torso_local := Transform3D(Basis.IDENTITY, Vector3(0.005, -0.036, 0.006))
		transform = transform.interpolate_with(torso_local, lock * 0.74)
	if mini(_upper_r, mini(_lower_r, _hand_r)) < 0 or not hip and _run_anchor < 0.002:
		return
	var authored_wrist := _skeleton.get_bone_global_pose(_hand_r)
	var authored_socket := _skeleton.get_bone_global_pose(_weapon_bone)
	var target_local := _skeleton.to_local(camera_pivot.to_global(grip_point))
	var target_basis := _skeleton.global_basis.orthonormalized().inverse() * target.global_basis.orthonormalized() * fit
	var aligned_wrist := (target_basis * authored_socket.basis.orthonormalized().inverse() * authored_wrist.basis).orthonormalized()
	var bend := Vector3(0.45, -1.0, 0.0) * _run_anchor
	if hip:
		# Na pose baixa, a arma gira no punho, não o braço todo no eixo
		# dela. Conserva a mão na pega e traz a manga de volta para baixo.
		var uncover := 1.0
		if clip == RELOAD:
			uncover -= 0.13 * smoothstep(0.08, 0.25, phase) * (1.0 - smoothstep(0.68, 0.93, phase))
		elif clip == EQUIP:
			if _active_grip_profile != null:
				var split := WeaponController.SWAP_LOWER_SECONDS / (WeaponController.SWAP_LOWER_SECONDS + WeaponController.SWAP_RAISE_SECONDS)
				uncover *= 1.0 - 0.30 * ViewmodelFeedback.swap_weight(phase, split)
			else:
				uncover *= smoothstep(0.38, 0.92, phase)
		bend += _lower_dominant_shoulder(camera_pivot, target_local, uncover)

	var hand_socket := authored_wrist.affine_inverse() * authored_socket.origin
	var palm_limit := 56.0
	if _weapon.definition.id == &"lumen":
		# Direct the elbow along the glove instead of hinging the wrist back.
		# The trigger hand remains attached to its original grab point.
		var shoulder := _skeleton.get_bone_global_pose(_upper_r).origin
		var elbow := _skeleton.get_bone_global_pose(_lower_r).origin
		var wrist := _skeleton.get_bone_global_pose(_hand_r).origin
		var aligned_elbow := target_local - aligned_wrist * hand_socket - aligned_wrist.y * elbow.distance_to(wrist)
		var native := (elbow - shoulder).normalized()
		bend = bend * 0.78 + ((aligned_elbow - shoulder).normalized() - native) * 1.45
		palm_limit = 39.0
	_solve_arm(_upper_r, _lower_r, _hand_r, target_local, hand_socket,
		aligned_wrist, 1.0, bend, deg_to_rad(palm_limit))


func _lower_dominant_shoulder(camera_pivot: Node3D, target: Vector3, weight: float) -> Vector3:
	var camera_space := _skeleton.global_basis.orthonormalized().inverse() * camera_pivot.global_basis.orthonormalized()
	var shoulder := _skeleton.get_bone_global_pose(_upper_r).origin
	var elbow := _skeleton.get_bone_global_pose(_lower_r).origin
	var wrist := _skeleton.get_bone_global_pose(_hand_r).origin
	var reach := shoulder.distance_to(elbow) + elbow.distance_to(wrist)
	var shift := camera_space * Vector3(0.019, -0.242 if _is_sidearm else -0.152, 0.113) * weight
	if _uses_continuous_reload():
		shift = _limit_shoulder_shift(shoulder - target, shift, reach - 0.026)
	else:
		for _i in 5:
			if (shoulder + shift).distance_to(target) <= reach - 0.026:
				break
			shift *= 0.60
	var parent_index := _skeleton.get_bone_parent(_upper_r)
	var parent_basis := _skeleton.get_bone_global_pose(parent_index).basis.orthonormalized() if parent_index >= 0 else Basis.IDENTITY
	_skeleton.set_bone_pose_position(_upper_r, _right_shoulder_before_pose + parent_basis.transposed() * shift)
	return camera_space * Vector3(0.22, -1.65 if _is_sidearm else -0.76, 0.21) * weight


func _pass_punch_back_to_grip(phase: float) -> void:
	if _left_grip == null or mini(_upper_l, mini(_lower_l, _hand_l)) < 0:
		return
	var handoff := 1.0 - smoothstep(0.0, 0.12, phase) + smoothstep(0.78, 1.0, phase)
	var wrist_basis := _skeleton.get_bone_global_pose(_hand_l).basis.orthonormalized()
	_solve_arm(_upper_l, _lower_l, _hand_l, _skeleton.to_local(_left_grip.global_position), LEFT_PALM, wrist_basis, handoff)


## Fitting the palm to each grip's radius and rear tang keeps the thumb out of
## the solid receiver. These are measurements of the FPS mesh, not aim offsets.
static func _dominant_contact_clearance(weapon_id: StringName) -> Vector3:
	match weapon_id:
		&"lumen":
			return Vector3(0.032, -0.012, -0.013)
		&"vesper":
			return Vector3(0.016, -0.012, -0.012)
		&"nemesis_vortex":
			return Vector3(0.021, -0.010, -0.005)
		&"caldera", &"meridian":
			return Vector3(0.017, -0.014, -0.006)
		&"zephyr_pulse":
			return Vector3(0.009, -0.017, -0.007)
		&"relay":
			return Vector3(0.015, -0.016, 0.007)
		&"quaternius_indice":
			return Vector3(0.033, -0.024, 0.019)
		_:
			return Vector3(0.013, -0.004, 0.002)


static func _dominant_grip_rotation(weapon_id: StringName) -> Basis:
	var degrees := Vector3.ZERO
	match weapon_id:
		&"lumen":
			degrees = Vector3(-4.0, 0.0, 15.0)
		&"nemesis_vortex":
			degrees = Vector3(14.0, -4.0, 0.0)
		&"vesper", &"caldera":
			degrees = Vector3(1.0, 0.0, 18.0)
		&"meridian":
			degrees.z = 19.0
		&"zephyr_pulse":
			degrees = Vector3(-16.0, 16.0, 17.0)
		&"relay":
			degrees = Vector3(0.0, -15.0, 20.0)
		&"quaternius_indice":
			degrees.z = 12.0
	return Basis(Vector3.BACK, deg_to_rad(degrees.z)) * Basis(Vector3.UP, deg_to_rad(degrees.y)) * Basis(Vector3.RIGHT, deg_to_rad(degrees.x))


static func _support_contact_clearance(weapon_id: StringName) -> Vector3:
	match weapon_id:
		&"challenger":
			# Assenta a palma sob o guarda-mão da carabina, mais perto
			# do corpo. A manga entra pela borda de baixo com o cotovelo dobrado.
			return Vector3(-0.019, -0.050, 0.076)
		&"point":
			# A mão que apoia a pistola curta pega junto aos nós da mão
			# direita, não procura um guarda-mão que este modelo não tem.
			return Vector3(-0.026, -0.016, 0.062)
		&"quaternius_vertice":
			return Vector3(-0.027, -0.038, 0.052)
		&"lumen":
			return Vector3(-0.030, 0.003, 0.009)
		&"vesper":
			return Vector3(-0.005, -0.011, 0.008)
		&"caldera":
			return Vector3(-0.009, -0.050, 0.058)
		&"relay":
			return Vector3(-0.010, -0.030, 0.059)
		&"zephyr_pulse":
			return Vector3(-0.010, -0.030, 0.067)
		&"meridian":
			return Vector3(0.002, -0.029, 0.109)
		&"nemesis_vortex":
			return Vector3(-0.019, -0.073, 0.137)
		_:
			return Vector3(-0.012, -0.019, 0.004)


static func _support_grip_angles(weapon_id: StringName) -> Vector3:
	match weapon_id:
		&"challenger":
			return Vector3(-9.0, -8.0, -4.0)
		&"quaternius_vertice":
			return Vector3(-12.0, -7.0, -4.0)
		&"nemesis_vortex":
			return Vector3(-11.0, 0.0, 0.0)
		&"meridian":
			return Vector3(-11.0, -8.0, -2.0)
		&"vesper":
			return Vector3(-10.0, -9.0, -6.0)
		&"caldera":
			return Vector3(-15.0, -14.0, -3.0)
		&"zephyr_pulse":
			return Vector3(-18.0, -5.0, 0.0)
		&"relay":
			return Vector3(-15.0, -6.0, -6.0)
		_:
			return Vector3.ZERO


func _fit_fingers_on_grip(clip: StringName, phase: float) -> void:
	var support_release := smoothstep(0.02, 0.14, phase) * (1.0 - smoothstep(0.72, 0.96, phase)) if clip == RELOAD else 0.0
	if clip == RELOAD and _active_grip_profile != null and _active_grip_profile.reload_motion != null:
		support_release = 1.0 - _active_grip_profile.reload_motion.support(phase, _weapon.definition.reload_insert_fraction)
	for i in _grip_clearance_bones.size():
		var bone := _grip_clearance_bones[i]
		var weight := 1.0 - support_release if _grip_clearance_is_left[i] else 1.0
		var local := _skeleton.get_bone_pose_rotation(bone)
		_skeleton.set_bone_pose_rotation(bone, (local * Quaternion(Vector3.RIGHT, _grip_clearance_radians[i] * weight)).normalized())
	for i in _weapon_finger_bones.size():
		var b := _weapon_finger_bones[i]
		var amount := 1.0 - support_release if _weapon_finger_is_left[i] else 1.0
		var degrees := _weapon_finger_angles[i] * amount
		var splay := Quaternion(Vector3.RIGHT, degrees.x) * Quaternion(Vector3.FORWARD, degrees.z)
		var finger := _skeleton.get_bone_pose_rotation(b.x)
		_skeleton.set_bone_pose_rotation(b.x, (finger * splay).normalized())
		var middle := _skeleton.get_bone_pose_rotation(b.y)
		var middle_weight := 0.72 if b.z >= 0 else 1.0
		_skeleton.set_bone_pose_rotation(b.y, (middle * Quaternion(Vector3.RIGHT, degrees.y * middle_weight)).normalized())
		if b.z >= 0:
			var tip := _skeleton.get_bone_pose_rotation(b.z)
			_skeleton.set_bone_pose_rotation(b.z, (tip * Quaternion(Vector3.RIGHT, degrees.y * 0.38)).normalized())

	for i in _fine_bones_left.size():
		_fold_once(_fine_bones_left[i], _fine_bends_left[i] * (1.0 - support_release))
	var exit_weight := _compact_magazine_escape(phase, _weapon.definition.reload_insert_fraction) if clip == RELOAD and _is_sidearm else 0.0
	for i in _cell_bones_left.size():
		# A mão não mantém a pinça fechada ao cruzar a borda do carregador.
		_fold_once(_cell_bones_left[i], _cell_bends_left[i] * _mag_contact_weight * (1.0 - exit_weight * 0.70))
	var lift_thumb := smoothstep(0.06, 0.17, phase) * (1.0 - smoothstep(0.26, 0.37, phase)) if clip == RELOAD else 0.0
	_set_dominant_thumb_clearance(support_release, lift_thumb)
	if _weapon.definition.id == CHALLENGER_ID:
		_set_challenger_index()
		if clip == RELOAD and (_active_grip_profile == null or _active_grip_profile.reload_motion == null):
			_set_challenger_magazine_pinch()
	if _lumen_wrap_weight > 0.01:
		_finish_lumen_wrap()


func _set_challenger_index() -> void:
	var xf := _skeleton.global_transform.affine_inverse() * _model.global_transform
	if mini(_dominant_index.x, mini(_dominant_index.y, _dominant_index.z)) >= 0:
		# Indicador direito permanece junto à janela do gatilho, sem
		# atravessar a carcaça e aparecer pelo lado do guarda-mão.
		_point_grip_joint(_dominant_index.x, xf * Vector3(0.038, -0.064, -0.047), 1.0, deg_to_rad(64.0))
		_point_grip_joint(_dominant_index.y, xf * Vector3(0.031, -0.083, -0.069), 1.0, deg_to_rad(75.0))
		_point_grip_joint(_dominant_index.z, xf * Vector3(0.027, -0.101, -0.050), 1.0, deg_to_rad(75.0))
	var fit := _support_grip_weight
	if fit <= 0.001 or mini(_support_index.x, mini(_support_index.y, _support_index.z)) < 0:
		return
	_support_index_base_before_pose = _skeleton.get_bone_pose_position(_support_index.x)
	_has_support_index_pose = true
	var palm_basis := _skeleton.get_bone_global_pose(_hand_l).basis.orthonormalized()
	var relief := palm_basis.transposed() * (xf.basis * Vector3(-0.007, -0.002, 0.0)) * fit
	_skeleton.set_bone_pose_position(_support_index.x, _support_index_base_before_pose + relief)
	# O indicador de apoio fecha junto à lateral inferior. Deixar a
	# última falange alta e à frente do polegar cria uma segunda ponta
	# solta na silhueta, mesmo com o osso fora da superfície da arma.
	_point_grip_joint(_support_index.x, xf * Vector3(-0.066, 0.034, -0.327), fit, deg_to_rad(94.0))
	_point_grip_joint(_support_index.y, xf * Vector3(-0.061, 0.051, -0.298), fit, deg_to_rad(100.0))
	_point_grip_joint(_support_index.z, xf * Vector3(-0.055, 0.043, -0.263), fit, deg_to_rad(105.0))


func _set_challenger_magazine_pinch() -> void:
	if _mag_contact_weight < 0.01 or _magazine == null or not _magazine_bounds.has_volume():
		return
	var xf := _skeleton.global_transform.affine_inverse() * _magazine.global_transform
	var box := _magazine_bounds
	var near_face := box.position.x - 0.013
	var front := box.position.z
	for i in _left_finger_chains.size():
		var chain := _left_finger_chains[i]
		var y := box.position.y + box.size.y * (0.73 - 0.125 * i)
		_point_grip_joint(chain.x, xf * Vector3(near_face, y, front - 0.014),
			_mag_contact_weight, deg_to_rad(53.0))
		_point_grip_joint(chain.y, xf * Vector3(near_face, y - 0.004, front + 0.012),
			_mag_contact_weight, deg_to_rad(59.0))
		_point_grip_joint(chain.z, xf * Vector3(near_face + 0.008, y - 0.006, front + 0.025),
			_mag_contact_weight, deg_to_rad(60.0))
	if _support_thumb.size() == 2:
		var pad := Vector3(near_face, box.position.y + box.size.y * 0.59, box.end.z - 0.010)
		_conform_support_thumb(_magazine.to_global(pad), _mag_contact_weight * 0.78)


func _fold_once(bone: int, radians: float) -> void:
	if absf(radians) < 0.0001:
		return
	var pose := _skeleton.get_bone_pose_rotation(bone)
	_skeleton.set_bone_pose_rotation(bone, (pose * Quaternion(Vector3.RIGHT, radians)).normalized())


func _set_dominant_thumb_clearance(reload_weight: float, lift: float) -> void:
	if not _has_thumb_pose or _model == null:
		return
	var offset := Vector3.ZERO
	match _weapon.definition.id:
		&"lumen":
			offset = Vector3(0.007, -0.008, -0.018).lerp(Vector3(0.007, -0.005, -0.019), reload_weight)
			offset += Vector3(0.006, 0.0, -0.008) * lift
		&"nemesis_vortex":
			offset = Vector3(0.008, 0.0, 0.003)
		CHALLENGER_ID:
			offset = Vector3(0.019, -0.003, 0.004)
	if offset.is_zero_approx():
		return
	var parent := _skeleton.get_bone_parent(_dominant_thumb)
	if parent < 0:
		return
	var in_skeleton := _skeleton.global_basis.orthonormalized().inverse() * (_model.global_basis.orthonormalized() * offset)
	var in_hand := _skeleton.get_bone_global_pose(parent).basis.orthonormalized().transposed() * in_skeleton
	_skeleton.set_bone_pose_position(_dominant_thumb, _thumb_base_before_pose + in_hand)
	if _weapon.definition.id == &"lumen":
		# Orient the saddle of the glove along the side of the frame;
		# the generic rifle animation turned it across the housing.
		var yaw_axis := _skeleton.global_basis.inverse() * _model.global_basis.y
		var pose := _skeleton.get_bone_global_pose(_dominant_thumb)
		var roll := Basis(yaw_axis.normalized(), deg_to_rad(-40.0))
		_set_support_rotation(_dominant_thumb, roll * pose.basis)
	elif _weapon.definition.id == CHALLENGER_ID and _dominant_thumb_tip >= 0:
		# O polegar não cruza a caixa. Apoia-se do mesmo lado da mão,
		# do recuo à recarga, enquanto a palma continua no cabo.
		var hinge := _skeleton.to_local(_model.to_global(Vector3(0.054, 0.049, 0.017)))
		var pad := _skeleton.to_local(_model.to_global(Vector3(0.047, 0.068, -0.029)))
		_point_grip_joint(_dominant_thumb, hinge, 1.0, deg_to_rad(105.0))
		_point_grip_joint(_dominant_thumb_tip, pad, 1.0, deg_to_rad(80.0))



func _place_support_hand(clip: StringName, phase: float) -> void:
	_mag_contact_weight = 0.0
	_r220_finger_open = 0.0
	_support_grip_weight = 0.0
	_lumen_wrap_weight = 0.0
	if _upper_l < 0 or _lower_l < 0 or _hand_l < 0 or _left_grip == null:
		return
	# No meio da troca, a mão deliberadamente sai do guarda-mão; o clipe
	# original faz a mão nova voltar no final. Isso evita pinçar no ar.
	var influence := smoothstep(0.48, 0.97, phase) if clip == EQUIP else 1.0
	if clip == EQUIP and _active_grip_profile != null:
		# Take the hand off the outgoing weapon before the slot changes.
		# The same rig comes back to the incoming local contact on the rise.
		var hinge := WeaponController.SWAP_LOWER_SECONDS / (WeaponController.SWAP_LOWER_SECONDS + WeaponController.SWAP_RAISE_SECONDS)
		influence = 1.0 - smoothstep(0.10, hinge - 0.04, phase) if phase < hinge else smoothstep(hinge + 0.04, 0.88, phase)
	if _weapon.definition.id == &"lumen" and _magazine != null and _magazine_bounds.has_volume():
		_place_lumen_wrap(clip, phase, influence)
		return
	var target := _left_grip.global_position + _model.global_basis * _left_fit_offset
	var compact_weight := 1.0 if _is_sidearm else 0.0
	var magazine_weight := 0.0
	var release := 0.0
	var choreography: FpsReloadChoreography
	if clip == RELOAD and _active_grip_profile != null and _magazine != null and _magazine_bounds.has_volume():
		choreography = _active_grip_profile.reload_motion
	if choreography != null:
		var at := _weapon.definition.reload_insert_fraction
		release = 1.0 - choreography.support(phase, at)
		magazine_weight = choreography.grip(phase, at)
		_mag_contact_weight = magazine_weight
		compact_weight *= 1.0 - release
		var point := _magazine_bounds.position + _active_grip_profile.magazine_palm_mark * _magazine_bounds.size
		var moving_contact := _magazine.to_global(point)
		# While the replacement is exchanged, keep tracking the continuous
		# virtual piece trajectory; only the mesh visibility is interrupted.
		target = target.lerp(moving_contact, choreography.palm_gate(phase, at))
		target += _model.global_basis * choreography.palm_clearance(phase, at)
		_r220_finger_open = choreography.finger_open(phase, at) * choreography.opening_degrees
	elif clip == RELOAD:
		var insert_at := _weapon.definition.reload_insert_fraction
		var span := WeaponModelAnimator.CHALLENGER_FP_INSERT_SPAN if _weapon.definition.id == CHALLENGER_ID \
			else WeaponModelAnimator.INSERT_SPAN
		var insert_from := maxf(insert_at - span, WeaponModelAnimator.EJECT_END)
		var first := smoothstep(0.02, 0.11, phase) * (1.0 - smoothstep(0.17, 0.31, phase))
		if _uses_continuous_reload():
			first = smoothstep(0.025, 0.16, phase) * (1.0 - smoothstep(0.18, 0.31, phase))
		var second := smoothstep(insert_from - 0.045, insert_from + 0.075, phase) * (1.0 - smoothstep(insert_at + 0.018, minf(0.98, insert_at + 0.25), phase))
		magazine_weight = maxf(first, second)
		_mag_contact_weight = magazine_weight
		release = smoothstep(0.08, 0.20, phase) * (1.0 - smoothstep(insert_at + 0.035, 0.96, phase))
		compact_weight *= 1.0 - maxf(release, magazine_weight)
		var authored_palm := _skeleton.to_global(_skeleton.get_bone_global_pose(_hand_l) * LEFT_PALM)
		if _uses_continuous_reload():
			# Corredor de passagem da luva pela esquerda, sem puxá-la
			# para trás do olho entre o carregador velho e o novo.
			var reach_down := smoothstep(0.23, 0.39, phase) * (1.0 - smoothstep(0.50, 0.66, phase))
			if _weapon.definition.id == CHALLENGER_ID:
				authored_palm = _model.to_global(Vector3(-0.105, -0.21 - 0.075 * reach_down, 0.12))
			elif _magazine_bounds.has_volume():
				var rest_point := _model.to_global(_magazine_rest_contact)
				var axis := _model.global_basis.orthonormalized()
				var shift := Vector3(-0.064, -0.082 - 0.035 * reach_down, -0.055)
				authored_palm = rest_point + axis * shift
		target = target.lerp(authored_palm, release)
		if _magazine != null:
			if _uses_continuous_reload():
				# O carregador é invisível e muda de ângulo entre largada e
				# inserção. Passe pelo gesto livre antes de voltar a segui-lo.
				var pickup := smoothstep(insert_from, insert_from + 0.07, phase)
				var let_go := 1.0 - smoothstep(WeaponModelAnimator.EJECT_END - 0.06,
					WeaponModelAnimator.EJECT_END, phase)
				magazine_weight = maxf(first * let_go, second * pickup)
				if _weapon.definition.id == CHALLENGER_ID:
					var anticipation := smoothstep(insert_from - 0.16, insert_from - 0.035, phase)
					var carry := smoothstep(insert_from, insert_from + 0.050, phase)
					var settle := 1.0 - smoothstep(insert_at + 0.025, insert_at + 0.16, phase)
					var bring := anticipation * settle
					# A mão assume a pinça enquanto ainda está chegando à
					# borda. Quando o carregador aparece, já entra com ela.
					var precontact := _model.to_global(_magazine_rest_contact) + _model.global_basis * Vector3(0, -0.315, 0)
					target = target.lerp(precontact, bring * (1.0 - carry))
					magazine_weight = maxf(first * let_go, carry * settle)
					_mag_contact_weight = maxf(magazine_weight, bring * 0.82)
				else:
					_mag_contact_weight = magazine_weight
			var palm_contact := _magazine_contact
			var track_palm := _active_grip_profile != null and _active_grip_profile.track_magazine_palm \
				and _magazine_bounds.has_volume()
			if track_palm:
				# Catch the piece before it accelerates down. Keep the
				# palm on it until it is visibly gone; approach the
				# replacement while it is still outside the socket.
				var end_of_eject := WeaponModelAnimator.EJECT_END
				var grip_old := smoothstep(0.035, 0.141, phase) \
					* (1.0 - smoothstep(end_of_eject, end_of_eject + 0.048, phase))
				var grip_new := smoothstep(insert_from - 0.075, insert_from - 0.004, phase) \
					* (1.0 - smoothstep(insert_at + 0.036, insert_at + 0.17, phase))
				magazine_weight = maxf(grip_old, grip_new)
				_mag_contact_weight = magazine_weight
				palm_contact = _magazine_bounds.position + _active_grip_profile.magazine_palm_mark * _magazine_bounds.size
			target = target.lerp(_magazine.to_global(palm_contact), magazine_weight)
			if _is_sidearm:
				# The side escape belongs to the free motion, not to the
				# moments when the palm is already carrying the piece.
				var clearance := (1.0 - magazine_weight) if track_palm else 1.0
				target -= _magazine.global_basis.x * _compact_magazine_escape(phase, insert_at) * 0.018 * clearance
	if influence <= 0.0:
		return
	if not _rig.is_aiming() and _has_authored_left_shoulder:
		_tuck_support_elbow(clip, phase, target)
	var wrist_basis := _skeleton.get_bone_global_pose(_hand_l).basis.orthonormalized()
	var gun_basis := _skeleton.global_basis.orthonormalized().inverse() * _model.global_basis.orthonormalized()
	if not _left_fit_angles.is_zero_approx():
		var wash := maxf(release, magazine_weight) if FOREGRIP_THUMB_LANDINGS.has(_weapon.definition.id) else magazine_weight
		var strength := influence * (1.0 - wash)
		var roll := Basis(gun_basis.z.normalized(), deg_to_rad(_left_fit_angles.z * strength))
		var yaw := Basis(gun_basis.y.normalized(), deg_to_rad(_left_fit_angles.y * strength))
		var pitch := Basis(gun_basis.x.normalized(), deg_to_rad(_left_fit_angles.x * strength))
		wrist_basis = roll * yaw * pitch * wrist_basis
	if compact_weight > 0.0:
		# Palma contra a lateral da mão principal em vez da pose sob o fuzil.
		var brace_target := _skeleton.to_local(target)
		var elbow := _skeleton.get_bone_global_pose(_lower_l).origin
		var fingers := (brace_target - elbow).normalized().lerp(gun_basis * Vector3.FORWARD, 0.38).normalized()
		var back := gun_basis * Vector3(-1.0, -0.12, 0.0)
		if _weapon.definition.id == &"lumen":
			fingers = (gun_basis * Vector3(0.18, 0.01, -0.98)).normalized()
			back = gun_basis * Vector3(-0.85, -0.45, 0)
		elif _weapon.definition.id == &"point":
			fingers = (gun_basis * Vector3(0.38, 0.05, 0.92)).normalized()
			back = gun_basis * Vector3(-0.88, -0.44, 0.05)
		back = (back - fingers * back.dot(fingers)).normalized()
		if not back.is_zero_approx() and not fingers.is_zero_approx():
			var support := Basis(fingers.cross(back), fingers, back).orthonormalized()
			var support_alignment := 0.97 if _weapon.definition.id == &"lumen" else 0.86
			wrist_basis = wrist_basis.slerp(support, support_alignment * compact_weight * influence)
		# Dobra adicional nos eixos locais da luva, para o polegar não
		# apontar para cima pela pose original de suporte do fuzil.
		for bone: int in _support_thumb:
			var pose := _skeleton.get_bone_pose_rotation(bone)
			var curl := Quaternion(Vector3.RIGHT, deg_to_rad(-21.0 * compact_weight * influence))
			_skeleton.set_bone_pose_rotation(bone, (pose * curl).normalized())
	if choreography != null:
		var steer := deg_to_rad(choreography.wrist_steer_degrees) * choreography.finger_open(phase, _weapon.definition.reload_insert_fraction)
		wrist_basis = Basis(gun_basis.z, steer) * wrist_basis
	var handoff := maxf(magazine_weight, _mag_contact_weight) if _weapon.definition.id == CHALLENGER_ID else magazine_weight
	if handoff > 0.0 and _magazine != null:
		var cell_axes := _magazine.global_basis.orthonormalized()
		if _weapon.definition.id == CHALLENGER_ID and clip == RELOAD and choreography == null:
			var straight := _model.global_basis.orthonormalized()
			cell_axes = straight.slerp(cell_axes, magazine_weight)
		var cell_basis := _skeleton.global_basis.orthonormalized().inverse() * cell_axes
		var fingers := (cell_basis.y * 0.62 - cell_basis.z * 0.79).normalized()
		var back := -cell_basis.x * 0.88 - cell_basis.y * 0.24
		if choreography != null:
			fingers = (cell_basis * choreography.fingers).normalized()
			back = cell_basis * choreography.dorsal
		if _weapon.definition.id == &"lumen":
			# Dedos contornam a borda, em vez de pinçar o cartucho pela ponta.
			fingers = (cell_basis.y * 0.63 - cell_basis.z * 0.73 + cell_basis.x * 0.26).normalized()
			back = -cell_basis.x * 0.90 - cell_basis.y * 0.30 + cell_basis.z * 0.12
		back = (back - fingers * back.dot(fingers)).normalized()
		var grasp := Basis(fingers.cross(back), fingers, back).orthonormalized()
		var magazine_alignment := 0.88 if _weapon.definition.id == &"lumen" else 0.78
		if choreography != null:
			magazine_alignment = choreography.palm_alignment
		wrist_basis = wrist_basis.slerp(grasp, handoff * magazine_alignment)
	var is_vortex := _weapon.definition.id == VORTEX_ID
	var has_landing := FOREGRIP_THUMB_LANDINGS.has(_weapon.definition.id)
	var hold := influence * (1.0 - maxf(release, magazine_weight))
	_support_grip_weight = hold
	var calibrated_wrap := has_landing and _weapon.definition.id != CHALLENGER_ID
	var flex_limit := 24.0 if is_vortex else lerpf(49.0, 43.0, hold) if calibrated_wrap else 49.0
	if choreography != null:
		flex_limit = lerpf(flex_limit, choreography.wrist_flex_degrees, magazine_weight)
	var twist_limit := deg_to_rad(26.0) if is_vortex else lerpf(PI, deg_to_rad(32.0), hold) if calibrated_wrap else PI
	var elbow_bias := Vector3(-0.38, -1.00, 0.09) * (1.0 - 0.38 * _reload_pose_blend(clip, phase) if clip == RELOAD else 1.0) \
		+ Vector3(-0.48, -1.0, 0.0) * _run_anchor
	if _weapon.definition.id == CHALLENGER_ID and not _rig.is_aiming() and clip != EQUIP:
		# Orienta o antebraço de apoio em profundidade, rumo ao jogador,
		# em vez de desenhar toda a manga no plano da tela. O alvo da
		# palma, os comprimentos e o movimento da arma ficam iguais.
		var eye := (get_parent() as Node3D).global_basis.orthonormalized()
		var view_space := _skeleton.global_basis.orthonormalized().inverse() * eye
		var relaxed := 1.0 - _reload_pose_blend(clip, phase) if clip == RELOAD else 1.0
		elbow_bias += view_space * Vector3(0.09, -0.28, 0.43) * (1.0 - _run_anchor * 0.80) * relaxed
	if choreography != null:
		elbow_bias += choreography.elbow_guide * maxf(release, magazine_weight)
	_solve_arm(_upper_l, _lower_l, _hand_l, _skeleton.to_local(target), LEFT_PALM, wrist_basis,
		influence, elbow_bias, deg_to_rad(flex_limit), twist_limit)
	if has_landing and hold > 0.01 and _support_thumb.size() == 2:
		var thumb_landing: Vector3 = FOREGRIP_THUMB_LANDINGS[_weapon.definition.id]
		_conform_support_thumb(_model.to_global(thumb_landing), hold * 0.92)
	var narrow_fit := NARROW_THUMB_LANDINGS.has(_weapon.definition.id)
	if narrow_fit and hold > 0.01 and _support_thumb.size() == 2:
		var thumb_landing: Vector3 = NARROW_THUMB_LANDINGS[_weapon.definition.id]
		_conform_support_thumb(_model.to_global(thumb_landing), hold * 0.95)
	if _is_sidearm and _support_thumb.size() == 2:
		if magazine_weight > 0.08 and _magazine != null and _magazine_bounds.has_volume():
			var face := Vector3(_magazine_bounds.position.x - 0.006,
				_magazine_bounds.position.y + _magazine_bounds.size.y * 0.44, _magazine_bounds.end.z - 0.004)
			_conform_support_thumb(_magazine.to_global(face), magazine_weight * 0.88)
		elif compact_weight > 0.0 and not narrow_fit:
			var face := _left_grip.position + Vector3(0.005, -0.018, -0.046)
			_conform_support_thumb(_model.to_global(face), 0.59 * compact_weight * influence)


## Lúmen: a mão de apoio se ancora ao volume animado do carregador.
## A pose não puxa a mão até um marcador vazio ao lado da arma.
func _place_lumen_wrap(clip: StringName, phase: float, influence: float) -> void:
	if influence < 0.01:
		return
	var attached := 1.0
	if clip == RELOAD:
		var at := _weapon.definition.reload_insert_fraction
		var join := maxf(at - WeaponModelAnimator.INSERT_SPAN, WeaponModelAnimator.EJECT_END)
		attached = maxf(1.0 - smoothstep(0.21, WeaponModelAnimator.EJECT_END, phase),
			smoothstep(join, join + 0.08, phase))
	_lumen_wrap_weight = influence * attached
	_mag_contact_weight = _lumen_wrap_weight if clip == RELOAD else 0.0
	var reference := _magazine.global_basis.orthonormalized()
	var model_axes := _model.global_basis.orthonormalized()
	var space := _skeleton.global_basis.orthonormalized().inverse() * model_axes.slerp(reference, attached)
	# Ossos da mão: y para os dedos, x do mínimo para o indicador, z pelo dorso.
	# Dedos saem do lado esquerdo para a quina da frente; o polegar fica na lateral.
	var finger_axis := Vector3(-0.19, 0.0, -0.9818).normalized()
	var wrist_basis := space * Basis(Vector3.UP, finger_axis, Vector3.UP.cross(finger_axis))
	var target_world := _magazine.to_global(_magazine_contact)
	if clip == RELOAD:
		var free := _model.to_global(_magazine_rest_contact) + model_axes * Vector3(-0.062, -0.133, -0.052)
		target_world = free.lerp(target_world, attached)
	if not _rig.is_aiming() and _has_authored_left_shoulder:
		_tuck_support_elbow(clip, phase, target_world)
	var authored := _skeleton.get_bone_global_pose(_hand_l).basis.orthonormalized()
	wrist_basis = authored.slerp(wrist_basis, influence * lerpf(0.70, 1.0, attached))
	var target := _skeleton.to_local(target_world)
	var shoulder := _skeleton.get_bone_global_pose(_upper_l).origin
	var elbow := _skeleton.get_bone_global_pose(_lower_l).origin
	var authored_wrist := _skeleton.get_bone_global_pose(_hand_l).origin
	var lower_len := elbow.distance_to(authored_wrist)
	var arm_axis := (target - wrist_basis * LEFT_PALM - wrist_basis.y * lower_len - shoulder).normalized()
	var original_axis := (elbow - shoulder).normalized()
	var bias := (arm_axis - original_axis) * influence * 1.85
	_solve_arm(_upper_l, _lower_l, _hand_l, target, LEFT_PALM, wrist_basis,
		influence, bias, deg_to_rad(lerpf(43.0, 34.0, attached)))


func _finish_lumen_wrap() -> void:
	var mag := _magazine_bounds
	var xf := _skeleton.global_transform.affine_inverse() * _magazine.global_transform
	var inv := xf.affine_inverse()
	var weight := _lumen_wrap_weight
	var left := mag.position.x
	var front := mag.position.z
	# Cada fileira mantém a própria altura. O percurso parte pela face lateral,
	# contorna a borda dianteira, depois fecha para dentro sem dobrar para trás.
	for i in _left_finger_chains.size():
		var chain := _left_finger_chains[i]
		var base := inv * _skeleton.get_bone_global_pose(chain.x).origin
		var y := base.y
		_point_grip_joint(chain.x, xf * Vector3(left - 0.014, y, front + 0.003 + 0.006 * i), weight, deg_to_rad(92.0))
		_point_grip_joint(chain.y, xf * Vector3(left - 0.008, y - 0.002, front - 0.024 + 0.003 * i), weight, deg_to_rad(80.0))
		_point_grip_joint(chain.z, xf * Vector3(left + 0.027 - i * 0.003, y - 0.003, front - 0.021 + 0.002 * i), weight, deg_to_rad(80.0))

	if _support_thumb.size() != 2:
		return
	var hinge_hint := (-xf.basis.x * 0.42 + xf.basis.z * 0.91).normalized()
	_fit_lumen_thumb(xf * _lumen_thumb_pad, hinge_hint, weight)


func _point_grip_joint(bone: int, target: Vector3, weight: float, max_bend: float) -> void:
	var joint := _skeleton.get_bone_global_pose(bone)
	var delta := target - joint.origin
	if delta.length_squared() < 0.000001:
		return
	var bend := _shortest_rotation(joint.basis.y, delta)
	var angle := bend.get_angle()
	var blend := weight * clampf(max_bend / maxf(angle, 0.001), 0.0, 1.0)
	_set_support_rotation(bone, Basis(Quaternion.IDENTITY.slerp(bend, blend)) * joint.basis)


func _fit_lumen_thumb(contact: Vector3, hinge_hint: Vector3, weight: float) -> void:
	var root := _support_thumb[0]
	var middle := _support_thumb[1]
	var a := _skeleton.get_bone_global_pose(root).origin
	var b := _skeleton.get_bone_global_pose(middle).origin
	var near := a.distance_to(b)
	var far := 0.030
	var axis := (contact - a).normalized()
	if near < 0.005 or axis.is_zero_approx():
		return
	var reach := clampf(a.distance_to(contact), absf(near - far) + 0.002, near + far - 0.003)
	var along := (near * near - far * far + reach * reach) / (2.0 * reach)
	var side := (hinge_hint - axis * hinge_hint.dot(axis)).normalized()
	var hinge := a + axis * along + side * sqrt(maxf(near * near - along * along, 0.0))
	_point_grip_joint(root, hinge, weight, deg_to_rad(110.0))
	_point_grip_joint(middle, contact, weight, deg_to_rad(85.0))


static func _compact_magazine_escape(phase: float, insert_at: float) -> float:
	var draw_clear := smoothstep(0.032, 0.087, phase) * (1.0 - smoothstep(0.17, 0.32, phase))
	var insert_clear := smoothstep(insert_at - 0.040, insert_at + 0.015, phase) \
		* (1.0 - smoothstep(insert_at + 0.040, insert_at + 0.160, phase))
	return maxf(draw_clear, insert_clear)


## Polegar aproxima-se da borda visível de apoio, sem arrastar o resto
## da mão nem mudar os comprimentos das duas falanges. Apenas apresentação.
func _conform_support_thumb(world_contact: Vector3, weight: float) -> void:
	var target := _skeleton.to_local(world_contact)
	for part in 2:
		var bone := _support_thumb[part]
		var pose := _skeleton.get_bone_global_pose(bone)
		var desired := (target - pose.origin).normalized()
		if desired.is_zero_approx():
			continue
		var toward := _shortest_rotation(pose.basis.y, desired)
		var max_bend := deg_to_rad(34.0 if part == 0 else 24.0)
		var delta := clampf(max_bend / maxf(toward.get_angle(), 0.001), 0.0, 1.0) * weight
		_set_support_rotation(bone, Basis(Quaternion.IDENTITY.slerp(toward, delta)) * pose.basis)


## Hip pose: keep the hand at the weapon, lower the shoulder and hide the root
## of the sleeve below the view. The cuff remains in reach and recarga reveals it.
func _tuck_support_elbow(clip: StringName, phase: float, target_world: Vector3) -> void:
	var tuck := 1.0
	if clip == RELOAD:
		var uncover := 0.16 if _weapon.definition.id == &"nemesis_vortex" else 0.36
		tuck = 1.0 - uncover * smoothstep(0.0, 0.19, phase) * (1.0 - smoothstep(0.74, 1.0, phase))
	elif clip == EQUIP:
		tuck = smoothstep(0.45, 0.91, phase)
	if tuck < 0.01:
		return
	var parent_index := _skeleton.get_bone_parent(_upper_l)
	var parent_basis := _skeleton.get_bone_global_pose(parent_index).basis.orthonormalized() if parent_index >= 0 else Basis.IDENTITY
	var camera_basis := (get_parent() as Node3D).global_basis.orthonormalized()
	var slot := Vector3(-0.024, -0.15 if _is_sidearm else -0.24, 0.115) * tuck
	if clip == RELOAD:
		var reload_mix := _reload_pose_blend(clip, phase)
		slot.x += 0.026 * tuck * reload_mix
		slot.y -= 0.03 * tuck * reload_mix
	var skeleton_delta := _skeleton.global_basis.inverse() * (camera_basis * slot)
	var shoulder := _skeleton.get_bone_global_pose(_upper_l).origin
	var elbow := _skeleton.get_bone_global_pose(_lower_l).origin
	var wrist := _skeleton.get_bone_global_pose(_hand_l).origin
	var reach := shoulder.distance_to(elbow) + elbow.distance_to(wrist)
	var target := _skeleton.to_local(target_world)
	if _uses_continuous_reload():
		skeleton_delta = _limit_shoulder_shift(shoulder - target, skeleton_delta, reach - 0.028)
	else:
		for _i in 4:
			if (shoulder + skeleton_delta).distance_to(target) <= reach - 0.028:
				break
			skeleton_delta *= 0.60
	_skeleton.set_bone_pose_position(_upper_l, _left_shoulder_before_pose + parent_basis.transposed() * skeleton_delta)


## Encurta a correção de ombro pelo limite geométrico de alcance. Não
## troca de tamanho em degraus quando a mão cruza o limite entre dois quadros.
static func _limit_shoulder_shift(from_target: Vector3, shift: Vector3, reach: float) -> Vector3:
	if (from_target + shift).length_squared() <= reach * reach:
		return shift
	var along := shift.length()
	if along < 0.0001:
		return shift
	var direction := shift / along
	var slope := from_target.dot(direction)
	var discriminant := slope * slope + reach * reach - from_target.length_squared()
	var allowed := maxf(0.0, -slope + sqrt(maxf(discriminant, 0.0)))
	return direction * minf(allowed, along)


func _clear_blade_ribbon() -> void:
	if _blade_ribbon != null:
		_blade_ribbon.clear_trail()


func _pose_katana(blade: Node3D, phase: float) -> void:
	# Raiz no referencial da câmera, não na rotação da lâmina. Ombros e
	# antebraços mantêm a trajetória do clipe mesmo quando o corte gira.
	transform = Transform3D.IDENTITY
	if _katana.is_dagger_active():
		# The FPS-only shoulder follows the lunge. IK still locks the palm
		# to the blade with the original upper/forearm lengths.
		position.z = -0.13 * _katana.get_dagger_extension()
	if _hand_r < 0 or _upper_r < 0 or _lower_r < 0:
		return
	var hand := _skeleton.get_bone_global_pose(_hand_r)
	var handle := (_skeleton.global_basis.orthonormalized().inverse() * blade.global_basis.orthonormalized()) * Vector3.FORWARD
	var across := handle.normalized()
	var fingers := hand.basis.y - across * hand.basis.y.dot(across)
	if fingers.length_squared() < 0.01:
		fingers = hand.basis.z.cross(across)
	fingers = fingers.normalized()
	var grip_basis := Basis(across, fingers, across.cross(fingers)).orthonormalized()
	var wrist_basis := hand.basis.orthonormalized().slerp(grip_basis, 0.82)
	_solve_arm(_upper_r, _lower_r, _hand_r, _skeleton.to_local(blade.global_position), RIGHT_PALM, wrist_basis, 1.0)
	hand = _skeleton.get_bone_global_pose(_hand_r)
	blade.global_position = _skeleton.to_global(hand * RIGHT_PALM)
	var wrap_strength := 1.06 if _katana.is_dagger_active() else 1.0
	for i in _blade_curl_bones.size():
		_fold_once(_blade_curl_bones[i], _blade_curl_radians[i] * wrap_strength)
	if _hand_l >= 0 and _upper_l >= 0 and _lower_l >= 0:
		var guard := _skeleton.get_bone_global_pose(_hand_l).basis.orthonormalized()
		var lift := sin(PI * phase)
		var ready := Vector3(-0.29, -0.52 + 0.14 * lift, -0.38)
		if _katana.is_dagger_active():
			ready = Vector3(-0.32, -0.44 + 0.07 * lift, -0.36 - 0.04 * lift)
		_solve_arm(_upper_l, _lower_l, _hand_l, _skeleton.to_local(to_global(ready)), LEFT_PALM, guard, 0.9)


## IK de 2 ossos, preservando comprimentos e o plano do cotovelo do clipe.
func _solve_arm(upper: int, lower: int, hand: int, palm_target: Vector3, palm_offset: Vector3,
		wrist_basis: Basis, weight: float, elbow_bias := Vector3.ZERO, max_wrist_flex: float = PI, max_wrist_twist: float = PI) -> void:
	var shoulder := _skeleton.get_bone_global_pose(upper)
	var elbow := _skeleton.get_bone_global_pose(lower)
	var wrist := _skeleton.get_bone_global_pose(hand)
	var upper_len := shoulder.origin.distance_to(elbow.origin)
	var lower_len := elbow.origin.distance_to(wrist.origin)
	if minf(upper_len, lower_len) < 0.01:
		return
	var desired_elbow := elbow.origin
	var desired_wrist := wrist.origin
	var orientation := wrist_basis.orthonormalized()
	var bend := (elbow.origin - shoulder.origin).normalized() + elbow_bias
	# Recompute the elbow after limiting the wrist instead of sliding the hand
	# off the weapon. One pass is enough for deliberately authored melee poses.
	var passes := 3 if max_wrist_flex < PI else 1
	for step in passes:
		var wrist_target := wrist.origin.lerp(palm_target - orientation * palm_offset, weight)
		var along := wrist_target - shoulder.origin
		var axis := along.normalized()
		if axis.is_zero_approx():
			return
		var distance := clampf(along.length(), absf(upper_len - lower_len) + 0.004, upper_len + lower_len - 0.004)
		var outward := (bend - axis * bend.dot(axis)).normalized()
		if outward.is_zero_approx():
			outward = axis.cross(Vector3.UP).normalized()
		if outward.is_zero_approx():
			return
		var projected := (upper_len * upper_len - lower_len * lower_len + distance * distance) / (2.0 * distance)
		var height := sqrt(maxf(upper_len * upper_len - projected * projected, 0.0))
		desired_elbow = shoulder.origin + axis * projected + outward * height
		desired_wrist = shoulder.origin + axis * distance
		if step < passes - 1:
			orientation = _limit_wrist_flex(orientation, desired_wrist - desired_elbow, max_wrist_flex)
	var upper_turn := _shortest_rotation(elbow.origin - shoulder.origin, desired_elbow - shoulder.origin)
	_set_support_rotation(upper, Basis(upper_turn) * shoulder.basis)
	elbow = _skeleton.get_bone_global_pose(lower)
	wrist = _skeleton.get_bone_global_pose(hand)
	var lower_turn := _shortest_rotation(wrist.origin - elbow.origin, desired_wrist - elbow.origin)
	var lower_basis := (Basis(lower_turn) * elbow.basis).orthonormalized()
	if max_wrist_twist < PI:
		# Compare the seam direction after removing wrist flexion. Move excess
		# twist into forearm pronation so the cuff and wrist don't form two bends.
		# This rolls a bone on its own axis: palm contact and arm lengths stay put.
		var axis := lower_basis.y
		var straight_hand := Basis(_shortest_rotation(orientation.y, axis)) * orientation
		var twist := lower_basis.z.signed_angle_to(straight_hand.z, axis)
		# Fade the residual to zero near ±PI so its sign wrap cannot
		# introduce an axial snap as the hand rolls over the magazine.
		var wrapped := smoothstep(PI - max_wrist_twist * 1.6, PI, absf(twist))
		var residual := clampf(twist, -max_wrist_twist, max_wrist_twist) * (1.0 - wrapped)
		lower_basis = Basis(axis, twist - residual) * lower_basis
	_set_support_rotation(lower, lower_basis)
	_set_support_rotation(hand, orientation)


static func _limit_wrist_flex(orientation: Basis, forearm: Vector3, limit: float) -> Basis:
	if forearm.is_zero_approx():
		return orientation
	var axis := forearm.normalized()
	var hand_axis := orientation.y.normalized()
	var angle := hand_axis.angle_to(axis)
	if angle <= limit:
		return orientation
	var turn := _shortest_rotation(hand_axis, axis)
	var weight := clampf((angle - limit) / angle, 0.0, 1.0)
	return (Basis(Quaternion.IDENTITY.slerp(turn, weight)) * orientation).orthonormalized()


## Só altera rotação local: escala e comprimentos da malha vêm do clipe.
func _set_support_rotation(bone: int, skeleton_basis: Basis) -> void:
	var parent := _skeleton.get_bone_parent(bone)
	var parent_basis := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	var local := (parent_basis.transposed() * skeleton_basis).orthonormalized().get_rotation_quaternion()
	if local.is_finite():
		_skeleton.set_bone_pose_rotation(bone, local.normalized())


## Evita eixo quase nulo quando os dois vetores apontam em sentidos opostos.
static func _shortest_rotation(from: Vector3, to: Vector3) -> Quaternion:
	if not from.is_finite() or not to.is_finite() or from.is_zero_approx() or to.is_zero_approx():
		return Quaternion.IDENTITY
	var a := from.normalized()
	var b := to.normalized()
	var dot := clampf(a.dot(b), -1.0, 1.0)
	if dot > 0.99999:
		return Quaternion.IDENTITY
	if dot < -0.99999:
		var reference := Vector3.UP if absf(a.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		return Quaternion(a.cross(reference).normalized(), PI)
	return Quaternion(a, b)


