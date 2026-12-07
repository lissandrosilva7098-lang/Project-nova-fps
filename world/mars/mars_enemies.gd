extends RefCounted
## Bacia de Argyre: guarnições fixas, fora do corredor do pouso. Variantes
## de patrulha usam os GLBs e gestos nativos já licenciados do pack Polyy.
const OUTPOSTS := preload("res://world/spawn/planet_outposts.gd")
const BODY := preload("res://enemies/enemy.tscn")
const ACTOR := preload("res://world/mars/mars_enemies_actor.gd")
const POLYY := preload("res://world/missions/polyy_containment/polyy_hostile.gd")
const POLYY_ROLES := preload("res://world/missions/polyy_containment/crew_manifest.gd")
const VIGIA := &"mars_helium_watch"
const SOWER := &"mars_flint_sower"
const WITCH := &"mars_dust_weaver"
const BOUNTY := &"containment_bounty_hunter"
const SCAVENGER := &"containment_scavenger"

const BASES := {
	&"EscutaDaGarganta": [Vector2(-30, -49), "Escuta da Garganta", 0, 1],
	&"FundicaoDaBacia": [Vector2(-37, -74), "Fundição da Bacia", 1, 3],
	&"CorteDosTeceloes": [Vector2(21, -64), "Corte dos Tecelões", 2, 3],
	&"ColetorDaEscarpa": [Vector2(48, -76), "Coletor da Escarpa", 1, 1],
	&"ObservacaoDoLimiar": [Vector2(11, -122), "Observação da Caldeira", 2, 0],
}

const ROSTER := {
	&"EscutaDaGarganta": [
		[Vector2(-30, -49), VIGIA], [Vector2(-31, -46.5), SOWER],
		[Vector2(-33, -50.7), VIGIA],
	],
	&"FundicaoDaBacia": [
		[Vector2(-37, -74), SOWER], [Vector2(-34, -73), SCAVENGER],
		[Vector2(-36, -77.0), SOWER], [Vector2(-35, -71.0), VIGIA],
	],
	&"CorteDosTeceloes": [
		[Vector2(21, -64), WITCH], [Vector2(24, -64.7), SOWER],
		[Vector2(23.5, -62.3), WITCH], [Vector2(21.5, -67.4), SOWER],
	],
	&"ColetorDaEscarpa": [
		[Vector2(48, -76), BOUNTY], [Vector2(47.6, -74), VIGIA],
		[Vector2(45, -76), SCAVENGER], [Vector2(47.5, -78.2), SOWER],
	],
	&"ObservacaoDoLimiar": [
		[Vector2(11, -122), WITCH], [Vector2(9.5, -124), BOUNTY],
		[Vector2(13.5, -124), VIGIA], [Vector2(12.5, -127), WITCH],
	],
}


static func model_paths() -> PackedStringArray:
	var paths := PackedStringArray(OUTPOSTS.ARCHITECTURE.KIT_PROPS)
	for members: Array in ROSTER.values():
		for slot: Array in members:
			var id: StringName = slot[1]
			var path := ACTOR.model_resource_path(id)
			if id == BOUNTY or id == SCAVENGER:
				path = POLYY_ROLES.path_for(POLYY_ROLES.HOSTILES[id][0])
			if not paths.has(path):
				paths.append(path)
	return paths


static func mount(world: Node3D, visitor: Node3D, surface: Callable, models: Array[Resource],
		checkpoint: Callable) -> Node3D:
	var existing := world.get_node_or_null(^"PatrulhasMarcianas") as Node3D
	if existing != null:
		return existing
	var field := OUTPOSTS.new()
	field.name = &"PatrulhasMarcianas"
	field.configure(visitor, surface, _actor, models)
	world.add_child(field)
	for id: StringName in BASES:
		var spec: Array = BASES[id]
		field.install_site(id, spec[1], spec[0], ROSTER[id], true, spec[2], spec[3])
		await checkpoint.call()
	return field


static func _actor(id: StringName) -> Enemy:
	var actor := BODY.instantiate() as Enemy
	actor.set_script(POLYY if id in [BOUNTY, SCAVENGER] else ACTOR)
	actor.enemy_id = id
	return actor
