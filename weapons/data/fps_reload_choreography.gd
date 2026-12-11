class_name FpsReloadChoreography
extends Resource
## First-person presentation only. All phases are sampled from the existing
## reload clock. Translations are in the fitted magazine socket's local axes.
@export var reach_start := 0.04
@export var eject_start := 0.19
@export var eject_end := 0.34
@export var insert_span := 0.18
@export var release_delay := 0.042
@export var return_end := 0.95
@export var extraction := Vector3(-0.018, -0.205, 0.0)
@export var staging := Vector3(-0.025, -0.215, 0.01)
@export var eject_pitch := 10.0
@export var feed_pitch := 6.0
## Both basis directions are expressed in magazine space. Y follows the
## fingers; Z points away from the palm. The runtime orthogonalizes them.
@export var fingers := Vector3(0.02, 0.64, -0.77)
@export var dorsal := Vector3(-0.92, -0.21, -0.03)
@export var palm_alignment := 0.88
@export var wrist_flex_degrees := 44.0
@export var display_degrees := Vector3(18.0, 5.0, -11.0)
@export var display_drop := 0.045

## Common render clock (physics still controls gameplay and the insert event).
static func phase(fraction: float, duration: float) -> float:
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	return clampf(fraction + Engine.get_physics_interpolation_fraction() * tick / maxf(duration, 0.01), 0.0, 1.0)


func insertion_start(insert_at: float) -> float:
	return clampf(insert_at - insert_span, minf(eject_end + 0.035, insert_at - 0.015), insert_at - 0.01)


func piece_visible(p: float, insert_at: float) -> bool:
	return p < eject_end or p >= insertion_start(insert_at)


func magazine(p: float, insert_at: float) -> Transform3D:
	var pos := Vector3.ZERO
	var pitch := 0.0
	var feed := insertion_start(insert_at)
	if p < eject_start:
		pass
	elif p < eject_end:
		var t := smoothstep(eject_start, eject_end, p)
		pos = extraction * t
		pitch = eject_pitch * t
	elif p < feed:
		var t := smoothstep(eject_end, feed, p)
		pos = extraction.lerp(staging, t)
		pitch = lerpf(eject_pitch, feed_pitch, t)
	elif p < insert_at:
		var t := smoothstep(feed, insert_at, p)
		pos = staging.lerp(Vector3.ZERO, t)
		pitch = lerpf(feed_pitch, 0.0, t)
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(pitch)), pos)


func grip(p: float, insert_at: float) -> float:
	# Freeze the palm on the still-seated piece before extraction. Morph the
	# fingers while offscreen, then re-close before the replacement appears.
	var reach := smoothstep(reach_start + 0.016, eject_start - 0.018, p)
	var feed := insertion_start(insert_at)
	var exchange := smoothstep(eject_end, lerpf(eject_end, feed, 0.35), p) 		* (1.0 - smoothstep(lerpf(eject_end, feed, 0.60), feed, p))
	return reach * (1.0 - 0.32 * exchange) 		* (1.0 - smoothstep(insert_at + release_delay, minf(return_end - 0.02, insert_at + release_delay + 0.105), p))


func support(p: float, insert_at: float) -> float:
	var release := smoothstep(reach_start - 0.015, eject_start - 0.025, p)
	var recatch := smoothstep(insert_at + release_delay + 0.02, return_end, p)
	return 1.0 - release * (1.0 - recatch)


func presentation(p: float, insert_at: float) -> float:
	return smoothstep(0.0, eject_start + 0.015, p) 		* (1.0 - smoothstep(insert_at + release_delay + 0.025, 1.0, p))
