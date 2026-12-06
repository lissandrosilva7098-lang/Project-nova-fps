class_name CollectorGate
extends Interactable
## The service elevator connects two physical scenes. Its shaft is never a flight destination.

const SURFACE := &"earth_frontier"
const CHAMBER := &"varzea_collector"
const ENTER_AT := &"varzea_collector_entry"
const RETURN_AT := &"varzea_collector_return"
const ECHO_ID := &"earth_cobalto_echo"
const SNAPSHOT := &"collector_earth_claims"
const PANEL_SIZE := Vector3(0.43, 0.58, 0.18)
const LOCKED_COLOR := Color("#f4b976")
const READY_COLOR := Color("#9be5e8")

var _world: WorldRoot
var _outbound := false
var _status: Label3D
var _screen: StandardMaterial3D
var _poll_remaining := 0.0


## Mount next to the actual hatch, with the Area3D centered at chest height.
static func mount(world: WorldRoot, anchor: Transform3D, outbound: bool) -> CollectorGate:
	var gate := CollectorGate.new()
	gate._world = world
	gate._outbound = outbound
	gate.name = "CollectorExitGate" if outbound else "CollectorEntryGate"
	gate.interaction_id = &"varzea_collector_exit" if outbound else &"varzea_collector_enter"
	gate.kind = Interactable.KIND_TERMINAL
	world.add_child(gate)
	gate.global_transform = anchor
	gate.position.y += 1.02
	return gate


## The surface registers the return point before WorldRoot spawns the player.
static func mark_surface_spawn(world: WorldRoot, point: Vector3, face: Vector3) -> void:
	var spawn := SpawnPoint.new()
	spawn.name = "CollectorSurfaceSpawn"
	spawn.spawn_id = RETURN_AT
	world.add_child(spawn)
	var target := Vector3(face.x, point.y, face.z)
	spawn.global_transform = Transform3D(Basis.IDENTITY, point).looking_at(target, Vector3.UP)


func _ready() -> void:
	super()
	var touch_shape := CollisionShape3D.new()
	var area := SphereShape3D.new()
	area.radius = 0.85
	touch_shape.shape = area
	add_child(touch_shape)
	var enclosure := MeshInstance3D.new()
	var shell := BoxMesh.new()
	shell.size = PANEL_SIZE
	enclosure.mesh = shell
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#2c444f")
	metal.metallic = 0.67
	metal.roughness = 0.43
	enclosure.material_override = metal
	add_child(enclosure)
	_mount_piece(Vector3(0.16, 0.78, 0.17), Vector3(0.0, -0.57, 0.0), metal)
	_mount_piece(Vector3(0.49, 0.09, 0.34), Vector3(0.0, -0.975, 0.0), metal)
	var panel := MeshInstance3D.new()
	var glass := BoxMesh.new()
	glass.size = Vector3(0.31, 0.42, 0.025)
	panel.mesh = glass
	panel.position.z = 0.10
	_screen = StandardMaterial3D.new()
	_screen.emission_enabled = true
	_screen.emission_energy_multiplier = 0.42
	panel.material_override = _screen
	add_child(panel)
	_status = Label3D.new()
	_status.font_size = 30
	_status.pixel_size = 0.0051
	_status.position.y = 0.64
	_status.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status.outline_size = 6
	_status.visibility_range_end = 11.0
	add_child(_status)
	_refresh_prompt()


func _mount_piece(size: Vector3, offset: Vector3, metal: Material) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.material_override = metal
	part.position = offset
	add_child(part)


func _physics_process(delta: float) -> void:
	_poll_remaining -= delta
	if _poll_remaining <= 0.0:
		_poll_remaining = 0.25
		_refresh_prompt()


func can_interact(by: Node) -> bool:
	return super(by) and is_instance_valid(_world) and is_instance_valid(_world.player) \
		and by == _world.player and not _world.player.is_dead() and not SceneManager.is_changing_scene() \
		and GameManager.state == GameState.Id.GAMEPLAY


func has_access() -> bool:
	if _outbound:
		return true
	var director := _earth_director()
	return director != null and director.record.has_claimed(ECHO_ID) \
		and (director.mission_runner == null or not director.mission_runner.is_running())


## Guard inside interact(), too, so locked use never emits a success signal,
## and cannot trigger a future mission objective by touching the locked panel.
func interact(by: Node) -> void:
	if not can_interact(by):
		return
	if not has_access():
		_refresh_prompt()
		return
	super(by)


func _on_interacted(_by: Node) -> void:
	var target := SURFACE if _outbound else CHAMBER
	var scene := DataRegistry.get_definition(SceneDefinition.CATEGORY, target) as SceneDefinition
	if scene == null or not ResourceLoader.exists(scene.scene_path, "PackedScene"):
		_status.text = "Elevador temporariamente indisponível"
		return
	var retained: Dictionary = {}
	if _outbound:
		var previous: Variant = SceneManager.get_scene_param(SNAPSHOT, {})
		if previous is Dictionary:
			retained = previous
	else:
		var director := _earth_director()
		if director != null:
			retained = director.record.capture_state()
	# Do not create a new slot or destroy an unreadable one.
	if SaveManager.get_active_slot() >= 0:
		GameManager.save_progress()
	SceneManager.change_scene(target, {
		&"spawn_id": RETURN_AT if _outbound else ENTER_AT,
		SNAPSHOT: retained,
	})


func _earth_director() -> EarthActivityDirector:
	return _world.get_node_or_null(^"EarthActivities") as EarthActivityDirector if is_instance_valid(_world) else null


func _refresh_prompt() -> void:
	var access_granted := has_access()
	var tint := READY_COLOR if access_granted else LOCKED_COLOR
	if access_granted:
		prompt_text = "Elevador • voltar à Várzea" if _outbound else "Elevador • descer ao coletor"
	else:
		var director := _earth_director()
		prompt_text = "Conclua a atividade atual" if director != null and director.record.has_claimed(ECHO_ID) \
			else "Acesso bloqueado • conclua Eco da Várzea"
	_status.text = prompt_text
	_status.modulate = tint
	_screen.albedo_color = tint
	_screen.emission = tint
