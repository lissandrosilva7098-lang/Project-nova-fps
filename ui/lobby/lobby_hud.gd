class_name LobbyHud
extends CanvasLayer
## Interface do lobby (Estação Limiar), enxuta como nos conceitos e com identidade
## própria:
## - canto superior esquerdo: perfil (emblema, nome, nível e barra de XP do
##   `PlayerData`) e a missão principal atual;
## - canto superior direito: fragmentos iônicos (a moeda do `PlayerData`) e o
##   botão do menu;
## - embaixo: barra Personagem/Arsenal/Inventário/Habilidades e o botão
##   ATIVIDADES; aviso de interação; marcadores flutuantes dos NPCs e lugares;
## - controles de toque do jogo, sem os de combate.
##
## Estado: o lobby roda em GAMEPLAY (combate desligado). Abrir o menu ou um painel
## PAUSA o jogo (o mouse é solto e o jogador para) e "voltar"/Esc/B fecha. O menu é o
## menu de pausa do hub: aparece quando o `GameManager` entra em PAUSED sem painel
## pedido.
##
## Ponto de extensão dos painéis: `open_panel(id)` (ids em `LobbyPanels`) e
## `register_panel(id, cena)`. Sem cena registrada, abre o painel mínimo funcional
## de `LobbyPanels.build()`. `panel_requested` avisa quem quiser reagir.

signal panel_requested(panel_id: StringName, context: Dictionary)
signal panel_opened(panel_id: StringName)
signal panel_closed(panel_id: StringName)

const GROUP := &"lobby_hud"
const TOUCH_SUPPRESSED: Array[StringName] = [
	TouchControls.ELEMENT_FIRE, TouchControls.ELEMENT_FIRE_LEFT, TouchControls.ELEMENT_AIM,
	TouchControls.ELEMENT_RELOAD, TouchControls.ELEMENT_SWAP, TouchControls.ELEMENT_MELEE,
	TouchControls.ELEMENT_ABILITY_1, TouchControls.ELEMENT_ABILITY_2, TouchControls.ELEMENT_PULSE,
]
const TOAST_SECONDS := 5.0
const SAVE_UNREADABLE_TEXT := "O save deste perfil não pôde ser lido e foi PRESERVADO sem alterações. O progresso desta sessão não será gravado; \"Novo jogo\" no menu recomeça (e apaga o arquivo danificado)."
const SAVE_UNAVAILABLE_TEXT := "Não foi possível criar o save no armazenamento do aparelho: o progresso desta sessão não será gravado."
const FIRST_RUN_TEXT := "Bem-vindo à Estação Limiar. Fale com a Estrategista para a primeira operação."

var _custom_panels: Dictionary = {}
var _open_panel: Control = null
var _open_panel_id: StringName = &""
var _pending_panel: Array = []
var _panel_from_menu: bool = false
var _player: Player = null
var _interaction: PlayerInteraction = null
var _arrived: bool = false

var _root: Control = null
var _hud: Control = null
var _markers: LobbyMarkers = null
var _menu: LobbyMenu = null
var _panel_host: Control = null
var _caption: Control = null
var _touch: TouchControls = null
var _touch_host: Control = null
var _name_label: Label = null
var _level_label: Label = null
var _xp_bar: ProgressBar = null
var _xp_label: Label = null
var _mission_title: Label = null
var _mission_hint: Label = null
var _crystals_label: Label
var _shards_label: Label = null
var _prompt: PanelContainer = null
var _prompt_key: Label = null
var _prompt_text: Label = null
var _toast: Label = null
var _bar_buttons: Dictionary = {}
var _activities_button: Button = null
var _menu_button: Button = null


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	_touch_host = get_node_or_null(^"TouchHost") as Control
	_touch = get_node_or_null(^"TouchHost/TouchControls") as TouchControls
	if _touch != null:
		_touch.set_suppressed_elements(TOUCH_SUPPRESSED)
	_build()
	EventBus.game_state_changed.connect(_on_game_state_changed)
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.player_despawned.connect(_on_player_despawned)
	EventBus.interacted.connect(_on_interacted)
	GameManager.options_requested.connect(_on_options_requested)
	InputService.scheme_changed.connect(_on_scheme_changed)
	InputService.touch_quick_nav_visibility_changed.connect(_on_touch_quick_nav_visibility_changed)
	var data := LobbyPanels.player_data(get_tree())
	if data != null:
		data.progression.xp_gained.connect(func(_a: int, _t: int) -> void: refresh())
		data.progression.level_up.connect(func(_l: int) -> void: refresh())
		data.inventory.item_added.connect(func(_i: StringName, _n: int) -> void: refresh())
		data.inventory.item_removed.connect(func(_i: StringName, _n: int) -> void: refresh())
		data.data_restored.connect(refresh)
	var existing := get_tree().get_first_node_in_group(&"player") as Player
	if existing != null:
		_on_player_spawned(existing)
	_hook_hub_world.call_deferred()
	refresh()
	_show_entry_notice()


func _exit_tree() -> void:
	if _open_panel != null and is_instance_valid(_open_panel):
		_open_panel.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	# Atalhos de teclado só com o jogador andando (nada aberto).
	if GameManager.state != GameState.Id.GAMEPLAY or not _arrived:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	for id: StringName in LobbyPanels.KEYS:
		if key.physical_keycode == LobbyPanels.KEYS[id] or key.keycode == LobbyPanels.KEYS[id]:
			get_viewport().set_input_as_handled()
			open_panel(id)
			return


# --- API pública -----------------------------------------------------------------------

## Registra a cena completa de um painel (outro agente, onda C). A cena deve ter
## o sinal `closed` (como `LobbyPanel`). Passe `null` para voltar ao painel mínimo.
func register_panel(panel_id: StringName, scene: PackedScene) -> void:
	if scene == null:
		_custom_panels.erase(panel_id)
	else:
		_custom_panels[panel_id] = scene


## Abre um painel pelo id (`LobbyPanels.*`). Pausa o jogo enquanto ele estiver aberto.
func open_panel(panel_id: StringName, context: Dictionary = {}) -> bool:
	if not LobbyPanels.is_known(panel_id) and not _custom_panels.has(panel_id):
		Log.warn("LobbyHud", "Painel desconhecido: %s" % panel_id)
		return false
	panel_requested.emit(panel_id, context)
	match GameManager.state:
		GameState.Id.GAMEPLAY:
			_panel_from_menu = false
			_pending_panel = [panel_id, context]
			GameManager.set_paused(true)
			if not _pending_panel.is_empty():
				_show_pending_panel()
		GameState.Id.PAUSED:
			_panel_from_menu = _menu.visible
			_menu.visible = false
			_menu.on_hidden()
			_show_panel(panel_id, context)
		_:
			_panel_from_menu = false
			_show_panel(panel_id, context)
	return _open_panel != null


func close_panel() -> void:
	if _open_panel == null or not is_instance_valid(_open_panel):
		return
	if _open_panel.has_method(&"close"):
		_open_panel.call(&"close")
	else:
		_open_panel.queue_free()
		_on_panel_closed()


func get_open_panel() -> Control:
	return _open_panel if _open_panel != null and is_instance_valid(_open_panel) else null


func get_open_panel_id() -> StringName:
	return _open_panel_id if get_open_panel() != null else &""


func open_menu() -> void:
	if GameManager.state == GameState.Id.GAMEPLAY:
		GameManager.set_paused(true)


func close_menu() -> void:
	if GameManager.state == GameState.Id.PAUSED:
		GameManager.set_paused(false)


func is_menu_open() -> bool:
	return _menu != null and _menu.visible


func get_menu() -> LobbyMenu:
	return _menu


func get_markers() -> LobbyMarkers:
	return _markers


func get_bar_button(panel_id: StringName) -> Button:
	return _activities_button if panel_id == LobbyPanels.ACTIVITIES else _bar_buttons.get(panel_id) as Button


func get_menu_button() -> Button:
	return _menu_button


func is_walk_hud_visible() -> bool:
	return _hud.visible


func get_profile_text() -> String:
	return "%s · %s · %s" % [_name_label.text, _level_label.text, _xp_label.text]


func get_mission_text() -> String:
	return "%s · %s" % [_mission_title.text, _mission_hint.text]


func get_currency_text() -> String:
	return _shards_label.text


func get_toast_text() -> String:
	return _toast.text if _toast.visible else ""


func get_prompt_text() -> String:
	return _prompt_text.text if _prompt.visible else ""


## Relê o `PlayerData` (nível, XP, moedas) e o perfil.
func refresh() -> void:
	if _name_label == null:
		return
	var data := LobbyPanels.player_data(get_tree())
	_name_label.text = GameManager.profile.profile_name
	if data != null:
		var p := data.progression
		_level_label.text = "Nível %d" % p.get_level()
		_xp_bar.value = p.get_level_progress()
		_xp_label.text = "MÁX" if p.is_max_level() else "%d / %d XP" % [p.get_xp_into_level(), p.get_xp_needed_for_next_level()]
		_shards_label.text = str(LobbyPanels.shard_count(data))
		_crystals_label.text = str(data.inventory.get_amount(&"nova_crystal"))
	_refresh_mission()


# --- Construção -----------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_markers = LobbyMarkers.new()
	_markers.name = "Markers"
	_root.add_child(_markers)
	var safe := SafeAreaContainer.new()
	safe.name = "Safe"
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(safe)
	_hud = Control.new()
	_hud.name = "Hud"
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(_hud)
	_build_profile()
	_build_top_right()
	_build_bottom()
	for blocker_name: String in ["TopLeft", "TopRight", "BottomBar"]:
		var blocker := _hud.get_node_or_null(blocker_name) as Control
		if blocker != null:
			_markers.blockers.append(blocker)
	if _activities_button != null:
		_markers.blockers.append(_activities_button)
	_build_prompt()
	_build_toast()
	_build_caption()
	_panel_host = Control.new()
	_panel_host.name = "PanelHost"
	_panel_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel_host)
	_menu = LobbyMenu.new()
	_menu.name = "LobbyMenu"
	_menu.visible = false
	_menu.resume_requested.connect(close_menu)
	_menu.panel_requested.connect(func(id: StringName) -> void: open_panel(id))
	add_child(_menu)


func _build_profile() -> void:
	var box := VBoxContainer.new()
	box.name = "TopLeft"
	box.add_theme_constant_override(&"separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(0, 0)
	_hud.add_child(box)
	var profile := PanelContainer.new()
	profile.name = "Profile"
	profile.add_theme_stylebox_override(&"panel", HudStyle.clear_panel())
	profile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(profile)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	profile.add_child(row)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override(&"panel", HudStyle.clear_panel(3.0, 4.0))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)
	var emblem := LobbyIcon.new()
	emblem.icon = LobbyIcon.EMBLEM
	emblem.tint = LobbyStyle.GOLD
	emblem.custom_minimum_size = Vector2(46, 46)
	badge.add_child(emblem)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 1)
	row.add_child(column)
	_name_label = LobbyStyle.label("", 21, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM)
	_name_label.name = "ProfileName"
	column.add_child(_name_label)
	var level_row := HBoxContainer.new()
	level_row.add_theme_constant_override(&"separation", 10)
	column.add_child(level_row)
	_level_label = LobbyStyle.label("", 16, LobbyStyle.GOLD)
	_level_label.name = "Level"
	level_row.add_child(_level_label)
	_xp_label = LobbyStyle.label("", 14, LobbyStyle.MUTED)
	_xp_label.name = "XpText"
	level_row.add_child(_xp_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.name = "XpBar"
	_xp_bar.max_value = 1.0
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(210, 6)
	for label: Label in [_name_label, _level_label, _xp_label]:
		HudStyle.outline_label(label)
	HudStyle.style_open_bar(_xp_bar, LobbyStyle.ICE)
	column.add_child(_xp_bar)
	var mission := PanelContainer.new()
	mission.name = "MainMission"
	mission.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(LobbyStyle.GOLD, false, 12.0, 8.0))
	mission.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(mission)
	var mission_row := HBoxContainer.new()
	mission_row.add_theme_constant_override(&"separation", 10)
	mission.add_child(mission_row)
	var mark := LobbyIcon.new()
	mark.icon = LobbyIcon.ACTIVITIES
	mark.tint = LobbyStyle.GOLD
	mark.custom_minimum_size = Vector2(30, 30)
	mission_row.add_child(mark)
	var mission_column := VBoxContainer.new()
	mission_column.add_theme_constant_override(&"separation", 0)
	mission_row.add_child(mission_column)
	mission_column.add_child(LobbyStyle.label("MISSÃO PRINCIPAL", 13, LobbyStyle.GOLD, LobbyStyle.FONT_MEDIUM))
	_mission_title = LobbyStyle.label("", 18)
	_mission_title.name = "MissionTitle"
	mission_column.add_child(_mission_title)
	_mission_hint = LobbyStyle.label("", 14, LobbyStyle.MUTED)
	_mission_hint.name = "MissionHint"
	mission_column.add_child(_mission_hint)


func _build_top_right() -> void:
	var row := HBoxContainer.new()
	row.name = "TopRight"
	row.add_theme_constant_override(&"separation", 10)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(row)
	var crystal := PanelContainer.new()
	crystal.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(Color(0.71, 0.42, 0.96), false, 14.0, 6.0))
	row.add_child(crystal)
	var premium_row := HBoxContainer.new()
	crystal.add_child(premium_row)
	var gem := LobbyIcon.new()
	gem.icon = LobbyIcon.SHARD
	gem.tint = Color(0.78, 0.47, 1.0)
	gem.custom_minimum_size = Vector2(28, 28)
	premium_row.add_child(gem)
	_crystals_label = LobbyStyle.label("0", 21, LobbyStyle.TEXT)
	premium_row.add_child(_crystals_label)
	crystal.tooltip_text = "Cristais NOVA"
	var currency := PanelContainer.new()
	currency.name = "Currency"
	currency.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(LobbyStyle.ICE, false, 14.0, 6.0))
	currency.mouse_filter = Control.MOUSE_FILTER_IGNORE
	currency.tooltip_text = "Fragmentos iônicos"
	row.add_child(currency)
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override(&"separation", 8)
	currency.add_child(inner)
	var icon := Label.new()
	icon.text = "●"
	icon.add_theme_color_override(&"font_color", LobbyStyle.GOLD)
	icon.custom_minimum_size = Vector2(26, 26)
	inner.add_child(icon)
	_shards_label = LobbyStyle.label("0", 21, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM)
	_shards_label.name = "Shards"
	inner.add_child(_shards_label)
	inner.add_child(LobbyStyle.label("Créditos", 13, LobbyStyle.MUTED))
	_menu_button = LobbyStyle.button("", LobbyStyle.GOLD, 18)
	_menu_button.name = "MenuButton"
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.custom_minimum_size = Vector2(52, 46)
	_menu_button.tooltip_text = "Menu e configurações"
	_menu_button.pressed.connect(open_menu)
	var glyph := LobbyIcon.new()
	glyph.icon = LobbyIcon.MENU
	glyph.follow_menu_accent = true
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph.offset_left = 12
	glyph.offset_right = -12
	glyph.offset_top = 9
	glyph.offset_bottom = -9
	_menu_button.add_child(glyph)
	row.add_child(_menu_button)


func _build_bottom() -> void:
	var bar := VBoxContainer.new()
	bar.name = "BottomBar"
	bar.add_theme_constant_override(&"separation", 6)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	bar.offset_top = -140
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(bar)
	for id: StringName in LobbyPanels.BAR_ORDER:
		# Cartografia acessível pelo menu e por M, não no HUD do jogo.
		if id == LobbyPanels.MAP:
			continue
		var button := _bar_button(id, LobbyPanels.title_of(id), LobbyPanels.ICONS[id], LobbyStyle.ICE)
		bar.add_child(button)
		_bar_buttons[id] = button
	_activities_button = LobbyStyle.button("ATIVIDADES", LobbyStyle.GOLD, 22)
	_activities_button.name = "ActivitiesButton"
	_activities_button.focus_mode = Control.FOCUS_NONE
	_activities_button.custom_minimum_size = Vector2(200, 58)
	_activities_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_activities_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_activities_button.offset_top = 124
	_activities_button.offset_bottom = 182
	_activities_button.pressed.connect(func() -> void: open_panel(LobbyPanels.ACTIVITIES))
	var icon := LobbyIcon.new()
	icon.icon = LobbyIcon.ACTIVITIES
	icon.follow_menu_accent = true
	icon.position = Vector2(12, 14)
	icon.size = Vector2(30, 30)
	_activities_button.add_child(icon)
	_activities_button.add_theme_constant_override(&"h_separation", 0)
	_activities_button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.add_child(_activities_button)
	_bar_buttons[LobbyPanels.ACTIVITIES] = _activities_button


func _bar_button(id: StringName, text: String, icon_id: StringName, accent: Color) -> Button:
	var button := LobbyStyle.button("", accent, 15)
	button.name = "%sButton" % String(id).capitalize().replace(" ", "")
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(172, 40)
	button.pressed.connect(func() -> void: open_panel(id))
	var column := HBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var icon := LobbyIcon.new()
	icon.icon = icon_id
	icon.follow_menu_accent = true
	icon.custom_minimum_size = Vector2(30, 30)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var label := LobbyStyle.label(text, 14, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)
	var key := LobbyStyle.label(OS.get_keycode_string(LobbyPanels.KEYS.get(id, KEY_NONE)), 11, LobbyStyle.GOLD_DIM)
	key.name = "KeyHint"
	key.position = Vector2(6, 3)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(key)
	return button


func _build_prompt() -> void:
	_prompt = PanelContainer.new()
	_prompt.name = "InteractPrompt"
	_prompt.add_theme_stylebox_override(&"panel", LobbyStyle.glass_panel(LobbyStyle.GOLD, true, 14.0, 8.0))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -170
	_prompt.offset_bottom = -126
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	_hud.add_child(_prompt)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	_prompt.add_child(row)
	_prompt_key = LobbyStyle.label("E", 18, Color(0.05, 0.04, 0.02), LobbyStyle.FONT_MEDIUM)
	var chip := PanelContainer.new()
	var chip_style := StyleBoxFlat.new()
	chip_style.bg_color = LobbyStyle.GOLD
	chip_style.set_corner_radius_all(4)
	chip_style.content_margin_left = 8
	chip_style.content_margin_right = 8
	chip.add_theme_stylebox_override(&"panel", chip_style)
	chip.add_child(_prompt_key)
	row.add_child(chip)
	_prompt_text = LobbyStyle.label("", 19, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM)
	row.add_child(_prompt_text)


func _build_toast() -> void:
	_toast = LobbyStyle.label("", 18, LobbyStyle.TEXT)
	_toast.name = "Toast"
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_left = -380
	_toast.offset_right = 380
	_toast.offset_top = 70
	_toast.visible = false
	_hud.add_child(_toast)


func _build_caption() -> void:
	_caption = VBoxContainer.new()
	_caption.name = "ArrivalCaption"
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.offset_left = 70
	_caption.offset_bottom = -64
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.visible = false
	_root.add_child(_caption)
	var line := ColorRect.new()
	line.color = LobbyStyle.GOLD
	line.custom_minimum_size = Vector2(90, 3)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_caption.add_child(line)
	_caption.add_child(LobbyStyle.label("ESTAÇÃO LIMIAR", 48, LobbyStyle.TEXT, LobbyStyle.FONT_MEDIUM))
	_caption.add_child(LobbyStyle.label("Cidade-farol sob o planeta Velaris · último porto do Corredor Órion", 18, LobbyStyle.MUTED))
	var skip := LobbyStyle.label("", 15, LobbyStyle.GOLD_DIM)
	skip.name = "SkipHint"
	_caption.add_child(skip)


# --- Estados -------------------------------------------------------------------------

func _hook_hub_world() -> void:
	var hub := get_tree().get_first_node_in_group(&"hub_world") as HubWorld
	if hub == null:
		_set_arrived(true)
		return
	if hub.has_arrived():
		_set_arrived(true)
	else:
		_set_arrived(false)
		hub.arrival_finished.connect(func(_skipped: bool) -> void: _set_arrived(true))


func _set_arrived(arrived: bool) -> void:
	_arrived = arrived
	_caption.visible = not arrived
	(_caption.get_node(^"SkipHint") as Label).text = "Toque para pular" if InputService.current_scheme == InputService.Scheme.TOUCH \
		else "Pressione qualquer botão para pular"
	_refresh_walk_visibility()
	if arrived:
		_hud.modulate.a = 0.0
		create_tween().tween_property(_hud, "modulate:a", 1.0, 0.6)


func has_arrived() -> bool:
	return _arrived


func _refresh_walk_visibility() -> void:
	var walking := _arrived and GameManager.state != GameState.Id.PAUSED
	_hud.visible = _arrived
	_markers.visible = walking
	_refresh_touch_quick_nav_visibility()
	_activities_button.visible = walking
	if _touch_host != null:
		_touch_host.visible = walking
	if _touch != null and not walking:
		_touch.release_all()


func _on_touch_quick_nav_visibility_changed(_shown: bool) -> void:
	_refresh_touch_quick_nav_visibility()


func _refresh_touch_quick_nav_visibility() -> void:
	var walking := _arrived and GameManager.state != GameState.Id.PAUSED
	(_hud.get_node(^"BottomBar") as Control).visible = walking and InputService.are_touch_quick_nav_shortcuts_shown()


func _on_game_state_changed(_previous: int, new_state: int) -> void:
	if new_state == GameState.Id.PAUSED:
		if not _pending_panel.is_empty():
			_show_pending_panel()
		elif get_open_panel() == null:
			_menu.visible = true
			_menu.on_shown()
	elif new_state == GameState.Id.GAMEPLAY:
		_menu.visible = false
		_menu.on_hidden()
		if get_open_panel() != null:
			_discard_panel()
	_refresh_walk_visibility()


func _show_pending_panel() -> void:
	var pending := _pending_panel
	_pending_panel = []
	_show_panel(pending[0], pending[1])


func _show_panel(panel_id: StringName, context: Dictionary) -> void:
	_discard_panel()
	var panel: Control = null
	if _custom_panels.has(panel_id):
		panel = (_custom_panels[panel_id] as PackedScene).instantiate() as Control
	else:
		panel = LobbyPanels.build(panel_id, get_tree(), context)
	if panel == null:
		return
	_open_panel = panel
	_open_panel_id = panel_id
	if panel.has_signal(&"closed"):
		panel.connect(&"closed", _on_panel_closed)
	_panel_host.add_child(panel)
	_refresh_walk_visibility()
	panel_opened.emit(panel_id)


## Fecha o painel sem mexer na pausa (troca de estado já em andamento).
func _discard_panel() -> void:
	var panel := get_open_panel()
	if panel == null:
		return
	if panel.has_signal(&"closed") and panel.is_connected(&"closed", _on_panel_closed):
		panel.disconnect(&"closed", _on_panel_closed)
	if panel.has_method(&"close"):
		panel.call(&"close")
	else:
		panel.queue_free()
	var id := _open_panel_id
	_open_panel = null
	_open_panel_id = &""
	panel_closed.emit(id)


func _on_panel_closed() -> void:
	var id := _open_panel_id
	_open_panel = null
	_open_panel_id = &""
	panel_closed.emit(id)
	if _panel_from_menu and GameManager.state == GameState.Id.PAUSED:
		_menu.visible = true
		_menu.on_shown()
	elif GameManager.state == GameState.Id.PAUSED:
		GameManager.set_paused(false)
	_refresh_walk_visibility()


func _on_options_requested() -> void:
	if _menu.visible:
		_menu.open_settings()


func _on_interacted(target_id: StringName, kind: StringName) -> void:
	if target_id == LobbyPanels.SYNTHESIS_TERMINAL and kind == Interactable.KIND_TERMINAL:
		open_panel(LobbyPanels.SYNTHESIS)
		return
	if kind != Interactable.KIND_NPC:
		return
	var npc := DataRegistry.get_definition(NpcDefinition.CATEGORY, target_id) as NpcDefinition
	if npc == null or npc.panel_id == &"":
		return
	open_panel(npc.panel_id, {"npc": npc})


func _on_player_spawned(player: Node3D) -> void:
	_player = player as Player
	if _interaction != null and _interaction.focus_changed.is_connected(_on_focus_changed):
		_interaction.focus_changed.disconnect(_on_focus_changed)
	_interaction = _player.get_interaction() if _player != null else null
	if _interaction != null:
		_interaction.focus_changed.connect(_on_focus_changed)


func _on_player_despawned() -> void:
	_player = null
	_interaction = null
	_on_focus_changed(null)


func _on_focus_changed(target: Node) -> void:
	_markers.focused = target
	_prompt.visible = target != null
	if target != null:
		_prompt_text.text = PlayerInteraction.prompt_text_of(target)
		_prompt_key.text = GameplayHud.interact_key_for(InputService.current_scheme)


func _on_scheme_changed(_scheme: int) -> void:
	if _prompt.visible:
		_prompt_key.text = GameplayHud.interact_key_for(InputService.current_scheme)
	_refresh_walk_visibility()


func _refresh_mission() -> void:
	var missions := DataRegistry.get_all(MissionDefinition.CATEGORY).filter(
		func(item: GameDefinition) -> bool:
			return item is MissionDefinition and (item as MissionDefinition).scene_id != &"estacao_aurora")
	var giver := ""
	for definition: GameDefinition in DataRegistry.get_all(NpcDefinition.CATEGORY):
		var npc := definition as NpcDefinition
		if npc != null and npc.panel_id == LobbyPanels.ACTIVITIES:
			giver = npc.display_name
			break
	if missions.is_empty():
		_mission_title.text = "Explore a Estação Limiar"
		_mission_hint.text = "Nenhuma missão registrada"
		return
	# A ordem alfabética do catálogo não deve trocar o convite de entrada
	# quando uma campanha ou um assalto novo é acrescentado.
	var featured := DataRegistry.get_definition(MissionDefinition.CATEGORY, SceneIds.ASSAULT) as MissionDefinition
	if featured == null:
		featured = missions[0] as MissionDefinition
	_mission_title.text = featured.display_name
	_mission_hint.text = "Fale com %s" % giver if not giver.is_empty() else "Abra ATIVIDADES"


func _show_entry_notice() -> void:
	var text := ""
	match GameManager.last_lobby_entry:
		GameManager.LobbyEntry.SAVE_UNREADABLE:
			text = SAVE_UNREADABLE_TEXT
		GameManager.LobbyEntry.SAVE_UNAVAILABLE:
			text = SAVE_UNAVAILABLE_TEXT
		GameManager.LobbyEntry.FIRST_RUN:
			text = FIRST_RUN_TEXT
	if text.is_empty():
		return
	_toast.text = text
	_toast.visible = true
	var warning := GameManager.last_lobby_entry != GameManager.LobbyEntry.FIRST_RUN
	_toast.add_theme_color_override(&"font_color", HudStyle.WARNING if warning else LobbyStyle.TEXT)
	if not warning:
		get_tree().create_timer(TOAST_SECONDS, true).timeout.connect(_hide_toast)


func _hide_toast() -> void:
	if is_instance_valid(_toast):
		_toast.visible = false
