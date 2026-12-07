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
		"help": "O círculo indica a sua posição. A carta mostra os postos conhecidos, não os abrigos escondidos.",
		"accent": Color("#ffb984"),
		"shadow": Color("#38272e"),
		"highland": Color("#a6553e"),
		"limit": 124.0,
		"center": Vector2(0, -47),
		"landmarks": {
			&"landing": "Pouso",
			&"ridge": "Crista",
			&"relay": "Relé",
			&"habitat": "Habitat",
			&"observatory": "Observatório",
		},
		"height": func(p: Vector2) -> float: return float(world.call(&"surface_height", p.x, p.y)),
	})
