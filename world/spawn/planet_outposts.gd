extends Node3D
## Environmental encounters anchored to visible, authored bases.
## Enter/leave hysteresis, deterministic sockets and one spawn per tick keep
## flight setup cheap. Defeated slots stay empty until the next world visit.

const ACTIVATION_RADIUS := 47.0
const RETIRE_RADIUS := 71.0
const MAX_ACTIVE := 12
const TICK_SECONDS := 0.085
const MIN_VISITOR_DISTANCE := 8.0
const SOCKET_FALLBACKS: Array[Vector2] = [
	Vector2.ZERO, Vector2(0.95, 0), Vector2(-0.95, 0), Vector2(0, 0.95),
	Vector2(0, -0.95), Vector2(1.15, 1.15), Vector2(-1.15, -1.15),
]
const ARCHITECTURE := preload("res://world/spawn/outpost_architecture.gd")

class Base:
	var anchor: Node3D
	var center: Vector2
	var slots: Array
	var actors: Dictionary = {}
	var defeated: Dictionary = {}

var _sites: Array[Base] = []
var _visitor: Node3D
var _surface: Callable
var _factory: Callable
var _tick := TICK_SECONDS
var _warm_models: Array[Resource] = []


func install_site(
		id: StringName, title: String, center: Vector2, slots: Array,
		mars: bool, design: int, rotation_steps: int) -> void:
	var site := Base.new()
	site.center = center
	site.slots = slots
	site.anchor = Node3D.new()
	site.anchor.name = id
	site.anchor.set_meta(&"outpost_title", title)
	site.anchor.add_to_group(&"planet_enemy_outpost")
	site.anchor.position = _surface.call(center, 0.0)
	add_child(site.anchor)
	ARCHITECTURE.build(site.anchor, center, _surface, mars, design, rotation_steps)
	_sites.append(site)


func configure(visitor: Node3D, point_on_ground: Callable, factory: Callable, models: Array[Resource]) -> void:
	_visitor = visitor
	_surface = point_on_ground
	_factory = factory
	# Flight prepares these asynchronously; keep the references after world setup.
	_warm_models.assign(models)


func site_count() -> int:
	return _sites.size()


func capacity_at(site_id: StringName) -> int:
	for site in _sites:
		if site.anchor.name == site_id:
			return site.slots.size()
	return 0


func roster_at(site_id: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	for site in _sites:
		if site.anchor.name == site_id:
			for slot: Array in site.slots:
				ids.append(slot[1])
			break
	return ids


func living_at(site_id: StringName) -> Array[Enemy]:
	var actors: Array[Enemy] = []
	for site in _sites:
		if site.anchor.name == site_id:
			for actor: Enemy in site.actors.values():
				if is_instance_valid(actor) and not actor.is_dead() and not actor.is_queued_for_deletion():
					actors.append(actor)
			break
	return actors


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_visitor):
		return
	_tick += delta
	if _tick < TICK_SECONDS:
		return
	_tick = 0.0
	var local_visitor := to_local(_visitor.global_position)
	var at := Vector2(local_visitor.x, local_visitor.z)
	var candidates: Array[Base] = []
	var population := 0
	for site in _sites:
		var distance := site.center.distance_squared_to(at)
		var elevation := absf(local_visitor.y - site.anchor.position.y)
		if distance > RETIRE_RADIUS * RETIRE_RADIUS or elevation > 44.0:
			_retire(site)
		elif distance <= ACTIVATION_RADIUS * ACTIVATION_RADIUS and elevation <= 28.0:
			candidates.append(site)
		population += site.actors.size()
	if population >= MAX_ACTIVE or candidates.is_empty():
		return
	candidates.sort_custom(func (a: Base, b: Base) -> bool:
		return a.center.distance_squared_to(at) < b.center.distance_squared_to(at))
	for site in candidates:
		for index in site.slots.size():
			if site.actors.has(index) or site.defeated.has(index):
				continue
			var slot: Array = site.slots[index]
			if _spawn(site, index, slot[0], slot[1], at):
				return


func _retire(site: Base) -> void:
	for index: int in site.actors.keys():
		var actor: Enemy = site.actors[index]
		if is_instance_valid(actor):
			# Don't pop away an active pursuer just because headquarters is far.
			if actor.global_position.distance_squared_to(_visitor.global_position) < 57.0 * 57.0:
				continue
			# Not a defeat: no mission/loot signal and no duplicate rewards.
			actor.queue_free()
		site.actors.erase(index)


func _spawn(site: Base, index: int, socket: Vector2, id: StringName, visitor: Vector2) -> bool:
	for offset: Vector2 in SOCKET_FALLBACKS:
		var xz := socket + offset
		if visitor.distance_squared_to(xz) < MIN_VISITOR_DISTANCE * MIN_VISITOR_DISTANCE:
			continue
		var floor_point := _spawn_floor(xz)
		if floor_point == Vector3.INF:
			continue
		var actor := _factory.call(id) as Enemy
		if actor == null:
			return false
		actor.name = "%s_%02d" % [id, index + 1]
		actor.position = site.anchor.to_local(floor_point)
		actor.simulation_radius = ACTIVATION_RADIUS + 7.0
		actor.set_meta(&"outpost_slot", index)
		actor.set_target(_visitor)
		# The bracket is bound before _ready so unexpected removal cannot
		# leave a stale reference consuming the mobile population budget.
		actor.died.connect(_on_actor_died.bind(site, index))
		actor.tree_exited.connect(_on_actor_exited.bind(actor, site, index), CONNECT_ONE_SHOT)
		site.actors[index] = actor
		site.anchor.add_child(actor)
		return true
	return false


func _spawn_floor(xz: Vector2) -> Vector3:
	var approximate := to_global(_surface.call(xz, 0.0))
	var space := get_world_3d().direct_space_state
	var line := PhysicsRayQueryParameters3D.create(approximate + Vector3.UP * 0.85,
		approximate - Vector3.UP * 0.55, PhysicsLayers.WORLD)
	var hit := space.intersect_ray(line)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.77:
		return Vector3.INF
	var body := CapsuleShape3D.new()
	body.height = 1.9
	body.radius = 0.52
	var raised: Vector3 = hit.position + Vector3.UP * 0.18
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = body
	clearance.transform = Transform3D(Basis.IDENTITY, raised + Vector3.UP * 0.96)
	clearance.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMIES | PhysicsLayers.PLAYER
	if not space.intersect_shape(clearance, 1).is_empty():
		return Vector3.INF
	return raised


func _on_actor_died(_actor: Enemy, site: Base, index: int) -> void:
	site.defeated[index] = true


func _on_actor_exited(actor: Enemy, site: Base, index: int) -> void:
	if site.actors.get(index) == actor:
		site.actors.erase(index)
