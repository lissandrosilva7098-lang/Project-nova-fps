extends TestCase

const COLLECTOR := preload("res://world/earth/varzea/collector/varzea_collector.tscn")
const GUARDIAN := &"terra_coletor_guardiao"
const SHARDS := PlayerDataService.SALVAGE_ITEM_ID

var _restore := false
var _old_save := {}

func test_playable_collector_connects_rooms_guardian_and_reward() -> void:
	_old_save = LobbyTestSupport.backup()
	_restore = true
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var room := COLLECTOR.instantiate() as WorldRoot
	add_node(room)
	await wait_physics_frames(4)
	var controller := room.get_node_or_null("CollectorObjectives")
	check(controller != null, "o mapa real registrou o fluxo do coletor")
	if controller == null:
		return
	var first := controller.call(&"get_device", &"collector_intake") as Interactable
	var second := controller.call(&"get_device", &"collector_machinery") as Interactable
	var chest := controller.call(&"get_device", &"collector_reward") as Interactable
	check(first != null and second != null and chest != null, "relés e cofre nas salas importadas")
	if first == null or second == null or chest == null:
		return
	check(first.is_available() and not second.is_available() and not chest.is_available(), "bloqueios aparecem na ordem")
	first.interact(null)
	check(await wait_until(func() -> bool: return second.is_available(), 120), "relé da inspeção libera a sala de máquinas")
	if not second.is_available():
		return
	second.interact(null)
	var runner := controller.get(&"mission_runner") as EarthMissionRunner
	if runner == null:
		check(false, "missão está ligada ao mundo")
		return
	check(await wait_until(func() -> bool: return runner.current_index == 2, 120), "máquinas liberam arquivo")
	var finale := room.call(&"get_anchor", &"Finale") as Marker3D
	check(finale != null and finale.position.y <= -7.5, "o arquivo é o último nível da descida")
	if finale == null:
		return
	var visitor := CharacterBody3D.new()
	visitor.collision_layer = PhysicsLayers.PLAYER
	visitor.collision_mask = 0
	visitor.add_to_group(&"player")
	var collider := CollisionShape3D.new()
	collider.shape = CapsuleShape3D.new()
	visitor.add_child(collider)
	visitor.position = finale.position + Vector3.UP * 0.7
	room.add_child(visitor)
	var encounter := controller.get(&"encounter") as EncounterSpawner
	if encounter == null:
		check(false, "encontro está ligado ao mundo")
		return
	check(await wait_until(func() -> bool: return encounter.get_alive_count() == 2, 270), "chegar ao arquivo cria o encontro real")
	if encounter.get_alive_count() != 2:
		return
	var guardian_present := false
	for actor: Enemy in encounter.get_alive_enemies():
		guardian_present = guardian_present or actor.definition.id == GUARDIAN
		var health := actor.get_health()
		health.apply_damage(DamageInfo.create(health.max_health * 2.0))
	check(guardian_present, "o Guardião dedicado aparece, sem depender do modo alternativo")
	check(await wait_until(func() -> bool: return chest.is_available(), 120), "o cofre real libera depois da vitória")
	if not chest.is_available():
		return
	var before := PlayerData.inventory.get_amount(SHARDS)
	chest.interact(null)
	check_eq(PlayerData.inventory.get_amount(SHARDS), before + 3, "três fragmentos no inventário verdadeiro")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "save do prêmio abre")
	await wait_frames(2)
	check(not chest.is_available(), "reabrir o save não libera a recompensa de novo")
	check_eq(PlayerData.inventory.get_amount(SHARDS), before + 3, "quantidade persistiu")

func cleanup() -> void:
	super()
	if _restore:
		LobbyTestSupport.restore(_old_save)
		_restore = false
