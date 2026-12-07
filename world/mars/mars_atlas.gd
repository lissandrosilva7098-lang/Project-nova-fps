extends Node

func _ready() -> void:
	_mount.call_deferred()


func _mount() -> void:
	var world := get_parent() as WorldRoot
	if world == null or not world.is_inside_tree() or not world.has_method(&"surface_height"):
		return
	var layout := preload("res://world/mars/mars_world.gd")
	NovaEarthAtlas.install(world, [layout.PATH_MAIN, layout.PATH_HAB], {
		"node_name": "AtlasMarte",
		"title": "MARTE / CARTA DA FENDA RUBRA",
		"help": "Fenda Rubra  /  Curvas de nível e rotas da superfície. Esconderijos não são exibidos.",
		"accent": Color("#ffb984"),
		"shadow": Color("#2b211f"),
		"highland": Color("#ab7052"),
		"bounds": Rect2(layout.GRID_START, Vector2.ONE * layout.SIZE),
		"contour_step": 2.0,
		"landmarks": {
			&"landing": "Pouso",
			&"return_ship": "Nave de retorno",
			&"ridge": "Crista",
			&"relay": "Relé",
			&"habitat": "Habitat",
			&"observatory": "Observatório",
		},
		"height": func(p: Vector2) -> float: return float(world.call(&"surface_height", p.x, p.y)),
	})
