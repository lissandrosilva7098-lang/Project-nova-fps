extends RefCounted
## Os encontros do mapa aberto têm bases/silhuetas e saídas fixas. Ondas de
## missão continuam a usar seus próprios spawners e contadores.
const OUTPOSTS := preload("res://world/spawn/planet_outposts.gd")
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const SCOUT_SCENE := preload("res://enemies/terra_oculo/terra_oculo.tscn")
const SCOUT_MODEL := "res://assets/models/enemies/terra_oculo/oculo_explorador.glb"
# [centro, placa, arquitetura, orientação em quartos de volta]
const BASES := {
	&"EntradaFloresta": [Vector2(-43, 71), "Escuta do Pinhal", 0, 2],
	&"EstradaAntiga": [Vector2(-82, -34), "Pedreira das Antenas", 1, 1],
	&"ReleNorte": [Vector2(39, -106), "Bastião da Crista", 2, 0],
	&"BosqueSul": [Vector2(-9, 27), "Ninho das Cascas", 1, 2],
	&"CristaLeste": [Vector2(59, -42), "Vigília do Vale", 2, 1],
	&"PatrulhaOculoCobalto": [Vector2(114, 55), "Escuta Cobalto", 0, 3],
	&"EstacaoBosqueFerro": [Vector2(-187, -22), "Bosque de Ferro", 1, 3],
	&"VigiliaSetorNorte": [Vector2(-108, -181), "Vigília Setor Norte", 2, 2],
}
const ROSTER := {
	&"EntradaFloresta": [
		[Vector2(-41, 71), &"carapaca"], [Vector2(-43, 74), &"cyclop"],
		[Vector2(-45.3, 72.2), &"wolf"],
	],
	&"EstradaAntiga": [
		[Vector2(-82, -34), &"knighty"], [Vector2(-80, -36), &"carapaca"],
		[Vector2(-78, -33), &"city_soldier"], [Vector2(-82, -31.8), &"cyclop"],
	],
	&"ReleNorte": [
		[Vector2(39, -106), &"trilobita"], [Vector2(36.4, -107.6), &"cyclop"],
		[Vector2(42, -108.3), &"wolf"], [Vector2(40, -110), &"scolitex"],
	],
	&"BosqueSul": [
		[Vector2(-9, 27), &"carapaca"], [Vector2(-11, 29.7), &"scolitex"],
		[Vector2(-7, 28.4), &"crawler"], [Vector2(-9, 31), &"carapaca"],
	],
	&"CristaLeste": [
		[Vector2(59, -42), &"trilobita"], [Vector2(61.6, -39.5), &"terra_oculo"],
		[Vector2(62.3, -44), &"cyclop"], [Vector2(60, -45), &"trilobita"],
	],
	&"PatrulhaOculoCobalto": [
		[Vector2(114, 55), &"terra_oculo"], [Vector2(111, 56.5), &"terra_oculo"],
		[Vector2(110, 53), &"carapaca"],
	],
	&"EstacaoBosqueFerro": [
		[Vector2(-187, -22), &"crawler"], [Vector2(-190.1, -23.5), &"scolitex"],
		[Vector2(-190.4, -20), &"carapaca"], [Vector2(-188, -18.5), &"crawler"],
	],
	&"VigiliaSetorNorte": [
		[Vector2(-108, -181), &"knighty"], [Vector2(-110.4, -179.6), &"trilobita"],
		[Vector2(-105.3, -179.2), &"wolf"], [Vector2(-108.3, -177.2), &"terra_oculo"],
	],
}


static func model_paths() -> PackedStringArray:
	var paths := PackedStringArray(OUTPOSTS.ARCHITECTURE.KIT_PROPS)
	for members: Array in ROSTER.values():
		for member: Array in members:
			var path := SCOUT_MODEL if member[1] == &"terra_oculo" else Enemy.model_resource_path(member[1])
			if not path.is_empty() and not paths.has(path):
				paths.append(path)
	return paths


static func install(world: WorldRoot, surface: Callable, models: Array[Resource], checkpoint: Callable) -> void:
	var field := OUTPOSTS.new()
	field.name = &"PatrulhasLocais"
	var enemy_models: Array[Resource] = []
	var wanted := model_paths()
	for model in models:
		if wanted.has(model.resource_path):
			enemy_models.append(model)
	field.configure(world.player, surface, _actor, enemy_models)
	world.add_child(field)
	for id: StringName in BASES:
		var spec: Array = BASES[id]
		field.install_site(id, spec[1], spec[0], ROSTER[id], false, spec[2], spec[3])
		await checkpoint.call()


static func _actor(id: StringName) -> Enemy:
	var scene := SCOUT_SCENE if id == &"terra_oculo" else ENEMY_SCENE
	var actor := scene.instantiate() as Enemy
	actor.enemy_id = id
	return actor
