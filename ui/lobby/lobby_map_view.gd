class_name LobbyMapView
extends Control
## Mapa do Bastião Órion visto de cima, desenhado a partir da cena real: praça,
## terraço, marcadores (NPCs e lugares, grupo `hub_marker`) e a posição/direção do
## jogador. Norte = a torre (-Z).

## Área do mundo mostrada (x, z mínimos e tamanho), em metros.
const WORLD_RECT := Rect2(-26.0, -99.0, 52.0, 123.0)
const PLAZA_CENTER := Vector2(0.0, 2.0)
const PLAZA_RADIUS := 20.0

var _markers: Array[Dictionary] = []
var _player_position: Vector2 = Vector2.INF
var _player_heading: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(560, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lê a cena atual (marcadores e jogador). Chame ao abrir o painel.
func refresh_from_tree(tree: SceneTree) -> void:
	_markers.clear()
	for node: Node in tree.get_nodes_in_group(HubMarker.GROUP):
		if not node.has_method(&"get_marker_position"):
			continue
		var p: Vector3 = node.call(&"get_marker_position")
		_markers.append({
			"label": str(node.call(&"get_marker_label")),
			"position": Vector2(p.x, p.z),
			"color": node.call(&"get_marker_color") as Color,
			"interactive": bool(node.call(&"is_marker_interactive")),
		})
	var player := tree.get_first_node_in_group(&"player") as Node3D
	if player != null:
		_player_position = Vector2(player.global_position.x, player.global_position.z)
		_player_heading = player.global_rotation.y
	queue_redraw()


func get_marker_count() -> int:
	return _markers.size()


func _to_view(world: Vector2) -> Vector2:
	var scale_factor := minf(size.x / WORLD_RECT.size.x, size.y / WORLD_RECT.size.y)
	var offset := (size - WORLD_RECT.size * scale_factor) * 0.5
	# Norte (torre, -Z) para cima.
	return offset + Vector2(world.x - WORLD_RECT.position.x, world.y - WORLD_RECT.position.y) * scale_factor


func _draw() -> void:
	var scale_factor := minf(size.x / WORLD_RECT.size.x, size.y / WORLD_RECT.size.y)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.85))
	var grid := Color(LobbyStyle.ICE, 0.07)
	for x in range(int(WORLD_RECT.position.x), int(WORLD_RECT.end.x) + 1, 4):
		draw_line(_to_view(Vector2(x, WORLD_RECT.position.y)), _to_view(Vector2(x, WORLD_RECT.end.y)), grid, 1.0)
	for z in range(int(WORLD_RECT.position.y), int(WORLD_RECT.end.y) + 1, 4):
		draw_line(_to_view(Vector2(WORLD_RECT.position.x, z)), _to_view(Vector2(WORLD_RECT.end.x, z)), grid, 1.0)
	# Ligação até o vestíbulo do Farol e a estação de síntese.
	var access := Rect2(_to_view(Vector2(-4, -87)), Vector2(8, 41) * scale_factor)
	draw_rect(access, Color(0.18, 0.28, 0.42, 0.72))
	draw_rect(access, Color(LobbyStyle.ICE, 0.64), false, 1.5)
	draw_circle(_to_view(Vector2(0, -92)), 5.0 * scale_factor, Color(LobbyStyle.ICE, 0.32))
	# Terraço, escadaria e praça.
	var terrace := Rect2(_to_view(Vector2(-20, -46)), Vector2(40, 30) * scale_factor)
	draw_rect(terrace, Color(0.12, 0.18, 0.3, 0.6))
	draw_rect(terrace, Color(LobbyStyle.ICE, 0.5), false, 2.0)
	draw_rect(Rect2(_to_view(Vector2(-7, -16)), Vector2(14, 4.8) * scale_factor), Color(LobbyStyle.ICE, 0.25))
	draw_circle(_to_view(PLAZA_CENTER), PLAZA_RADIUS * scale_factor, Color(0.1, 0.14, 0.24, 0.65))
	draw_arc(_to_view(PLAZA_CENTER), PLAZA_RADIUS * scale_factor, 0.0, TAU, 64, Color(LobbyStyle.ICE, 0.6), 2.0)
	draw_arc(_to_view(PLAZA_CENTER), 13.0 * scale_factor, 0.0, TAU, 48, Color(LobbyStyle.ICE, 0.25), 1.0)
	draw_circle(_to_view(Vector2(0, -27)), 4.0 * scale_factor, Color(LobbyStyle.ICE, 0.35))
	var font := LobbyStyle.FONT_MEDIUM
	# Rótulos sem sobreposição (L2): cada um tenta à direita, à esquerda, acima e abaixo
	# do losango e fica na primeira posição livre (o "Você" e o "N" também contam).
	var taken: Array[Rect2] = []
	var north := Vector2(size.x - 34, 22)
	taken.append(Rect2(north - Vector2(14, 16), Vector2(34, 34)))
	var player_view := _to_view(_player_position) if _player_position != Vector2.INF else Vector2.INF
	if player_view != Vector2.INF:
		taken.append(Rect2(player_view - Vector2(14, 14), Vector2(28, 28)))
		taken.append(Rect2(player_view + Vector2(10, -22), font.get_string_size("Você", HORIZONTAL_ALIGNMENT_LEFT, -1, 15) + Vector2(4, 4)))
	for marker: Dictionary in _markers:
		var p: Vector2 = marker["position"]
		var v := _to_view(Vector2(clampf(p.x, WORLD_RECT.position.x + 1, WORLD_RECT.end.x - 1), clampf(p.y, WORLD_RECT.position.y + 1, WORLD_RECT.end.y - 1)))
		taken.append(Rect2(v - Vector2(9, 9), Vector2(18, 18)))
	for marker: Dictionary in _markers:
		var p: Vector2 = marker["position"]
		var clamped := Vector2(clampf(p.x, WORLD_RECT.position.x + 1, WORLD_RECT.end.x - 1), clampf(p.y, WORLD_RECT.position.y + 1, WORLD_RECT.end.y - 1))
		var v := _to_view(clamped)
		var c: Color = marker["color"]
		var diamond := PackedVector2Array([v + Vector2(0, -8), v + Vector2(8, 0), v + Vector2(0, 8), v + Vector2(-8, 0)])
		draw_colored_polygon(diamond, c if marker["interactive"] else Color(c, 0.6))
		var text := str(marker["label"])
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
		var spot := _free_label_spot(v, text_size, taken)
		taken.append(Rect2(spot - Vector2(0, text_size.y * 0.75), text_size))
		draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.7))
		draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, LobbyStyle.TEXT)
	if player_view != Vector2.INF:
		var v := player_view
		var forward := Vector2(-sin(_player_heading), -cos(_player_heading))
		var side := Vector2(-forward.y, forward.x)
		draw_colored_polygon(PackedVector2Array([v + forward * 13, v - forward * 8 + side * 8, v - forward * 4, v - forward * 8 - side * 8]),
			LobbyStyle.GOLD)
		draw_string(font, v + Vector2(12, -8), "Você", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, LobbyStyle.GOLD)
	# Rosa dos ventos no canto (fora do caminho dos marcadores do norte).
	draw_colored_polygon(PackedVector2Array([north + Vector2(0, -12), north + Vector2(6, 2), north + Vector2(-6, 2)]), LobbyStyle.MUTED)
	draw_string(font, north + Vector2(-5, 18), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, LobbyStyle.MUTED)


## Primeira posição livre para o texto (linha de base) em volta do losango em `v`.
func _free_label_spot(v: Vector2, text_size: Vector2, taken: Array[Rect2]) -> Vector2:
	var ascent := text_size.y * 0.75
	var candidates := [v + Vector2(12, 6), v + Vector2(-12 - text_size.x, 6), v + Vector2(-text_size.x * 0.5, -14),
		v + Vector2(-text_size.x * 0.5, 14 + ascent), v + Vector2(12, 24), v + Vector2(12, -12)]
	for candidate: Vector2 in candidates:
		var rect := Rect2(candidate - Vector2(0, ascent), text_size)
		if rect.position.x < 0 or rect.end.x > size.x or rect.position.y < 0 or rect.end.y > size.y:
			continue
		var free := true
		for other: Rect2 in taken:
			# O próprio losango do marcador não conta (fica ao lado do texto).
			if other.intersects(rect) and not other.has_point(v):
				free = false
				break
		if free:
			return candidate
	return candidates[0]

