class_name FpsGripProfile
extends Resource
## Optional first-person R217 calibration. All contact positions are in the
## authored coordinates of the weapon scene. Unconfigured weapons keep the
## original appearance and controller. Nothing here changes gameplay.
@export var dominant_anchor: NodePath = ^"GripRight"
@export var support_anchor: NodePath = ^"GripLeft"
@export var finger_contacts: Dictionary[StringName, Vector3] = {}
## Normalized coordinates on the actual Magazine bounds. Negative or >1
## coordinates allow contact just outside that face, not inside the mesh.
@export var magazine_contacts: Dictionary[StringName, Vector3] = {}
@export var track_magazine_palm := true
@export var magazine_palm_mark := Vector3(-0.18, 0.61, 0.54)
@export_range(0.0, 1.0, 0.01) var magazine_tip_blend := 0.68
@export_range(0.0, 0.08, 0.001) var max_magazine_tip_shift := 0.033
@export_range(0.0, 1.0, 0.01) var elbow_guide_left := 0.90
@export_range(0.0, 1.0, 0.01) var elbow_guide_right := 0.92
## Relative reduction of the legacy lowering amplitude during a switch
## between two calibrated weapons. Outside such pairs, keep legacy motion.
@export_range(0.2, 1.0, 0.01) var swap_amplitude := 0.39
## Optional names from the loaded animation library, keyed by standard clip.
@export var clip_overrides: Dictionary[StringName, StringName] = {}

## Weapon-specific first-person reload; null preserves the legacy animation.
@export var reload_motion: FpsReloadChoreography
