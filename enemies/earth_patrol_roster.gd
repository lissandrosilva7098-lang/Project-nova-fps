extends RefCounted
## Patrulhas ambientais da Terra; atividades com ondas e chefes usam outras
## tabelas. Guardas pesados ficam apenas no fundo do mapa, longe do pouso.
const ACTIVE_RADIUS := 38.0
const PATROL_COUNT := 17
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const ROSTER := {
	&"EntradaFloresta": [
		[Vector2(-38, 63), &"carapaca"], [Vector2(-35, 69), &"cyclop"],
		[Vector2(-44, 67), &"wolf"],
	],
	&"EstradaAntiga": [
		[Vector2(-74, -33), &"knighty"], [Vector2(-77, -40), &"carapaca"],
		[Vector2(-81, -37), &"city_soldier"],
	],
	&"ReleNorte": [
		[Vector2(32, -104), &"trilobita"], [Vector2(36, -103), &"cyclop"],
		[Vector2(39, -106), &"wolf"],
	],
	&"BosqueSul": [
		[Vector2(-18, 34), &"carapaca"], [Vector2(-9, 27), &"scolitex"],
		[Vector2(-14, 34), &"wolf"],
	],
	&"CristaLeste": [
		[Vector2(57, -35), &"trilobita"], [Vector2(62, -43), &"carapaca"],
		[Vector2(53, -42), &"cyclop"],
	],
	&"AcessoArquivo": [
		[Vector2(72, -21), &"scolitex"], [Vector2(75, -17), &"carapaca"],
	],
}


static func model_paths() -> PackedStringArray:
	var paths := PackedStringArray()
	for members: Array in ROSTER.values():
		for member: Array in members:
			var path := Enemy.model_resource_path(member[1])
			if not path.is_empty() and not paths.has(path):
				paths.append(path)
	return paths


static func install(root: Node3D, terrain_point: Callable) -> void:
	for squad: StringName in ROSTER:
		var members: Array = ROSTER[squad]
		for index: int in members.size():
			_add_member(root, terrain_point, squad, index, members[index])


static func install_during_flight(root: Node3D, terrain_point: Callable, checkpoint: Callable) -> void:
	for squad: StringName in ROSTER:
		var members: Array = ROSTER[squad]
		for index: int in members.size():
			_add_member(root, terrain_point, squad, index, members[index])
			await checkpoint.call()


static func _add_member(root: Node3D, terrain_point: Callable, squad: StringName, index: int, member: Array) -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.name = "%s_%02d" % [squad, index + 1]
	enemy.enemy_id = member[1]
	enemy.simulation_radius = ACTIVE_RADIUS
	enemy.position = terrain_point.call(member[0], 0.16)
	root.add_child(enemy)
