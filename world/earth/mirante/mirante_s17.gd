extends Node3D
## Posto de escuta abandonado junto à Trilha da Neblina. A estrutura não bloqueia a trilha.
const CENTER := Vector2(50, 20)
const CACHE := Vector2(47.1, 22.5)
const CLEARANCE := Rect2(43, 8, 14, 18)
const APOLLO_CUPOLA := preload("res://assets/thirdparty/orion/apollo/cupola_body.obj")
const APOLLO_CARGO := preload("res://assets/thirdparty/orion/apollo/cargo_body.obj")

var deck_height := 0.0
var _body := StaticBody3D.new()
var _skin := _material(Color("#38454a"), 0.49)
var _gunmetal := _material(Color("#232c32"), 0.62)
var _deck := _material(Color("#4c524e"), 0.33)
var _ochre := _material(Color("#b8844a"), 0.28)
var _lit := _material(Color("#8fe5dc"), 0.17, 0.7)


func install(surface: Callable) -> void:
	name = "MiranteS17"
	add_child(_body)
	deck_height = float(surface.call(CENTER, 0.0).y) + 0.30
	position = Vector3(CENTER.x, deck_height, CENTER.y)
	# Inclinação contínua, chegando ao terreno antes da trilha. O sobrepiso não
	# requer pulo e deixa o rastro principal livre em ambos os sentidos.
	var trail_height := float(surface.call(Vector2(50, 8.6), 0.0).y) - deck_height + 0.06
	var ramp_start := Vector3(0.0, trail_height, -11.4)
	var ramp_end := Vector3(0.0, 0.0, -4.0)
	var slope := ramp_end - ramp_start
	var x_rotation := -atan2(slope.y, slope.z)
	var basis := Basis(Vector3.RIGHT, x_rotation)
	_panel("Rampa", (ramp_start + ramp_end) * 0.5 - basis.y * 0.11,
		Vector3(2.8, 0.22, slope.length() + 0.22), _deck, true, basis)
	for side: float in [-1.49, 1.49]:
		_panel("Guia", (ramp_start + ramp_end) * 0.5 + Vector3(side, 0.06, 0),
			Vector3(0.13, 0.12, slope.length()), _ochre, false, basis)
	_panel("Piso", Vector3(0, -0.25, 0), Vector3(10, 0.5, 8.4), _deck)
	_panel("PisoFaixa", Vector3(0, 0.005, -3.65), Vector3(2.65, 0.012, 0.11), _ochre, false)
	_panel("Espinha", Vector3(0, 1.36, 3.8), Vector3(9.8, 2.7, 0.40), _skin)
	for side: float in [-1.0, 1.0]:
		_panel("Lateral", Vector3(4.79 * side, 1.38, 1.65), Vector3(0.4, 2.76, 4.1), _skin)
		_panel("Guarda", Vector3(4.79 * side, 0.54, -2.08), Vector3(0.4, 1.10, 3.35), _gunmetal)
		_panel("Moldura", Vector3(4.20 * side, 1.7, -2.24), Vector3(0.29, 3.4, 0.35), _gunmetal)
		_panel("Coluna", Vector3(3.62 * side, 1.65, 3.55), Vector3(0.28, 3.30, 0.41), _gunmetal)
		_panel("SinalInterno", Vector3(3.06 * side, 3.09, 0.4), Vector3(1.9, 0.05, 0.045), _lit, false)
	_panel("Marquise", Vector3(0, 3.26, 0.82), Vector3(10.54, 0.27, 5.85), _gunmetal)
	_panel("Testeira", Vector3(0, 3.14, -2.17), Vector3(8.5, 0.33, 0.30), _skin)
	_panel("LinhaGuia", Vector3(0, 3.24, -2.33), Vector3(3.7, 0.045, 0.04), _ochre, false)
	_panel("Armario", Vector3(2.8, 0.61, 2.40), Vector3(2.55, 1.22, 1.1), _gunmetal)
	_panel("Ferragem", Vector3(2.8, 1.25, 2.40), Vector3(2.65, 0.08, 1.18), _ochre, false)
	_apollo(APOLLO_CARGO, Vector3(2.8, 1.29, 2.43), 1.37, _skin)
	_panel("Mastro", Vector3(3.55, 4.71, 1.2), Vector3(0.22, 2.75, 0.22), _gunmetal, false)
	_panel("Antena", Vector3(3.55, 5.56, 1.2), Vector3(2.6, 0.1, 0.22), _gunmetal, false)
	_apollo(APOLLO_CUPOLA, Vector3(3.55, 5.9, 1.2), 1.76, _skin)
	_panel("Baliza", Vector3(3.55, 6.36, 1.2), Vector3(0.19, 0.17, 0.19), _lit, false)
	_sign("S·17     ESCUTA DE FRONTEIRA", Vector3(0, 2.97, -2.35), PI, 39, 0.0064, Color("#dce1cf"))
	_sign("RESERVA DE CAMPO\nDesceu a neblina. Deixamos o último registro aqui.", Vector3(-2.8, 1.75, 3.56),
		PI, 35, 0.0037, Color("#d2c6a9"))
	_sign("S·17   ›   MIRANTE", Vector3(1.9, trail_height + 1.26, -10.65), PI, 32, 0.0045, Color("#e4c297"))
	_panel("PosteRota", Vector3(1.9, trail_height + 0.59, -10.55),
		Vector3(0.11, 1.45, 0.11), _gunmetal, false)


func _panel(tag: String, at: Vector3, size: Vector3, finish: Material, solid := true,
		orientation := Basis.IDENTITY) -> void:
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	piece.name = tag
	piece.mesh = box
	piece.material_override = finish
	piece.transform = Transform3D(orientation, at)
	add_child(piece, true)
	if solid:
		var profile := BoxShape3D.new()
		profile.size = size
		var collision := CollisionShape3D.new()
		collision.name = tag
		collision.shape = profile
		collision.transform = piece.transform
		_body.add_child(collision, true)


func _apollo(mesh: Mesh, at: Vector3, span: float, finish: Material) -> void:
	var bounds := mesh.get_aabb()
	var ratio := span / bounds.get_longest_axis_size()
	var prop := MeshInstance3D.new()
	prop.mesh = mesh
	prop.material_override = finish
	prop.position = at - Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * ratio
	prop.scale = Vector3.ONE * ratio
	add_child(prop)


func _sign(content: String, at: Vector3, yaw: float, font: int, meters: float, tint: Color) -> void:
	var label := Label3D.new()
	label.text = content
	label.pixel_size = meters
	label.font_size = font
	label.outline_size = 4
	label.modulate = tint
	label.position = at
	label.rotation.y = yaw
	label.visibility_range_end = 41.0
	add_child(label)


static func _material(tint: Color, metal: float, light := 0.0) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_color = tint
	surface.metallic = metal
	surface.roughness = 0.81
	if light > 0.0:
		surface.emission_enabled = true
		surface.emission = tint
		surface.emission_energy_multiplier = light
	return surface
