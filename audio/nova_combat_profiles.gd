class_name NovaCombatProfiles
extends RefCounted
## Coherent categories for the existing fictional arsenal. Individually authored
## WeaponSoundSets take precedence; the profiles are only the fallbacks.
const DIRECTORY := "res://assets/audio/kenney/"
const ORDNANCE_DIRECTORY := "res://assets/audio/ordnance/"
const PISTOL := &"nova_fire_pistol"
const RIFLE := &"nova_fire_rifle"
const SMG := &"nova_fire_smg"
const PRECISION := &"nova_fire_precision"
const SHOTGUN := &"nova_fire_shotgun"
const ENERGY := &"nova_fire_energy"
const HEAVY := &"nova_fire_heavy"
const ABILITY := &"nova_ability"
const BLAST := &"nova_blast"
const RELOAD_ACTION := &"nova_reload_action"
const DRAW := &"nova_draw"
const HEAVY_TAIL := &"nova_heavy_tail"

static func fire_profile(weapon: WeaponDefinition) -> StringName:
	if weapon == null:
		return &""
	match weapon.id:
		&"vesper":
			return SMG
		&"caldera":
			return HEAVY
	match weapon.weapon_category:
		WeaponDefinition.Category.SIDEARM: return PISTOL
		WeaponDefinition.Category.AUTO_RIFLE: return RIFLE
		WeaponDefinition.Category.SNIPER: return PRECISION
		WeaponDefinition.Category.SHOTGUN: return SHOTGUN
		WeaponDefinition.Category.PULSE_RIFLE: return ENERGY
	return &""


static func add_to(cues: Dictionary) -> void:
	# Dedicated recorded source for each fictional ballistic family. Existing
	# authored sound sets and energy/ability cues keep their original identity.
	_add(cues, PISTOL, "sidearm", -6.2, 0.98, 1.03, 0.055, false, ORDNANCE_DIRECTORY)
	_add(cues, RIFLE, "rifle", -7.2, 0.98, 1.03, 0.054, false, ORDNANCE_DIRECTORY)
	_add(cues, SMG, "smg", -8.8, 0.98, 1.045, 0.050, false, ORDNANCE_DIRECTORY)
	_add(cues, PRECISION, "precision", -5.0, 0.98, 1.03, 0.10, false, ORDNANCE_DIRECTORY)
	_add(cues, SHOTGUN, "scatter", -5.7, 0.975, 1.035, 0.10, false, ORDNANCE_DIRECTORY)
	_add(cues, ENERGY, "laserSmall", -7.0, 0.87, 0.93, 0.055)
	_add(cues, HEAVY, "heavy", -7.5, 0.97, 1.04, 0.055, false, ORDNANCE_DIRECTORY)
	# A source-only build without downloaded samples still has all firing cues.
	if not cues.has(PISTOL): _add(cues, PISTOL, "laserRetro", -8.0, 1.18, 1.27, 0.055)
	if not cues.has(RIFLE): _add(cues, RIFLE, "impactMetal", -6.5, 0.90, 0.98, 0.054)
	if not cues.has(SMG): _add(cues, SMG, "impactMetal", -8.5, 1.33, 1.45, 0.050)
	if not cues.has(PRECISION): _add(cues, PRECISION, "laserLarge", -6.0, 0.66, 0.72, 0.10)
	if not cues.has(SHOTGUN): _add(cues, SHOTGUN, "explosionCrunch", -7.0, 1.12, 1.21, 0.10)
	if not cues.has(HEAVY): _add(cues, HEAVY, "laserLarge", -9.5, 0.95, 1.02, 0.055)
	_add(cues, HEAVY_TAIL, "thrusterFire", -17.0, 0.84, 0.94, 0.14)
	_add(cues, ABILITY, "forceField", -7.5, 0.85, 0.93, 0.25)
	_add(cues, BLAST, "explosionCrunch", -11.0, 0.83, 0.98, 0.065, true)
	_add(cues, RELOAD_ACTION, "impactMetal", -18.0, 1.65, 1.83, 0.15)
	_add(cues, DRAW, "forceField", -22.0, 1.46, 1.62, 0.23)


static func _add(cues: Dictionary, id: StringName, asset: String, volume: float, low: float, high: float, interval: float, positional: bool = false, directory: String = DIRECTORY) -> void:
	var variants: Array[AudioStream] = []
	for i in 3:
		var path := directory.path_join("%s_%03d.ogg" % [asset, i])
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				variants.append(stream)
	if variants.is_empty():
		return
	var cue := AudioCue.create(id, variants, volume)
	cue.pitch_min = low
	cue.pitch_max = high
	cue.min_interval_seconds = interval
	cue.max_voices = 3
	cue.positional = positional
	cue.max_distance = 62.0
	cues[id] = cue
