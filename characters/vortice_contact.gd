extends RefCounted
## Visual rig for the fictional NOVA asset. Does not change weapon gameplay.
const FPS_PALM := Vector3(0.0, .055, -.037)
const TPS_PALM := Vector3(0.0, -.026, -.081)
const RELEASE := .035
const LAND := .18
const CLOSED := .222
const OLD_CONTACT := .25
const OLD_OUT := .385
const SEAT_HOLD := .057
const OPEN_SPAN := .06
const RETURN_DONE := .976

static func magazine_pose(p: float, seat: float) -> Vector3:
	# The articulated hand takes the cell before removal. The cell stays visible
	# while being aligned and seated again.
	var start := maxf(seat - .205, OLD_OUT+.04)
	if p <= 0.0 or p >= 1.0:
		return Vector3(0, 0, 1)
	if p <= OLD_CONTACT:
		return Vector3(0, 0, 1)
	if p < OLD_OUT:
		var ease := smoothstep(OLD_CONTACT,OLD_OUT,p)
		return Vector3(.087 * ease, 7.5 * ease, 1.)
	if p < start:
		return Vector3(.087, lerpf(7.5,0.,smoothstep(OLD_OUT,start,p)), 1.)
	if p <= seat:
		var ease := smoothstep(start,seat,p)
		return Vector3(lerpf(.087,0.,ease),0.,1.)
	# The cell is fully seated before opening. No bounce through the socket.
	if p < seat+SEAT_HOLD:
		return Vector3(0.,0.,1.)
	return Vector3(0.,0.,1.)

static func phase_name(p: float, seat: float) -> String:
	if p < RELEASE or p >= RETURN_DONE:
		return "apoio"
	if p < LAND:
		return "alcançando a célula"
	if p < OLD_CONTACT:
		return "fechando na célula"
	if p < OLD_OUT:
		return "retirada"
	if p < maxf(seat-.205,OLD_OUT+.04):
		return "alinhamento"
	if p < seat:
		return "inserção"
	if p <= seat+SEAT_HOLD:
		return "célula assentada"
	if p <= seat+SEAT_HOLD+OPEN_SPAN:
		return "soltando a célula"
	return "retorno"

static func contact_frame(gun_world: Transform3D, support: Transform3D, cell_hold: Transform3D, mag_rest: Transform3D, p: float, seat: float) -> Transform3D:
	# Cup the outside bevel so the back of the glove faces the camera.
	var fingers := Vector3(.48, .77, -.41).normalized()
	var outward := Vector3(-.87, .28, .43)
	var tangent := fingers.cross(outward).normalized()
	var support_basis := Basis(tangent, fingers, tangent.cross(fingers))
	var v := magazine_pose(p,seat)
	var cell := mag_rest * Transform3D(Basis(Vector3.RIGHT,deg_to_rad(v.y)),Vector3(0.,-v.x,0.))
	var cell_finger := Vector3(0.,.13,-.992).normalized()
	var outside := Vector3.LEFT
	var cell_basis := cell.basis * Basis(cell_finger.cross(outside),cell_finger,outside).orthonormalized()
	var release := smoothstep(RELEASE,LAND,p)
	var back := smoothstep(seat+SEAT_HOLD+OPEN_SPAN,RETURN_DONE-.026,p)
	var weight := release*(1.-back) if p >= 0. else 0.
	var local_target := support.origin.lerp(cell*cell_hold.origin,weight)
	# Arc to the outside of the shell, not through it.
	local_target.x -= (.050*sin(PI*release) + .055*sin(PI*back)) if p >= 0. else 0.
	local_target.y -= .045*(sin(PI*release) + sin(PI*back)) if p >= 0. else 0.
	return gun_world * Transform3D(support_basis.slerp(cell_basis,weight),local_target)

static func solve_left(sk: Skeleton3D, fps: bool, frame: Transform3D, influence: float, p: float, seat: float) -> float:
	var fingers := 1.0
	var loosen := seat+SEAT_HOLD
	var cell_pose := p >= LAND and p < loosen+OPEN_SPAN
	if p >= 0.0:
		if cell_pose:
			fingers = smoothstep(LAND,CLOSED,p)*(1.0-smoothstep(loosen,loosen+OPEN_SPAN,p))
		else:
			fingers = maxf(1.0-smoothstep(RELEASE,LAND,p),smoothstep(loosen+OPEN_SPAN+.025,RETURN_DONE,p))
	return solve(sk,fps,frame.origin,influence,p,frame.basis,fingers,cell_pose)


const INDEX_FPS := [[-0.75, 0.0999999865889549, -0.75], [-0.75, 0.599999964237213, 0.0999999865889549]]
const INDEX_TPS := [[0.0800000056624413, 0.75, 0.610000014305115], [0.0, 0.0, 0.0]]

static func guide_index(sk: Skeleton3D, target_world: Vector3, shot: float) -> float:
	var base_id := sk.find_bone("index.01.R")
	var tip_id := sk.find_bone("index.02.R")
	if mini(base_id,tip_id) < 0:
		return -1.
	var b := sk.get_bone_global_pose(base_id)
	var q := sk.get_bone_global_pose(tip_id)
	var from := (q.origin-b.origin).normalized()
	var to := (sk.to_local(target_world)-b.origin).normalized()
	var ax := from.cross(to)
	if ax.length_squared() > 1e-7:
		_set_global(sk,base_id,Basis(Quaternion(ax.normalized(),minf(.43+shot*.075,from.angle_to(to)*.72)))*b.basis)
		sk.force_update_all_bone_transforms()
	var offsets := INDEX_FPS if sk.find_bone("fp_weapon") >= 0 else INDEX_TPS
	for k in 2:
		var o: Array = offsets[k]
		var b_id := base_id if k==0 else tip_id
		var tweak := Quaternion.from_euler(Vector3(o[0],o[1],o[2]))
		sk.set_bone_pose_rotation(b_id,(sk.get_bone_pose_rotation(b_id)*tweak).normalized())
	sk.force_update_all_bone_transforms()
	# Joint proxy: the fingertip surface is checked separately in the side render.
	return sk.to_global(sk.get_bone_global_pose(tip_id).origin).distance_to(target_world)

static func solve(sk: Skeleton3D, viewmodel: bool, world_target: Vector3, influence := 1.0, reload_phase := -1.0, grip_world := Basis.IDENTITY, close_amount := 0.0, cell_pose := false) -> float:
	var u := sk.find_bone("upperarm.L" if viewmodel else "upper_arm.L")
	var e := sk.find_bone("forearm.L")
	var h := sk.find_bone("hand.L")
	if mini(u, mini(e,h)) < 0:
		return -1.
	var upper := sk.get_bone_global_pose(u)
	var elbow := sk.get_bone_global_pose(e)
	var hand := sk.get_bone_global_pose(h)
	var palm := FPS_PALM if viewmodel else TPS_PALM
	var wrist_basis := hand.basis.orthonormalized()
	wrist_basis = _left_basis(sk,viewmodel,grip_world,wrist_basis,influence)
	var target_local := sk.to_local(world_target)
	var wanted := hand.origin.lerp(target_local - wrist_basis * palm, influence)
	var a := upper.origin
	var reach := wanted - a
	var l1 := a.distance_to(elbow.origin)
	var l2 := elbow.origin.distance_to(hand.origin)
	if reach.length_squared() <= 1e-8 or minf(l1,l2) <= .01:
		return -1.
	var axis := reach.normalized()
	var distance := clampf(reach.length(), absf(l1-l2)+.004, l1+l2-.006)
	var pole := elbow.origin - a
	pole = (pole - axis * pole.dot(axis)).normalized()
	if pole.length_squared() < 1e-4:
		pole = axis.cross(Vector3.UP).normalized()
	if pole.length_squared() < 1e-4:
		pole = axis.cross(Vector3.RIGHT).normalized()
	var depth := (l1*l1-l2*l2+distance*distance)/(2.0*distance)
	var elbow_goal := a + axis*depth + pole*sqrt(maxf(l1*l1-depth*depth, 0.))
	_set_global(sk,u,Basis(Quaternion((elbow.origin-a).normalized(),(elbow_goal-a).normalized()))*upper.basis)
	sk.force_update_all_bone_transforms()
	elbow = sk.get_bone_global_pose(e)
	hand = sk.get_bone_global_pose(h)
	_set_global(sk,e,Basis(Quaternion((hand.origin-elbow.origin).normalized(),(a+axis*distance-elbow.origin).normalized()))*elbow.basis)
	sk.force_update_all_bone_transforms()
	_set_global(sk,h,wrist_basis)
	sk.force_update_all_bone_transforms()
	# Lock the relative finger pose to the palm while the prop is in hand.
	_grasp_pose(sk,viewmodel,wrist_basis,close_amount*influence,cell_pose,reload_phase >= 0.0)

	return sk.to_global(sk.get_bone_global_pose(h)*palm).distance_to(world_target)

static func _set_global(sk: Skeleton3D, idx: int, b: Basis) -> void:
	var parent := sk.get_bone_parent(idx)
	var p := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var local := (p.inverse()*b).orthonormalized()
	if local.is_finite():
		sk.set_bone_pose_rotation(idx,local.get_rotation_quaternion())


## Rotate the articulated thumb toward the glove's palm rather than letting
## the inherited animation point it out in front of the prop.
static func _curl_thumb(sk: Skeleton3D, limit: float) -> void:
	var thumb := sk.find_bone("thumb.01.L")
	var tip := sk.find_bone("thumb.02.L")
	var index := sk.find_bone("index.01.L")
	if mini(thumb,mini(tip,index)) < 0 or limit <= 0.0:
		return
	var base := sk.get_bone_global_pose(thumb)
	var cur := (sk.get_bone_global_pose(tip).origin - base.origin).normalized()
	var goal := (sk.get_bone_global_pose(index).origin - base.origin).normalized()
	var axis := cur.cross(goal)
	if axis.length_squared() < 1e-7:
		return
	var angle := minf(limit, 0.5 * cur.angle_to(goal))
	_set_global(sk,thumb,Basis(Quaternion(axis.normalized(),angle))*base.basis)
	sk.force_update_all_bone_transforms()


static func _soften_reload_digits(sk: Skeleton3D, weight: float, influence: float) -> void:
	for digit in ["index","middle","ring","pinky"]:
		for joint in ["01","02"]:
			var bone := sk.find_bone("%s.%s.L" % [digit,joint])
			if bone < 0:
				continue
			var pose := sk.get_bone_pose_rotation(bone)
			var neutral := sk.get_bone_rest(bone).basis.orthonormalized().get_rotation_quaternion()
			# Temper the borrowed curl only while the glove encloses the cell.
			calibrate_finger(sk,bone,pose,neutral,weight*influence)
	sk.force_update_all_bone_transforms()

static func calibrate_finger(sk: Skeleton3D,bone: int,pose: Quaternion,neutral: Quaternion,weight: float) -> void:
	sk.set_bone_pose_rotation(bone,pose.slerp(neutral,.30*clampf(weight,0.,1.)).normalized())

static func _close_support_fingers(sk: Skeleton3D, fps: bool, wrist: Basis, value: float) -> void:
	if value < .001:
		return
	var inward := -wrist.z if fps else -wrist.y
	for finger in ["index", "middle", "ring", "pinky"]:
		var a := sk.find_bone(finger+".01.L")
		var b := sk.find_bone(finger+".02.L")
		if mini(a,b) < 0:
			continue
		var root := sk.get_bone_global_pose(a)
		var mid := sk.get_bone_global_pose(b)
		var along := (mid.origin - root.origin).normalized()
		var axis := along.cross(inward)
		if axis.length_squared() < .00001:
			continue
		var v := axis.normalized()
		_set_global(sk,a,Basis(Quaternion(v,minf(.40,along.angle_to(inward)*.52)*value))*root.basis)
		sk.force_update_all_bone_transforms()
		mid = sk.get_bone_global_pose(b)
		_set_global(sk,b,Basis(Quaternion(v,.39*value))*mid.basis)
		sk.force_update_all_bone_transforms()

static func _left_basis(sk: Skeleton3D, fps: bool, frame: Basis, current: Basis, influence: float) -> Basis:
	var axes := Basis.IDENTITY if fps else Basis(Vector3.RIGHT,Vector3(0,0,1),Vector3(0,-1,0))
	var desired := (sk.global_basis.orthonormalized().inverse() * frame * axes).orthonormalized()
	return current.orthonormalized().slerp(desired,influence).orthonormalized()

## Keep the two hands in range in the close-up body rig. The weapon is a
## child of the authored right-hand chain; change its parent motion instead
## of letting the left wrist break away from the shared contact.
static func keep_body_grip_in_reach(sk: Skeleton3D, grip: Transform3D) -> float:
	var lu := sk.find_bone("upper_arm.L")
	var le := sk.find_bone("forearm.L")
	var lh := sk.find_bone("hand.L")
	var ru := sk.find_bone("upper_arm.R")
	var re := sk.find_bone("forearm.R")
	var rh := sk.find_bone("hand.R")
	if [lu,le,lh,ru,re,rh].has(-1):
		return 0.
	var a := sk.get_bone_global_pose(lu).origin
	var b := sk.get_bone_global_pose(le).origin
	var h := sk.get_bone_global_pose(lh)
	var max_reach := a.distance_to(b) + b.distance_to(h.origin) - .016
	var basis := _left_basis(sk,false,grip.basis,h.basis,1.)
	var wanted := sk.to_local(grip.origin) - basis * TPS_PALM
	var reach := wanted-a
	var excess := maxf(0.,reach.length()-max_reach)
	if excess < .0001:
		return 0.
	var correction := -reach.normalized() * minf(excess,.11)
	var righth := sk.get_bone_global_pose(rh)
	_translate_arm(sk,ru,re,rh,righth.origin+correction)
	return correction.length()

static func _translate_arm(sk: Skeleton3D, u: int, e: int, h: int, wanted: Vector3) -> void:
	var a := sk.get_bone_global_pose(u)
	var el := sk.get_bone_global_pose(e)
	var w := sk.get_bone_global_pose(h)
	var reach := wanted-a.origin
	var l1 := a.origin.distance_to(el.origin)
	var l2 := el.origin.distance_to(w.origin)
	if reach.length_squared()<1e-7 or minf(l1,l2)<.01:
		return
	var dir := reach.normalized()
	var dist := clampf(reach.length(),absf(l1-l2)+.005,l1+l2-.004)
	var ep := el.origin-a.origin
	var pole := (ep-dir*ep.dot(dir)).normalized()
	if pole.length_squared()<.0001:
		return
	var along := (l1*l1-l2*l2+dist*dist)/(2.*dist)
	var desired_elbow := a.origin + dir*along + pole*sqrt(maxf(0.,l1*l1-along*along))
	_set_global(sk,u,Basis(Quaternion(ep.normalized(),(desired_elbow-a.origin).normalized()))*a.basis)
	sk.force_update_all_bone_transforms()
	el = sk.get_bone_global_pose(e)
	var d := (sk.get_bone_global_pose(h).origin-el.origin).normalized()
	var t := (a.origin+dir*dist-el.origin).normalized()
	_set_global(sk,e,Basis(Quaternion(d,t))*el.basis)
	sk.force_update_all_bone_transforms()
	_set_global(sk,h,w.basis)
	sk.force_update_all_bone_transforms()

## Place the long Vórtice past the right edge of the chest plate instead
## of burying its stock in the torso. Right wrist and mount turn together.
static func clear_body_stock(sk: Skeleton3D) -> void:
	var a := sk.find_bone("upper_arm.R")
	var e := sk.find_bone("forearm.R")
	var h := sk.find_bone("hand.R")
	var pivot := sk.find_bone("weapon.R")
	if [a,e,h,pivot].has(-1):
		return
	var w := sk.get_bone_global_pose(h)
	var seat := sk.get_bone_global_pose(pivot)
	var turn := Basis(Vector3.UP,.48)
	var aim_wrist := seat.origin + turn*(w.origin-seat.origin) + Vector3(.154,.033,-.057)
	_translate_arm(sk,a,e,h,aim_wrist)
	_set_global(sk,h, turn*w.basis)
	sk.force_update_all_bone_transforms()

static func attached_cell_world(sk: Skeleton3D, fps: bool, hold_local: Vector3) -> Transform3D:
	var hand := sk.get_bone_global_pose(sk.find_bone("hand.L"))
	var v := FPS_PALM if fps else TPS_PALM
	var axes := Basis.IDENTITY if fps else Basis(Vector3.RIGHT,Vector3(0,0,1),Vector3(0,-1,0))
	var finger := Vector3(0.,.13,-.992).normalized()
	var dorsal := Vector3.LEFT
	var in_cell := Basis(finger.cross(dorsal),finger,dorsal).orthonormalized()
	var palm := Transform3D((sk.global_basis*hand.basis*axes.inverse()).orthonormalized(), sk.to_global(hand*v))
	# Fixed relative transform, no per-frame recalibration and no interpolation
	# while held. The cell is a virtual prop carried by this rig.
	return palm * Transform3D(in_cell,hold_local).affine_inverse()

static func cell_is_held(p: float, seat: float) -> bool:
	return p >= CLOSED and p <= seat+SEAT_HOLD

const DIGITS := ["index","middle","ring","pinky","thumb"]
# Palm-relative joint corrections, fitted to the corresponding mesh in Godot.
const CELL_FPS := [[1.42, 1.06, 0.12], [0.92, 1.14, 0.08], [0.92, 0.72, 0.0], [0.77, 1.21, 0.0], [1.42, 0.8, 0.0]]
const CELL_TPS := [[1.23, 1.06, 0.04], [1.04, 1.4, 0.0], [1.26, 0.49, 0.0], [0.69, 0.91, -0.04], [0.27, 0.23, -0.8]]
const FRONT_FPS := [[1.36, 0.85, 0.08], [0.89, 0.9, 0.38], [0.43, 1.21, -0.15], [0.62, 0.76, 0.0], [0.9, 1.31, -0.68]]
const FRONT_TPS := [[0.79, 1.04, 0.0], [0.89, 1.24, -0.15], [0.62, 0.87, -0.11], [0.62, 0.84, -0.26], [0.56, 0.29, 0.0]]

static func _grasp_pose(sk: Skeleton3D, fps: bool, wrist: Basis, w: float, cell: bool, controlled := false) -> void:
	if w < .001 and not controlled:
		return
	var profile := (CELL_FPS if fps else CELL_TPS) if cell else (FRONT_FPS if fps else FRONT_TPS)
	for i in range(DIGITS.size()):
		var angles: Array = profile[i]
		if controlled:
			# During reload these poses come from the joints' own rest
			# transforms, not from a competing pre-authored finger track.
			var open_a := .19 if i < 4 else .12
			var open_b := .14 if i < 4 else .17
			angles = [lerpf(open_a,angles[0],w),lerpf(open_b,angles[1],w),lerpf(0.,angles[2],w)]
		place_digit(sk,fps,wrist,DIGITS[i],angles,1. if controlled else w)

static func place_digit(sk: Skeleton3D, fps: bool, wrist: Basis, digit: String, angles: Array, weight: float = 1.) -> void:
	var inward := -wrist.z if fps else -wrist.y
	var a := sk.find_bone(digit+".01.L")
	var b := sk.find_bone(digit+".02.L")
	if mini(a,b)<0:
		return
	var old_a := sk.get_bone_pose_rotation(a)
	var old_b := sk.get_bone_pose_rotation(b)
	sk.set_bone_pose_position(a,sk.get_bone_pose_position(a).lerp(sk.get_bone_rest(a).origin,weight))
	sk.set_bone_pose_position(b,sk.get_bone_pose_position(b).lerp(sk.get_bone_rest(b).origin,weight))
	sk.set_bone_pose_rotation(a,sk.get_bone_rest(a).basis.orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(b,sk.get_bone_rest(b).basis.orthonormalized().get_rotation_quaternion())
	sk.force_update_all_bone_transforms()
	var aa := sk.get_bone_global_pose(a)
	var bb := sk.get_bone_global_pose(b)
	var splay := Basis(Quaternion(inward,float(angles[2])))
	var finger := (splay*(bb.origin-aa.origin)).normalized()
	var axis := finger.cross(inward).normalized()
	if axis.length_squared()<.001:
		return
	_set_global(sk,a,Basis(Quaternion(axis,float(angles[0])))*splay*aa.basis)
	sk.force_update_all_bone_transforms()
	bb = sk.get_bone_global_pose(b)
	_set_global(sk,b,Basis(Quaternion(axis,float(angles[1])))*bb.basis)
	var want_a := sk.get_bone_pose_rotation(a)
	var want_b := sk.get_bone_pose_rotation(b)
	sk.set_bone_pose_rotation(a,old_a.slerp(want_a,weight).normalized())
	sk.set_bone_pose_rotation(b,old_b.slerp(want_b,weight).normalized())
	sk.force_update_all_bone_transforms()

## Only the presentation of the Vórtice is affected. Use the computed weapon
## transform for the torso rig: its bone attachment may update later this frame.
static func apply_cell_contact(sk: Skeleton3D, fps: bool, gun_world: Transform3D, anchor: Node3D, rest: Transform3D, p: float, seat: float) -> void:
	var mag := anchor.get_parent() as Node3D
	if mag == null:
		return
	if cell_is_held(p, seat):
		mag.transform = gun_world.affine_inverse() * attached_cell_world(sk, fps, anchor.position)
	else:
		var motion := magazine_pose(p, seat)
		mag.transform = rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(motion.y)), Vector3(0.0, -motion.x, 0.0))
	mag.visible = true
	mag.set_meta(&"nova_contact_frame", Engine.get_process_frames())


## Bring the palm to each model's support marker while preserving the animated wrist.
static func fit_pair(sk: Skeleton3D, socket: int, offset: Vector3, influence: float) -> void:
	var upper := sk.find_bone("upper_arm.L")
	var lower := sk.find_bone("forearm.L")
	var hand := sk.find_bone("hand.L")
	if mini(upper, mini(lower, hand)) < 0:
		return
	var wrist := sk.get_bone_global_pose(hand)
	var shoulder := sk.get_bone_global_pose(upper).origin
	var elbow := sk.get_bone_global_pose(lower).origin
	var reach := shoulder.distance_to(elbow) + elbow.distance_to(wrist.origin) - 0.012
	var center := sk.get_bone_global_pose(socket) * offset - wrist.basis * TPS_PALM
	var overflow := center.distance_to(shoulder) - reach
	if overflow > 0.0:
		var right := sk.find_bone("hand.R")
		var upper_r := sk.find_bone("upper_arm.R")
		var lower_r := sk.find_bone("forearm.R")
		if mini(right, mini(upper_r, lower_r)) >= 0:
			var pull := shoulder.direction_to(center) * overflow * influence
			_translate_arm(sk, upper_r, lower_r, right, sk.get_bone_global_pose(right).origin - pull)
			center = sk.get_bone_global_pose(socket) * offset - wrist.basis * TPS_PALM
	_translate_arm(sk, upper, lower, hand, wrist.origin.lerp(center, influence))
