class_name LobbyPanels
extends RefCounted
## Ids e painéis mínimos funcionais do lobby, com os dados REAIS do `PlayerData`
## (nível/XP, inventário, loadout) e do `DataRegistry` (missões, habilidades).
## Os painéis completos (onda C, outro agente) entram por `LobbyHud.register_panel()`
## com os mesmos ids; estes continuam como reserva.

const CHARACTER := &"character"
const ARSENAL := &"arsenal"
const INVENTORY := &"inventory"
const ABILITIES := &"abilities"
const MAP := &"map"
const ACTIVITIES := &"activities"
const INFO := &"info"
const SYNTHESIS := &"weapon_synthesis"
const WEAPON_VENDOR := &"weapon_vendor"
const SYNTHESIS_TERMINAL := &"farol_weapon_synthesis"

## Ordem da barra inferior.
const BAR_ORDER: Array[StringName] = [CHARACTER, ARSENAL, INVENTORY, ABILITIES, MAP]
const TITLES := {
	CHARACTER: "Personagem", ARSENAL: "Arsenal", INVENTORY: "Inventário", ABILITIES: "Habilidades",
	MAP: "Mapa", ACTIVITIES: "Atividades", INFO: "Informações", SYNTHESIS: "Síntese de Armas", WEAPON_VENDOR: "Loja de armas",
}
const ICONS := {
	CHARACTER: LobbyIcon.CHARACTER, ARSENAL: LobbyIcon.ARSENAL, INVENTORY: LobbyIcon.INVENTORY,
	ABILITIES: LobbyIcon.ABILITIES, MAP: LobbyIcon.MAP, ACTIVITIES: LobbyIcon.ACTIVITIES, INFO: LobbyIcon.EMBLEM, SYNTHESIS: LobbyIcon.ARSENAL, WEAPON_VENDOR: LobbyIcon.INVENTORY,
}
## Atalhos de teclado (lobby, fora dos menus). Ver docs/ENTRADA.md.
const KEYS := {
	CHARACTER: KEY_U, ARSENAL: KEY_B, INVENTORY: KEY_I, ABILITIES: KEY_K, MAP: KEY_M, ACTIVITIES: KEY_J,
}
## Treino oferecido nas Atividades além das missões.
const TRAINING_SCENE_ID := SceneIds.DEFAULT_WORLD


static func title_of(id: StringName) -> String:
	return str(TITLES.get(id, String(id).capitalize()))


static func is_known(id: StringName) -> bool:
	return TITLES.has(id)


static func player_data(tree: SceneTree) -> PlayerDataService:
	return tree.root.get_node_or_null(^"PlayerData") as PlayerDataService


## Painel mínimo de `id` (null se o id não existe). `context` pode trazer o NPC
## que abriu o painel (`npc`: NpcDefinition) para a fala de abertura.
static func build(id: StringName, tree: SceneTree, context: Dictionary = {}) -> LobbyPanel:
	if not is_known(id):
		return null
	var data := player_data(tree)
	var panel := LobbyPanel.new()
	match id:
		CHARACTER:
			_build_character(panel, data)
		ARSENAL:
			_build_arsenal(panel, data)
		INVENTORY:
			_build_inventory(panel, data)
		ABILITIES:
			_build_abilities(panel, data)
		MAP:
			_build_map(panel, tree)
		ACTIVITIES:
			_build_activities(panel, data)
		INFO:
			_build_info(panel)
		SYNTHESIS:
			_build_armament_counter(panel, data, SYNTHESIS)
		WEAPON_VENDOR:
			_build_armament_counter(panel, data, WEAPON_VENDOR)
	var npc := context.get("npc") as NpcDefinition
	if npc != null and not npc.greeting.is_empty():
		var quote := LobbyStyle.label("%s: “%s”" % [npc.display_name, npc.greeting], 18, npc.accent)
		quote.name = "Greeting"
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote.custom_minimum_size = Vector2(820, 0)
		panel.get_content().add_child(quote)
		panel.get_content().move_child(quote, 0)
	return panel


static func level_line(data: PlayerDataService) -> String:
	if data == null:
		return ""
	var p := data.progression
	if p.is_max_level():
		return "Nível %d (máximo) · %d XP" % [p.get_level(), p.get_total_xp()]
	return "Nível %d · %d / %d XP" % [p.get_level(), p.get_xp_into_level(), p.get_xp_needed_for_next_level()]


static func item_name(data: PlayerDataService, item_id: StringName) -> String:
	if data == null or item_id == &"":
		return "—"
	var item := data.catalog.get_item(item_id)
	return item.display_name if item != null else String(item_id)


static func rarity_color(data: PlayerDataService, item_id: StringName) -> Color:
	if data == null or item_id == &"":
		return LobbyStyle.MUTED
	return data.catalog.get_rarity_color(data.catalog.get_item_rarity(item_id))


static func shard_count(data: PlayerDataService) -> int:
	return data.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID) if data != null else 0


# --- Painéis ------------------------------------------------------------------------

static func _build_character(panel: LobbyPanel, data: PlayerDataService) -> void:
	panel.setup(CHARACTER, title_of(CHARACTER), level_line(data), ICONS[CHARACTER])
	_expand_armory_stage(panel)
	if data != null:
		var fitting := preload("res://ui/lobby/guardian_equipment.gd").new()
		panel.add_custom(fitting)
		fitting.setup(data)
		panel.set_initial_focus(fitting.get_entry_focus())



static func _build_arsenal(panel: LobbyPanel, data: PlayerDataService) -> void:
	panel.setup(ARSENAL, title_of(ARSENAL), "NOVA     /     ESTAÇÃO LIMIAR", LobbyIcon.EMBLEM)
	_expand_armory_stage(panel)
	if data == null:
		panel.add_text("Dados do jogador indisponíveis.")
		return
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 8)
	panel.add_custom(tabs)
	var catalog_tab := LobbyStyle.button("Catálogo", LobbyStyle.ICE, 15)
	var builds_tab := LobbyStyle.button("Equipamento", LobbyStyle.GOLD, 15)
	builds_tab.name = "OpenArsenalBuilds"
	catalog_tab.name = "OpenArsenalCatalog"
	for tab: Button in [catalog_tab, builds_tab]:
		tab.toggle_mode = true
		LobbyStyle.style_arsenal_button(tab, Color("#e3c998"))
		tab.custom_minimum_size.y = 38
		tabs.add_child(tab)
	tabs.move_child(builds_tab, 0)
	var workbench := preload("res://ui/lobby/guardian_armory.gd").new()
	panel.add_custom(workbench)
	workbench.hide()
	var builds := preload("res://ui/lobby/guardian_equipment.gd").new()
	panel.add_custom(builds)
	var switch := func(to_builds: bool) -> void:
		if not to_builds and workbench.get_entry_focus() == null:
			workbench.setup(data, false)
		if to_builds and builds.data == null:
			builds.setup(data)
		builds.visible = to_builds
		workbench.visible = not to_builds
		builds_tab.set_pressed_no_signal(to_builds)
		catalog_tab.set_pressed_no_signal(not to_builds)
	builds_tab.pressed.connect(switch.bind(true))
	catalog_tab.pressed.connect(switch.bind(false))
	switch.call(true)
	panel.set_initial_focus(builds.get_entry_focus())

static func _expand_armory_stage(panel: LobbyPanel, terminal_tint: Vector3 = Vector3.ZERO) -> void:
	var backdrop := panel.get_child(0) as ColorRect
	backdrop.color = Color.WHITE
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://ui/lobby/arsenal_atmosphere.gdshader")
	haze.set_shader_parameter(&"terminal_tint", terminal_tint)
	backdrop.material = haze
	var title := panel.find_child("Title", true, false) as Label
	title.add_theme_font_override(&"font", LobbyStyle.FONT_LIGHT)
	title.add_theme_font_size_override(&"font_size", 40 if panel.panel_id == ARSENAL else 36)
	var subtitle := panel.find_child("Subtitle", true, false) as Label
	if subtitle != null:
		subtitle.add_theme_color_override(&"font_color", Color("#bdb7aa"))
		subtitle.add_theme_font_size_override(&"font_size", 14)
	LobbyStyle.style_arsenal_button(panel.get_close_button(), Color("#d7cec0"))
	var frame := panel.find_child("Frame", true, false) as PanelContainer
	var rim := StyleBoxFlat.new()
	rim.bg_color = Color.TRANSPARENT
	rim.content_margin_left = 8.0
	rim.content_margin_right = 8.0
	rim.content_margin_top = 5.0
	rim.content_margin_bottom = 9.0
	frame.add_theme_stylebox_override(&"panel", rim)
	var scroll := panel.get_content().get_parent() as ScrollContainer
	scroll.custom_minimum_size.y = 540.0
	var bar := scroll.get_v_scroll_bar()
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(0.62, 0.60, 0.56, 0.10)
	rail.content_margin_left = 2
	rail.content_margin_right = 2
	bar.add_theme_stylebox_override(&"scroll", rail)
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		var grip := rail.duplicate() as StyleBoxFlat
		grip.bg_color = Color("#a29b8d") if state == &"grabber" else Color("#eed4a7")
		bar.add_theme_stylebox_override(state, grip)
	# O foco continua alcançável em telas compactas; em paisagem há espaço para os três modelos.
	var fit_width := func() -> void:
		scroll.custom_minimum_size.x = clampf(panel.size.x - 108.0, 850.0, 1370.0)
	panel.resized.connect(fit_width)
	fit_width.call()


static func _build_armament_counter(panel: LobbyPanel, data: PlayerDataService, id: StringName) -> void:
	var vendor := id == WEAPON_VENDOR
	var subtitle := "Intendente Brann-7 · posto de suprimentos" if vendor else "Farol do Limiar · terminal de fabricação"
	panel.setup(id, title_of(id), subtitle, LobbyIcon.INVENTORY if vendor else LobbyIcon.SHARD)
	_expand_armory_stage(panel, Vector3(0.064, 0.029, 0.0) if vendor else Vector3(-0.039, 0.020, 0.015))
	if data == null:
		panel.add_text("Dados do jogador indisponíveis.")
		return
	var counter := preload("res://ui/lobby/armament_counter.gd").new()
	panel.add_custom(counter)
	counter.setup(data, vendor)
	panel.set_initial_focus(counter.get_entry_focus())


static func _build_inventory(panel: LobbyPanel, data: PlayerDataService) -> void:
	panel.setup(INVENTORY, title_of(INVENTORY), "Registro de armas, armaduras e suprimentos", ICONS[INVENTORY])
	if data == null:
		panel.add_text("Dados do jogador indisponíveis.")
		return
	var registry := preload("res://ui/lobby/guardian_armory.gd").new()
	panel.add_custom(registry)
	registry.setup(data, true)
	panel.set_initial_focus(registry.get_entry_focus())


static func _build_abilities(panel: LobbyPanel, data: PlayerDataService) -> void:
	panel.setup(ABILITIES, title_of(ABILITIES), "Técnicas registradas e atributos que as alimentam", ICONS[ABILITIES])
	var abilities := DataRegistry.get_all(&"ability")
	panel.add_section("Habilidades")
	if abilities.is_empty():
		panel.add_text("Nenhuma habilidade registrada no catálogo deste build (resources/definitions/abilities está vazio).")
	for ability: GameDefinition in abilities:
		panel.add_row(ability.display_name, "", LobbyStyle.ICE, ability.description)
	if data == null:
		return
	panel.add_section("Atributos")
	for stat: StringName in [EquipmentStats.FOCUS, EquipmentStats.RECOVERY, EquipmentStats.STRENGTH]:
		var points := data.get_stat_points(stat)
		panel.add_row(EquipmentStats.get_display_name(stat), "%d pts" % points, LobbyStyle.ICE, EquipmentStats.describe_effect(stat, points))


static func _build_map(panel: LobbyPanel, tree: SceneTree) -> void:
	panel.setup(MAP, title_of(MAP), "Estação Limiar · praça, terraço da esfera e postos", ICONS[MAP])
	var view := LobbyMapView.new()
	view.name = "MapView"
	panel.add_custom(view)
	view.refresh_from_tree(tree)


static func _build_activities(panel: LobbyPanel, data: PlayerDataService) -> void:
	panel.setup(ACTIVITIES, title_of(ACTIVITIES), "Operações disponíveis a partir da Estação Limiar", ICONS[ACTIVITIES])
	var level := data.get_level() if data != null else 1
	var missions := DataRegistry.get_all(MissionDefinition.CATEGORY)
	panel.add_section("Missões")
	for definition: GameDefinition in missions:
		var mission := definition as MissionDefinition
		if mission == null or not DataRegistry.has_definition(SceneDefinition.CATEGORY, mission.scene_id):
			continue
		if mission is EarthActivityDefinition and (mission as EarthActivityDefinition).cache_pickup:
			continue
		var rewards := "Recompensa: %d XP" % mission.reward_xp
		if not mission.reward_items.is_empty():
			var names := PackedStringArray()
			for item_id: StringName in mission.reward_items:
				names.append(item_name(data, item_id))
			rewards += " · " + ", ".join(names)
		panel.add_row(mission.display_name, "Nível %d" % mission.recommended_level,
			LobbyStyle.GOLD if level >= mission.recommended_level else HudStyle.WARNING,
			"%s\n%d objetivos · %s" % [mission.description, mission.get_objective_count(), rewards])
		if mission.id == &"earth_cobalto_echo":
			# Esta missão começa no terminal físico, não ao carregar a Terra.
			panel.add_text("Inicie na Estação Cobalto, na Terra. Use a nave para chegar à Trilha da Neblina.", LobbyStyle.MUTED, 16)
			continue
		if mission.id == &"collector_calibration":
			panel.add_text("Complete Eco da Várzea e use o elevador do Coletor na Terra.", LobbyStyle.MUTED, 16)
			continue
		if mission.scene_id == &"estacao_aurora":
			panel.add_text("Na Terra, siga pelo ramal a leste do Arquivo e use a eclusa A–07. As missões começam nos terminais da estação.", LobbyStyle.MUTED, 16)
			continue
		var scene_id := mission.scene_id
		var start := panel.add_content_button("Iniciar: %s" % mission.display_name, func() -> void: start_activity(scene_id))
		start.name = "Start_%s" % mission.id
	panel.add_section("Treino")
	panel.add_row("Arena Zênite", "Livre", LobbyStyle.ICE, "Campo de testes de movimento, câmera e combate (inimigos que reaparecem).")
	var training := panel.add_content_button("Ir para a Arena Zênite", func() -> void: start_activity(TRAINING_SCENE_ID), LobbyStyle.ICE)
	training.name = "Start_training"


## Sai do lobby para uma atividade (salva antes; o `GameManager` despausa na troca).
static func start_activity(scene_id: StringName) -> void:
	if not DataRegistry.has_definition(SceneDefinition.CATEGORY, scene_id):
		Log.warn("LobbyPanels", "Atividade sem cena registrada: %s" % scene_id)
		return
	GameManager.save_progress()
	SceneManager.change_scene(scene_id)


static func _build_info(panel: LobbyPanel) -> void:
	panel.setup(INFO, title_of(INFO), "Perfil, aparelho e projeto (para relatos de teste)", ICONS[INFO])
	var text := build_info_text()
	var label := panel.add_text(text, LobbyStyle.TEXT, 17)
	label.name = "InfoText"
	var copy := panel.add_action("Copiar diagnóstico", func() -> void: DisplayServer.clipboard_set(text))
	copy.name = "CopyButton"


static func build_info_text() -> String:
	var lines := PackedStringArray()
	lines.append("PERFIL")
	if GameManager.has_saved_game():
		var header := SaveManager.get_slot_header(GameManager.ACTIVE_SLOT)
		var summary: Dictionary = {}
		var raw_summary: Variant = header.get("summary", {})
		if raw_summary is Dictionary:
			summary = raw_summary
		lines.append("Nome: %s" % str(summary.get("profile_name", "-")))
		lines.append("Tempo de jogo: %s" % _format_playtime(int(summary.get("playtime_seconds", 0))))
		lines.append("Último save: %s" % _format_timestamp(int(header.get("saved_at_unix", 0))))
	else:
		lines.append("Nenhum jogo salvo.")
	lines.append("")
	lines.append("APARELHO")
	var platform := PlatformInfo.get_summary()
	lines.append("%s · %s" % [str(platform.get("model", "?")), str(platform.get("os", "?"))])
	lines.append("GPU: %s" % str(platform.get("gpu", "?")))
	lines.append("Renderizador: %s · Classe: %s" % [str(platform.get("rendering_method", "?")), str(platform.get("device_tier", "?"))])
	lines.append("Memória: %s MB · Núcleos: %s" % [str(platform.get("memory_mb", "?")), str(platform.get("cpu_cores", "?"))])
	lines.append("")
	lines.append("PROJETO")
	lines.append("Definições: %d · Problemas: %d" % [DataRegistry.get_total_count(), DataRegistry.get_problem_count()])
	lines.append("Godot %s · Nova v%s" % [str(platform.get("engine", "?")), str(ProjectSettings.get_setting("application/config/version", "0.0.0"))])
	return "\n".join(lines)


@warning_ignore("integer_division")
static func _format_playtime(total_seconds: int) -> String:
	return "%02d:%02d:%02d" % [total_seconds / 3600, (total_seconds % 3600) / 60, total_seconds % 60]


static func _format_timestamp(unix_seconds: int) -> String:
	if unix_seconds <= 0:
		return "-"
	var bias_minutes := int(Time.get_time_zone_from_system().get("bias", 0))
	return Time.get_datetime_string_from_unix_time(unix_seconds + bias_minutes * 60, true)

