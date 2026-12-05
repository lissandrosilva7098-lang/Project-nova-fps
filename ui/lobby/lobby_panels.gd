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
const SYNTHESIS_TERMINAL := &"farol_weapon_synthesis"

## Ordem da barra inferior.
const BAR_ORDER: Array[StringName] = [CHARACTER, ARSENAL, INVENTORY, ABILITIES, MAP]
const TITLES := {
	CHARACTER: "Personagem", ARSENAL: "Arsenal", INVENTORY: "Inventário", ABILITIES: "Habilidades",
	MAP: "Mapa", ACTIVITIES: "Atividades", INFO: "Informações", SYNTHESIS: "Síntese de Armas",
}
const ICONS := {
	CHARACTER: LobbyIcon.CHARACTER, ARSENAL: LobbyIcon.ARSENAL, INVENTORY: LobbyIcon.INVENTORY,
	ABILITIES: LobbyIcon.ABILITIES, MAP: LobbyIcon.MAP, ACTIVITIES: LobbyIcon.ACTIVITIES, INFO: LobbyIcon.EMBLEM, SYNTHESIS: LobbyIcon.ARSENAL,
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
			_build_synthesis(panel, data)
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
	if data != null:
		var fitting := preload("res://ui/lobby/guardian_equipment.gd").new()
		panel.add_custom(fitting)
		fitting.setup(data)
	panel.add_section("Perfil")
	panel.add_row("Nome", GameManager.profile.profile_name)
	if data != null:
		var p := data.progression
		panel.add_row("Nível", str(p.get_level()), LobbyStyle.GOLD)
		panel.add_row("Experiência total", "%d XP" % p.get_total_xp())
		if not p.is_max_level():
			panel.add_row("Próximo nível", "faltam %d XP" % (p.get_xp_needed_for_next_level() - p.get_xp_into_level()))
	panel.add_row("Tempo de jogo", _format_playtime(int(GameManager.profile.playtime_seconds)))
	if data == null:
		return


static func _build_arsenal(panel: LobbyPanel, data: PlayerDataService) -> void:
	panel.setup(ARSENAL, title_of(ARSENAL), "Armas do loadout e suprimentos", ICONS[ARSENAL])
	if data == null:
		panel.add_text("Dados do jogador indisponíveis.")
		return
	panel.add_section("Armas equipadas")
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		var item_id := data.loadout.get_equipped(slot)
		var detail := ""
		var weapon_id := data.get_equipped_weapon_id(slot)
		var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, weapon_id) as WeaponDefinition
		if weapon != null:
			detail = "Dano %.0f · %d disparos/min · pente %d · recarga %.1f s" % [
				weapon.damage, int(weapon.fire_rate_rpm), weapon.magazine_size, weapon.reload_seconds]
		elif item_id == &"":
			detail = "Espaço vazio"
		panel.add_row(LoadoutSlots.get_display_name(slot), item_name(data, item_id), rarity_color(data, item_id), detail)
	panel.add_section("Suprimentos")
	panel.add_row("Fragmentos iônicos", str(shard_count(data)), LobbyStyle.GOLD,
		"Material de aprimoramento; vem de inimigos e de equipamento repetido.")


static func _build_synthesis(panel: LobbyPanel, data: PlayerDataService) -> void:
	panel.setup(SYNTHESIS, title_of(SYNTHESIS), "Farol de Órion · terminal de fabricação", ICONS[SYNTHESIS])
	if data == null:
		panel.add_text("Dados do jogador indisponíveis.")
		return
	var balance := panel.add_text("", LobbyStyle.ICE)
	balance.name = "SynthesisBalance"
	var status := panel.add_text("Os fragmentos vêm de saques e do reaproveitamento de equipamentos.")
	status.name = "SynthesisStatus"
	panel.add_section("Receitas disponíveis")
	var buttons: Dictionary = {}
	for id: StringName in data.get_synthesis_recipe_ids():
		var item := data.catalog.get_item(id)
		if item == null:
			continue
		var rarity := data.catalog.get_rarity(item.rarity)
		var rarity_name := rarity.display_name if rarity != null else String(item.rarity)
		var row := panel.add_row(item.display_name, rarity_name, rarity_color(data, id),
			"%s · %d fragmentos iônicos · %s" % [
				LoadoutSlots.get_display_name(item.slot), data.get_synthesis_cost(id), item.description])
		var button := LobbyStyle.button("Sintetizar", LobbyStyle.ICE, 18)
		button.name = "Synthesize_%s" % id
		button.custom_minimum_size = Vector2(185.0, 46.0)
		button.pressed.connect(_on_synthesis_pressed.bind(data, id, balance, status, buttons))
		row.add_child(button)
		buttons[id] = button
	_refresh_synthesis(data, balance, buttons)


static func _on_synthesis_pressed(data: PlayerDataService, id: StringName, balance: Label, status: Label, buttons: Dictionary) -> void:
	var result := data.synthesize_weapon(id)
	status.text = "%s adicionada ao seu inventário." % item_name(data, id) if result == Inventory.ExchangeResult.OK \
		else _synthesis_button_text(result)
	_refresh_synthesis(data, balance, buttons)


static func _refresh_synthesis(data: PlayerDataService, balance: Label, buttons: Dictionary) -> void:
	balance.text = "FRAGMENTOS IÔNICOS DISPONÍVEIS: %d" % shard_count(data)
	for id: StringName in buttons:
		var button := buttons[id] as Button
		var result := data.get_synthesis_result(id)
		button.text = _synthesis_button_text(result)
		button.disabled = result != Inventory.ExchangeResult.OK


static func _synthesis_button_text(result: Inventory.ExchangeResult) -> String:
	match result:
		Inventory.ExchangeResult.OK:
			return "Sintetizar"
		Inventory.ExchangeResult.EXISTING_ITEM:
			return "Já no inventário"
		Inventory.ExchangeResult.INSUFFICIENT_MATERIALS:
			return "Faltam fragmentos"
		Inventory.ExchangeResult.NO_CAPACITY:
			return "Inventário cheio"
		_:
			return "Receita indisponível"


static func _build_inventory(panel: LobbyPanel, data: PlayerDataService) -> void:
	if data == null:
		panel.setup(INVENTORY, title_of(INVENTORY), "", ICONS[INVENTORY])
		panel.add_text("Dados do jogador indisponíveis.")
		return
	var ids := data.inventory.get_item_ids()
	panel.setup(INVENTORY, title_of(INVENTORY), "%d de %d espaços ocupados" % [data.inventory.get_entry_count(), data.inventory.capacity],
		ICONS[INVENTORY])
	if ids.is_empty():
		panel.add_text("O inventário está vazio.")
		return
	for item_id: StringName in ids:
		var item := data.catalog.get_item(item_id)
		var amount := data.inventory.get_amount(item_id)
		var detail := ""
		if item != null:
			detail = item.description
			if item.slot != &"":
				detail = "%s · %s%s" % [LoadoutSlots.get_display_name(item.slot), "equipado" if data.loadout.is_equipped(item_id) else "guardado",
					"" if item.description.is_empty() else " · " + item.description]
		panel.add_row(item_name(data, item_id), "x%d" % amount, rarity_color(data, item_id), detail)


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
	panel.setup(MAP, title_of(MAP), "Bastião Órion · praça, terraço da esfera e postos", ICONS[MAP])
	var view := LobbyMapView.new()
	view.name = "MapView"
	panel.add_custom(view)
	view.refresh_from_tree(tree)


static func _build_activities(panel: LobbyPanel, data: PlayerDataService) -> void:
	panel.setup(ACTIVITIES, title_of(ACTIVITIES), "Operações disponíveis a partir do Bastião", ICONS[ACTIVITIES])
	var level := data.get_level() if data != null else 1
	var missions := DataRegistry.get_all(MissionDefinition.CATEGORY)
	panel.add_section("Missões")
	for definition: GameDefinition in missions:
		var mission := definition as MissionDefinition
		if mission == null or not DataRegistry.has_definition(SceneDefinition.CATEGORY, mission.scene_id):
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

