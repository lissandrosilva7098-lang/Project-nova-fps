class_name TouchControls
extends Control
## Conjunto de controles na tela: analógico flutuante, área de olhar e botões.
##
## Aparece apenas quando `InputService` indica que os controles de toque
## estão ativos e o jogo não está pausado. Ao esconder, solta tudo para que
## nenhuma ação fique "presa".
##
## Layout (Fase 3): lado esquerdo = analógico flutuante (a `TouchMoveZone` repassa
## os toques da metade esquerda), tiro secundário (opcional nas opções), correr,
## câmera 1ª/3ª e pausa no canto inferior esquerdo; lado direito = cluster de
## combate (tiro grande, mirar, pular, recarregar, trocar arma, golpe, habilidades 1
## e 2 e "Usar", que só aparece com um interativo por perto).
##
## Escala por grupo: cada lado escala em torno do próprio canto (posições e
## tamanhos juntos), então os botões nunca se sobrepõem entre si. A escala efetiva
## = geral × grupo, limitada para o grupo caber na fração da tela reservada a ele
## (`MAX_HEIGHT_FRACTION`/`MAX_WIDTH_FRACTION`): o "tamanho seguro".
##
## Personalização: centro normalizado (0..1) na área segura e escala por controle.
## O preview recebe um rascunho independente; a HUD jogável lê GameSettings.

## Elementos que a personalização pode mexer (analógico e botões).
const ELEMENT_MOVE_STICK := &"move_stick"
const ELEMENT_FIRE := &"fire"
const ELEMENT_JUMP := &"jump"
const ELEMENT_CROUCH := &"crouch"
const ELEMENT_RELOAD := &"reload"
const ELEMENT_SPRINT := &"sprint"
const ELEMENT_PAUSE := &"pause"
const ELEMENT_FIRE_LEFT := &"fire_left"
const ELEMENT_AIM := &"aim"
const ELEMENT_SWAP := &"weapon_swap"
const ELEMENT_MELEE := &"melee"
const ELEMENT_PULSE := &"pulse_grenade"
const ELEMENT_ABILITY_1 := &"ability_1"
const ELEMENT_ABILITY_2 := &"ability_2"
const ELEMENT_INTERACT := &"interact"

## Grupos de escala.
const GROUP_MOVE := &"move"
const GROUP_COMBAT := &"combat"
## Fração da área segura que cada grupo pode ocupar (altura e largura).
const MAX_HEIGHT_FRACTION := {&"move": 0.68, &"combat": 0.72}
const MAX_WIDTH_FRACTION := 0.45
## Meia-dimensão da área central livre (com folga) e o passo da busca do limite.
const CENTER_FREE_HALF := Vector2(140.0, 100.0)
const MIN_SAFE_SCALE := 0.6
const SCALE_SEARCH_STEP := 0.01

## Chaves do dicionário de cada elemento em `apply_layout()`.
const LAYOUT_OFFSET := "offset" # Compatibilidade com testes/edições legadas em memória.
const LAYOUT_POSITION := "position"
const LAYOUT_SCALE := "scale"
const LAYOUT_VISIBLE := "visible"

var _is_paused: bool = false
var _elements: Dictionary = {}
var _groups: Dictionary = {}
## Centro e meia-dimensão padrão de cada elemento (relativos ao canto da âncora).
var _default_centers: Dictionary = {}
var _anchors: Dictionary = {}
var _half_sizes: Dictionary = {}
## Retângulo (relativo ao canto) que cada grupo ocupa na escala 1.
var _group_extents: Dictionary = {}
var _layout: Dictionary = {}
var _layout_preview := false
var _preview_stick_visible := true
var _interaction: PlayerInteraction = null
var _driver_candidate: Player = null
## Elementos escondidos por quem usa os controles (lobby: sem os de combate).
var _suppressed: Array[StringName] = []

@onready var _stick: VirtualStick = %MoveStick
@onready var _look_area: TouchLookArea = %LookArea
@onready var _move_zone: TouchMoveZone = %MoveZone
@onready var _buttons_root: Control = %Layout
@onready var _buttons: Array[TouchButton] = [
	%CrouchButton, %JumpButton, %SprintButton, %PauseButton, %FireButton, %ReloadButton,
	%LeftFireButton, %AimButton, %SwapButton, %MeleeButton, %PulseButton, %Ability1Button, %Ability2Button, %InteractButton]


func _ready() -> void:
	PlayerData.loadout.power_changed.connect(_refresh_optional_elements)
	_register_elements()
	if not _layout_preview:
		_layout = GameSettings.get_touch_layout()
	_apply_preview_input_mode()
	_move_zone.stick = _stick
	InputService.touch_controls_visibility_changed.connect(_on_visibility_requested)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.player_despawned.connect(_on_player_despawned)
	GameSettings.setting_changed.connect(_on_setting_changed)
	_buttons_root.resized.connect(_apply_appearance)
	_apply_appearance()
	_refresh_optional_elements()
	_refresh()
	var existing := get_tree().get_first_node_in_group(&"player") as Player
	if existing != null and not _layout_preview:
		_bind_player(existing)


func _notification(what: int) -> void:
	# Perder o foco ou ir para segundo plano pode "engolir" o fim do toque:
	# solta tudo para nenhuma ação ficar presa.
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()


## Solta o analógico, a área de olhar e todos os botões.
func release_all() -> void:
	_stick.release()
	_look_area.release()
	for button: TouchButton in _buttons:
		button.release()


## Elementos personalizáveis, por id.
func get_elements() -> Dictionary:
	return _elements


## Grupo de escala de um elemento (`GROUP_MOVE` ou `GROUP_COMBAT`).
func get_group_of(id: StringName) -> StringName:
	return _groups.get(id, GROUP_COMBAT)


## Aplica somente a esta instância, sem gravar ou modificar o perfil.
func apply_layout(layout: Dictionary) -> void:
	_layout = GameSettings.sanitize_touch_layout(layout)
	# Mantém o contrato anterior de offset local sem gravá-lo ou usá-lo no editor.
	for id: StringName in _elements:
		var raw: Variant = layout.get(id)
		if raw is Dictionary:
			var offset: Variant = (raw as Dictionary).get(LAYOUT_OFFSET)
			if offset is Vector2 and (offset as Vector2).is_finite():
				var entry: Dictionary = _layout.get(id, {})
				entry[LAYOUT_OFFSET] = offset
				_layout[id] = entry
	if is_node_ready():
		_apply_appearance()
		_refresh_optional_elements()


func set_layout_preview(enabled: bool) -> void:
	_layout_preview = enabled
	if not is_node_ready():
		return
	release_all()
	if not enabled:
		_layout = GameSettings.get_touch_layout()
	_apply_preview_input_mode()
	_refresh_optional_elements()
	_apply_appearance()
	_refresh()


## Simula a preferência visual sem mudar o jogo nem o arquivo de opções.
func set_preview_stick_visible(shown: bool) -> void:
	_preview_stick_visible = shown
	if is_node_ready() and _layout_preview:
		_refresh_optional_elements()


func get_layout_area() -> Rect2:
	return _buttons_root.get_global_rect() if is_node_ready() else Rect2()


func get_layout_element_position(id: StringName) -> Vector2:
	var area := get_layout_area()
	var control := _elements.get(id) as Control
	if control == null or area.size.x <= 0.0 or area.size.y <= 0.0:
		return Vector2.ZERO
	return ((control.get_global_rect().get_center() - area.position) / area.size).clamp(Vector2.ZERO, Vector2.ONE)


func _apply_preview_input_mode() -> void:
	var input_controls: Array[Control] = [_stick, _look_area, _move_zone]
	for button: TouchButton in _buttons:
		input_controls.append(button)
	for control: Control in input_controls:
		control.set_meta(&"hud_layout_preview", _layout_preview)
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE if _layout_preview else Control.MOUSE_FILTER_STOP


## Escala efetiva de um grupo agora (geral × grupo, limitada ao tamanho seguro).
func get_group_scale(group: StringName) -> float:
	var key := SettingKeys.CONTROLS_TOUCH_SCALE_MOVE if group == GROUP_MOVE else SettingKeys.CONTROLS_TOUCH_SCALE_COMBAT
	var wanted := GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_SCALE) * GameSettings.get_float(key)
	return minf(wanted, get_group_scale_limit(group))


## Maior escala com que o grupo ainda cabe na fração da área segura reservada a ele.
func get_group_scale_limit(group: StringName) -> float:
	var area := _buttons_root.size
	var extent: Rect2 = _group_extents.get(group, Rect2())
	if area.x <= 0.0 or area.y <= 0.0 or extent.size.x <= 0.0 or extent.size.y <= 0.0:
		return INF
	var by_height := area.y * float(MAX_HEIGHT_FRACTION.get(group, 0.7)) / extent.size.y
	var by_width := area.x * MAX_WIDTH_FRACTION / extent.size.x
	var limit := minf(by_height, by_width)
	if group == GROUP_COMBAT:
		limit = minf(limit, 1.22)
	# Nenhum botão do grupo pode entrar na área central (mira e anel do dano).
	var center_rect := Rect2(area * 0.5 - CENTER_FREE_HALF, CENTER_FREE_HALF * 2.0)
	while limit > MIN_SAFE_SCALE and _group_hits(group, limit, center_rect, area):
		limit -= SCALE_SEARCH_STEP
	return limit


func _group_hits(group: StringName, group_scale: float, rect: Rect2, area: Vector2) -> bool:
	for id: StringName in _elements:
		if _groups[id] != group:
			continue
		var anchor: Vector2 = _anchors[id]
		var corner := area * anchor
		var center: Vector2 = corner + _default_centers[id] * group_scale
		var half: Vector2 = _half_sizes[id] * group_scale
		if Rect2(center - half, half * 2.0).intersects(rect):
			return true
	return false


func _register_elements() -> void:
	_elements = {
		ELEMENT_MOVE_STICK: _stick,
		ELEMENT_FIRE: %FireButton,
		ELEMENT_JUMP: %JumpButton,
		ELEMENT_CROUCH: %CrouchButton,
		ELEMENT_RELOAD: %ReloadButton,
		ELEMENT_SPRINT: %SprintButton,
		ELEMENT_PAUSE: %PauseButton,
		ELEMENT_FIRE_LEFT: %LeftFireButton,
		ELEMENT_AIM: %AimButton,
		ELEMENT_SWAP: %SwapButton,
		ELEMENT_MELEE: %MeleeButton,
		ELEMENT_PULSE: %PulseButton,
		ELEMENT_ABILITY_1: %Ability1Button,
		ELEMENT_ABILITY_2: %Ability2Button,
		ELEMENT_INTERACT: %InteractButton,
	}
	for id: StringName in _elements:
		var control: Control = _elements[id]
		var group := GROUP_MOVE if control.anchor_left < 0.5 else GROUP_COMBAT
		_groups[id] = group
		_anchors[id] = Vector2(control.anchor_left, control.anchor_top)
		var rect := Rect2(control.offset_left, control.offset_top,
			control.offset_right - control.offset_left, control.offset_bottom - control.offset_top)
		_default_centers[id] = rect.get_center()
		_half_sizes[id] = rect.size * 0.5
		# A placa superior usa a escala de combate, mas a sua âncora
		# oposta não deve encolher o conjunto de botões inferiores.
		if control.anchor_top < 0.5 or is_equal_approx(control.anchor_left, 0.5):
			continue
		var extent: Rect2 = _group_extents.get(group, Rect2())
		extent = extent.merge(rect) if _group_extents.has(group) else rect.merge(Rect2())
		_group_extents[group] = extent


func _apply_appearance() -> void:
	_buttons_root.modulate.a = 1.0 if _layout_preview else GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_OPACITY)
	var area := _buttons_root.size
	var scales := {GROUP_MOVE: get_group_scale(GROUP_MOVE), GROUP_COMBAT: get_group_scale(GROUP_COMBAT)}
	for id: StringName in _elements:
		var control: Control = _elements[id]
		var entry: Dictionary = _layout.get(id, {})
		var offset: Vector2 = entry.get(LAYOUT_OFFSET, Vector2.ZERO)
		var group_scale: float = scales[_groups[id]]
		var center: Vector2 = (_default_centers[id] + offset) * group_scale
		var half: Vector2 = _half_sizes[id]
		var element_scale := group_scale * float(entry.get(LAYOUT_SCALE, 1.0))
		var anchor: Vector2 = _anchors[id]
		var corner := area * anchor
		if anchor.y == 0.0:
			# Escalar a placa de armas não pode fazê-la subir por cima do radar.
			var authored: Vector2 = _default_centers[id]
			center.y = authored.y + half.y * (element_scale - 1.0)
		elif is_equal_approx(anchor.x, 0.5):
			# A escala do Véu não empurra o losango para cima dos medidores.
			var authored: Vector2 = _default_centers[id]
			center.y = authored.y - maxf(0.0, (element_scale - 1.0) * half.y)
		if entry.has(LAYOUT_POSITION):
			var position: Vector2 = entry[LAYOUT_POSITION]
			center = position * area - corner
		if not entry.is_empty() and not entry.has(LAYOUT_OFFSET) and area.x > 0.0 and area.y > 0.0:
			element_scale = minf(element_scale, minf(area.x / (2.0 * half.x), area.y / (2.0 * half.y)))
			var scaled_half := half * element_scale
			center = (center + corner).clamp(scaled_half, (area - scaled_half).max(scaled_half)) - corner
		control.offset_left = center.x - half.x
		control.offset_right = center.x + half.x
		control.offset_top = center.y - half.y
		control.offset_bottom = center.y + half.y
		control.pivot_offset = half
		control.scale = Vector2.ONE * element_scale


## Esconde elementos (ex.: o lobby, sem combate, esconde tiro, mira, recarga,
## troca, golpe, habilidades e câmera). Lista vazia = todos de volta.
func set_suppressed_elements(ids: Array[StringName]) -> void:
	_suppressed = ids.duplicate()
	_refresh_optional_elements()


func get_suppressed_elements() -> Array[StringName]:
	return _suppressed.duplicate()


## Sem entrada no perfil, conservamos as opções e as regras do jogo.
func default_layout_visibility(id: StringName) -> bool:
	match id:
		ELEMENT_FIRE_LEFT:
			return GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_LEFT_FIRE)
		ELEMENT_ABILITY_2:
			return AbilityCooldown.definition_for_slot(2) != null
	return true


func is_layout_element_enabled(id: StringName) -> bool:
	var entry: Dictionary = _layout.get(id, {})
	return bool(entry.get(LAYOUT_VISIBLE, default_layout_visibility(id)))


func _refresh_optional_elements(_power: StringName = &"") -> void:
	var driving := not _layout_preview and is_instance_valid(_driver_candidate) \
		and _driver_candidate.is_riding_exploration_vehicle()
	for id: StringName in _elements:
		var show_element := is_layout_element_enabled(id)
		if not _layout_preview:
			show_element = show_element and not _suppressed.has(id)
			if id == ELEMENT_INTERACT:
				# Always leave a way out when switching from controller to touch,
				# even if the user hid the generic interaction button on foot.
				show_element = (show_element or driving) and is_instance_valid(_interaction) and _interaction.has_focus()
			elif id in [ELEMENT_ABILITY_1, ELEMENT_ABILITY_2] and is_instance_valid(_driver_candidate):
				var active := ELEMENT_ABILITY_2 if _driver_candidate.get_equipped_power_slot() == 2 else ELEMENT_ABILITY_1
				show_element = show_element and id == active and not driving
			elif driving and id != ELEMENT_MOVE_STICK and id != ELEMENT_PAUSE:
				show_element = false
		_set_element_shown(id, show_element)
	# Ocultar só a arte continua diferente de remover o controle no editor.
	# Ao remover de verdade, o próximo toque na zona não reinicia o analógico.
	var allow_stick := is_layout_element_enabled(ELEMENT_MOVE_STICK) and not _suppressed.has(ELEMENT_MOVE_STICK)
	if not allow_stick:
		_stick.release()
	_stick.set_graphic_visible(_preview_stick_visible if _layout_preview
		else GameSettings.get_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK))
	_move_zone.visible = allow_stick and not _layout_preview


func _set_element_shown(id: StringName, shown: bool) -> void:
	var control: Control = _elements[id]
	if control.visible and not shown and control is TouchButton:
		(control as TouchButton).release()
	control.visible = shown


func _refresh() -> void:
	var should_show := _layout_preview or (InputService.are_touch_controls_shown() and not _is_paused)
	if visible and not should_show:
		release_all()
	visible = should_show


func _bind_player(player: Player) -> void:
	_driver_candidate = player
	for button: TouchButton in _buttons:
		button.bind_player(player)
	if _interaction != null and _interaction.focus_changed.is_connected(_on_focus_changed):
		_interaction.focus_changed.disconnect(_on_focus_changed)
	_interaction = player.get_interaction()
	if _interaction != null:
		_interaction.focus_changed.connect(_on_focus_changed)
	_refresh_optional_elements()


func _on_player_spawned(player: Node3D) -> void:
	if player is Player and not _layout_preview:
		_bind_player(player as Player)


func _on_player_despawned() -> void:
	_driver_candidate = null
	for button: TouchButton in _buttons:
		button.bind_player(null)
	_interaction = null
	_refresh_optional_elements()


func _on_focus_changed(_target: Node) -> void:
	_refresh_optional_elements()


func _on_visibility_requested(_is_shown: bool) -> void:
	_refresh()


func _on_game_state_changed(_previous_state: int, new_state: int) -> void:
	_is_paused = new_state in [GameState.Id.PAUSED, GameState.Id.CINEMATIC, GameState.Id.LOADING]
	_refresh()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.CONTROLS_HUD_LAYOUT:
		if not _layout_preview:
			apply_layout(GameSettings.get_touch_layout())
		return
	if key in [SettingKeys.CONTROLS_TOUCH_OPACITY, SettingKeys.CONTROLS_TOUCH_SCALE,
			SettingKeys.CONTROLS_TOUCH_SCALE_MOVE, SettingKeys.CONTROLS_TOUCH_SCALE_COMBAT]:
		_apply_appearance()
	elif key in [SettingKeys.CONTROLS_TOUCH_LEFT_FIRE, SettingKeys.CONTROLS_TOUCH_SHOW_STICK]:
		_refresh_optional_elements()
