class_name FpsReloadChoreography
extends Resource
## Transform tracks in the first-person viewmodel only. Each move has
## separate beats; gameplay owns both duration and the insertion event.
enum Stage { START, PREPARE, REACH, WITHDRAW, EXCHANGE, INSERT, SEAT, RETURN, RECOVER }

@export var reach_start := 0.045
@export var depart := 0.10
@export var eject_start := 0.21
@export var eject_end := 0.37
@export var insert_span := 0.18
@export var release_delay := 0.065
@export var return_end := 0.95
@export var extraction := Vector3(-0.018, -0.205, 0.0)
@export var staging := Vector3(-0.025, -0.215, 0.01)
@export var eject_pitch := 10.0
@export var feed_pitch := 6.0
@export var fingers := Vector3(0.02, 0.64, -0.77)
@export var dorsal := Vector3(-0.92, -0.21, -0.03)
@export var palm_alignment := 0.88
@export var wrist_flex_degrees := 44.0
@export var display_degrees := Vector3(18.0, 5.0, -11.0)
@export var display_drop := 0.045
## Outboard waypoints in receiver space (not on the piece or inside it).
@export var departure_clearance := Vector3(-0.064, -0.044, 0.026)
@export var return_clearance := Vector3(-0.044, -0.023, 0.013)
@export var exchange_clearance := Vector3(-0.018, -0.015, 0.005)
@export var presentation_seat := Vector3(-3.0, 0.0, 2.0)
@export var elbow_guide := Vector3.ZERO
@export var wrist_steer_degrees := -8.0
@export var opening_degrees := 14.0

static func phase(fraction: float, duration: float) -> float:
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	return clampf(fraction + Engine.get_physics_interpolation_fraction() * tick / maxf(duration, 0.01), 0.0, 1.0)


func insertion_start(insert_at: float) -> float:
	return clampf(insert_at - insert_span, minf(eject_end + 0.035, insert_at - 0.015), insert_at - 0.01)


func return_start(insert_at: float) -> float:
	return minf(insert_at + release_delay, return_end - 0.06)


## Boundaries for the nine phases, sampled by QA and capture tooling.
func phase_points(insert_at: float) -> PackedFloat32Array:
	return PackedFloat32Array([0.0, reach_start, depart, eject_start, eject_end,
		insertion_start(insert_at), insert_at, return_start(insert_at), return_end, 1.0])


func stage(p: float, insert_at: float) -> int:
	var keys := phase_points(insert_at)
	for i in range(1, keys.size()):
		if p < keys[i]:
			return i - 1
	return Stage.RECOVER


func piece_visible(p: float, insert_at: float) -> bool:
	return p < eject_end or p >= insertion_start(insert_at)


func magazine(p: float, insert_at: float) -> Transform3D:
	var pos := Vector3.ZERO
	var pitch := 0.0
	var feed := insertion_start(insert_at)
	if p >= eject_start and p < eject_end:
		# Clear the socket straight before sweeping outboard; maintain a soft
		# acceleration at the join instead of restarting the whole hand pose.
		var slide := smoothstep(eject_start, eject_end, p)
		var sweep := smoothstep(lerpf(eject_start, eject_end, 0.35), eject_end, p)
		pos = Vector3(extraction.x * sweep, extraction.y * slide, extraction.z * sweep)
		pitch = eject_pitch * sweep
	elif p >= eject_end and p < feed:
		var t := smoothstep(eject_end, feed, p)
		pos = extraction.lerp(staging, t)
		pitch = lerpf(eject_pitch, feed_pitch, t)
	elif p >= feed and p < insert_at:
		# Guide the piece to the socket's axis, then apply the final press
		# along the existing insertion axis. Full rest at the gameplay cue.
		var align_at := lerpf(feed, insert_at, 0.63)
		var aligned := smoothstep(feed, align_at, p)
		var seated := smoothstep(lerpf(feed, align_at, 0.45), insert_at, p)
		pos = Vector3(staging.x * (1.0 - aligned), staging.y * (1.0 - seated), staging.z * (1.0 - aligned))
		pitch = feed_pitch * (1.0 - aligned)
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(pitch)), pos)


func _finger_release_end(insert_at: float) -> float:
	return lerpf(return_start(insert_at), return_end, 0.24)


func grip(p: float, insert_at: float) -> float:
	var grasp := smoothstep(depart, eject_start - 0.022, p)
	var feed := insertion_start(insert_at)
	var exchange := smoothstep(eject_end, lerpf(eject_end, feed, 0.36), p) 		* (1.0 - smoothstep(lerpf(eject_end, feed, 0.61), feed - 0.004, p))
	var let_go := smoothstep(return_start(insert_at), _finger_release_end(insert_at), p)
	return grasp * (1.0 - 0.64 * exchange) * (1.0 - let_go)


func support(p: float, insert_at: float) -> float:
	var release := smoothstep(reach_start, depart + 0.016, p)
	var recatch := smoothstep(lerpf(return_start(insert_at), return_end, 0.45), return_end, p)
	return 1.0 - release * (1.0 - recatch)


func palm_gate(p: float, insert_at: float) -> float:
	# Detach from the front support first, reach the motion track second.
	return smoothstep(depart - 0.017, eject_start - 0.037, p) 		* (1.0 - smoothstep(_finger_release_end(insert_at), return_end - 0.006, p))


func palm_clearance(p: float, insert_at: float) -> Vector3:
	var outward := smoothstep(reach_start, depart, p) * (1.0 - smoothstep(depart, eject_start - 0.035, p))
	var home := _finger_release_end(insert_at)
	var corner := lerpf(home, return_end, 0.43)
	var returning := smoothstep(home, corner, p) * (1.0 - smoothstep(corner, return_end, p))
	var feed := insertion_start(insert_at)
	var exchange_peak := lerpf(eject_end, feed, 0.5)
	var exchange := smoothstep(eject_end, exchange_peak, p) * (1.0 - smoothstep(exchange_peak, feed, p))
	return departure_clearance * outward + return_clearance * returning + exchange_clearance * exchange


func finger_open(p: float, insert_at: float) -> float:
	# Open, reach, close around the old piece; release in exchange, re-close
	# for the new piece, then open and close again on the front support.
	var lead := smoothstep(reach_start, depart, p) * (1.0 - smoothstep(depart, eject_start - 0.028, p))
	var feed := insertion_start(insert_at)
	var exchange := smoothstep(eject_end, lerpf(eject_end, feed, 0.35), p) 		* (1.0 - smoothstep(lerpf(eject_end, feed, 0.63), feed, p))
	var start := return_start(insert_at)
	var mid := lerpf(start, return_end, 0.44)
	var home := smoothstep(start, mid, p) * (1.0 - smoothstep(mid, return_end, p))
	return maxf(lead, maxf(exchange * 0.92, home))


func presentation(p: float, insert_at: float) -> float:
	return smoothstep(0.0, eject_start, p) 		* (1.0 - smoothstep(lerpf(return_start(insert_at), return_end, 0.30), 1.0, p))


func weapon_pose(p: float, insert_at: float) -> Vector3:
	var feed := insertion_start(insert_at)
	var seat := return_start(insert_at)
	var reach := smoothstep(reach_start * 0.40, depart, p)
	var carrying := smoothstep(depart, eject_end, p)
	var lining := smoothstep(feed, insert_at, p)
	var home := smoothstep(seat, 1.0, p)
	var orientation := (display_degrees * 0.56).lerp(display_degrees, carrying) * reach
	orientation += presentation_seat * lining
	# A small eased reaction follows the seating event; the piece itself is
	# already fully seated and no dummy bolt or separate part is invented.
	var press := smoothstep(insert_at, lerpf(insert_at, seat, 0.37), p) 		* (1.0 - smoothstep(lerpf(insert_at, seat, 0.42), seat, p))
	return (orientation + presentation_seat * press * 0.48) * (1.0 - home)
