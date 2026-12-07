class_name AuroraPassage
extends Interactable
## Uma eclusa física em cada ponta do acesso da Terra. Não faz parte da
## seleção de planetas e preserva objetivos ao atravessar a mudança de cena.
const SURFACE := &"earth_frontier"
const STATION := &"estacao_aurora"
const INGRESS := &"aurora_ingress"
const RETURN := &"aurora_surface_return"
const EARTH_CLAIMS := &"aurora_earth_claims"
const CHECKPOINT := &"aurora_checkpoint"

var _world: WorldRoot
var _outbound := false
var _screen: StandardMaterial3D
var _caption: Label3D
var _poll := 0.0
var _last_caption := ""


static func mount(world: WorldRoot, at: Transform3D, outbound: bool) -> AuroraPassage:
	var gate := AuroraPassage.new()
	gate.name = &"AuroraExitGate" if outbound else &"AuroraEntryGate"
	gate._world = world
	gate._outbound = outbound
	gate.interaction_id = &"aurora_exit" if outbound else &"aurora_enter"
	gate.kind = Interactable.KIND_TERMINAL
	world.add_child(gate)
	gate.global_transform = at.translated_local(Vector3.UP * 1.08)
	return gate


static func register_surface_spawn(world: WorldRoot, at: Vector3, face: Vector3) -> void:
	var spawn := SpawnPoint.new()
	spawn.name = &"AuroraSurfaceSpawn"
	spawn.spawn_id = RETURN
	world.add_child(spawn)
	spawn.global_transform = Transform3D(Basis.IDENTITY, at).looking_at(Vector3(face.x, at.y, face.z))


func _ready() -> void:
	super()
	var prompt_zone := CollisionShape3D.new()
	var radius := SphereShape3D.new()
	radius.radius = 0.64
	prompt_zone.shape = radius
	prompt_zone.position.z = 0.09
	add_child(prompt_zone)
	var housing := StandardMaterial3D.new()
	housing.albedo_color = Color("#26383f")
	housing.roughness = 0.62
	housing.metallic = 0.32
	_panel(Vector3(0.42, 0.49, 0.16), Vector3.ZERO, housing)
	_panel(Vector3(0.12, 0.74, 0.13), Vector3(0, -0.64, 0.0), housing)
	_screen = StandardMaterial3D.new()
	_screen.emission_enabled = true
	_screen.emission_energy_multiplier = 0.35
	_screen.roughness = 0.37
	_panel(Vector3(0.33, 0.34, 0.027), Vector3(0, 0.038, 0.090), _screen)
	var icon := Label3D.new()
	icon.text = "↥" if _outbound else "A–07"
	icon.font_size = 36
	icon.pixel_size = 0.004
	icon.position = Vector3(0.0, 0.043, 0.105)
	icon.outline_size = 0
	icon.modulate = Color("#172e33")
	add_child(icon)
	_caption = Label3D.new()
	_caption.font_size = 31
	_caption.pixel_size = 0.005
	_caption.position = Vector3(0, 0.42, 0.02)
	_caption.visibility_range_end = 12.0
	_caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_caption.outline_size = 7
	add_child(_caption)
	_refresh_panel()


func can_interact(by: Node) -> bool:
	return super(by) and is_instance_valid(_world) and is_instance_valid(_world.player) \
		and by == _world.player and not _world.player.is_dead() \
		and not _world.player.is_riding_exploration_vehicle() \
		and GameManager.state == GameState.Id.GAMEPLAY and not SceneManager.is_changing_scene()


func interact(by: Node) -> void:
	if not can_interact(by) or _surface_busy():
		_refresh_panel()
		return
	super(by)


func _on_interacted(_by: Node) -> void:
	var destination := SURFACE if _outbound else STATION
	var spec := DataRegistry.get_definition(SceneDefinition.CATEGORY, destination) as SceneDefinition
	if spec == null or not ResourceLoader.exists(spec.scene_path, "PackedScene"):
		_caption.text = "Eclusa indisponível"
		return
	var earth := _transient(EARTH_CLAIMS)
	var progress := _transient(CHECKPOINT)
	if _outbound:
		var objectives := _world.get_node_or_null(^"SectorObjectives")
		if objectives != null and objectives.has_method(&"capture_checkpoint"):
			progress = objectives.call(&"capture_checkpoint")
	else:
		var director := _earth_director()
		if director != null:
			earth = director.record.capture_state()
	if SaveManager.get_active_slot() >= 0:
		GameManager.save_progress()
	SceneManager.change_scene(destination, {
		&"spawn_id": RETURN if _outbound else INGRESS,
		EARTH_CLAIMS: earth,
		CHECKPOINT: progress,
	})


func _physics_process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.25
		_refresh_panel()


func _surface_busy() -> bool:
	if _outbound:
		return false
	var director := _earth_director()
	return director != null and director.mission_runner != null and director.mission_runner.is_running()


func _earth_director() -> EarthActivityDirector:
	return _world.get_node_or_null(^"EarthActivities") as EarthActivityDirector if is_instance_valid(_world) else null


func _refresh_panel() -> void:
	if not is_instance_valid(_caption):
		return
	var locked := _surface_busy()
	var msg := "Conclua a atividade na superfície" if locked else ("Voltar à superfície" if _outbound else "Entrar na Estação Aurora")
	if msg == _last_caption:
		return
	_last_caption = msg
	prompt_text = msg
	_caption.text = msg
	var color := Color("#f7ae67") if locked else Color("#97e7e0")
	_caption.modulate = color
	_screen.albedo_color = color
	_screen.emission = color


func _transient(key: StringName) -> Dictionary:
	var value: Variant = SceneManager.get_scene_param(key, {})
	return value.duplicate(true) if value is Dictionary else {}


func _panel(size: Vector3, center: Vector3, material: Material) -> void:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.position = center
	view.material_override = material
	add_child(view)
