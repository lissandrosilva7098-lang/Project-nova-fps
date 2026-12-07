extends Node3D
## NVR-04 Sabiá: graphite-ceramic monocoque, integrated wheel arches, split-open
## forged wheels, and four visible terrain-following coilovers. Presentation
## only: the existing reliable rover collision and motion remain authoritative.

const Kit := preload("res://world/vehicle/exploration_rover_meshkit.gd")
const FIELD_COATING := preload("res://world/vehicle/sabia_field_coating.gdshader")
const PAINT_COLOR := preload("res://assets/materials/refinamento_aurora/paint_2k_color.webp")
const ALLOY_NORMAL := preload("res://assets/materials/refinamento_aurora/alloy_2k_normal.webp")
const PAINT_NORMAL := preload("res://assets/materials/refinamento_aurora/paint_2k_normal.webp")
const LEATHER_GRAIN := preload("res://assets/thirdparty/nova_gloves/leather_ambient032_normal_combat_1024.webp")
const TIRE_RADIUS := 0.352
const REST_HEIGHT := 0.359
const COMPRESSION := 0.105
const DROOP := 0.220
const STEER_ANGLE := 0.38
# Giro visual contido: com 2.55 o aro virava 55° e o braço de cima
# atravessava o volante; 1.55 mantém as mãos nos lados (9h/3h).
const WHEEL_TURN_RATIO := 1.55
const RIM_RADIUS := 0.185
const RIM_SECTION := 0.022
const RIM_DEPTH := 0.018
const COCKPIT_STEERING_CENTER := Vector3(0.0, 1.072, -0.052)
const COCKPIT_STEERING_RAKE := -0.57
const COCKPIT_HIP := Vector3(0.0, 0.765, 0.435)
const GRIP_STATION := 1.74
const PALM_CLEARANCE := 0.039
const CONTACT_GAP := 0.017
const MAX_SHELL_HEAVE := 0.28
const FRONT_AXLE := -0.965
const REAR_AXLE := 0.966


class WheelRig:
	var hub: Node3D
	var spinner: Node3D
	var shock: Node3D
	var top: Vector3
	var rocker_anchor: Vector3
	var arm_front_anchor: Vector3
	var arm_rear_anchor: Vector3
	var arm_front: Node3D
	var arm_rear: Node3D
	var rocker: Node3D
	var rest: Vector3
	var corner_y := REST_HEIGHT
	var contact_y := REST_HEIGHT
	var has_ground := false
	var ground_y := 0.0
	var suspension_velocity := 0.0
	var angle := 0.0
	var side: float


var _wheels: Array[WheelRig] = []
var _body_skin: Array[Vector4]
var _cover_enamel: ShaderMaterial
var _rib_enamel: ShaderMaterial
var _arch_enamel: ShaderMaterial
var _speed_digits: Label3D
var _speed_gear: Label3D
var _speed_displayed := -1
var _speed_gear_displayed := ""
var _shell: Node3D
var _steering_wheel: Node3D
var _steering_leather: StandardMaterial3D
var _rim_stitch: StandardMaterial3D
var _steering_spoke_finish: StandardMaterial3D
var _grip_left: Node3D
var _grip_right: Node3D
var _seat_hip: Node3D
var _upholstery: StandardMaterial3D
var _uplift_trim: StandardMaterial3D
var _steer := 0.0
var _speed_previous := 0.0
var _g_force := 0.0
var _ray := PhysicsRayQueryParameters3D.new()
var _wheel_meshes: Array[Mesh] = []
var _wheel_materials: Array[StandardMaterial3D] = []
var _detail_meshes := {}
var _batches := {}
var _paint: StandardMaterial3D
var _trim: StandardMaterial3D
var _carbon: StandardMaterial3D
var _rubber: StandardMaterial3D
var _machined: StandardMaterial3D
var _accent: StandardMaterial3D
var _glass: StandardMaterial3D
var _cool_led: StandardMaterial3D
var _rear_led: StandardMaterial3D


func _ready() -> void:
	# No extra light sources or high-frequency emissive grid. Existing NOVA PBR
	# microfinish assets still read at close range without a second texture pack.
	_paint = _mat("#161719", 0.38, 0.49)
	_paint.resource_name = "SabiaSatinBlack"
	_paint.metallic_specular = 0.27
	_paint.albedo_texture = PAINT_COLOR
	_paint.clearcoat_enabled = true
	_paint.clearcoat = 0.14
	_paint.clearcoat_roughness = 0.49
	_surface(_paint, PAINT_NORMAL, 0.74, 0.15)
	_trim = _mat("#222326", 0.52, 0.46)
	_surface(_trim, ALLOY_NORMAL, 0.9, 0.31)
	_carbon = _mat("#111215", 0.23, 0.61)
	_surface(_carbon, ALLOY_NORMAL, 2.35, 0.24)
	_rubber = _mat("#141517", 0.0, 0.85)
	_surface(_rubber, ALLOY_NORMAL, 3.25, 0.24)
	_steering_leather = _mat("#1c1d20", 0.0, 0.72)
	_steering_leather.resource_name = "SabiaBlackLeather"
	_steering_leather.metallic_specular = 0.31
	_surface(_steering_leather, LEATHER_GRAIN, 12.5, 0.29)
	_rim_stitch = _mat("#801522", 0.0, 0.85)
	_rim_stitch.metallic_specular = 0.22
	_steering_spoke_finish = _mat("#222326", 0.22, 0.63)
	_steering_spoke_finish.metallic_specular = 0.24
	_surface(_steering_spoke_finish, ALLOY_NORMAL, 9.5, 0.22)
	_upholstery = _mat("#242528", 0.0, 0.74)
	_surface(_upholstery, LEATHER_GRAIN, 3.05, 0.30)
	_uplift_trim = _mat("#2e2e32", 0.0, 0.77)
	_surface(_uplift_trim, LEATHER_GRAIN, 3.35, 0.31)
	_machined = _mat("#424549", 0.76, 0.41)
	_surface(_machined, ALLOY_NORMAL, 1.15, 0.35)
	_accent = _mat("#871724", 0.41, 0.49)
	_accent.resource_name = "SabiaCrimsonEnamel"
	_accent.metallic_specular = 0.32
	_surface(_accent, ALLOY_NORMAL, 1.0, 0.22)
	_glass = _mat("#230e17", 0.39, 0.26)
	_glass.emission_enabled = true
	_glass.emission = Color("#290913")
	_glass.emission_energy_multiplier = 0.46
	_cool_led = _led("#c8c9ce", "#e1e7f2", 0.71)
	_rear_led = _led("#752031", "#f43f5d", 0.94)
	_cover_enamel = _field_enamel("#191a1d", "#414246", 0.56, 0.35)
	_rib_enamel = _field_enamel("#222326", "#4a4b50", 0.60, 0.36)
	_arch_enamel = _field_enamel("#272729", "#535356", 0.55, 0.42)

	_shell = Node3D.new()
	_shell.name = "SuspendedMonocoque"
	add_child(_shell)
	var body := get_parent() as CollisionObject3D
	_ray.exclude = [body.get_rid()] if body != null else []
	_ray.collision_mask = PhysicsLayers.WORLD
	_assemble_body()
	_assemble_access_panels()
	_assemble_wheel_art()
	_assemble_cockpit()
	for side: float in [-1.0, 1.0]:
		for axle: float in [FRONT_AXLE, REAR_AXLE]:
			_new_corner(side, axle)
	_flush_batches()


func _assemble_body() -> void:
	# Continuously lofted bow flows into the sculpted side shoulders and narrows
	# at the cockpit. Radiused armored panels overlap with shallow dark seams.
	var monocoque: Array[Vector4] = [
		Vector4(-1.475, 0.19, 0.460, 0.565), Vector4(-1.41, 0.45, 0.374, 0.657),
		Vector4(-1.27, 0.625, 0.312, 0.753), Vector4(-1.03, 0.667, 0.294, 0.813),
		Vector4(-0.73, 0.671, 0.273, 0.877), Vector4(-0.48, 0.680, 0.266, 0.919),
		Vector4(-0.25, 0.647, 0.266, 0.849), Vector4(0.04, 0.567, 0.269, 0.671),
		Vector4(0.29, 0.568, 0.282, 0.588), Vector4(0.54, 0.613, 0.287, 0.616),
		Vector4(0.73, 0.661, 0.312, 0.754), Vector4(0.98, 0.665, 0.33, 0.774),
		Vector4(1.24, 0.606, 0.37, 0.728), Vector4(1.36, 0.451, 0.40, 0.669),
		Vector4(1.425, 0.205, 0.468, 0.613),
	]
	_body_skin = Kit.sampled_profile(monocoque)
	_batch(Kit.shell(monocoque, 0.71, 0.76, true), Transform3D.IDENTITY, _paint)
	_panel([
		Vector4(-1.49, 0.20, 0.320, 0.422), Vector4(-1.34, 0.48, 0.271, 0.440),
		Vector4(-1.01, 0.581, 0.228, 0.390), Vector4(-0.55, 0.612, 0.200, 0.370),
		Vector4(0.20, 0.581, 0.199, 0.384), Vector4(0.77, 0.612, 0.228, 0.411),
		Vector4(1.19, 0.552, 0.270, 0.441), Vector4(1.41, 0.398, 0.300, 0.436),
		Vector4(1.47, 0.22, 0.345, 0.410),
	], _trim, 0.42, 0.50)
	# Lower radiator is a single inset arch with a brushed safety chin, rather
	# than a grille out of stacked squares.
	_panel([
		Vector4(-1.490, 0.187, 0.455, 0.569), Vector4(-1.441, 0.387, 0.416, 0.629),
		Vector4(-1.38, 0.414, 0.425, 0.651), Vector4(-1.31, 0.259, 0.47, 0.63),
	], _carbon, 0.46, 0.49)
	_wire([Vector3(-0.352, 0.409, -1.404), Vector3(-0.225, 0.397, -1.482),
		Vector3(0, 0.401, -1.502), Vector3(0.225, 0.397, -1.482),
		Vector3(0.352, 0.409, -1.404)], 0.014, _machined)
	for slat: int in 7:
		var x := -0.243 + slat * 0.081
		_wire([Vector3(x, 0.454, -1.474 + absf(x) * 0.12),
			Vector3(x * 0.99, 0.500, -1.490 + absf(x) * 0.13),
			Vector3(x * 0.95, 0.544, -1.486 + absf(x) * 0.13)], 0.009, _trim)
	for side: float in [-1.0, 1.0]:
		var lens_path: Array[Vector3] = [
			Vector3(side * 0.272, 0.580, -1.480), Vector3(side * 0.381, 0.624, -1.421),
			Vector3(side * 0.510, 0.669, -1.340), Vector3(side * 0.599, 0.715, -1.247),
		]
		_wire(lens_path, 0.034, _carbon)
		var light_path: Array[Vector3] = []
		for point: Vector3 in lens_path:
			light_path.append(point + Vector3(side * 0.007, 0.004, -0.024))
		_wire(light_path, 0.014, _cool_led)
		# Sculpted side seam wraps under each axle pod.
		_wire([Vector3(side * 0.626, 0.46, -1.19), Vector3(side * 0.645, 0.470, -0.73),
			Vector3(side * 0.600, 0.462, -0.36), Vector3(side * 0.558, 0.411, 0.02),
			Vector3(side * 0.576, 0.419, 0.48), Vector3(side * 0.633, 0.465, 0.72),
			Vector3(side * 0.593, 0.504, 1.26)], 0.025, _carbon)
		_wire([Vector3(side * 0.602, 0.453, -0.39), Vector3(side * 0.589, 0.444, -0.28),
			Vector3(side * 0.570, 0.422, -0.12), Vector3(side * 0.567, 0.422, 0.19)],
			0.010, _accent)
		_wire([Vector3(side * 0.164, 0.589, 1.428),
			Vector3(side * 0.340, 0.601, 1.393), Vector3(side * 0.452, 0.616, 1.339)],
			0.026, _carbon)
		_wire([Vector3(side * 0.168, 0.590, 1.448),
			Vector3(side * 0.336, 0.605, 1.414), Vector3(side * 0.448, 0.618, 1.359)],
			0.013, _rear_led)
		_wire([Vector3(side * 0.436, 0.736, 0.750), Vector3(side * 0.459, 0.779, 0.854),
			Vector3(side * 0.450, 0.804, 1.050), Vector3(side * 0.389, 0.780, 1.245)],
			0.022, _trim)
	_wire([Vector3(0.42, 0.771, 1.01), Vector3(0.455, 0.92, 1.037),
		Vector3(0.477, 1.135, 1.102), Vector3(0.490, 1.35, 1.143)], 0.012, _trim, 8)
	_wire([Vector3(0.489, 1.307, 1.135), Vector3(0.490, 1.350, 1.143)],
		0.016, _cool_led)

func _assemble_access_panels() -> void:
	# Linked service modules: center battery cover, two nacelle vents, flank
	# inspection armor, and rear load bay. The seals follow the same loft as
	# the body, so this reads as fabricated panels instead of layered stickers.
	_armor_plate(Vector4(-1.175, -0.511, -0.437, 0.437), _cover_enamel, 0.0)
	_armor_plate(Vector4(0.788, 1.249, -0.47, 0.47), _cover_enamel, 0.0)
	for sign: float in [-1.0, 1.0]:
		var powers := Vector2(minf(sign * 0.59, sign * 1.00), maxf(sign * 0.59, sign * 1.00))
		var side := Vector2(minf(sign * 1.19, sign * 1.80), maxf(sign * 1.19, sign * 1.80))
		var back := Vector2(minf(sign * 1.05, sign * 1.56), maxf(sign * 1.05, sign * 1.56))
		_armor_plate(Vector4(-1.121, -0.631, powers.x, powers.y), _rib_enamel, sign * 0.13)
		_armor_plate(Vector4(-0.569, -0.139, side.x, side.y), _rib_enamel, sign * 0.116)
		_armor_plate(Vector4(0.574, 1.121, back.x, back.y), _rib_enamel, -sign * 0.095)
		# Vent well is an inset dark strip and machined louvers. End supports are
		# drilled into the same material rather than spilling out of the hood.
		_armor_plate(Vector4(-0.989, -0.733, powers.x + 0.074, powers.y - 0.074), _carbon, sign * 0.107, false, 0.027)
		for i: int in 5:
			var z := -0.978 + float(i) * 0.048
			_skin_ridge(z, z + 0.027 * sign, sign * 0.682, sign * 0.905, 0.033, 0.006, _machined)
		for bolt: Vector2 in [Vector2(-1.045, sign * 0.765), Vector2(-0.689, sign * 0.770),
				Vector2(-0.475, sign * 1.32), Vector2(-0.226, sign * 1.62),
				Vector2(0.704, sign * 1.31), Vector2(1.047, sign * 1.30)]:
			_skin_fastener(bolt.x, bolt.y, 0.023, 0.012)
		_skin_ridge(-0.484, -0.338, sign * 1.54, sign * 1.54, 0.025, 0.012, _trim)
		_skin_ridge(-0.463, -0.354, sign * 1.54, sign * 1.54, 0.034, 0.005, _machined)
		_skin_ridge(0.783, 0.947, sign * 1.33, sign * 1.28, 0.023, 0.010, _accent)
		_skin_ridge(0.779, 0.797, sign * 1.13, sign * 1.28, 0.020, 0.006, _machined)
		# Top-facing cooling outlets remain legible from the usual front view.
		var air := Vector2(minf(sign * 0.14, sign * 0.372), maxf(sign * 0.14, sign * 0.372))
		_armor_plate(Vector4(-0.786, -0.515, air.x, air.y), _carbon, sign * 0.064, false, 0.031)
		for slot: int in 6:
			var zz := -0.751 + slot * 0.039
			_skin_ridge(zz, zz + 0.015 * sign, sign * 0.173, sign * 0.332, 0.037, 0.0064, _trim)
			_skin_ridge(zz - 0.005, zz + 0.011 * sign, sign * 0.185, sign * 0.326, 0.039, 0.0031, _machined)

	for bolt: Vector2 in [Vector2(-1.079, -0.30), Vector2(-1.079, 0.30),
			Vector2(-0.562, -0.29), Vector2(-0.562, 0.29),
			Vector2(0.880, -0.32), Vector2(0.880, 0.32), Vector2(1.157, -0.30), Vector2(1.157, 0.30)]:
		_skin_fastener(bolt.x, bolt.y, 0.021, 0.011)
	_skin_ridge(-1.03, -1.03, -0.23, 0.23, 0.020, 0.007, _accent)
	_skin_ridge(0.933, 0.933, -0.31, 0.31, 0.023, 0.015, _trim)
	_skin_ridge(1.081, 1.081, -0.31, 0.31, 0.023, 0.015, _trim)
	_skin_label("SABIÁ   /   NVR-04", -0.901, 0.0, 0.025, 23, 0.00214, Color("#cad3cd"), true)
	_skin_label("BUS A  /  CÉLULA DE CAMPO", -0.880, 0.0, 0.033, 17, 0.00106, Color("#9aa9a7"), true)
	_skin_label("BAIA  //  EQUIP.", 1.017, 0.0, 0.024, 18, 0.00165, Color("#babbc0"))
	_skin_label("ISOLADOR  /  04", -0.38, 1.45, 0.026, 18, 0.00146, Color("#a7a6ae"))
	# Real metal tow eye at the central nose, with a separate backing socket.
	_wire([Vector3(-0.050, 0.356, -1.471), Vector3(-0.052, 0.354, -1.522),
		Vector3(-0.039, 0.317, -1.547), Vector3(0.0, 0.303, -1.551),
		Vector3(0.039, 0.317, -1.547), Vector3(0.052, 0.354, -1.522),
		Vector3(0.050, 0.356, -1.471)], 0.010, _accent)


func _armor_plate(bounds: Vector4, material: Material, skew: float, gasket := true, rise := 0.018) -> void:
	if gasket:
		_batch(Kit.skin_plate(_body_skin, Vector4(bounds.x - 0.012, bounds.y + 0.012, bounds.z - 0.034, bounds.w + 0.034), 0.008, skew),
			Transform3D.IDENTITY, _carbon)
	_batch(Kit.skin_plate(_body_skin, bounds, rise, skew), Transform3D.IDENTITY, material)


func _skin_fastener(z: float, theta: float, rise: float, radius: float) -> void:
	var at := Kit.skin_frame(_body_skin, z, theta, rise)
	_batch(_cylinder(radius * 1.13, radius * 1.11, 0.006, 14), at, _carbon)
	at.origin += at.basis.y * 0.005
	_batch(_cylinder(radius * 0.81, radius * 0.92, 0.007, 8), at, _machined)
	at.origin += at.basis.y * 0.004
	_batch(_cylinder(radius * 0.37, radius * 0.41, 0.003, 6), at, _trim)


func _skin_ridge(z_from: float, z_to: float, a_from: float, a_to: float, lift: float,
		radius: float, material: StandardMaterial3D) -> void:
	var path := PackedVector3Array()
	for i: int in 9:
		var t := float(i) / 8.0
		path.append(Kit.skin_frame(_body_skin, lerpf(z_from, z_to, t), lerpf(a_from, a_to, t), lift).origin)
	_batch(Kit.tube(path, radius, 8), Transform3D.IDENTITY, material)


func _skin_label(text: String, z: float, theta: float, lift: float, pixels: int,
		scale_px: float, color: Color, nose_facing := false) -> void:
	var card := Label3D.new()
	card.text = text
	card.font_size = pixels
	card.pixel_size = scale_px
	card.outline_size = 0
	card.modulate = color
	card.no_depth_test = false
	var at := Kit.skin_frame(_body_skin, z, theta, lift)
	# Label front points along Z; only its offset separates it from the enamel.
	var right := -at.basis.x if nose_facing else at.basis.x
	card.transform = Transform3D(Basis(right, at.basis.y.cross(right), at.basis.y), at.origin)
	_shell.add_child(card)


func _field_enamel(color: String, alloy: String, roughness: float, grit: float) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = FIELD_COATING
	surface.set_shader_parameter("paint_grain", PAINT_COLOR)
	surface.set_shader_parameter("powder", Color(color))
	surface.set_shader_parameter("worn_alloy", Color(alloy))
	surface.set_shader_parameter("finish_roughness", roughness)
	surface.set_shader_parameter("grit_amount", grit)
	return surface


func _assemble_cockpit() -> void:
	_assemble_drivers_seat()
	_panel([Vector4(-0.42, 0.151, 0.849, 0.902), Vector4(-0.32, 0.326, 0.809, 0.960),
		Vector4(-0.17, 0.349, 0.754, 0.948), Vector4(-0.112, 0.281, 0.768, 0.904)], _carbon)
	_panel([Vector4(-0.315, 0.157, 0.941, 0.952), Vector4(-0.255, 0.182, 0.945, 0.969),
		Vector4(-0.172, 0.179, 0.926, 0.955), Vector4(-0.150, 0.125, 0.914, 0.932)], _glass, 0.47, 0.49)
	for side: float in [-1.0, 1.0]:
		_wire([Vector3(side * 0.39, 0.842, -0.42), Vector3(side * 0.468, 0.711, -0.17),
			Vector3(side * 0.466, 0.653, 0.14), Vector3(side * 0.472, 0.660, 0.46),
			Vector3(side * 0.46, 0.778, 0.65)], 0.039, _trim)
		_wire([Vector3(side * 0.366, 0.829, -0.35), Vector3(side * 0.411, 0.760, -0.21),
			Vector3(side * 0.421, 0.696, -0.08)], 0.010, _accent)
	_wire([Vector3(-0.083, 0.949, -0.160), Vector3(0.083, 0.949, -0.160)], 0.004, _cool_led)
	for i: int in 4:
		var x := 0.184 + 0.031 * i
		_batch(_cylinder(0.009, 0.012, 0.010, 7),
			Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(x, 0.929 - i * 0.004, -0.197)),
			_accent if i == 0 else _trim)
	_assemble_speedometer()
	_mount_point(_shell, &"DashReference", Vector3(0.0, 0.958, -0.275))
	_mount_point(_shell, &"FootwellCenter", Vector3(0.0, 0.364, -0.347))
	# Bridge dashboard load into the side sills above the open footwell.
	for side: float in [-1.0, 1.0]:
		_wire([Vector3(side * 0.309, 0.663, -0.184), Vector3(side * 0.283, 0.741, -0.232),
			Vector3(side * 0.256, 0.821, -0.276), Vector3(side * 0.229, 0.86, -0.294)], 0.031, _trim, 12)
	_assemble_pedals()
	_assemble_steering_wheel()


func _assemble_speedometer() -> void:
	# Raised just to the right of the steering column: from the driver's
	# neutral gaze the display clears the rim, without taking over the road.
	var instrument := Node3D.new()
	instrument.name = "Speedometer"
	_shell.add_child(instrument)
	instrument.position = Vector3(0.208, 1.162, -0.315)
	instrument.rotation = Vector3(deg_to_rad(-25.0), deg_to_rad(-11.0), deg_to_rad(-4.0))
	var mount := _inst(instrument, Kit.tube(PackedVector3Array([
		Vector3(-0.080, -0.20, -0.069), Vector3(-0.080, -0.065, -0.035),
		Vector3(-0.061, -0.021, -0.024)]), 0.027, 8), _trim)
	mount.name = "MachinedMount"
	var housing := _inst(instrument, _instrument_mesh(1.0, 0.045), _trim)
	housing.name = "GraphiteHousing"
	var lip := _inst(instrument, _instrument_mesh(0.924, 0.011), _machined)
	lip.position.z = 0.023
	var screen := _led("#170f12", "#221719", 0.38)
	var glass := _inst(instrument, _instrument_mesh(0.861, 0.008), screen)
	glass.name = "SmokedGlass"
	glass.position.z = 0.029
	_speed_digits = _instrument_label(instrument, "SpeedReadout", "000",
		Vector2(0.017, 0.007), 40, Color("#fff0dc"))
	_speed_gear = _instrument_label(instrument, "DriveMode", "N",
		Vector2(-0.075, -0.002), 23, Color("#b9b1a7"))
	_instrument_label(instrument, "Unit", "km/h", Vector2(0.020, -0.031), 16, Color("#c8baad"))
	for sign: float in [-1.0, 1.0]:
		var key := _inst(instrument, _cylinder(0.005, 0.005, 0.003, 8), _machined)
		key.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sign * 0.101, 0.027, 0.034))


static func _instrument_label(parent: Node3D, id: String, value: String,
		offset: Vector2, size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = id
	label.position = Vector3(offset.x, offset.y, 0.036)
	label.text = value
	label.font_size = size
	label.pixel_size = 0.0014
	label.outline_size = 0
	label.modulate = color
	parent.add_child(label)
	return label


static func _instrument_mesh(scale_factor: float, thickness: float) -> ArrayMesh:
	# Octagonal cross-section, with a front bevel rather than a flat card.
	var perimeter := PackedVector2Array([Vector2(-0.096, 0.058), Vector2(0.094, 0.058),
		Vector2(0.116, 0.037), Vector2(0.116, -0.033), Vector2(0.095, -0.055),
		Vector2(-0.095, -0.055), Vector2(-0.116, -0.034), Vector2(-0.116, 0.038)])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := PackedVector3Array()
	var edge := PackedVector3Array()
	var front := PackedVector3Array()
	for p: Vector2 in perimeter:
		back.append(Vector3(p.x * 0.91 * scale_factor, p.y * 0.91 * scale_factor, -thickness * 0.5))
		edge.append(Vector3(p.x * scale_factor, p.y * scale_factor, thickness * 0.13))
		front.append(Vector3(p.x * 0.95 * scale_factor, p.y * 0.95 * scale_factor, thickness * 0.5))
	for i: int in perimeter.size():
		var j := (i + 1) % perimeter.size()
		for tri: Array in [[back[j], back[i], edge[i]], [back[j], edge[i], edge[j]],
				[edge[j], edge[i], front[i]], [edge[j], front[i], front[j]],
				[Vector3(0.0, 0.0, thickness * 0.5), front[i], front[j]],
				[Vector3(0.0, 0.0, -thickness * 0.5), back[j], back[i]]]:
			tool.set_smooth_group(-1)
			for pos: Vector3 in tri:
				tool.set_uv(Vector2(pos.x * 4.0 + 0.5, pos.y * 7.0 + 0.5))
				tool.add_vertex(pos)
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()


func _assemble_drivers_seat() -> void:
	var seat := Node3D.new()
	seat.name = "BucketSeat"
	_shell.add_child(seat)
	_seat_hip = _mount_point(seat, &"SeatHip", COCKPIT_HIP)
	# Fixed pan and a firm anatomical back. One continuous chair shell under
	# the upholstery, with a supported seat base instead of an overlapping blob.
	var base := Kit.shell([Vector4(-0.065, 0.126, 0.632, 0.669),
		Vector4(0.038, 0.251, 0.618, 0.718), Vector4(0.206, 0.274, 0.585, 0.676),
		Vector4(0.355, 0.282, 0.576, 0.666), Vector4(0.517, 0.257, 0.597, 0.682),
		Vector4(0.655, 0.217, 0.626, 0.674), Vector4(0.716, 0.124, 0.634, 0.662)], 0.49, 0.59)
	var cushion := _inst(seat, base, _upholstery)
	cushion.name = "SeatCushion"
	var profile := Kit.sampled_profile([
		Vector4(0.626, 0.124, 0.573, 0.749), Vector4(0.678, 0.235, 0.555, 0.790),
		Vector4(0.755, 0.248, 0.578, 0.815), Vector4(0.844, 0.231, 0.638, 0.850),
		Vector4(0.924, 0.205, 0.694, 0.881), Vector4(0.981, 0.174, 0.730, 0.897),
		Vector4(1.050, 0.163, 0.755, 0.905), Vector4(1.106, 0.134, 0.784, 0.916),
		Vector4(1.150, 0.062, 0.822, 0.906), Vector4(1.161, 0.021, 0.851, 0.878),
	])
	_mount_point(seat, &"SeatBackLower", Kit.seat_frame(profile, 0.84, 0.0, 0.031).origin)
	_mount_point(seat, &"SeatBackUpper", Kit.seat_frame(profile, 0.966, 0.0, 0.028).origin)
	var seatback := _inst(seat, Kit.bucket_back(profile), _trim)
	seatback.name = "SculptedBucketBack"
	var pad := _inst(seat, Kit.seat_pad(profile, Vector4(0.653, 0.989, -1.04, 1.04), 0.026), _upholstery)
	pad.name = "LumbarCushion"
	var neck := _inst(seat, Kit.seat_pad(profile, Vector4(0.998, 1.143, -0.82, 0.82), 0.024), _uplift_trim)
	neck.name = "HeadrestCushion"
	for sign: float in [-1.0, 1.0]:
		var seam := PackedVector3Array()
		for i: int in 19:
			var t := float(i) / 18.0
			var theta := sign * (0.92 + sin(PI * t) * 0.085)
			seam.append(Kit.seat_frame(profile, lerpf(0.690, 0.970, t), theta, 0.034).origin)
		_inst(seat, Kit.tube(seam, 0.0035, 7), _uplift_trim)
		_wire([Vector3(0.22 * sign, 0.615, 0.275), Vector3(0.229 * sign, 0.639, 0.471),
			Vector3(0.221 * sign, 0.650, 0.684)], 0.015, _trim)


func _assemble_steering_wheel() -> void:
	var column := Node3D.new()
	column.name = "SteeringColumn"
	column.transform = Transform3D(Basis(Vector3.RIGHT, COCKPIT_STEERING_RAKE), COCKPIT_STEERING_CENTER)
	_shell.add_child(column)
	# The fixed shaft genuinely runs forward and down from the rim's axis
	# into the seated side of the dashboard. The old assembly started over
	# the hood; this axis and the wheel are behind the instruments now.
	var bulkhead := column.position - column.basis.z * 0.302
	# A recessed collar connects directly to the center of the driver's console.
	_wire([Vector3(0.0, 0.849, -0.322), Vector3(0.0, 0.901, -0.322),
		bulkhead + Vector3(0.0, -0.013, 0.008), bulkhead], 0.048, _carbon, 14)
	var gaiter := _inst(column, _cylinder(0.044, 0.055, 0.084, 18), _trim)
	gaiter.rotation.x = PI * 0.5
	gaiter.position.z = -0.260
	var shaft := _inst(column, _cylinder(0.026, 0.034, 0.220, 20), _trim)
	shaft.rotation.x = PI * 0.5
	shaft.position.z = -0.145
	var collar := _inst(column, _cylinder(0.057, 0.062, 0.065, 22), _machined)
	collar.rotation.x = PI * 0.5
	collar.position.z = -0.028
	_steering_wheel = Node3D.new()
	_steering_wheel.name = "SteeringWheel"
	column.add_child(_steering_wheel)
	# Stable rig targets at the centre of the gloves' palms on the wheel.
	# The axis convention is +Z toward the driver, +Y toward the rim's top.
	# They are true children of the rotating assembly, not projected overlays.
	_grip_left = _mount_steering_grip(&"GripLeft", -1.0)
	_grip_right = _mount_steering_grip(&"GripRight", 1.0)
	# One geometrically circular leather rim, with a uniformly round section;
	# no flat bottom or thick cosmetic blocks over the two real palm contacts.
	var leather := TorusMesh.new()
	leather.inner_radius = RIM_RADIUS - RIM_SECTION
	leather.outer_radius = RIM_RADIUS + RIM_SECTION
	leather.rings = 80
	leather.ring_segments = 22
	var rim := _inst(_steering_wheel, leather, _steering_leather)
	rim.name = "RimLeather"
	rim.rotation.x = PI * 0.5
	rim.position.z = RIM_DEPTH
	var spokes := _inst(_steering_wheel, Kit.steering_spokes(), _steering_spoke_finish)
	spokes.name = "ForgedSpokes"
	var marker := PackedVector3Array()
	for i: int in 9:
		marker.append(_steering_rim_point(lerpf(-0.067, 0.067, float(i) / 8.0)))
	var top_mark := _inst(_steering_wheel, Kit.tube(marker, RIM_SECTION + 0.0008, 12), _rim_stitch)
	top_mark.name = "CenterMark"
	_assemble_rim_thread()
	var horn := _inst(_steering_wheel, _cylinder(0.047, 0.059, 0.032, 24), _carbon)
	horn.name = "HornHub"
	horn.rotation.x = PI * 0.5
	horn.position.z = 0.009
	var inset := _inst(_steering_wheel, _cylinder(0.033, 0.037, 0.008, 24), _trim)
	inset.rotation.x = PI * 0.5
	inset.position.z = 0.028
	var badge := TorusMesh.new()
	badge.inner_radius = 0.023
	badge.outer_radius = 0.026
	badge.rings = 32
	badge.ring_segments = 7
	var red_ring := _inst(_steering_wheel, badge, _accent)
	red_ring.rotation.x = PI * 0.5
	red_ring.position.z = 0.032


func _assemble_rim_thread() -> void:
	# Thin thread runs just inside the face of the padded tube; it is one
	# lightweight mesh rather than extra individual pieces in the scene.
	var thread := SurfaceTool.new()
	thread.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in 54:
		var angle := float(index) / 54.0 * TAU
		var line := PackedVector3Array()
		for i: int in 4:
			var t := float(i) / 3.0
			var a := angle + lerpf(-0.021, 0.021, t)
			var from_center := lerpf(0.170, 0.174, t)
			line.append(Vector3(sin(a) * from_center, cos(a) * from_center, 0.0358))
		thread.append_from(Kit.tube(line, 0.00095, 5), 0, Transform3D.IDENTITY)
	var stitch := _inst(_steering_wheel, thread.commit(), _rim_stitch)
	stitch.name = "RedLeatherThread"


func _mount_steering_grip(label: StringName, side: float) -> Node3D:
	# Wheel-local +Z faces the driver. Put the palm under and behind the
	# rubber, with the fingers rising towards the dashboard around the rim.
	var position_on_rim := _steering_rim_point(side * GRIP_STATION)
	var grip := _mount_point(_steering_wheel, label,
		position_on_rim + Vector3(0.0, -0.019, PALM_CLEARANCE))
	var along_fingers := Vector3(-side * 0.095, 0.49, -0.865).normalized()
	var palm_normal := Vector3(-side * 0.06, 0.84, -0.54).slide(along_fingers).normalized()
	var knuckle_normal := -palm_normal
	grip.basis = Basis(along_fingers.cross(knuckle_normal), along_fingers, knuckle_normal)
	return grip


func _assemble_pedals() -> void:
	for is_right: bool in [false, true]:
		var side := 1.0 if is_right else -1.0
		# Contact markers reference the ankle. The actual pedal aligns below
		# that joint, down in the recessed footwell rather than at hip level.
		var ankle := _mount_point(_shell, &"PedalRight" if is_right else &"PedalLeft",
			Vector3(side * 0.142, 0.462, -0.347))
		var bracket := _mount_point(ankle, &"PedalSurface", Vector3(0.0, -0.069, -0.020))
		bracket.rotation.x = -0.51
		var width := 0.035 if is_right else 0.047
		var face := Kit.shell([Vector4(-0.058, width * 0.55, -0.013, -0.001),
			Vector4(-0.041, width, -0.015, 0.016), Vector4(0.037, width, -0.015, 0.014),
			Vector4(0.057, width * 0.55, -0.013, 0.002)], 0.48, 0.55)
		_inst(bracket, face, _trim)
		for tread: int in 3:
			var z := -0.026 + float(tread) * 0.024
			var beam := PackedVector3Array([
				Vector3(-width * 0.77, 0.012, z),
				Vector3(0.0, 0.017, z),
				Vector3(width * 0.77, 0.012, z)])
			_inst(bracket, Kit.tube(beam, 0.004, 7), _machined)
		_wire([Vector3(side * 0.142, 0.350, -0.371),
			Vector3(side * 0.142, 0.372, -0.376), ankle.position + bracket.position], 0.014, _carbon)


func _mount_point(parent: Node3D, label: StringName, local: Vector3) -> Node3D:
	var marker := Node3D.new()
	marker.name = label
	marker.position = local
	parent.add_child(marker)
	return marker


func get_steering_grip(left: bool) -> Node3D:
	return _grip_left if left else _grip_right


func get_seat_hip() -> Node3D:
	return _seat_hip


func _steering_rim_point(angle: float) -> Vector3:
	return Vector3(sin(angle) * RIM_RADIUS, cos(angle) * RIM_RADIUS, RIM_DEPTH)


func _assemble_wheel_art() -> void:
	_wheel_meshes.append(Kit.wheel_profile([
		Vector2(0.171, 0.206), Vector2(0.176, 0.227), Vector2(0.184, 0.252),
		Vector2(0.187, 0.275), Vector2(0.176, 0.299), Vector2(0.159, 0.322),
		Vector2(0.136, 0.339), Vector2(0.107, 0.345), Vector2(0.068, 0.348),
		Vector2(0, 0.349), Vector2(-0.068, 0.348), Vector2(-0.107, 0.345),
		Vector2(-0.136, 0.339), Vector2(-0.159, 0.322), Vector2(-0.176, 0.299),
		Vector2(-0.187, 0.275), Vector2(-0.184, 0.252), Vector2(-0.176, 0.227), Vector2(-0.171, 0.206),
	]))
	_wheel_materials.append(_rubber)
	_wheel_meshes.append(Kit.tread(TIRE_RADIUS))
	_wheel_materials.append(_rubber)
	_wheel_meshes.append(Kit.wheel_profile([Vector2(0.107, 0.012), Vector2(0.110, 0.114),
		Vector2(0.126, 0.183), Vector2(0.159, 0.198), Vector2(0.174, 0.213),
		Vector2(0.168, 0.227), Vector2(0.152, 0.230), Vector2(-0.132, 0.215),
		Vector2(-0.154, 0.196), Vector2(-0.150, 0.018)]))
	_wheel_materials.append(_trim)
	_wheel_meshes.append(Kit.wheel_profile([Vector2(0.168, 0.202), Vector2(0.180, 0.210),
		Vector2(0.181, 0.216), Vector2(0.175, 0.224), Vector2(0.169, 0.224)]))
	_wheel_materials.append(_machined)
	_wheel_meshes.append(Kit.spokes())
	_wheel_materials.append(_trim)
	_wheel_meshes.append(Kit.wheel_profile([Vector2(0.211, 0.002), Vector2(0.210, 0.035),
		Vector2(0.202, 0.052), Vector2(0.191, 0.059), Vector2(0.169, 0.069), Vector2(0.151, 0.067)]))
	_wheel_materials.append(_accent)
	_detail_meshes["spring"] = Kit.spring()


func _new_corner(side: float, axle: float) -> void:
	var rig := WheelRig.new()
	rig.side = side
	rig.rest = Vector3(0.779 * side, REST_HEIGHT, axle)
	rig.hub = Node3D.new()
	rig.hub.name = ("LF" if side < 0.0 else "RF") if axle < 0.0 else ("LR" if side < 0.0 else "RR")
	rig.hub.position = rig.rest
	_shell.add_child(rig.hub)
	rig.spinner = Node3D.new()
	rig.spinner.name = "WheelRotation"
	rig.hub.add_child(rig.spinner)
	var hub_art := Node3D.new()
	hub_art.rotation.y = PI if side < 0.0 else 0.0
	rig.spinner.add_child(hub_art)
	for i: int in _wheel_meshes.size():
		_inst(hub_art, _wheel_meshes[i], _wheel_materials[i])
	_batch(Kit.fender(side, axle, false), Transform3D.IDENTITY, _paint)
	_batch(Kit.fender(side, axle, true), Transform3D.IDENTITY, _trim)
	_batch(Kit.fender_lip(side, axle), Transform3D.IDENTITY, _trim)
	_batch(Kit.crescent_plate(side, axle), Transform3D.IDENTITY, _arch_enamel)
	_batch(Kit.fender_crimson_inlay(side, axle), Transform3D.IDENTITY, _accent)

	var forward := 1.0 if axle < 0.0 else -1.0
	# Laminated wheel arches brace into the shell at each end; this also
	# finishes the visible seam around what would otherwise be a loose ribbon.
	_wire([Vector3(side * 0.50, 0.494, axle + 0.452),
		Vector3(side * 0.547, 0.537, axle + 0.439), Vector3(side * 0.604, 0.563, axle + 0.424)],
		0.037, _trim)
	_wire([Vector3(side * 0.48, 0.490, axle - 0.461),
		Vector3(side * 0.540, 0.538, axle - 0.442), Vector3(side * 0.593, 0.552, axle - 0.423)],
		0.039, _trim)
	# Pull the full spring into the open gap between the arches. A separate
	# forged rocker transmits hub motion instead of piercing the fender.
	rig.top = Vector3(0.646 * side, 0.819, axle + 0.568 * forward)
	rig.rocker_anchor = Vector3(0.756 * side, 0.014, axle + 0.449 * forward)
	rig.arm_front_anchor = Vector3(0.382 * side, 0.386, axle - 0.231)
	rig.arm_rear_anchor = Vector3(0.385 * side, 0.391, axle + 0.214)
	var weight_pedestal_end := rig.top + Vector3(-side * 0.16, -0.153, forward * 0.042)
	_wire([weight_pedestal_end, rig.top], 0.048, _trim)
	_wire([rig.top + Vector3(-side * 0.18, -0.145, -forward * 0.113),
		rig.top + Vector3(-side * 0.029, -0.024, -forward * 0.040)],
		0.024, _machined)
	rig.shock = Node3D.new()
	rig.shock.name = "Coilover%s" % rig.hub.name
	_shell.add_child(rig.shock)
	_inst(rig.shock, _detail_meshes["spring"], _accent)
	var sleeve := _inst(rig.shock, _cylinder(0.045, 0.049, 0.54, 16), _trim)
	sleeve.position.y = 0.172
	var rod := _inst(rig.shock, _cylinder(0.021, 0.023, 0.74, 16), _machined)
	rod.position.y = -0.105
	var perch := _inst(rig.shock, _cylinder(0.079, 0.066, 0.060, 18), _machined)
	perch.position.y = 0.421
	var lower := _inst(rig.shock, _cylinder(0.059, 0.071, 0.082, 18), _machined)
	lower.position.y = -0.402
	rig.arm_front = _inst(_shell, _cylinder(0.026, 0.034, 1.0, 9), _trim)
	rig.arm_rear = _inst(_shell, _cylinder(0.030, 0.041, 1.0, 9), _machined)
	rig.rocker = _inst(_shell, _cylinder(0.028, 0.041, 1.0, 12), _trim)
	_wheels.append(rig)
	_pose_suspension(rig)


func _pose_suspension(rig: WheelRig) -> void:
	rig.hub.position = Vector3(rig.rest.x, rig.corner_y, rig.rest.z)
	var lower := rig.rocker_anchor + Vector3(0.0, rig.corner_y, 0.0)
	_connect_strut(rig.shock, lower, rig.top)
	var joint := rig.hub.position + Vector3(-rig.side * 0.115, -0.025, 0)
	_connect_strut(rig.arm_front, rig.arm_front_anchor, joint)
	_connect_strut(rig.arm_rear, rig.arm_rear_anchor, joint)
	_connect_strut(rig.rocker, joint + Vector3(0.0, -0.031, 0.0), lower)


func _connect_strut(node: Node3D, bottom: Vector3, top: Vector3) -> void:
	var axis := top - bottom
	var length := maxf(0.05, axis.length())
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, axis.normalized())).scaled_local(Vector3(1, length, 1)),
		(top + bottom) * 0.5)


func update_drive(delta: float, speed: float, steering: float, floor_normal: Vector3,
		road_speed: float = NAN) -> void:
	_steer = lerpf(_steer, -steering * STEER_ANGLE, 1.0 - exp(-11.0 * delta))
	_g_force = lerpf(_g_force, clampf((speed - _speed_previous) / maxf(0.001, delta), -12.0, 12.0),
		1.0 - exp(-6.0 * delta))
	_speed_previous = speed
	var measured := speed if is_nan(road_speed) else road_speed
	var kmh := roundi(absf(measured) * 3.6)
	if kmh != _speed_displayed:
		_speed_displayed = kmh
		_speed_digits.text = "%03d" % kmh
	var mode := "N" if kmh == 0 else ("R" if measured < 0.0 else "D")
	if mode != _speed_gear_displayed:
		_speed_gear_displayed = mode
		_speed_gear.text = mode
		_speed_gear.modulate = Color("#ffad99") if mode == "R" else Color("#d8c5ab")
	var floor_local := global_basis.inverse() * floor_normal
	var blend := 1.0 - exp(-7.5 * delta)
	var track_pitch := atan2(floor_local.z, floor_local.y) * 0.77
	var track_roll := -atan2(floor_local.x, floor_local.y) * 0.72
	if _wheels.size() == 4 and _wheels.all(func(rig: WheelRig) -> bool: return rig.has_ground):
		var fore_ground := (_wheels[0].ground_y + _wheels[2].ground_y) * 0.5
		var aft_ground := (_wheels[1].ground_y + _wheels[3].ground_y) * 0.5
		var left_ground := (_wheels[0].ground_y + _wheels[1].ground_y) * 0.5
		var right_ground := (_wheels[2].ground_y + _wheels[3].ground_y) * 0.5
		# Nas cristas o contato da cápsula pode pular de uma face para outra.
		# Use também o plano entre rodas para não suspender um eixo inteiro.
		track_pitch = lerpf(track_pitch, atan2(fore_ground - aft_ground, REAR_AXLE - FRONT_AXLE), 0.62)
		track_roll = lerpf(track_roll, atan2(right_ground - left_ground, 1.558), 0.55)
	var target_pitch := track_pitch + _g_force * 0.0046
	var target_roll := track_roll - _steer * absf(speed) * 0.0092
	_shell.rotation.x = lerpf(_shell.rotation.x, clampf(target_pitch, -0.32, 0.32), blend)
	_shell.rotation.z = lerpf(_shell.rotation.z, clampf(target_roll, -0.24, 0.24), blend)
	_steering_wheel.rotation.z = _steer * WHEEL_TURN_RATIO
	# Faça a leitura depois de inclinar a carroceria, na posição atual do pneu.
	# Quatro raios curtos para o único Sabiá; a cápsula física continua movendo o jogo.
	_sample_terrain()
	var vertical := maxf(0.80, _shell.basis.y.y)
	var old_heave := _shell.position.y
	var required_heave := 0.0
	for rig: WheelRig in _wheels:
		if rig.has_ground:
			required_heave = maxf(required_heave,
				old_heave + (rig.contact_y - REST_HEIGHT - COMPRESSION + CONTACT_GAP) / vertical)
	required_heave = minf(required_heave, MAX_SHELL_HEAVE)
	var heave := maxf(required_heave, lerpf(old_heave, required_heave, 1.0 - exp(-9.0 * delta)))
	_shell.position.y = heave
	for rig: WheelRig in _wheels:
		var local_contact := rig.contact_y - (heave - old_heave) * vertical
		var desired := clampf(local_contact, REST_HEIGHT - DROOP, REST_HEIGHT + COMPRESSION)
		rig.suspension_velocity += ((desired - rig.corner_y) * 143.0 - 17.0 * rig.suspension_velocity) * delta
		rig.corner_y = clampf(rig.corner_y + rig.suspension_velocity * delta,
			REST_HEIGHT - DROOP, REST_HEIGHT + COMPRESSION)
		# Batente de contato: a roda pode descer com amortecimento, mas não
		# pode atrasar em uma rampa ascendente a ponto de furar o asfalto.
		if rig.has_ground and rig.corner_y < desired - CONTACT_GAP:
			rig.corner_y = desired - CONTACT_GAP
			rig.suspension_velocity = maxf(0.0, rig.suspension_velocity)
		rig.angle = fposmod(rig.angle - speed * delta / TIRE_RADIUS, TAU)
		rig.spinner.rotation.x = rig.angle
		if rig.rest.z < 0.0:
			var inner := signf(_steer) == -rig.side
			rig.hub.rotation.y = _steer * (1.13 if inner else 0.89)
		_pose_suspension(rig)


func _sample_terrain() -> void:
	var space := get_world_3d().direct_space_state
	for rig: WheelRig in _wheels:
		var column := _shell.to_global(Vector3(rig.rest.x, 0.0, rig.rest.z))
		_ray.from = column + Vector3.UP * 0.78
		_ray.to = column + Vector3.DOWN * 0.67
		var hit := space.intersect_ray(_ray)
		rig.has_ground = not hit.is_empty()
		if not rig.has_ground:
			rig.contact_y = REST_HEIGHT - DROOP
		else:
			var ground: Vector3 = hit["position"]
			rig.ground_y = ground.y
			rig.contact_y = _shell.to_local(ground + Vector3.UP * TIRE_RADIUS).y


func _panel(stations: Array[Vector4], material: StandardMaterial3D, w := 0.66, h := 0.83) -> void:
	_batch(Kit.shell(stations, w, h), Transform3D.IDENTITY, material)


func _wire(points: Array[Vector3], radius: float, material: StandardMaterial3D, sides := 10) -> void:
	_batch(Kit.tube(_spline(points), radius, sides), Transform3D.IDENTITY, material)


func _spline(points: Array[Vector3]) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i: int in range(points.size() - 1):
		var p0 := points[maxi(0, i - 1)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(i + 2, points.size() - 1)]
		for j: int in 5:
			result.append(p1.cubic_interpolate(p2, p0, p3, float(j) / 5.0))
	result.append(points[-1])
	return result


func _batch(mesh: Mesh, at: Transform3D, mat: Material) -> void:
	if not _batches.has(mat):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[mat] = tool
	var cache: SurfaceTool = _batches[mat]
	cache.append_from(mesh, 0, at)


func _flush_batches() -> void:
	for material: Material in _batches:
		var tool: SurfaceTool = _batches[material]
		_inst(_shell, tool.commit(), material)
	_batches.clear()


func _inst(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	parent.add_child(part)
	return part


func _cylinder(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var key := Vector4(top, bottom, height, sides)
	if not _detail_meshes.has(key):
		var part := CylinderMesh.new()
		part.top_radius = top
		part.bottom_radius = bottom
		part.height = height
		part.radial_segments = sides
		part.rings = 0
		_detail_meshes[key] = part
	return _detail_meshes[key] as CylinderMesh


func _surface(material: StandardMaterial3D, normal: Texture2D, repeat: float, relief: float) -> void:
	material.normal_enabled = true
	material.normal_texture = normal
	material.normal_scale = relief
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * repeat
	material.uv1_triplanar_sharpness = 3.5
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


func _mat(hex: String, metal: float, rough: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(hex)
	material.metallic = metal
	material.roughness = rough
	return material


func _led(base: String, color: String, energy: float) -> StandardMaterial3D:
	var mat := _mat(base, 0.12, 0.31)
	mat.emission_enabled = true
	mat.emission = Color(color)
	mat.emission_energy_multiplier = energy
	return mat
