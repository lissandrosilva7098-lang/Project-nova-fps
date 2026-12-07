class_name LobbyMarkers
extends Control
## Marcadores flutuantes do lobby: losango, nome, função e distância sobre cada NPC
## e lugar (grupo `hub_marker`), projetados da câmera ativa. O alvo em foco da
## interação fica dourado e maior. Desenho em código, sem nós por marcador.
##
## Arranjo (L2): os rótulos não ficam por cima dos painéis do HUD (`blockers`: perfil,
## missão, moedas, barra inferior, ATIVIDADES) nem uns dos outros; quando um marcador
## é deslocado, uma linha fina liga o losango ao ponto real no mundo.

const NEAR_FADE := 2.0
const EDGE_MARGIN := 40.0
## Folga (px) em volta dos painéis e entre rótulos.
const LAYOUT_GAP := 8.0
const LABEL_HEIGHT := 40.0
const LAYOUT_PASSES := 6

var focused: Node = null
## Controles do HUD que os rótulos não podem cobrir.
var blockers: Array[Control] = []
var _entries: Array[Dictionary] = []


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	_collect()
	queue_redraw()


## Marcadores visíveis agora (para testes): [{label, role, distance, position}].
func get_visible_entries() -> Array[Dictionary]:
	return _entries.duplicate()


func _collect() -> void:
	_entries.clear()
	if not visible or GameManager.state == GameState.Id.CINEMATIC:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var origin := player.global_position if player != null else camera.global_position
	var to_canvas := get_global_transform_with_canvas().affine_inverse()
	for node: Node in get_tree().get_nodes_in_group(HubMarker.GROUP):
		if not node.has_method(&"get_marker_position"):
			continue
		var world: Vector3 = node.call(&"get_marker_position")
		var distance := origin.distance_to(Vector3(world.x, origin.y, world.z)) if player != null else origin.distance_to(world)
		var max_distance: float = node.call(&"get_marker_max_distance")
		if distance > max_distance or camera.is_position_behind(world):
			continue
		var screen := to_canvas * camera.unproject_position(world)
		if screen.x < -EDGE_MARGIN or screen.y < -EDGE_MARGIN or screen.x > size.x + EDGE_MARGIN or screen.y > size.y + EDGE_MARGIN:
			continue
		_entries.append({
			"label": str(node.call(&"get_marker_label")),
			"role": str(node.call(&"get_marker_role")),
			"distance": distance,
			"position": screen,
			"color": node.call(&"get_marker_color") as Color,
			"interactive": bool(node.call(&"is_marker_interactive")),
			"focused": node == focused,
			"far": distance > max_distance * 0.7,
		})
	_layout()


## Caixa ocupada pelo losango + texto de um marcador ancorado em `p`.
func _label_rect(entry: Dictionary, p: Vector2) -> Rect2:
	var font := LobbyStyle.FONT_MEDIUM
	var is_focused: bool = entry["focused"]
	var r := 13.0 if is_focused else 10.0
	var width := font.get_string_size(str(entry["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if is_focused else 16).x
	var detail := "%s · 000 m" % entry["role"]
	width = maxf(width, font.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	return Rect2(p + Vector2(-r, -LABEL_HEIGHT * 0.5), Vector2(width + r * 2 + 8, LABEL_HEIGHT))


func _blocker_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var origin := get_global_rect().position
	for control: Control in blockers:
		if is_instance_valid(control) and control.is_visible_in_tree():
			var rect := control.get_global_rect()
			rects.append(Rect2(rect.position - origin, rect.size).grow(LAYOUT_GAP))
	return rects


## Menor deslocamento que tira `rect` de cima de `block` (esquerda, direita, cima, baixo).
static func _push_out(rect: Rect2, block: Rect2) -> Vector2:
	var options := [Vector2(block.position.x - rect.end.x, 0.0), Vector2(block.end.x - rect.position.x, 0.0),
		Vector2(0.0, block.position.y - rect.end.y), Vector2(0.0, block.end.y - rect.position.y)]
	var best: Vector2 = options[0]
	for option: Vector2 in options:
		if option.length() < best.length():
			best = option
	return best


func _layout() -> void:
	# Prioridade: o alvo em foco e os mais perto ficam no lugar; os outros se afastam.
	_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["focused"]) != bool(b["focused"]):
			return bool(a["focused"])
		return float(a["distance"]) < float(b["distance"]))
	var fixed := _blocker_rects()
	var bounds := Rect2(Vector2.ZERO, size).grow(-LAYOUT_GAP)
	for entry: Dictionary in _entries:
		var anchor: Vector2 = entry["position"]
		entry["anchor"] = anchor
		var p := anchor
		for _pass in LAYOUT_PASSES:
			var rect := _label_rect(entry, p)
			var moved := false
			for block: Rect2 in fixed:
				if rect.intersects(block):
					p += _push_out(rect, block)
					rect = _label_rect(entry, p)
					moved = true
			# Dentro da tela.
			if rect.end.x > bounds.end.x:
				p.x -= rect.end.x - bounds.end.x
			if rect.position.x < bounds.position.x:
				p.x += bounds.position.x - rect.position.x
			if rect.position.y < bounds.position.y:
				p.y += bounds.position.y - rect.position.y
			if not moved:
				break
		entry["position"] = p
		fixed.append(_label_rect(entry, p).grow(LAYOUT_GAP * 0.5))


func _draw() -> void:
	var font := LobbyStyle.FONT_MEDIUM
	for entry: Dictionary in _entries:
		var p: Vector2 = entry["position"]
		var c: Color = entry["color"]
		var is_focused: bool = entry["focused"]
		var alpha := 0.55 if bool(entry["far"]) else 1.0
		var anchor: Vector2 = entry.get("anchor", p)
		if anchor.distance_to(p) > 6.0:
			draw_line(anchor, p, Color(c, 0.45 * alpha), 1.5, true)
			draw_circle(anchor, 2.5, Color(c, 0.7 * alpha))
		var r := 13.0 if is_focused else 10.0
		var tint := LobbyStyle.GOLD if is_focused else c
		tint.a = alpha
		var diamond := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
		draw_colored_polygon(diamond, Color(0.02, 0.04, 0.08, 0.75 * alpha))
		var outline := diamond.duplicate()
		outline.append(diamond[0])
		draw_polyline(outline, tint, 2.0, true)
		if bool(entry["interactive"]):
			draw_rect(Rect2(p + Vector2(-1.5, -6), Vector2(3, 7)), tint)
			draw_rect(Rect2(p + Vector2(-1.5, 3), Vector2(3, 3)), tint)
		else:
			draw_circle(p, 3.0, tint)
		var label: String = entry["label"]
		var size_main := 18 if is_focused else 16
		var text_pos := p + Vector2(r + 8, -2)
		draw_string_outline(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_main, 4, Color(0, 0, 0, 0.6 * alpha))
		draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_main, Color(LobbyStyle.TEXT, alpha))
		var detail := "%s · %d m" % [entry["role"], int(round(float(entry["distance"])))] if not str(entry["role"]).is_empty() \
			else "%d m" % int(round(float(entry["distance"])))
		var detail_pos := text_pos + Vector2(0, 17)
		draw_string_outline(font, detail_pos, detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0, 0, 0, 0.6 * alpha))
		draw_string(font, detail_pos, detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(tint, alpha * 0.95))
