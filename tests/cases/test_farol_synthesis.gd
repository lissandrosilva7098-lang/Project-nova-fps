extends TestCase
## Integração: lobby carregado pelo SceneManager, travessia A PÉ até o Farol,
## acionamento do terminal pelo componente do jogador e criação persistente.

func test_farol_bridge_terminal_and_persistent_synthesis() -> void:
	var original := LobbyTestSupport.backup()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	var entered := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, 1200)
	check(entered, "o lobby abre pelo fluxo normal")
	var hub := tree.current_scene as HubWorld
	if hub != null and hub.player != null:
		await _verify_bridge_and_terminal(hub)
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(2)
	LobbyTestSupport.restore(original)


func _verify_bridge_and_terminal(hub: HubWorld) -> void:
	var player := hub.player
	await wait_until(func() -> bool: return hub.has_arrived(), 120)
	# O terraço é acessado pela escada já coberta no teste de lobby. Começa ao
	# norte do pedestal, no centro da abertura, e usa a mesma entrada do jogo.
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.5, -41.0)))
	await wait_physics_frames(5)
	var minimum_height := player.global_position.y
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in range(720):
		await wait_physics_frames(1)
		minimum_height = minf(minimum_height, player.global_position.y)
		if player.global_position.z <= -82.25:
			break
	Input.action_release(InputActions.MOVE_FORWARD)
	check(player.global_position.z < -81.9, "o protagonista atravessa até o Farol (z = %.2f)" % player.global_position.z)
	check(minimum_height >= 2.30, "a passarela não tem lacuna nem queda (y mínima = %.2f)" % minimum_height)
	var interact := player.get_interaction()
	var focused := interact.find_best_target()
	check(focused != null and focused.name == &"WeaponSynthesis", "a estação real entra em foco ao chegar ao Farol")
	if focused == null or focused.name != &"WeaponSynthesis":
		return

	var shards := PlayerDataService.SALVAGE_ITEM_ID
	var weapon := &"meridian"
	var amount := PlayerData.get_synthesis_cost(weapon)
	check_eq(PlayerData.synthesize_weapon(weapon), Inventory.ExchangeResult.INSUFFICIENT_MATERIALS,
		"sem o saldo necessário, a receita é bloqueada")
	check_eq(PlayerData.grant_item(shards, amount + 2), amount + 2, "fragmentos do catálogo obtidos")
	check(interact.interact(), "a ação normal de interação abre a estação")
	await wait_frames(2)  # o painel direciona o foco no próximo quadro
	var hud := hub.get_node(^"LobbyHud") as LobbyHud
	check_eq(hud.get_open_panel_id(), LobbyPanels.SYNTHESIS, "o terminal abre o painel correto")
	var panel := hud.get_open_panel()
	if panel == null:
		return
	var recipe := panel.find_child("SelectRecipe_meridian", true, false) as Button
	check(recipe != null, "receita tem seleção própria")
	if recipe == null:
		hud.close_panel()
		return
	recipe.pressed.emit()
	var button := panel.find_child("Synthesize_meridian", true, false) as Button
	check(button != null and not button.disabled, "receita está disponível no painel com saldo certo")
	if button == null or button.disabled:
		hud.close_panel()
		return
	button.pressed.emit()
	check(button.disabled, "o painel impede que a arma seja criada novamente")
	check(PlayerData.inventory.has_item(weapon), "a arma entra no inventário existente")
	check_eq(PlayerData.inventory.get_amount(shards), 2, "somente o custo publicado foi consumido")
	check_eq(PlayerData.synthesize_weapon(weapon), Inventory.ExchangeResult.EXISTING_ITEM, "duplicata não consome materiais")
	hud.close_panel()
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "o save ativo é legível depois da síntese")
	check(PlayerData.inventory.has_item(weapon), "a arma sintetizada permanece ao carregar")
	check_eq(PlayerData.inventory.get_amount(shards), 2, "o saldo de fragmentos persiste no save")
	await _verify_vendor(hub, hud, shards)


func _verify_vendor(hub: HubWorld, hud: LobbyHud, shards: StringName) -> void:
	var merchant: HubNpc
	for node: Node in tree.get_nodes_in_group(Interactable.GROUP):
		if node is HubNpc and node.interaction_id == &"quartermaster_brann" and hub.is_ancestor_of(node):
			merchant = node as HubNpc
			break
	check(merchant != null, "Brann-7 existe no Bastião")
	if merchant == null:
		return
	merchant.interact(hub.player)
	await wait_frames(2)
	check_eq(hud.get_open_panel_id(), LobbyPanels.WEAPON_VENDOR, "Brann-7 abre o balcão exclusivo")
	var panel := hud.get_open_panel()
	if panel == null:
		return
	var card := panel.find_child("SelectOffer_vesper", true, false) as Button
	check(card != null, "oferta selecionável por teclado, controle ou toque")
	if card == null:
		hud.close_panel()
		return
	card.pressed.emit()
	var action := panel.find_child("Buy_vesper", true, false) as Button
	check(action != null and action.disabled, "sem fragmentos, não compra")
	if action == null:
		hud.close_panel()
		return
	var cost := PlayerData.get_weapon_vendor_cost(&"vesper")
	PlayerData.grant_item(shards, cost)
	check(not action.disabled, "saldo suficiente atualiza a oferta aberta")
	action.pressed.emit()
	check(action.disabled, "uma arma por conta; duplicata bloqueada")
	check(PlayerData.inventory.has_item(&"vesper"), "a compra entra no inventário")
	check_eq(PlayerData.inventory.get_amount(shards), 2, "consome exatamente o custo da oferta")
	hud.close_panel()
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "carregar o save após compra")
	check(PlayerData.inventory.has_item(&"vesper"), "a compra persiste no slot atual")
	check_eq(PlayerData.inventory.get_amount(shards), 2, "o saldo da compra persiste")



func test_synthesis_exchange_leaves_inventory_unchanged_on_failure() -> void:
	var inventory := Inventory.new(PlayerData.catalog, 1)
	var shards := PlayerDataService.SALVAGE_ITEM_ID
	var weapon := &"relay"
	inventory.add_item(shards, 11)
	check_eq(inventory.exchange_for_item(weapon, shards, 12), Inventory.ExchangeResult.INSUFFICIENT_MATERIALS,
		"custo acima do saldo não consome o stack")
	check_eq(inventory.exchange_for_item(weapon, shards, 10), Inventory.ExchangeResult.NO_CAPACITY,
		"sem espaço novo para a arma e com materiais sobrando, cancela")
	check_eq(inventory.get_amount(shards), 11, "falhas não mudam saldo")
	check_eq(inventory.get_amount(weapon), 0, "falhas não criam arma")
	check_eq(inventory.exchange_for_item(weapon, shards, 11), Inventory.ExchangeResult.OK,
		"consumir a pilha inteira abre espaço, mesmo com inventário cheio")
	check_eq(inventory.get_amount(shards), 0, "a pilha usada sai por inteiro")
	check(inventory.has_item(weapon), "o item do catálogo ocupa a vaga liberada")
