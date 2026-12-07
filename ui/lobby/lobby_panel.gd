class_name LobbyPanel
extends Control
## Painel de tela cheia do lobby (Personagem, Arsenal, Inventário, Habilidades,
## Mapa, Atividades, Informações): fundo escurecido, moldura de vidro, cabeçalho com
## ícone, conteúdo rolável e botão Fechar. "Voltar" (Android, Esc, B) fecha.
##
## Ponto de extensão: os painéis completos (onda C) podem ser cenas próprias
## registradas em `LobbyHud.register_panel(id, cena)`; esta classe é o painel
## mínimo funcional que já mostra os dados reais do `PlayerData`.

signal closed

const MAX_SIZE := Vector2(980.0, 600.0)

var panel_id: StringName = &""
var _content: VBoxContainer = null
var _safe_area: SafeAreaContainer
var _center: CenterContainer
var _frame: PanelContainer
var _actions: HBoxContainer = null
var _close_button: Button = null
var _is_closing: bool = false
var _first_focus: Control = null


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


## Monta a moldura. `subtitle` vai sob o título (ex.: "Nível 3 · 120/360 XP").
func setup(id: StringName, title: String, subtitle: String, icon: StringName) -> LobbyPanel:
	panel_id = id
	name = "Panel_%s" % id
	var dim := ColorRect.new()
	dim.color = MenuPalette.BLACK
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# Atividades já mantém o próprio panorama planetário escolhido pelo jogador.
	preload("res://ui/common/menu_backdrop.gd").mount(dim, id)
	var safe := SafeAreaContainer.new()
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)
	_safe_area = safe
	var center := CenterContainer.new()
	_center = center
	safe.add_child(center)
	var frame := PanelContainer.new()
	_frame = frame
	frame.name = "Frame"
	frame.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(LobbyStyle.ICE, true, 26.0, 20.0))
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	frame.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 14)
	column.add_child(header)
	var badge := LobbyIcon.new()
	badge.icon = icon
	badge.follow_menu_accent = true
	badge.custom_minimum_size = Vector2(44, 44)
	header.add_child(badge)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override(&"separation", 0)
	header.add_child(titles)
	var title_label := LobbyStyle.label(title.to_upper(), 30, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM)
	title_label.name = "Title"
	titles.add_child(title_label)
	if not subtitle.is_empty():
		var sub := LobbyStyle.label(subtitle, 17, LobbyStyle.MUTED)
		sub.name = "Subtitle"
		titles.add_child(sub)
	var line := ColorRect.new()
	line.color = MenuPalette.EDGE
	line.custom_minimum_size = Vector2(0, 2)
	column.add_child(line)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.custom_minimum_size = Vector2(minf(MAX_SIZE.x, 900.0), 380.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override(&"separation", 8)
	scroll.add_child(_content)
	_actions = HBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_END
	_actions.add_theme_constant_override(&"separation", 12)
	column.add_child(_actions)
	_close_button = LobbyStyle.button("Fechar", LobbyStyle.ICE, 20)
	_close_button.name = "CloseButton"
	_close_button.pressed.connect(close)
	_actions.add_child(_close_button)
	return self


## Mantém a área segura, mas usa toda a tela em vez da caixa central.
## Só as telas que pedem este layout perdem a moldura padrão.
func enable_fullscreen_layout() -> PanelContainer:
	if is_instance_valid(_center):
		_frame.reparent(_safe_area, false)
		_center.free()
		_center = null
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	var scroll := _content.get_parent() as ScrollContainer
	scroll.custom_minimum_size = Vector2.ZERO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return _frame


func _ready() -> void:
	GameManager.push_back_handler(close)
	InputService.scheme_changed.connect(_on_panel_input_scheme)
	_on_panel_input_scheme(InputService.current_scheme)


func _on_panel_input_scheme(scheme: int) -> void:
	if scheme == InputService.Scheme.TOUCH:
		return
	var current := get_viewport().gui_get_focus_owner()
	if current != null and is_ancestor_of(current):
		return
	var focus_target: Control = _first_focus if _first_focus != null else _close_button
	if focus_target != null:
		focus_target.grab_focus.call_deferred()


func _exit_tree() -> void:
	GameManager.remove_back_handler(close)


## Os painéis compostos também podem fornecer um alvo para D-pad/teclado.
func set_initial_focus(target: Control) -> void:
	if target != null and is_ancestor_of(target):
		_first_focus = target


func get_content() -> VBoxContainer:
	return _content


func get_close_button() -> Button:
	return _close_button


## Fecha o painel (botão, "voltar"). Idempotente.
func close() -> void:
	if _is_closing:
		return
	_is_closing = true
	GameManager.remove_back_handler(close)
	closed.emit()
	queue_free()


# --- Construção do conteúdo ----------------------------------------------------------

func add_section(title: String) -> Label:
	var label := LobbyStyle.label(title.to_upper(), 18, LobbyStyle.GOLD, LobbyStyle.FONT_MEDIUM)
	_content.add_child(label)
	return label


## Linha "nome .......... valor" (valor à direita, cor opcional).
func add_row(name_text: String, value_text: String, value_color: Color = LobbyStyle.TEXT, detail: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override(&"panel", HudStyle.panel(MenuPalette.EDGE, MenuPalette.SURFACE, 4, 12.0, 6.0))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override(&"separation", 0)
	row.add_child(left)
	left.add_child(LobbyStyle.label(name_text, 19))
	if not detail.is_empty():
		var detail_label := LobbyStyle.label(detail, 15, LobbyStyle.MUTED)
		detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left.add_child(detail_label)
	var value := LobbyStyle.label(value_text, 19, value_color, LobbyStyle.FONT_MEDIUM)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	_content.add_child(box)
	return row


func add_text(text: String, tint: Color = LobbyStyle.MUTED, size: int = 17) -> Label:
	var label := LobbyStyle.label(text, size, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(820, 0)
	_content.add_child(label)
	return label


## Botão de ação no conteúdo (ex.: "Iniciar"). O primeiro recebe o foco do controle.
func add_content_button(text: String, on_pressed: Callable, accent: Color = LobbyStyle.GOLD) -> Button:
	var button := LobbyStyle.button(text, accent, 20)
	button.pressed.connect(on_pressed)
	_content.add_child(button)
	if _first_focus == null:
		_first_focus = button
	return button


## Botão na barra de ações, à esquerda do Fechar.
func add_action(text: String, on_pressed: Callable, accent: Color = LobbyStyle.ICE) -> Button:
	var button := LobbyStyle.button(text, accent, 20)
	button.pressed.connect(on_pressed)
	_actions.add_child(button)
	_actions.move_child(button, _close_button.get_index())
	return button


func add_custom(control: Control) -> void:
	_content.add_child(control)
