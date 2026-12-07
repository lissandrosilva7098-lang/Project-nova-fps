extends Node3D
## Ronda nativa do planeta; a nave não fica cercada na chegada.
const BODY := preload("res://enemies/enemy.tscn")
const ACTOR := preload("res://world/mars/mars_enemies_actor.gd")
const LOCATIONS := [
	[&"mars_helium_watch", Vector2(-23, -45)],
	[&"mars_flint_sower", Vector2(-29, -48)],
	[&"mars_helium_watch", Vector2(-41, -75)],
	[&"mars_flint_sower", Vector2(30, -65)],
	[&"mars_flint_sower", Vector2(38, -74)],
	[&"mars_helium_watch", Vector2(21, -101)],
	[&"mars_flint_sower", Vector2(47, -87)],
	[&"mars_dust_weaver", Vector2(-34, -72)],
	[&"mars_dust_weaver", Vector2(11, -106)],
]


static func model_paths() -> PackedStringArray:
	var paths := PackedStringArray()
	for pair: Array in LOCATIONS:
		var path := ACTOR.model_resource_path(pair[0])
		if not paths.has(path):
			paths.append(path)
	return paths


static func mount(world: Node3D) -> Node3D:
	if not world.has_method(&"surface_point"):
		return null
	var existing := world.get_node_or_null(^"PatrulhasMarcianas") as Node3D
	if existing != null:
		return existing
	var roster := _create_roster(world)
	for pair: Array in LOCATIONS:
		_add_actor(world, roster, pair)
	return roster


static func mount_during_flight(world: Node3D, checkpoint: Callable) -> void:
	if world.has_node(^"PatrulhasMarcianas"):
		return
	var roster := _create_roster(world)
	for pair: Array in LOCATIONS:
		_add_actor(world, roster, pair)
		await checkpoint.call()


static func _create_roster(world: Node3D) -> Node3D:
	var roster := Node3D.new()
	roster.name = &"PatrulhasMarcianas"
	world.add_child(roster)
	return roster


static func _add_actor(world: Node3D, roster: Node3D, pair: Array) -> void:
	var actor := BODY.instantiate() as Enemy
	actor.set_script(ACTOR)
	actor.name = "Marciano_%s_%d" % [pair[0], roster.get_child_count() + 1]
	actor.enemy_id = pair[0]
	actor.simulation_radius = 40.0
	var at: Vector3 = world.call(&"surface_point", pair[1], 0.25)
	actor.position = roster.to_local(world.to_global(at))
	roster.add_child(actor)
