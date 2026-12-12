extends SceneTree
const TowerSystem = preload("res://scripts/tower.gd")
## Testes headless da primeira sequência jogável.
## Uso: godot --headless --path . --script tests/run_tests.gd

var failures := 0
var checks := 0

func check(cond: bool, name: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", name)
	else:
		failures += 1
		printerr("FAIL: ", name)

func _visible_meshes(n: Node) -> int:
	var total := 0
	if n is MeshInstance3D and (n as MeshInstance3D).visible:
		total += 1
	for c in n.get_children():
		total += _visible_meshes(c)
	return total

func _visual_signature(n: Node) -> String:
	var parts: Array = []
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var m := mi.mesh.surface_get_material(0) as StandardMaterial3D if mi.mesh != null else null
		var col := m.albedo_color if m != null else Color.BLACK
		var dims := ""
		if mi.mesh is BoxMesh:
			dims = str((mi.mesh as BoxMesh).size)
		elif mi.mesh is SphereMesh:
			dims = "r%.3f" % (mi.mesh as SphereMesh).radius
		elif mi.mesh is CylinderMesh:
			dims = "c%.3f/%.3f" % [(mi.mesh as CylinderMesh).top_radius, (mi.mesh as CylinderMesh).height]
		parts.append("%s%s|%s|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f" % [mi.mesh.get_class() if mi.mesh != null else "?", dims, str(col), mi.position.x, mi.position.y, mi.position.z, mi.scale.x, mi.scale.y, mi.scale.z])
	for c in n.get_children():
		parts.append(_visual_signature(c))
	return ";".join(parts)

func _init() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var game = scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	check(game.stage == 0, "comeca no objetivo do bau")
	check(game.level == 1 and not game.has_weapon, "desperta nivel 1 desarmado")
	check(game.enemies.size() >= 3, "slime inicial e goblins existem")

	game.open_chest()
	check(game.has_weapon and game.stage == 1, "bau entrega arma e avanca objetivo")

	# mata o slime inicial pelo caminho real de dano
	var slime = null
	for e in game.enemies:
		if e["kind"] == "slime":
			slime = e
	check(slime != null, "slime inicial encontrado")
	game.damage_enemy(slime, 999.0)
	check(game.stage == 2, "derrotar slime avanca para sinais de goblins")
	check(game.coins >= 5 and game.xp > 0 or game.level > 1, "slime da moedas e XP")

	game.stage = 3
	game._talked_to_npc()
	check(game.stage == 4, "falar com morador avanca para guilda/classe")

	game.choose_class("mago")
	check(game.player_class == "mago" and game.stage == 5, "escolha de classe funciona")
	check(game.max_mp >= 90.0, "mago recebe mana extra")

	game.accept_mission()
	check(game.stage == 6, "missao aceita")
	var mission_slimes: Array = []
	for e in game.enemies:
		if e["kind"] == "slime":
			mission_slimes.append(e)
	check(mission_slimes.size() == 3, "missao gera 3 slimes")
	for e in mission_slimes:
		game.damage_enemy(e, 999.0)
	check(game.stage == 7, "3 slimes concluem objetivo da missao")

	var poi_cq_coins_before: int = game.coins
	game.complete_mission()
	check(game.stage == 8, "entregar missao avanca para compra")
	check(game.coins == poi_cq_coins_before + 80, "missao paga 80 moedas")

	var dmg_before: float = game.weapon_damage
	game.buy_upgrade()
	check(game.upgrade_bought and game.weapon_damage == dmg_before + 8.0, "compra de melhoria aumenta dano")
	check(game.stage == 9, "compra avanca para salvar")

	var test_save := "user://test_save.json"
	check(game.save_game(test_save), "salvar funciona")
	var saved_coins: int = game.coins
	var saved_level: int = game.level
	game.coins = 0
	game.level = 1
	game.stage = 0
	check(game.load_game(test_save), "carregar funciona")
	check(game.coins == saved_coins and game.level == saved_level and game.stage == 9, "save/load preserva progresso")
	check(game.player_class == "mago", "save/load preserva classe")

	# --- expansao: Ruinas do Amanhecer + patente + inventario ---
	game.stage = 10
	game.accept_ruins_mission()
	check(game.ruins_stage == 1, "missao das ruinas aceita")
	var skeletons: Array = []
	for e in game.enemies:
		if e["kind"] == "skeleton":
			skeletons.append(e)
	check(skeletons.size() == 3, "ruinas geram 3 esqueletos guardioes")
	game.take_relic()
	check(not game.has_relic, "reliquia bloqueada com guardioes vivos")
	for e in skeletons:
		game.damage_enemy(e, 999.0)
	check(game.skeleton_kills == 3, "3 esqueletos derrotados contam na missao")
	var coins_ruins: int = game.coins
	game.take_relic()
	check(game.has_relic and game.coins == coins_ruins + 50, "reliquia obtida com recompensa")
	check(game.ruins_stage == 2, "reliquia avanca para entregar na guilda")
	var coins_deliver: int = game.coins
	game.complete_ruins_mission()
	check(game.ruins_stage == 3 and game.guild_rank == "Bronze", "entrega sobe patente para Bronze")
	check(game.coins == coins_deliver + 150, "missao das ruinas paga 150 moedas")
	check(game.inventory_items().size() >= 4, "inventario lista itens reais")
	game.hp = 10.0
	var potions_before: int = game.potions
	game.use_potion()
	check(game.potions == potions_before - 1 and game.hp > 10.0, "pocao do inventario cura")
	check(game.save_game(test_save), "salvar expansao funciona")
	game.guild_rank = "Ferro"
	game.has_relic = false
	game.ruins_stage = 0
	check(game.load_game(test_save), "carregar expansao funciona")
	check(game.guild_rank == "Bronze" and game.has_relic and game.ruins_stage == 3, "save/load preserva patente, reliquia e ruinas")

	# --- expansao: mapa + Campos do Vento (lobos e ervas) ---
	game.toggle_map()
	check(game.map_panel.visible, "mapa abre com toggle (tecla M)")
	game.toggle_map()
	check(not game.map_panel.visible, "mapa fecha com toggle")
	check(game._map_point(game._wpos(Vector3(52, 0, -38)), Rect2(0, 0, 700, 470)).x > 500.0, "mapa posiciona Campos do Vento a leste")
	check(game._map_point(game._wpos(Vector3(-40, 0, -72)), Rect2(0, 0, 700, 470)).x < 260.0, "mapa posiciona Ruinas a oeste")
	game.accept_fields_mission()
	check(game.fields_stage == 1, "missao dos Campos do Vento aceita apos Bronze")
	var wolves: Array = []
	for e in game.enemies:
		if e["kind"] == "wolf":
			wolves.append(e)
	check(wolves.size() == 3, "campos geram 3 lobos")
	game.collect_herb(0)
	check(game.herbs_collected == 1 and not game.herb_nodes[0].visible, "coleta de erva funciona e some do mundo")
	game.collect_herb(0)
	check(game.herbs_collected == 1, "erva ja coletada nao conta duas vezes")
	for e in wolves:
		game.damage_enemy(e, 999.0)
	check(game.wolf_kills == 3, "3 lobos derrotados contam na missao")
	check(game.fields_stage == 1, "missao nao fecha sem todas as ervas")
	for i in range(1, 5):
		game.collect_herb(i)
	check(game.herbs_collected == 5 and game.fields_stage == 2, "5 ervas + lobos avancam para entregar na guilda")
	var coins_fields: int = game.coins
	var potions_fields: int = game.potions
	game.complete_fields_mission()
	check(game.fields_stage == 3 and game.guild_rank == "Prata", "entrega sobe patente para Prata")
	check(game.coins == coins_fields + 180 and game.potions == potions_fields + 1, "missao dos campos paga 180 moedas e 1 pocao")
	check(game.save_game(test_save), "salvar campos funciona")
	game.guild_rank = "Bronze"
	game.fields_stage = 0
	game.herbs_collected = 0
	check(game.load_game(test_save), "carregar campos funciona")
	check(game.guild_rank == "Prata" and game.fields_stage == 3 and game.herbs_collected == 5, "save/load preserva patente Prata, campos e ervas")

	# --- expansao: Caverna do Eco + chefe ogro telegrafado ---
	check(game._map_point(game._wpos(Vector3(52, 0, -88)), Rect2(0, 0, 700, 470)).x > 500.0, "mapa posiciona Caverna do Eco a nordeste")
	game.accept_cave_mission()
	check(game.cave_stage == 1, "missao da caverna aceita apos Prata")
	var bats: Array = []
	var boss = null
	for e in game.enemies:
		if e["kind"] == "bat":
			bats.append(e)
		if e["kind"] == "boss":
			boss = e
	check(bats.size() == 2, "caverna gera 2 morcegos")
	check(boss != null and float(boss["hp"]) >= 300.0, "chefe ogro existe com vida de chefe")
	game.open_cave_chest()
	check(not game.cave_chest_open, "bau do eco selado com chefe vivo")
	# telegrafo: circulo vermelho visivel antes do impacto
	game.player.position = game._wpos(Vector3(52, 0.1, -90))
	game.start_boss_windup(boss)
	check(String(boss["boss_state"]) == "windup" and boss["indicator"].visible, "golpe forte e telegrafado com circulo vermelho")
	var hp_before_slam: float = game.hp
	var hit_inside: bool = game.resolve_boss_slam(boss)
	check(hit_inside and absf(game.hp - (hp_before_slam - 26.0 * (1.0 - game.level_defense_pct()))) < 0.01, "impacto acerta quem fica no circulo (-26)")
	check(not boss["indicator"].visible, "circulo some apos o impacto")
	game.player.position = game._wpos(Vector3(52, 0.1, -90))
	game.start_boss_windup(boss)
	game.player.position = game._wpos(Vector3(40, 0.1, -80)) # sai do circulo durante o preparo
	var hp_escape: float = game.hp
	var hit_outside: bool = game.resolve_boss_slam(boss)
	check(not hit_outside and game.hp == hp_escape, "sair do circulo evita o impacto")
	for e in bats:
		game.damage_enemy(e, 999.0)
	check(game.bat_kills == 2, "2 morcegos derrotados contam")
	game.damage_enemy(boss, 9999.0)
	check(game.boss_killed, "chefe derrotado libera o bau")
	var coins_chest: int = game.coins
	game.open_cave_chest()
	check(game.cave_chest_open and game.has_cave_crystal and game.coins == coins_chest + 120, "bau entrega Coracao de Cristal e 120 moedas")
	check(game.cave_stage == 2, "bau avanca para entregar na guilda")
	var coins_cave: int = game.coins
	game.complete_cave_mission()
	check(game.cave_stage == 3 and game.guild_rank == "Ouro", "entrega sobe patente para Ouro")
	check(game.coins == coins_cave + 260, "missao da caverna paga 260 moedas")
	check(game.save_game(test_save), "salvar caverna funciona")
	game.guild_rank = "Prata"
	game.cave_stage = 0
	game.has_cave_crystal = false
	check(game.load_game(test_save), "carregar caverna funciona")
	check(game.guild_rank == "Ouro" and game.cave_stage == 3 and game.has_cave_crystal, "save/load preserva patente Ouro, caverna e cristal")

	# --- expansao: Vila do Rio Claro + missao secundaria + fabricacao ---
	check(game._map_point(game._wpos(Vector3(54, 0, 12)), Rect2(0, 0, 700, 470)).x > 500.0, "mapa posiciona Vila do Rio Claro a sudeste")
	check(game.crystal_shards >= 2, "bau do eco tambem entrega fragmentos de cristal")
	game.accept_village_quest()
	check(game.village_stage == 1, "missao da vila aceita com a Prefeita Sora")
	var river_slimes: Array = []
	for e in game.enemies:
		if e["kind"] == "river_slime":
			river_slimes.append(e)
	check(river_slimes.size() == 2, "missao da vila gera 2 slimes do rio")
	game.collect_flower(0)
	check(game.flowers_collected == 1 and not game.flower_nodes[0].visible, "coleta de Flor do Rio funciona e some do mundo")
	game.collect_flower(0)
	check(game.flowers_collected == 1, "flor ja coletada nao conta duas vezes")
	for e in river_slimes:
		game.damage_enemy(e, 999.0)
	check(game.river_slime_kills == 2, "2 slimes do rio derrotados contam")
	check(game.village_stage == 1, "missao da vila nao fecha sem todas as flores")
	game.collect_flower(1)
	game.collect_flower(2)
	check(game.flowers_collected == 3 and game.village_stage == 2, "3 flores + slimes avancam para entregar a prefeita")
	var coins_village: int = game.coins
	var herbs_village: int = game.herbs_material
	game.complete_village_quest()
	check(game.village_stage == 3 and game.coins == coins_village + 140, "missao da vila paga 140 moedas")
	check(game.herbs_material == herbs_village + 2, "missao da vila entrega 2 ervas medicinais")
	game.collect_garden_herb(0)
	check(game.herbs_material == herbs_village + 3 and not game.garden_herb_nodes[0].visible, "erva do jardim vira material de fabricacao")
	game.collect_shard(0)
	check(game.crystal_shards >= 3 and not game.shard_nodes[0].visible, "fragmento de cristal da caverna coletavel")
	# fabricacao: pocao maior, amuleto e fio de cristal com efeito real
	game.herbs_material = 1
	check(not game.craft_item("pocao_maior") and game.big_potions == 0, "fabricacao recusa sem materiais suficientes")
	game.herbs_material = 4
	check(game.craft_item("pocao_maior") and game.big_potions == 1 and game.herbs_material == 2, "pocao maior fabricada consumindo 2 ervas")
	game.hp = 10.0
	game.use_big_potion()
	check(game.big_potions == 0 and game.hp == 100.0, "pocao maior cura 90 de vida")
	var max_hp_before: float = game.max_hp
	var shards_before: int = game.crystal_shards
	check(game.craft_item("amuleto") and game.amulet_crafted, "amuleto do Eco fabricado e equipado")
	check(game.max_hp == max_hp_before + 25.0 and game.crystal_shards == shards_before - 2, "amuleto aumenta vida maxima em 25")
	check(not game.craft_item("amuleto"), "amuleto nao fabrica duas vezes")
	var dmg_craft: float = game.weapon_damage
	var coins_craft: int = game.coins
	check(game.craft_item("fio_cristal") and game.crystal_weapon, "fio de cristal fabricado na arma")
	check(game.weapon_damage == dmg_craft + 6.0 and game.coins == coins_craft - 80, "fio de cristal aumenta dano em 6 e custa 80 moedas")
	check(game.inventory_items().size() >= 6, "inventario lista materiais e equipamento fabricado")
	game.toggle_craft()
	check(game.craft_panel.visible, "bancada de fabricacao abre")
	game.toggle_craft()
	check(not game.craft_panel.visible, "bancada de fabricacao fecha")
	check(game.save_game(test_save), "salvar vila e fabricacao funciona")
	game.village_stage = 0
	game.amulet_crafted = false
	game.crystal_weapon = false
	game.herbs_material = 0
	check(game.load_game(test_save), "carregar vila e fabricacao funciona")
	check(game.village_stage == 3 and game.amulet_crafted and game.crystal_weapon, "save/load preserva missao da vila e equipamento fabricado")
	check(game.herbs_material == 1, "save/load preserva materiais de fabricacao")

	# --- expansao: Pantano Sombrio + missao apos Ouro (patente Platina) ---
	check(game._map_point(game._wpos(Vector3(52, 0, 64)), Rect2(0, 0, 700, 470)).y > 330.0, "mapa posiciona Pantano Sombrio ao sul")
	check(game.swamp_pool_at(game._wpos(Vector3(44, 0, 52))), "poca de lama detectada no pantano")
	check(not game.swamp_pool_at(game._wpos(Vector3(52, 0, 30))), "passarela de entrada nao e poca de lama")
	game.accept_swamp_mission()
	check(game.swamp_stage == 1, "missao do pantano aceita apos Ouro")
	var frogs: Array = []
	var wisps: Array = []
	for e in game.enemies:
		if e["kind"] == "swamp_frog":
			frogs.append(e)
		if e["kind"] == "wisp":
			wisps.append(e)
	check(frogs.size() == 3, "pantano gera 3 sapos venenosos")
	check(wisps.size() == 2, "pantano gera 2 espiritos do brejo")
	check(float(frogs[0]["hp"]) >= 80.0 and float(wisps[0]["damage"]) >= 15.0, "inimigos do pantano sao de nivel alto")
	game.take_black_lotus()
	check(not game.has_black_lotus, "lotus negra bloqueada com guardioes vivos")
	for e in frogs:
		game.damage_enemy(e, 999.0)
	check(game.frog_kills == 3, "3 sapos derrotados contam na missao")
	game.take_black_lotus()
	check(not game.has_black_lotus, "lotus continua bloqueada sem derrotar os espiritos")
	var essence_before: int = game.swamp_essence
	for e in wisps:
		game.damage_enemy(e, 999.0)
	check(game.wisp_kills == 2, "2 espiritos derrotados contam na missao")
	check(game.swamp_essence == essence_before + 2, "espiritos deixam essencia do brejo")
	var coins_lotus: int = game.coins
	game.take_black_lotus()
	check(game.has_black_lotus and game.coins == coins_lotus + 80, "lotus negra colhida com recompensa")
	check(game.swamp_stage == 2, "lotus avanca para entregar na guilda")
	check(not game.lotus_node.visible, "lotus some do altar apos colher")
	var coins_swamp: int = game.coins
	var big_before: int = game.big_potions
	game.complete_swamp_mission()
	check(game.swamp_stage == 3 and game.guild_rank == "Platina", "entrega sobe patente para Platina")
	check(game.coins == coins_swamp + 340 and game.big_potions == big_before + 1, "missao do pantano paga 340 moedas e 1 pocao maior")
	check(game.inventory_items().size() >= 7, "inventario lista lotus e essencia do brejo")
	check(game.save_game(test_save), "salvar pantano funciona")
	game.guild_rank = "Ouro"
	game.swamp_stage = 0
	game.has_black_lotus = false
	game.swamp_essence = 0
	check(game.load_game(test_save), "carregar pantano funciona")
	check(game.guild_rank == "Platina" and game.swamp_stage == 3 and game.has_black_lotus, "save/load preserva patente Platina, pantano e lotus")
	check(game.swamp_essence == essence_before + 2, "save/load preserva essencia do brejo")
	# carregar no meio da missao recria os guardioes restantes
	game.swamp_stage = 1
	game.frog_kills = 1
	game.wisp_kills = 0
	game.has_black_lotus = false
	check(game.save_game(test_save), "salvar meio da missao do pantano funciona")
	check(game.load_game(test_save), "carregar meio da missao do pantano funciona")
	var frogs_left := 0
	var wisps_left := 0
	for e in game.enemies:
		if e["kind"] == "swamp_frog":
			frogs_left += 1
		if e["kind"] == "wisp":
			wisps_left += 1
	check(frogs_left == 2 and wisps_left == 2, "load recria guardioes restantes do pantano")


	# --- expansao: Picos Gelados + missao apos Platina (patente Diamante) + receita nova ---
	game.swamp_stage = 3
	game.guild_rank = "Platina"
	game.has_black_lotus = true
	game.frog_kills = 3
	game.wisp_kills = 2
	check(game._map_point(game._wpos(Vector3(-58, 0, -104)), Rect2(0, 0, 700, 470)).x < 200.0, "mapa posiciona Picos Gelados a noroeste")
	check(game._map_point(game._wpos(Vector3(-58, 0, -104)), Rect2(0, 0, 700, 470)).y < 140.0, "mapa posiciona Picos Gelados ao norte")
	# receita nova usando essencia do brejo
	game.swamp_essence = 0
	game.herbs_material = 3
	var elixirs_before: int = game.elixirs
	check(not game.craft_item("elixir_brejo") and game.elixirs == elixirs_before, "elixir do brejo recusa sem essencia")
	game.swamp_essence = 2
	check(game.craft_item("elixir_brejo") and game.elixirs == elixirs_before + 1, "elixir do brejo fabricado com essencia e erva")
	check(game.swamp_essence == 1 and game.herbs_material == 2, "elixir consome 1 essencia e 1 erva")
	game.hp = 20.0
	game.mp = 5.0
	game.use_elixir()
	check(game.hp == game.max_hp and game.mp == game.max_mp, "elixir restaura vida e mana por completo")
	game.accept_mountain_mission()
	check(game.mountain_stage == 1, "missao dos picos aceita apos Platina")
	var snow_wolves: Array = []
	var golem = null
	for e in game.enemies:
		if e["kind"] == "snow_wolf":
			snow_wolves.append(e)
		if e["kind"] == "ice_golem":
			golem = e
	check(snow_wolves.size() == 3, "picos geram 3 lobos da neve")
	check(golem != null and float(golem["hp"]) >= 500.0, "golem de gelo existe com vida de chefe")
	check(float(snow_wolves[0]["hp"]) >= 100.0 and float(snow_wolves[0]["damage"]) >= 15.0, "lobos da neve sao de nivel alto")
	game.take_ice_crown()
	check(not game.has_ice_crown, "coroa de gelo bloqueada com guardioes vivos")
	for e in snow_wolves:
		game.damage_enemy(e, 999.0)
	check(game.snow_wolf_kills == 3, "3 lobos da neve derrotados contam na missao")
	game.take_ice_crown()
	check(not game.has_ice_crown, "coroa continua bloqueada com golem vivo")
	# impacto telegrafado do golem: 34 dentro, 0 fora
	game.player.position = game._wpos(Vector3(-64, 0.1, -100))
	game.start_boss_windup(golem)
	check(String(golem["boss_state"]) == "windup" and golem["indicator"].visible, "impacto do golem e telegrafado com circulo vermelho")
	var hp_golem_slam: float = game.hp
	check(game.resolve_boss_slam(golem) and absf(game.hp - (hp_golem_slam - 34.0 * (1.0 - game.level_defense_pct()))) < 0.01, "impacto do golem acerta quem fica no circulo (-34)")
	game.player.position = game._wpos(Vector3(-64, 0.1, -100))
	game.start_boss_windup(golem)
	game.player.position = game._wpos(Vector3(-46, 0.1, -92))
	var hp_golem_escape: float = game.hp
	check(not game.resolve_boss_slam(golem) and game.hp == hp_golem_escape, "sair do circulo evita o impacto do golem")
	var shards_golem: int = game.crystal_shards
	game.damage_enemy(golem, 9999.0)
	check(game.golem_killed and game.crystal_shards == shards_golem + 2, "golem derrotado deixa 2 fragmentos de cristal")
	var coins_crown: int = game.coins
	game.take_ice_crown()
	check(game.has_ice_crown and game.coins == coins_crown + 120, "coroa de gelo obtida com recompensa")
	check(game.mountain_stage == 2 and not game.ice_crown_node.visible, "coroa avanca para entregar e some do santuario")
	var coins_mountain: int = game.coins
	var big_mountain: int = game.big_potions
	var elixirs_mountain: int = game.elixirs
	game.complete_mountain_mission()
	check(game.mountain_stage == 3 and game.guild_rank == "Diamante", "entrega sobe patente para Diamante")
	check(game.coins == coins_mountain + 450 and game.big_potions == big_mountain + 1 and game.elixirs == elixirs_mountain + 1, "missao dos picos paga 450 moedas, pocao maior e elixir")
	check(game.inventory_items().size() >= 8, "inventario lista coroa de gelo e elixir")
	check(game.save_game(test_save), "salvar picos funciona")
	game.guild_rank = "Platina"
	game.mountain_stage = 0
	game.has_ice_crown = false
	game.elixirs = 0
	check(game.load_game(test_save), "carregar picos funciona")
	check(game.guild_rank == "Diamante" and game.mountain_stage == 3 and game.has_ice_crown, "save/load preserva patente Diamante, picos e coroa")
	check(game.elixirs == elixirs_mountain + 1, "save/load preserva elixires do brejo")
	# carregar no meio da missao recria guardioes restantes
	game.mountain_stage = 1
	game.snow_wolf_kills = 1
	game.golem_killed = false
	game.has_ice_crown = false
	check(game.save_game(test_save), "salvar meio da missao dos picos funciona")
	check(game.load_game(test_save), "carregar meio da missao dos picos funciona")
	var wolves_left := 0
	var golems_left := 0
	for e in game.enemies:
		if e["kind"] == "snow_wolf":
			wolves_left += 1
		if e["kind"] == "ice_golem":
			golems_left += 1
	check(wolves_left == 2 and golems_left == 1, "load recria guardioes restantes dos picos")


	# --- expansao: Masmorra do Rei Caido + missao apos Diamante (patente Mestre) ---
	game.mountain_stage = 3
	game.guild_rank = "Diamante"
	game.has_ice_crown = true
	game.snow_wolf_kills = 3
	game.golem_killed = true
	check(game._map_point(game._wpos(Vector3(-54, 0, 30)), Rect2(0, 0, 700, 470)).x < 200.0, "mapa posiciona Masmorra do Rei Caido a sudoeste")
	check(game._map_point(game._wpos(Vector3(-54, 0, 30)), Rect2(0, 0, 700, 470)).y > 260.0, "mapa posiciona Masmorra do Rei Caido ao sul")
	game.accept_dungeon_mission()
	check(game.dungeon_stage == 1, "missao da masmorra aceita apos Diamante")
	check("Masmorra do Rei Caído" in game._objective_text(), "objetivo aponta para a masmorra")
	check(game._objective_pos() == game._wpos(Vector3(-54, 0, 30)), "marcador de objetivo na entrada da masmorra")
	var d_skeletons: Array = []
	var d_wraiths: Array = []
	var d_boss = null
	for e in game.enemies:
		if e["kind"] == "dungeon_skeleton":
			d_skeletons.append(e)
		if e["kind"] == "dungeon_wraith":
			d_wraiths.append(e)
		if e["kind"] == "dungeon_boss":
			d_boss = e
	check(d_skeletons.size() == 4, "masmorra gera 4 esqueletos amaldicoados")
	check(d_wraiths.size() == 2, "cripta gera 2 espectros")
	check(d_boss != null and float(d_boss["hp"]) >= 700.0, "Rei Caido existe com vida de chefe final")
	check(float(d_skeletons[0]["hp"]) >= 140.0 and float(d_wraiths[0]["damage"]) >= 20.0, "inimigos da masmorra sao de nivel alto")
	check((d_boss["node"] as Node3D).position.y < -20.0, "chefe fica no interior subterraneo")
	# entrar e sair da masmorra pelo portal
	game.enter_dungeon()
	check(game.player.position.y < -20.0, "entrar na masmorra leva ao interior subterraneo")
	game.exit_dungeon()
	check(game.player.position.y > -5.0, "sair da masmorra volta a superficie")
	game.enter_dungeon()
	# bau lateral de exploracao, uma vez so
	var coins_side: int = game.coins
	var elixirs_side: int = game.elixirs
	game.open_dungeon_side_chest()
	check(game.dungeon_side_chest_open and game.coins == coins_side + 90 and game.elixirs == elixirs_side + 1, "bau esquecido entrega 90 moedas e 1 elixir")
	game.open_dungeon_side_chest()
	check(game.coins == coins_side + 90, "bau esquecido nao paga duas vezes")
	# bau principal selado com o chefe vivo
	game.open_dungeon_chest()
	check(not game.dungeon_chest_open and not game.has_kings_chalice, "bau do Rei Caido selado com chefe vivo")
	for e in d_skeletons:
		game.damage_enemy(e, 999.0)
	check(game.dungeon_skeleton_kills == 4, "4 esqueletos amaldicoados derrotados contam")
	for e in d_wraiths:
		game.damage_enemy(e, 999.0)
	check(game.dungeon_wraith_kills == 2, "2 espectros derrotados contam")
	# golpe telegrafado do Rei Caido: 42 dentro, 0 fora
	game.hp = game.max_hp
	game.player.position = game._wpos(Vector3(-54, -29.9, -19))
	game.start_boss_windup(d_boss)
	check(String(d_boss["boss_state"]) == "windup" and d_boss["indicator"].visible, "golpe do Rei Caido e telegrafado com circulo vermelho")
	check(absf((d_boss["indicator"] as Node3D).position.y - (-29.84)) < 0.2, "circulo do golpe fica no piso da masmorra")
	var hp_dungeon_slam: float = game.hp
	check(game.resolve_boss_slam(d_boss) and absf(game.hp - (hp_dungeon_slam - 42.0 * (1.0 - game.level_defense_pct()))) < 0.01, "golpe do Rei Caido acerta quem fica no circulo (-42)")
	game.player.position = game._wpos(Vector3(-54, -29.9, -19))
	game.start_boss_windup(d_boss)
	game.player.position = game._wpos(Vector3(-62, -29.9, -17))
	var hp_dungeon_escape: float = game.hp
	check(not game.resolve_boss_slam(d_boss) and game.hp == hp_dungeon_escape, "sair do circulo evita o golpe do Rei Caido")
	var shards_dungeon: int = game.crystal_shards
	game.damage_enemy(d_boss, 9999.0)
	check(game.dungeon_boss_killed and game.crystal_shards == shards_dungeon + 3, "Rei Caido derrotado deixa 3 fragmentos de cristal")
	var coins_dchest: int = game.coins
	var big_dchest: int = game.big_potions
	game.open_dungeon_chest()
	check(game.dungeon_chest_open and game.has_kings_chalice and game.coins == coins_dchest + 200, "bau entrega Calice do Rei Caido e 200 moedas")
	check(game.big_potions == big_dchest + 1 and game.dungeon_stage == 2, "bau entrega pocao maior e avanca para entregar na guilda")
	check(not game.kings_chalice_node.visible, "calice some do bau apos pegar")
	var coins_dungeon: int = game.coins
	var big_dungeon: int = game.big_potions
	var elixirs_dungeon: int = game.elixirs
	game.complete_dungeon_mission()
	check(game.dungeon_stage == 3 and game.guild_rank == "Mestre", "entrega sobe patente para Mestre")
	check(game.coins == coins_dungeon + 600 and game.big_potions == big_dungeon + 2 and game.elixirs == elixirs_dungeon + 1, "missao da masmorra paga 600 moedas, 2 pocoes maiores e 1 elixir")
	check(game.inventory_items().size() >= 9, "inventario lista calice do Rei Caido")
	check(game.save_game(test_save), "salvar masmorra funciona")
	game.guild_rank = "Diamante"
	game.dungeon_stage = 0
	game.has_kings_chalice = false
	game.dungeon_side_chest_open = false
	check(game.load_game(test_save), "carregar masmorra funciona")
	check(game.guild_rank == "Mestre" and game.dungeon_stage == 3 and game.has_kings_chalice, "save/load preserva patente Mestre, masmorra e calice")
	check(game.dungeon_side_chest_open, "save/load preserva bau lateral aberto")
	# carregar no meio da missao recria guardioes restantes
	game.dungeon_stage = 1
	game.dungeon_skeleton_kills = 1
	game.dungeon_wraith_kills = 0
	game.dungeon_boss_killed = false
	game.dungeon_chest_open = false
	game.has_kings_chalice = false
	game.player.position = game._wpos(Vector3(-54, -29.9, 6))
	check(game.save_game(test_save), "salvar meio da missao da masmorra funciona")
	check(game.load_game(test_save), "carregar meio da missao da masmorra funciona")
	check(game.player.position.y < -20.0, "load no meio da masmorra mantem jogador no interior")
	var d_skel_left := 0
	var d_wraith_left := 0
	var d_boss_left := 0
	for e in game.enemies:
		if e["kind"] == "dungeon_skeleton":
			d_skel_left += 1
		if e["kind"] == "dungeon_wraith":
			d_wraith_left += 1
		if e["kind"] == "dungeon_boss":
			d_boss_left += 1
	check(d_skel_left == 3 and d_wraith_left == 2 and d_boss_left == 1, "load recria guardioes restantes da masmorra")

	# --- expansao: Terras Cinzentas + Dragao Ancestral (patente Lenda) ---
	game.dungeon_stage = 3
	game.guild_rank = "Mestre"
	game.has_kings_chalice = true
	game.dungeon_skeleton_kills = 4
	game.dungeon_wraith_kills = 2
	game.dungeon_boss_killed = true
	game.dungeon_chest_open = true
	game.player.position = game._wpos(Vector3(0, 0.1, -72))
	check(game._map_point(game._wpos(Vector3(-18, 0, 74)), Rect2(0, 0, 700, 470)).y > 330.0, "mapa posiciona Terras Cinzentas ao sul")
	check(game.lava_pool_at(game._wpos(Vector3(-30, 0, 66))), "poca de lava detectada nas Terras Cinzentas")
	check(not game.lava_pool_at(game._wpos(Vector3(-18, 0, 74))), "ninho do dragao nao e poca de lava")
	game.accept_dragon_mission()
	check(game.dragon_stage == 1, "missao do dragao aceita apos Mestre")
	check("Terras Cinzentas" in game._objective_text(), "objetivo aponta para as Terras Cinzentas")
	check(game._objective_pos() == game._wpos(Vector3(-18, 0, 74)), "marcador de objetivo no ninho do dragao")
	var salamanders: Array = []
	var dragon = null
	for e in game.enemies:
		if e["kind"] == "ember_salamander":
			salamanders.append(e)
		if e["kind"] == "dragon":
			dragon = e
	check(salamanders.size() == 3, "terras cinzentas geram 3 salamandras de brasa")
	check(dragon != null and float(dragon["hp"]) >= 900.0, "dragao ancestral existe com vida de chefe final")
	check(float(salamanders[0]["hp"]) >= 150.0 and float(salamanders[0]["damage"]) >= 20.0, "salamandras sao de nivel alto")
	check((dragon["node"] as Node3D).position.y > 3.0, "dragao comeca voando sobre o ninho")
	game.open_dragon_chest()
	check(not game.dragon_chest_open and not game.has_dragon_heart, "bau do tesouro selado com dragao vivo")
	for e in salamanders:
		game.damage_enemy(e, 999.0)
	check(game.ember_kills == 3, "3 salamandras derrotadas contam na missao")
	game.open_dragon_chest()
	check(not game.dragon_chest_open, "bau continua selado sem derrotar o dragao")
	# sopro telegrafado: 50 dentro do circulo, 0 fora; depois ele pousa
	game.hp = game.max_hp
	game.player.position = game._wpos(Vector3(-18, 0.1, 66))
	game.start_dragon_windup(dragon)
	check(String(dragon["boss_state"]) == "windup" and dragon["indicator"].visible, "sopro do dragao e telegrafado com circulo vermelho")
	check(absf((dragon["indicator"] as Node3D).position.y - 0.16) < 0.05, "circulo do sopro fica no chao")
	var hp_breath: float = game.hp
	check(game.resolve_dragon_breath(dragon) and absf(game.hp - (hp_breath - 50.0 * (1.0 - game.level_defense_pct()))) < 0.01, "sopro acerta quem fica no circulo (-50)")
	check(String(dragon["boss_state"]) == "cooldown", "dragao pousa apos o sopro (janela de ataque)")
	game.player.position = game._wpos(Vector3(-18, 0.1, 66))
	game.start_dragon_windup(dragon)
	game.player.position = game._wpos(Vector3(-30, 0.1, 58))
	var hp_breath_escape: float = game.hp
	check(not game.resolve_dragon_breath(dragon) and game.hp == hp_breath_escape, "sair do circulo evita o sopro do dragao")
	check(not dragon["indicator"].visible, "circulo do sopro some apos o impacto")
	var scales_before: int = game.dragon_scales
	game.damage_enemy(dragon, 9999.0)
	check(game.dragon_killed and game.dragon_scales == scales_before + 3, "dragao derrotado deixa 3 escamas")
	var coins_dchest2: int = game.coins
	var big_dchest2: int = game.big_potions
	game.open_dragon_chest()
	check(game.dragon_chest_open and game.has_dragon_heart and game.coins == coins_dchest2 + 300, "bau entrega Coracao de Dragao e 300 moedas")
	check(game.big_potions == big_dchest2 + 2 and game.dragon_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.dragon_heart_node.visible, "coracao some do bau apos pegar")
	var coins_dragon: int = game.coins
	var big_dragon: int = game.big_potions
	var elixirs_dragon: int = game.elixirs
	game.complete_dragon_mission()
	check(game.dragon_stage == 3 and game.guild_rank == "Lenda", "entrega sobe patente para Lenda")
	check(game.coins == coins_dragon + 800 and game.big_potions == big_dragon + 2 and game.elixirs == elixirs_dragon + 2, "missao do dragao paga 800 moedas, 2 pocoes maiores e 2 elixires")
	check(game.inventory_items().size() >= 10, "inventario lista coracao e escamas do dragao")
	check(game.save_game(test_save), "salvar terras cinzentas funciona")
	game.guild_rank = "Mestre"
	game.dragon_stage = 0
	game.has_dragon_heart = false
	game.dragon_scales = 0
	check(game.load_game(test_save), "carregar terras cinzentas funciona")
	check(game.guild_rank == "Lenda" and game.dragon_stage == 3 and game.has_dragon_heart, "save/load preserva patente Lenda, dragao e coracao")
	check(game.dragon_scales == scales_before + 3, "save/load preserva escamas do dragao")
	# carregar no meio da missao recria guardioes restantes
	game.dragon_stage = 1
	game.ember_kills = 1
	game.dragon_killed = false
	game.dragon_chest_open = false
	game.has_dragon_heart = false
	game.player.position = game._wpos(Vector3(-14, 0.1, 60))
	check(game.save_game(test_save), "salvar meio da missao do dragao funciona")
	check(game.load_game(test_save), "carregar meio da missao do dragao funciona")
	var salamanders_left := 0
	var dragons_left := 0
	for e in game.enemies:
		if e["kind"] == "ember_salamander":
			salamanders_left += 1
		if e["kind"] == "dragon":
			dragons_left += 1
			check((e["node"] as Node3D).position.y > 3.0, "load recria dragao voando sobre o ninho")
	check(salamanders_left == 2 and dragons_left == 1, "load recria guardioes restantes das Terras Cinzentas")

	# --- expansao: Armadura de Escamas de Dragao na bancada ---
	game.dragon_stage = 3
	game.guild_rank = "Lenda"
	game.has_dragon_heart = true
	game.dragon_killed = true
	game.dragon_chest_open = true
	game.dragon_scales = 1
	game.crystal_shards = 5
	check(not game.craft_item("armadura_dragao") and not game.dragon_armor_crafted, "armadura recusa sem 2 escamas")
	game.dragon_scales = 3
	game.crystal_shards = 0
	check(not game.craft_item("armadura_dragao"), "armadura recusa sem fragmento de cristal")
	game.crystal_shards = 2
	var max_hp_armor: float = game.max_hp
	check(game.craft_item("armadura_dragao") and game.dragon_armor_crafted, "armadura de escamas fabricada e equipada")
	check(game.dragon_scales == 1 and game.crystal_shards == 1, "armadura consome 2 escamas e 1 fragmento")
	check(game.max_hp == max_hp_armor + 40.0 and game.dragon_armor_node.visible, "armadura aumenta vida maxima em 40 e aparece no personagem")
	check(not game.craft_item("armadura_dragao"), "armadura nao fabrica duas vezes")
	game.hp = game.max_hp
	game.hurt_cooldown = 0.0
	game._hurt_player(40.0)
	check(absf(game.hp - (game.max_hp - 30.0 * (1.0 - game.level_defense_pct()))) < 0.01, "armadura reduz dano recebido em 25% (40 vira 30)")
	var armor_in_inventory := false
	for it in game.inventory_items():
		if "Armadura de Escamas" in String(it):
			armor_in_inventory = true
	check(armor_in_inventory, "inventario lista armadura de escamas equipada")
	check(game.save_game(test_save), "salvar armadura funciona")
	game.dragon_armor_crafted = false
	game.dragon_armor_node.visible = false
	game.dragon_scales = 9
	check(game.load_game(test_save), "carregar armadura funciona")
	check(game.dragon_armor_crafted and game.dragon_armor_node.visible and game.dragon_scales == 1, "save/load preserva armadura equipada e escamas restantes")

	# --- expansao: controles touch (joystick, botoes e camera por arrasto) ---
	game.set_touch_controls_visible(false)
	check(not game.touch_controls.visible, "controles touch comecam ocultos sem tela sensivel ao toque")
	# primeiro toque no joystick revela os controles e move para frente
	var touch_press := InputEventScreenTouch.new()
	touch_press.position = game.touch_joystick_center + Vector2(0, -82)
	touch_press.index = 7
	touch_press.pressed = true
	game._input(touch_press)
	check(game.touch_controls.visible, "primeiro toque revela os controles touch")
	check(game.touch_move.y < -0.9 and absf(game.touch_move.x) < 0.1, "joystick empurrado para cima move para frente")
	var touch_drag := InputEventScreenDrag.new()
	touch_drag.position = game.touch_joystick_center + Vector2(82, 0)
	touch_drag.index = 7
	game._input(touch_drag)
	check(game.touch_move.x > 0.9, "arrastar o joystick para a direita move para a direita")
	var touch_release := InputEventScreenTouch.new()
	touch_release.position = touch_drag.position
	touch_release.index = 7
	touch_release.pressed = false
	game._input(touch_release)
	check(game.touch_move == Vector2.ZERO and game.touch_joystick_id == -1, "soltar o joystick para o movimento")
	# arrasto no lado direito gira a camera
	var yaw_before: float = game.cam_yaw
	var pitch_before: float = game.cam_pitch
	check(game.handle_touch_press(Vector2(900, 300), 8), "toque no lado direito comeca arrasto de camera")
	check(game.handle_touch_drag(Vector2(980, 340), 8), "arrasto de camera e consumido")
	check(game.cam_yaw < yaw_before and game.cam_pitch > pitch_before, "arrasto gira a camera (yaw e pitch)")
	check(game.handle_touch_release(8) and game.touch_camera_id == -1, "soltar encerra o arrasto de camera")
	# botoes touch existem e acionam os mesmos sistemas do teclado
	for bid in ["atacar", "habilidade", "interagir", "pular", "pocao", "mapa", "inventario", "salvar"]:
		check(game.touch_buttons.has(bid), "botao touch existe: " + bid)
	var map_center: Vector2 = (game.touch_buttons["mapa"] as Button).get_global_rect().get_center()
	check(game.handle_touch_press(map_center, 9) and not game.map_panel.visible, "toque no botao e consumido sem duplicar a acao (Button recebe emulado)")
	game.touch_buttons["mapa"].pressed.emit()
	check(game.map_panel.visible, "botao touch Mapa abre o mapa")
	game.touch_buttons["mapa"].pressed.emit()
	check(not game.map_panel.visible, "botao touch Mapa fecha o mapa")
	game.touch_buttons["inventario"].pressed.emit()
	check(game.inventory_panel.visible, "botao touch Itens abre o inventario")
	game.touch_buttons["inventario"].pressed.emit()
	check(not game.inventory_panel.visible, "botao touch Itens fecha o inventario")
	game.has_weapon = true
	game.attack_cooldown = 0.0
	game.touch_buttons["atacar"].pressed.emit()
	check(game.attack_cooldown > 0.0, "botao touch Atacar ataca de verdade")
	game.player_class = "guerreiro"
	game.mp = game.max_mp
	game.touch_buttons["habilidade"].pressed.emit()
	check(game.mp == game.max_mp - 10.0, "botao touch Habilidade usa a habilidade da classe")
	game.player.position = game._wpos(Vector3(51.5, 0.1, 8.5)) # ao lado da Prefeita Sora
	game.dialogue_panel.visible = false
	game.touch_buttons["interagir"].pressed.emit()
	check(game.dialogue_panel.visible, "botao touch Usar interage com NPC")
	game.touch_buttons["pular"].button_down.emit()
	check(game.touch_jump_queued, "botao touch Pular enfileira o pulo")
	game.touch_jump_queued = false
	game.hp = game.max_hp - 80.0
	game.potions = 2
	game.touch_buttons["pocao"].pressed.emit()
	check(game.potions == 1 and game.hp == game.max_hp - 35.0, "botao touch Pocao usa pocao de vida (+45)")
	var attack_center: Vector2 = (game.touch_buttons["atacar"] as Button).get_global_rect().get_center()
	check(game._is_touch_control_at(attack_center), "toque em botao touch nao vira ataque por clique")
	check(not game._is_touch_control_at(Vector2(640, 360)), "centro da tela nao e controle touch")

	# --- expansao: Costa das Mares + Leviata (patente Mito) ---
	game.dragon_stage = 3
	game.guild_rank = "Lenda"
	game.coast_stage = 0
	check(game._map_point(game._wpos(Vector3(80, 0, -38)), Rect2(0, 0, 700, 470)).x > 590.0, "mapa posiciona Costa das Mares no extremo leste")
	game.accept_coast_mission()
	check(game.coast_stage == 1, "missao da costa aceita apos Lenda")
	check("Costa das Marés" in game._objective_text(), "objetivo aponta para a Costa das Mares")
	check(game._objective_pos().x > 70.0, "marcador do objetivo fica na costa")
	var crabs: Array = []
	var leviathan = null
	for e in game.enemies:
		if e["kind"] == "coast_crab":
			crabs.append(e)
		if e["kind"] == "leviathan":
			leviathan = e
	check(crabs.size() == 3, "costa gera 3 caranguejos gigantes")
	check(leviathan != null and float(leviathan["hp"]) >= 1200.0, "leviata existe com vida de chefe pos-Lenda")
	check(float(crabs[0]["hp"]) >= 200.0 and float(crabs[0]["damage"]) >= 24.0, "caranguejos sao de nivel alto")
	game.open_coast_chest()
	check(not game.coast_chest_open and not game.has_leviathan_pearl, "bau da perola selado com leviata vivo")
	for e in crabs:
		game.damage_enemy(e, 999.0)
	check(game.crab_kills == 3, "3 caranguejos derrotados contam na missao")
	game.open_coast_chest()
	check(not game.coast_chest_open, "bau continua selado sem derrotar o leviata")
	# onda telegrafada: 58 dentro do circulo (armadura reduz 25%), 0 fora
	game.hp = game.max_hp
	game.player.position = game._wpos(Vector3(80, 0.1, -38))
	game.start_boss_windup(leviathan)
	check(String(leviathan["boss_state"]) == "windup" and leviathan["indicator"].visible, "onda do leviata e telegrafada com circulo vermelho")
	var hp_wave: float = game.hp
	check(game.resolve_boss_slam(leviathan) and absf(game.hp - (hp_wave - 43.5 * (1.0 - game.level_defense_pct()))) < 0.01, "onda acerta quem fica no circulo (-58, armadura reduz para -43.5)")
	game.player.position = game._wpos(Vector3(80, 0.1, -38))
	game.start_boss_windup(leviathan)
	game.player.position = game._wpos(Vector3(68, 0.1, -38))
	var hp_wave_escape: float = game.hp
	check(not game.resolve_boss_slam(leviathan) and game.hp == hp_wave_escape, "sair do circulo evita a onda do leviata")
	check(not leviathan["indicator"].visible, "circulo da onda some apos o impacto")
	var pearls_before: int = game.sea_pearls
	game.damage_enemy(leviathan, 9999.0)
	check(game.leviathan_killed and game.sea_pearls == pearls_before + 3, "leviata derrotado deixa 3 perolas do mar")
	var coins_cchest: int = game.coins
	var big_cchest: int = game.big_potions
	game.open_coast_chest()
	check(game.coast_chest_open and game.has_leviathan_pearl and game.coins == coins_cchest + 400, "bau entrega Perola do Leviata e 400 moedas")
	check(game.big_potions == big_cchest + 2 and game.coast_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.leviathan_pearl_node.visible, "perola some do bau apos pegar")
	var coins_coast: int = game.coins
	var big_coast: int = game.big_potions
	var elixirs_coast: int = game.elixirs
	game.complete_coast_mission()
	check(game.coast_stage == 3 and game.guild_rank == "Mito", "entrega sobe patente para Mito")
	check(game.coins == coins_coast + 1000 and game.big_potions == big_coast + 2 and game.elixirs == elixirs_coast + 2, "missao da costa paga 1000 moedas, 2 pocoes maiores e 2 elixires")
	var pearl_in_inventory := false
	for it in game.inventory_items():
		if "Pérola do Leviatã" in String(it):
			pearl_in_inventory = true
	check(pearl_in_inventory, "inventario lista perola do leviata")
	check(game.save_game(test_save), "salvar costa funciona")
	game.guild_rank = "Lenda"
	game.coast_stage = 0
	game.has_leviathan_pearl = false
	game.sea_pearls = 0
	check(game.load_game(test_save), "carregar costa funciona")
	check(game.guild_rank == "Mito" and game.coast_stage == 3 and game.has_leviathan_pearl, "save/load preserva patente Mito, costa e perola")
	check(game.sea_pearls == pearls_before + 3, "save/load preserva perolas do mar")
	# carregar no meio da missao recria guardioes restantes
	game.coast_stage = 1
	game.crab_kills = 1
	game.leviathan_killed = false
	game.coast_chest_open = false
	game.has_leviathan_pearl = false
	game.player.position = game._wpos(Vector3(74, 0.1, -38))
	check(game.save_game(test_save), "salvar meio da missao da costa funciona")
	check(game.load_game(test_save), "carregar meio da missao da costa funciona")
	var crabs_left := 0
	var leviathans_left := 0
	for e in game.enemies:
		if e["kind"] == "coast_crab":
			crabs_left += 1
		if e["kind"] == "leviathan":
			leviathans_left += 1
	check(crabs_left == 2 and leviathans_left == 1, "load recria guardioes restantes da Costa das Mares")
	game.coast_stage = 3
	game.guild_rank = "Mito"
	game.has_leviathan_pearl = true
	game.leviathan_killed = true
	game.coast_chest_open = true


	# --- receita: Colar de Perolas (perolas do mar + fragmento) ---
	game.crystal_shards = 2
	var pearls_craft: int = game.sea_pearls
	var max_mp_craft: float = game.max_mp
	check(game.craft_item("colar_perolas"), "colar de perolas fabricado com 2 perolas e 1 fragmento")
	check(game.pearl_necklace_crafted and game.sea_pearls == pearls_craft - 2 and game.crystal_shards == 1, "colar consome 2 perolas do mar e 1 fragmento")
	check(game.max_mp == max_mp_craft + 40.0, "colar de perolas da +40 de mana maxima")
	check(game.pearl_necklace_node.visible, "colar de perolas visivel no personagem")
	check(not game.craft_item("colar_perolas"), "colar nao fabrica duas vezes")
	var necklace_in_inventory := false
	for it in game.inventory_items():
		if "Colar de Pérolas equipado" in String(it):
			necklace_in_inventory = true
	check(necklace_in_inventory, "inventario lista colar de perolas equipado")

	# --- expansao: Deserto das Miragens + Fenix (patente Eterno) ---
	game.desert_stage = 0
	check(game._map_point(game._wpos(Vector3(-88, 0, -28)), Rect2(0, 0, 700, 470)).x < 100.0, "mapa posiciona Deserto das Miragens no extremo oeste")
	game.accept_desert_mission()
	check(game.desert_stage == 1, "missao do deserto aceita apos Mito")
	check("Deserto das Miragens" in game._objective_text(), "objetivo aponta para o Deserto das Miragens")
	check(game._objective_pos().x < -80.0, "marcador do objetivo fica no deserto")
	var scorpions: Array = []
	var phoenix = null
	for e in game.enemies:
		if e["kind"] == "desert_scorpion":
			scorpions.append(e)
		if e["kind"] == "phoenix":
			phoenix = e
	check(scorpions.size() == 3, "deserto gera 3 escorpioes de areia")
	check(phoenix != null and float(phoenix["hp"]) >= 1500.0, "fenix existe com vida de chefe pos-Mito")
	check(float(scorpions[0]["hp"]) >= 280.0 and float(scorpions[0]["damage"]) >= 28.0, "escorpioes sao de nivel alto")
	game.open_desert_chest()
	check(not game.desert_chest_open and not game.has_mirage_hourglass, "bau da ampulheta selado com fenix viva")
	for e in scorpions:
		game.damage_enemy(e, 999.0)
	check(game.scorpion_kills == 3, "3 escorpioes derrotados contam na missao")
	game.open_desert_chest()
	check(not game.desert_chest_open, "bau continua selado sem derrotar a fenix")
	# chuva de brasas telegrafada: 66 dentro do circulo (armadura reduz 25%), 0 fora
	game.hp = game.max_hp
	game.player.position = game._wpos(Vector3(-86, 0.1, -28))
	game.start_boss_windup(phoenix)
	check(String(phoenix["boss_state"]) == "windup" and phoenix["indicator"].visible, "chuva de brasas e telegrafada com circulo vermelho")
	var hp_ember: float = game.hp
	check(game.resolve_boss_slam(phoenix) and absf(game.hp - (hp_ember - 49.5 * (1.0 - game.level_defense_pct()))) < 0.01, "brasas acertam quem fica no circulo (-66, armadura reduz para -49.5)")
	game.player.position = game._wpos(Vector3(-86, 0.1, -28))
	game.start_boss_windup(phoenix)
	game.player.position = game._wpos(Vector3(-74, 0.1, -28))
	var hp_ember_escape: float = game.hp
	check(not game.resolve_boss_slam(phoenix) and game.hp == hp_ember_escape, "sair do circulo evita a chuva de brasas")
	check(not phoenix["indicator"].visible, "circulo das brasas some apos o impacto")
	var feathers_before: int = game.phoenix_feathers
	game.damage_enemy(phoenix, 9999.0)
	check(game.phoenix_killed and game.phoenix_feathers == feathers_before + 3, "fenix derrotada deixa 3 penas")
	var coins_desert_chest: int = game.coins
	var big_desert_chest: int = game.big_potions
	game.open_desert_chest()
	check(game.desert_chest_open and game.has_mirage_hourglass and game.coins == coins_desert_chest + 500, "bau entrega Ampulheta das Miragens e 500 moedas")
	check(game.big_potions == big_desert_chest + 2 and game.desert_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.mirage_hourglass_node.visible, "ampulheta some do bau apos pegar")
	var coins_desert: int = game.coins
	var big_desert: int = game.big_potions
	var elixirs_desert: int = game.elixirs
	game.complete_desert_mission()
	check(game.desert_stage == 3 and game.guild_rank == "Eterno", "entrega sobe patente para Eterno")
	check(game.coins == coins_desert + 1300 and game.big_potions == big_desert + 2 and game.elixirs == elixirs_desert + 2, "missao do deserto paga 1300 moedas, 2 pocoes maiores e 2 elixires")
	var hourglass_in_inventory := false
	for it in game.inventory_items():
		if "Ampulheta das Miragens" in String(it):
			hourglass_in_inventory = true
	check(hourglass_in_inventory, "inventario lista ampulheta das miragens")
	check(game.save_game(test_save), "salvar deserto funciona")
	game.guild_rank = "Mito"
	game.desert_stage = 0
	game.has_mirage_hourglass = false
	game.phoenix_feathers = 0
	game.pearl_necklace_crafted = false
	check(game.load_game(test_save), "carregar deserto funciona")
	check(game.guild_rank == "Eterno" and game.desert_stage == 3 and game.has_mirage_hourglass, "save/load preserva patente Eterno, deserto e ampulheta")
	check(game.phoenix_feathers == feathers_before + 3 and game.pearl_necklace_crafted, "save/load preserva penas da fenix e colar de perolas")
	# carregar no meio da missao recria guardioes restantes
	game.desert_stage = 1
	game.scorpion_kills = 1
	game.phoenix_killed = false
	game.desert_chest_open = false
	game.has_mirage_hourglass = false
	game.player.position = game._wpos(Vector3(-80, 0.1, -28))
	check(game.save_game(test_save), "salvar meio da missao do deserto funciona")
	check(game.load_game(test_save), "carregar meio da missao do deserto funciona")
	var scorpions_left := 0
	var phoenix_left := 0
	for e in game.enemies:
		if e["kind"] == "desert_scorpion":
			scorpions_left += 1
		if e["kind"] == "phoenix":
			phoenix_left += 1
	check(scorpions_left == 2 and phoenix_left == 1, "load recria guardioes restantes do Deserto das Miragens")
	game.desert_stage = 3
	game.guild_rank = "Eterno"
	game.has_mirage_hourglass = true
	game.phoenix_killed = true
	game.desert_chest_open = true

	# --- progressao ate o nivel 100 (curva, teto e ganhos por nivel) ---
	check(game.MAX_LEVEL == 100, "teto de nivel e 100")
	check(game._xp_needed_for_level(1) == 50, "curva de XP: nivel 1 pede 50 XP")
	check(game._xp_needed_for_level(2) == 90, "curva de XP: nivel 2 pede 90 XP")
	check(game._xp_needed_for_level(99) == 3970, "curva de XP: nivel 99 pede 3970 XP")
	check(game._total_xp_to_level(2) == 50, "XP total ate o nivel 2 e 50")
	check(game._total_xp_to_level(100) == 198990, "XP total do nivel 1 ao 100 e 198990")
	var level_before_prog: int = game.level
	var max_hp_before_prog: float = game.max_hp
	var max_mp_before_prog: float = game.max_mp
	game.level = 1
	game.xp = 0
	game.max_hp = 100.0
	game.max_mp = 50.0
	game.hp = 100.0
	game.mp = 50.0
	game._gain_xp(50)
	check(game.level == 2 and game.xp == 0, "ganhar 50 XP sobe do nivel 1 para o 2")
	check(game.max_hp == 112.0 and game.max_mp == 56.0, "subir de nivel da +12 de vida maxima e +6 de mana maxima")
	game._gain_xp(game._total_xp_to_level(100))
	check(game.level == 100, "XP acumulado suficiente alcanca o nivel 100")
	check(game.max_hp == 100.0 + 99.0 * 12.0 and game.max_mp == 50.0 + 99.0 * 6.0, "nivel 100 acumula +1188 de vida maxima e +594 de mana maxima")
	check(game.xp == 0, "XP excedente nao acumula alem do nivel 100")
	game._gain_xp(5000)
	check(game.level == 100 and game.xp == 0, "nivel 100 e o teto (XP novo e descartado)")
	var prog_in_inventory := false
	for it in game.inventory_items():
		if "Nível 100/100" in String(it):
			prog_in_inventory = true
	check(prog_in_inventory, "inventario mostra nivel 100/100")
	check(game.save_game(test_save), "salvar nivel 100 funciona")
	game.level = 1
	game.xp = 999
	check(game.load_game(test_save), "carregar nivel 100 funciona")
	check(game.level == 100 and game.xp == 0, "save/load preserva nivel 100 sem XP excedente")
	# restaura estado plausivel de fim de jogo (sem inflar o jogador)
	game.level = level_before_prog
	game.xp = 0
	game.max_hp = max_hp_before_prog
	game.max_mp = max_mp_before_prog
	game.hp = game.max_hp
	game.mp = game.max_mp

	# --- auditoria de qualidade/coesao + Manto de Penas da Fenix ---
	game.stage = 10
	game.ruins_stage = 3
	game.fields_stage = 3
	game.cave_stage = 3
	game.village_stage = 3
	game.swamp_stage = 3
	game.mountain_stage = 3
	game.dungeon_stage = 3
	game.dragon_stage = 3
	game.coast_stage = 3
	game.desert_stage = 3
	game.guild_rank = "Eterno"
	game.phoenix_cloak_crafted = false
	game.phoenix_cloak_node.visible = false
	game.phoenix_feathers = 3
	game.herbs_material = 2
	game.coins = 1000
	check("Manto de Penas" in game._objective_text(), "objetivo pos-Eterno aponta para fabricar o Manto de Penas")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do objetivo fica na bancada da vila")
	game.phoenix_feathers = 1
	check(not game.craft_item("manto_fenix"), "manto recusado sem penas suficientes")
	game.phoenix_feathers = 3
	check(game.craft_item("manto_fenix"), "manto de penas fabricado na bancada")
	check(game.phoenix_feathers == 1 and game.herbs_material == 1 and game.coins == 750, "manto consome 2 penas, 1 erva e 250 moedas")
	check(game.phoenix_cloak_crafted and game.phoenix_cloak_node.visible, "manto equipado e visivel nas costas")
	check(game._cloak_speed_multiplier() == 1.15, "manto da +15% de velocidade")
	check(game._mana_regen_rate() > 2.2, "manto acelera regeneracao de mana")
	check(not game.craft_item("manto_fenix"), "manto nao fabrica duas vezes")
	var cloak_in_inventory := false
	for it in game.inventory_items():
		if "Manto de Penas da Fênix equipado" in String(it):
			cloak_in_inventory = true
	check(cloak_in_inventory, "inventario lista manto de penas equipado")
	# mago: ataque basico custa 2 de mana e nao consome cooldown sem mana
	game.player_class = "mago"
	game.has_weapon = true
	game.mp = 10.0
	game.max_mp = 100.0
	game.attack_cooldown = 0.0
	var projectiles_before: int = game.projectiles.size()
	game.attack()
	check(game.mp == 8.0 and game.projectiles.size() == projectiles_before + 1, "ataque basico do mago custa 2 de mana e dispara projetil")
	game.mp = 1.0
	game.attack_cooldown = 0.0
	game.attack()
	check(game.mp == 1.0 and game.attack_cooldown == 0.0, "sem mana o mago nao perde o cooldown do ataque")
	# projetil alcanca chefe grande pousado (dragao a y=2,65)
	game.player.position = game._wpos(Vector3(0, 0.1, 20))
	var audit_dragon = game._spawn_dragon(Vector3(0, 2.65, 15))
	var dragon_hp_before: float = float(audit_dragon["hp"])
	game.projectiles.append({"node": game.add_sphere(game, Vector3(0, 1.5, 16.2), 0.22, Color(0.6, 0.45, 1), Vector3.ONE, 1.8), "vel": Vector3(0, 0, -17), "life": 1.6})
	game._update_projectiles(0.01)
	check(float(audit_dragon["hp"]) < dragon_hp_before, "projetil do mago acerta dragao pousado")
	game.enemies.erase(audit_dragon)
	audit_dragon["node"].queue_free()
	# particulas de evento: one-shot e liberadas sozinhas (sem vazamento)
	var burst = game.burst_particles(game, Vector3(0, 2, 20), Color(1, 0.8, 0.4), 12)
	check(burst.one_shot, "particulas de evento sao one-shot")
	await create_timer(2.0).timeout
	check(not is_instance_valid(burst), "particulas de evento sao liberadas apos o efeito")
	# save/load do manto + saneamento de valores invalidos
	check(game.save_game(test_save), "salvar manto funciona")
	game.phoenix_cloak_crafted = false
	game.phoenix_cloak_node.visible = false
	check(game.load_game(test_save), "carregar manto funciona")
	check(game.phoenix_cloak_crafted and game.phoenix_cloak_node.visible, "save/load preserva manto equipado e visivel")
	game.coins = -50
	game.max_hp = 200.0
	game.hp = 99999.0
	game.stage = 99
	game.desert_stage = 99
	game.phoenix_feathers = -3
	check(game.save_game(test_save), "salvar valores invalidos funciona")
	check(game.load_game(test_save), "carregar valores invalidos nao trava")
	check(game.coins == 0 and game.hp == 200.0 and game.stage == 10 and game.desert_stage == 3 and game.phoenix_feathers == 0, "load saneia moedas, vida, estagios e materiais invalidos")

	# --- loja da Mira expandida (sumidouro de moedas) ---
	game.toggle_shop()
	check(game.shop_panel.visible, "loja da Mira abre com toggle")
	game.toggle_shop()
	check(not game.shop_panel.visible, "loja da Mira fecha com toggle")
	check(game.shop_item_price("pocao") == 30 and game.shop_item_price("fragmento") == 180 and game.shop_item_price("dano") == 600, "precos do catalogo da loja sao coerentes")
	game.upgrade_bought = false
	game.coins = 1000
	var potions_locked: int = game.potions
	check(not game.buy_item("pocao") and game.coins == 1000 and game.potions == potions_locked, "catalogo da loja libera so apos o reforco (sem travar o objetivo)")
	game.upgrade_bought = true
	game.coins = 5000
	var potions_shop: int = game.potions
	check(game.buy_item("pocao") and game.potions == potions_shop + 1 and game.coins == 4970, "comprar pocao de vida custa 30 moedas")
	var big_shop: int = game.big_potions
	check(game.buy_item("pocao_maior") and game.big_potions == big_shop + 1 and game.coins == 4880, "comprar pocao maior custa 90 moedas")
	var elixirs_shop: int = game.elixirs
	check(game.buy_item("elixir") and game.elixirs == elixirs_shop + 1 and game.coins == 4660, "comprar elixir do brejo custa 220 moedas")
	var herbs_shop: int = game.herbs_material
	check(game.buy_item("erva") and game.herbs_material == herbs_shop + 1 and game.coins == 4635, "comprar erva medicinal custa 25 moedas")
	var shards_shop: int = game.crystal_shards
	check(game.buy_item("fragmento") and game.crystal_shards == shards_shop + 1 and game.coins == 4455, "comprar fragmento de cristal custa 180 moedas")
	game.coins = 10
	check(not game.buy_item("fragmento") and game.coins == 10, "loja recusa compra sem moedas suficientes")
	game.coins = 10000
	var max_hp_shop: float = game.max_hp
	check(game.buy_item("vigor") and game.shop_vigor_level == 1 and game.max_hp == max_hp_shop + 10.0 and game.coins == 9600, "vigor da loja da +10 de vida maxima por 400 moedas")
	while game.shop_vigor_level < game.SHOP_VIGOR_MAX:
		game.buy_item("vigor")
	var coins_vigor_cap: int = game.coins
	check(not game.buy_item("vigor") and game.coins == coins_vigor_cap, "vigor da loja para no limite de compras")
	var max_mp_shop: float = game.max_mp
	check(game.buy_item("mana") and game.shop_mana_level == 1 and game.max_mp == max_mp_shop + 10.0, "mana da loja da +10 de mana maxima por 350 moedas")
	while game.shop_mana_level < game.SHOP_MANA_MAX:
		game.buy_item("mana")
	check(not game.buy_item("mana"), "mana da loja para no limite de compras")
	var dmg_shop: float = game.weapon_damage
	check(game.buy_item("dano") and game.shop_damage_level == 1 and game.weapon_damage == dmg_shop + 2.0, "fio de guerra da loja da +2 de dano por 600 moedas")
	while game.shop_damage_level < game.SHOP_DAMAGE_MAX:
		game.buy_item("dano")
	check(not game.buy_item("dano") and game.shop_damage_level == 3, "dano da loja para no limite de compras")
	var shop_in_inventory := false
	for it in game.inventory_items():
		if "Melhorias da Loja da Mira" in String(it):
			shop_in_inventory = true
	check(shop_in_inventory, "inventario lista melhorias compradas na loja")
	check(game.save_game(test_save), "salvar melhorias da loja funciona")
	game.shop_vigor_level = 0
	game.shop_mana_level = 0
	game.shop_damage_level = 0
	check(game.load_game(test_save), "carregar melhorias da loja funciona")
	check(game.shop_vigor_level == 5 and game.shop_mana_level == 5 and game.shop_damage_level == 3, "save/load preserva niveis de melhoria da loja")
	game.shop_vigor_level = 99
	check(game.save_game(test_save), "salvar nivel de loja invalido funciona")
	check(game.load_game(test_save), "carregar nivel de loja invalido nao trava")
	check(game.shop_vigor_level == 5, "load saneia nivel de melhoria da loja acima do limite")

	# --- expansao: Selva Esmeralda + Serpente Ancestral (patente Primordial) ---
	game.stage = 10
	game.desert_stage = 3
	game.guild_rank = "Eterno"
	game.jungle_stage = 0
	check(game._map_point(game._wpos(Vector3(80, 0, -90)), Rect2(0, 0, 700, 470)).x > 590.0, "mapa posiciona Selva Esmeralda no extremo nordeste")
	check(game._map_point(game._wpos(Vector3(80, 0, -90)), Rect2(0, 0, 700, 470)).y < 160.0, "mapa posiciona Selva Esmeralda ao norte")
	game.accept_jungle_mission()
	check(game.jungle_stage == 1, "missao da selva aceita apos Eterno")
	check("Selva Esmeralda" in game._objective_text(), "objetivo aponta para a Selva Esmeralda")
	check(game._objective_pos().x > 70.0 and game._objective_pos().z < -85.0, "marcador do objetivo fica na selva")
	var jaguars: Array = []
	var serpent = null
	for e in game.enemies:
		if e["kind"] == "jungle_jaguar":
			jaguars.append(e)
		if e["kind"] == "serpent":
			serpent = e
	check(jaguars.size() == 3, "selva gera 3 oncas da selva")
	check(serpent != null and float(serpent["hp"]) >= 1900.0, "serpente existe com vida de chefe pos-Eterno")
	check(float(jaguars[0]["hp"]) >= 340.0 and float(jaguars[0]["damage"]) >= 32.0, "oncas sao de nivel alto")
	game.open_jungle_chest()
	check(not game.jungle_chest_open and not game.has_jade_heart, "bau do coracao de jade selado com serpente viva")
	for e in jaguars:
		game.damage_enemy(e, 999.0)
	check(game.jaguar_kills == 3, "3 oncas derrotadas contam na missao")
	game.open_jungle_chest()
	check(not game.jungle_chest_open, "bau continua selado sem derrotar a serpente")
	# cuspe de veneno telegrafado: 74 dentro do circulo (armadura reduz 25%), 0 fora
	game.hp = game.max_hp
	game.player.position = game._wpos(Vector3(80, 0.1, -90))
	game.start_boss_windup(serpent)
	check(String(serpent["boss_state"]) == "windup" and serpent["indicator"].visible, "cuspe de veneno e telegrafado com circulo vermelho")
	var hp_venom: float = game.hp
	check(game.resolve_boss_slam(serpent) and absf(game.hp - (hp_venom - 55.5 * (1.0 - game.level_defense_pct()))) < 0.01, "veneno acerta quem fica no circulo (-74, armadura reduz para -55.5)")
	game.player.position = game._wpos(Vector3(80, 0.1, -90))
	game.start_boss_windup(serpent)
	game.player.position = game._wpos(Vector3(68, 0.1, -90))
	var hp_venom_escape: float = game.hp
	check(not game.resolve_boss_slam(serpent) and game.hp == hp_venom_escape, "sair do circulo evita o cuspe de veneno")
	check(not serpent["indicator"].visible, "circulo do veneno some apos o impacto")
	var jade_scales_before: int = game.jade_scales
	game.damage_enemy(serpent, 9999.0)
	check(game.serpent_killed and game.jade_scales == jade_scales_before + 3, "serpente derrotada deixa 3 escamas de jade")
	var coins_jungle_chest: int = game.coins
	var big_jungle_chest: int = game.big_potions
	game.open_jungle_chest()
	check(game.jungle_chest_open and game.has_jade_heart and game.coins == coins_jungle_chest + 600, "bau entrega Coracao de Jade e 600 moedas")
	check(game.big_potions == big_jungle_chest + 2 and game.jungle_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.jade_heart_node.visible, "coracao de jade some do bau apos pegar")
	var coins_jungle: int = game.coins
	var big_jungle: int = game.big_potions
	var elixirs_jungle: int = game.elixirs
	game.complete_jungle_mission()
	check(game.jungle_stage == 3 and game.guild_rank == "Primordial", "entrega sobe patente para Primordial")
	check(game.coins == coins_jungle + 1600 and game.big_potions == big_jungle + 2 and game.elixirs == elixirs_jungle + 2, "missao da selva paga 1600 moedas, 2 pocoes maiores e 2 elixires")
	var heart_in_inventory := false
	for it in game.inventory_items():
		if "Coração de Jade" in String(it):
			heart_in_inventory = true
	check(heart_in_inventory, "inventario lista coracao de jade")
	check(game.save_game(test_save), "salvar selva funciona")
	game.guild_rank = "Eterno"
	game.jungle_stage = 0
	game.has_jade_heart = false
	game.jade_scales = 0
	check(game.load_game(test_save), "carregar selva funciona")
	check(game.guild_rank == "Primordial" and game.jungle_stage == 3 and game.has_jade_heart, "save/load preserva patente Primordial, selva e coracao de jade")
	check(game.jade_scales == jade_scales_before + 3, "save/load preserva escamas de jade")
	# carregar no meio da missao recria guardioes restantes
	game.jungle_stage = 1
	game.jaguar_kills = 1
	game.serpent_killed = false
	game.jungle_chest_open = false
	game.has_jade_heart = false
	game.player.position = game._wpos(Vector3(78, 0.1, -88))
	check(game.save_game(test_save), "salvar meio da missao da selva funciona")
	check(game.load_game(test_save), "carregar meio da missao da selva funciona")
	var jaguars_left := 0
	var serpents_left := 0
	for e in game.enemies:
		if e["kind"] == "jungle_jaguar":
			jaguars_left += 1
		if e["kind"] == "serpent":
			serpents_left += 1
	check(jaguars_left == 2 and serpents_left == 1, "load recria guardioes restantes da Selva Esmeralda")
	game.jungle_stage = 3
	game.guild_rank = "Primordial"
	game.has_jade_heart = true
	game.serpent_killed = true
	game.jungle_chest_open = true

	# --- expansao: Escudo de Jade + Planalto Astral (patente Transcendente) ---
	check(game._map_point(game._wpos(Vector3(-82, 0, 62)), Rect2(0, 0, 700, 470)).x < 130.0, "mapa posiciona Planalto Astral no extremo sudoeste")
	check(game._map_point(game._wpos(Vector3(-82, 0, 62)), Rect2(0, 0, 700, 470)).y > 330.0, "mapa posiciona Planalto Astral ao sul")
	var jade_scales_craft: int = game.jade_scales
	game.crystal_shards = 0
	check(not game.craft_item("escudo_jade") and not game.jade_shield_crafted, "escudo de jade recusa sem fragmento de cristal")
	game.crystal_shards = 1
	var coins_shield: int = game.coins
	check(game.craft_item("escudo_jade") and game.jade_shield_crafted, "escudo de jade fabricado e equipado")
	check(game.jade_scales == jade_scales_craft - 2 and game.crystal_shards == 0 and game.coins == coins_shield - 300, "escudo consome 2 escamas de jade, 1 fragmento e 300 moedas")
	check(game.jade_shield_node.visible, "escudo de jade visivel no braco")
	check(not game.craft_item("escudo_jade"), "escudo de jade nao fabrica duas vezes")
	game.astral_stage = 0
	game.accept_astral_mission()
	check(game.astral_stage == 1, "missao astral aceita apos Primordial")
	check("Planalto Astral" in game._objective_text(), "objetivo aponta para o Planalto Astral")
	check(game._objective_pos().x < -75.0 and game._objective_pos().z > 55.0, "marcador do objetivo fica no planalto")
	var gargoyles: Array = []
	var titan = null
	for e in game.enemies:
		if e["kind"] == "astral_gargoyle":
			gargoyles.append(e)
		if e["kind"] == "astral_titan":
			titan = e
	check(gargoyles.size() == 3, "planalto gera 3 gargulas de obsidiana")
	check(titan != null and float(titan["hp"]) >= 2400.0, "tita astral existe com vida de chefe pos-Primordial")
	check(float(gargoyles[0]["hp"]) >= 440.0 and float(gargoyles[0]["damage"]) >= 36.0, "gargulas sao de nivel alto")
	game.open_astral_chest()
	check(not game.astral_chest_open and not game.has_astral_core, "bau da estrela cadente selado com tita vivo")
	for e in gargoyles:
		game.damage_enemy(e, 999.0)
	check(game.gargoyle_kills == 3, "3 gargulas derrotadas contam na missao")
	game.open_astral_chest()
	check(not game.astral_chest_open, "bau continua selado sem derrotar o tita")
	# queda de meteoro telegrafada: 82 dentro do circulo (armadura -25% e escudo -15%), 0 fora
	game.hp = game.max_hp
	game.player.position = game._wpos(Vector3(-84, 0.1, 68))
	game.start_boss_windup(titan)
	check(String(titan["boss_state"]) == "windup" and titan["indicator"].visible, "queda de meteoro e telegrafada com circulo vermelho")
	var hp_meteor: float = game.hp
	check(game.resolve_boss_slam(titan) and absf(game.hp - (hp_meteor - 52.275 * (1.0 - game.level_defense_pct()))) < 0.01, "meteoro acerta quem fica no circulo (-82, armadura e escudo reduzem)")
	game.player.position = game._wpos(Vector3(-84, 0.1, 68))
	game.start_boss_windup(titan)
	game.player.position = game._wpos(Vector3(-70, 0.1, 68))
	var hp_meteor_escape: float = game.hp
	check(not game.resolve_boss_slam(titan) and game.hp == hp_meteor_escape, "sair do circulo evita a queda de meteoro")
	check(not titan["indicator"].visible, "circulo do meteoro some apos o impacto")
	var astral_shards_before: int = game.astral_shards
	game.damage_enemy(titan, 9999.0)
	check(game.titan_killed and game.astral_shards == astral_shards_before + 3, "tita derrotado deixa 3 fragmentos astrais")
	var coins_astral_chest: int = game.coins
	var big_astral_chest: int = game.big_potions
	game.open_astral_chest()
	check(game.astral_chest_open and game.has_astral_core and game.coins == coins_astral_chest + 700, "bau entrega Nucleo Astral e 700 moedas")
	check(game.big_potions == big_astral_chest + 2 and game.astral_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.astral_core_node.visible, "nucleo astral some do bau apos pegar")
	var coins_astral: int = game.coins
	var big_astral: int = game.big_potions
	var elixirs_astral: int = game.elixirs
	game.complete_astral_mission()
	check(game.astral_stage == 3 and game.guild_rank == "Transcendente", "entrega sobe patente para Transcendente")
	check(game.coins == coins_astral + 2000 and game.big_potions == big_astral + 2 and game.elixirs == elixirs_astral + 2, "missao astral paga 2000 moedas, 2 pocoes maiores e 2 elixires")
	var core_in_inventory := false
	var shield_in_inventory := false
	for it in game.inventory_items():
		if "Núcleo Astral" in String(it):
			core_in_inventory = true
		if "Escudo de Jade" in String(it):
			shield_in_inventory = true
	check(core_in_inventory, "inventario lista nucleo astral")
	check(shield_in_inventory, "inventario lista escudo de jade equipado")
	check(game.save_game(test_save), "salvar planalto astral funciona")
	game.guild_rank = "Primordial"
	game.astral_stage = 0
	game.has_astral_core = false
	game.astral_shards = 0
	game.jade_shield_crafted = false
	game.jade_shield_node.visible = false
	check(game.load_game(test_save), "carregar planalto astral funciona")
	check(game.guild_rank == "Transcendente" and game.astral_stage == 3 and game.has_astral_core, "save/load preserva patente Transcendente, planalto e nucleo astral")
	check(game.astral_shards == astral_shards_before + 3, "save/load preserva fragmentos astrais")
	check(game.jade_shield_crafted and game.jade_shield_node.visible, "save/load preserva escudo de jade equipado e visivel")
	# carregar no meio da missao recria guardioes restantes
	game.astral_stage = 1
	game.gargoyle_kills = 1
	game.titan_killed = false
	game.astral_chest_open = false
	game.has_astral_core = false
	game.player.position = game._wpos(Vector3(-80, 0.1, 62))
	check(game.save_game(test_save), "salvar meio da missao astral funciona")
	check(game.load_game(test_save), "carregar meio da missao astral funciona")
	var ivory_gargoyles_left := 0
	var titans_left := 0
	for e in game.enemies:
		if e["kind"] == "astral_gargoyle":
			ivory_gargoyles_left += 1
		if e["kind"] == "astral_titan":
			titans_left += 1
	check(ivory_gargoyles_left == 2 and titans_left == 1, "load recria guardioes restantes do Planalto Astral")
	game.astral_stage = 3
	game.guild_rank = "Transcendente"
	game.has_astral_core = true
	game.titan_killed = true
	game.astral_chest_open = true


	# --- expansao: Botas Astrais + Canion Ambar (patente Celestial) ---
	check(game._map_point(game._wpos(Vector3(90, 0, 64)), Rect2(0, 0, 700, 470)).x > 600.0, "mapa posiciona Canion Ambar no extremo sudeste")
	check(game._map_point(game._wpos(Vector3(90, 0, 64)), Rect2(0, 0, 700, 470)).y > 330.0, "mapa posiciona Canion Ambar ao sul")
	var astral_shards_craft: int = game.astral_shards
	game.crystal_shards = 0
	check(not game.craft_item("botas_astrais") and not game.astral_boots_crafted, "botas astrais recusam sem fragmento de cristal")
	game.crystal_shards = 1
	var coins_boots: int = game.coins
	var speed_before: float = game._cloak_speed_multiplier()
	check(game.craft_item("botas_astrais") and game.astral_boots_crafted, "botas astrais fabricadas e equipadas")
	check(game.astral_shards == astral_shards_craft - 2 and game.crystal_shards == 0 and game.coins == coins_boots - 400, "botas consomem 2 fragmentos astrais, 1 fragmento e 400 moedas")
	check(game.astral_boots_node.visible, "botas astrais visiveis nos pes")
	check(absf(game._cloak_speed_multiplier() - speed_before * 1.12) < 0.001, "botas astrais dao +12% de velocidade")
	check(not game.craft_item("botas_astrais"), "botas astrais nao fabricam duas vezes")
	game.canyon_stage = 0
	game.accept_canyon_mission()
	check(game.canyon_stage == 1, "missao do canion aceita apos Transcendente")
	check("Cânion Âmbar" in game._objective_text(), "objetivo aponta para o Canion Ambar")
	check(game._objective_pos().x > 85.0 and game._objective_pos().z > 55.0, "marcador do objetivo fica no canion")
	var griffins: Array = []
	var griffin_boss = null
	for e in game.enemies:
		if e["kind"] == "canyon_griffin":
			griffins.append(e)
		if e["kind"] == "griffin_boss":
			griffin_boss = e
	check(griffins.size() == 3, "canion gera 3 grifos do canion")
	check(griffin_boss != null and float(griffin_boss["hp"]) >= 3000.0, "grifo ancestral existe com vida de chefe pos-Transcendente")
	check(float(griffins[0]["hp"]) >= 520.0 and float(griffins[0]["damage"]) >= 40.0, "grifos sao de nivel alto")
	game.open_canyon_chest()
	check(not game.canyon_chest_open and not game.has_eternal_amber, "bau do ambar eterno selado com grifo vivo")
	for e in griffins:
		game.damage_enemy(e, 999.0)
	check(game.griffin_kills == 3, "3 grifos derrotados contam na missao")
	game.open_canyon_chest()
	check(not game.canyon_chest_open, "bau continua selado sem derrotar o grifo ancestral")
	# mergulho cortante telegrafado: 90 dentro do circulo (armadura -25% e escudo -15%), 0 fora
	game.hp = game.max_hp
	game.player.position = game._wpos(Vector3(94, 0.1, 62))
	game.start_boss_windup(griffin_boss)
	check(String(griffin_boss["boss_state"]) == "windup" and griffin_boss["indicator"].visible, "mergulho cortante e telegrafado com circulo vermelho")
	var hp_dive: float = game.hp
	check(game.resolve_boss_slam(griffin_boss) and absf(game.hp - (hp_dive - 57.375 * (1.0 - game.level_defense_pct()))) < 0.01, "mergulho acerta quem fica no circulo (-90, armadura e escudo reduzem)")
	game.player.position = game._wpos(Vector3(94, 0.1, 62))
	game.start_boss_windup(griffin_boss)
	game.player.position = game._wpos(Vector3(80, 0.1, 62))
	var hp_dive_escape: float = game.hp
	check(not game.resolve_boss_slam(griffin_boss) and game.hp == hp_dive_escape, "sair do circulo evita o mergulho cortante")
	check(not griffin_boss["indicator"].visible, "circulo do mergulho some apos o impacto")
	var griffin_feathers_before: int = game.griffin_feathers
	game.damage_enemy(griffin_boss, 9999.0)
	check(game.griffin_boss_killed and game.griffin_feathers == griffin_feathers_before + 3, "grifo ancestral derrotado deixa 3 penas de grifo")
	var coins_canyon_chest: int = game.coins
	var big_canyon_chest: int = game.big_potions
	game.open_canyon_chest()
	check(game.canyon_chest_open and game.has_eternal_amber and game.coins == coins_canyon_chest + 800, "bau entrega Ambar Eterno e 800 moedas")
	check(game.big_potions == big_canyon_chest + 2 and game.canyon_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.eternal_amber_node.visible, "ambar eterno some do bau apos pegar")
	var coins_canyon: int = game.coins
	var big_canyon: int = game.big_potions
	var elixirs_canyon: int = game.elixirs
	game.complete_canyon_mission()
	check(game.canyon_stage == 3 and game.guild_rank == "Celestial", "entrega sobe patente para Celestial")
	check(game.coins == coins_canyon + 2400 and game.big_potions == big_canyon + 2 and game.elixirs == elixirs_canyon + 2, "missao do canion paga 2400 moedas, 2 pocoes maiores e 2 elixires")
	var amber_in_inventory := false
	var boots_in_inventory := false
	for it in game.inventory_items():
		if "Âmbar Eterno" in String(it):
			amber_in_inventory = true
		if "Botas Astrais" in String(it):
			boots_in_inventory = true
	check(amber_in_inventory, "inventario lista ambar eterno")
	check(boots_in_inventory, "inventario lista botas astrais equipadas")
	check(game.save_game(test_save), "salvar canion ambar funciona")
	game.guild_rank = "Transcendente"
	game.canyon_stage = 0
	game.has_eternal_amber = false
	game.griffin_feathers = 0
	game.astral_boots_crafted = false
	game.astral_boots_node.visible = false
	check(game.load_game(test_save), "carregar canion ambar funciona")
	check(game.guild_rank == "Celestial" and game.canyon_stage == 3 and game.has_eternal_amber, "save/load preserva patente Celestial, canion e ambar eterno")
	check(game.griffin_feathers == griffin_feathers_before + 3, "save/load preserva penas de grifo")
	check(game.astral_boots_crafted and game.astral_boots_node.visible, "save/load preserva botas astrais equipadas e visiveis")
	# carregar no meio da missao recria guardioes restantes
	game.canyon_stage = 1
	game.griffin_kills = 1
	game.griffin_boss_killed = false
	game.canyon_chest_open = false
	game.has_eternal_amber = false
	game.player.position = game._wpos(Vector3(88, 0.1, 64))
	check(game.save_game(test_save), "salvar meio da missao do canion funciona")
	check(game.load_game(test_save), "carregar meio da missao do canion funciona")
	var griffins_left := 0
	var griffin_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "canyon_griffin":
			griffins_left += 1
		if e["kind"] == "griffin_boss":
			griffin_bosses_left += 1
	check(griffins_left == 2 and griffin_bosses_left == 1, "load recria guardioes restantes do Canion Ambar")
	game.canyon_stage = 3
	game.guild_rank = "Celestial"
	game.has_eternal_amber = true
	game.griffin_boss_killed = true
	game.canyon_chest_open = true

	# --- broche de penas de grifo + bosque lunar (missao apos Celestial) ---
	check(game._map_point(game._wpos(Vector3(30, 0, 110)), Rect2(0, 0, 700, 470)).y > 400.0, "mapa posiciona Bosque Lunar no extremo sul")
	check(game._map_point(game._wpos(Vector3(30, 0, 110)), Rect2(0, 0, 700, 470)).x > 400.0 and game._map_point(game._wpos(Vector3(30, 0, 110)), Rect2(0, 0, 700, 470)).x < 500.0, "mapa posiciona Bosque Lunar ao sul, a leste do vulcao")
	game.griffin_feathers = 1
	game.crystal_shards = 1
	game.coins = 1000
	check(not game.craft_item("broche_grifo"), "bancada recusa broche sem 2 penas de grifo")
	game.griffin_feathers = 3
	check(game._objective_text().contains("Broche de Penas de Grifo"), "objetivo aponta bancada para o broche apos Celestial")
	var damage_before_brooch: float = game.weapon_damage
	check(game.craft_item("broche_grifo"), "bancada fabrica broche de penas de grifo")
	check(game.griffin_feathers == 1 and game.crystal_shards == 0 and game.coins == 650, "broche consome 2 penas, 1 fragmento e 350 moedas")
	check(absf(game.weapon_damage - (damage_before_brooch + 4.0)) < 0.01, "broche soma +4 de dano permanente")
	check(game.griffin_brooch_node.visible, "broche fica visivel no peito")
	check(not game.craft_item("broche_grifo"), "bancada nao fabrica broche duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.moon_stage == 1, "quadro aceita missao do Bosque Lunar apos Celestial")
	var owls := 0
	var moon_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "moon_owl":
			owls += 1
			check(float(e["hp"]) == 620.0, "coruja lunar nasce com 620 de vida")
		if e["kind"] == "moon_owl_boss":
			moon_boss = e
	check(owls == 3, "missao do bosque nasce com 3 corujas lunares")
	check(not moon_boss.is_empty() and float(moon_boss["hp"]) == 3800.0, "coruja ancestral nasce com 3800 de vida")
	check(game._objective_text().contains("Bosque Lunar"), "objetivo aponta o Bosque Lunar")
	check(game._objective_pos() == game._wpos(Vector3(34, 0, 112)), "marcador do objetivo fica no Bosque Lunar")
	game.open_moon_chest()
	check(not game.moon_chest_open, "bau do coracao da lua selado com a coruja viva")
	var poi_cq_coins_before_owl: int = game.coins
	for e in game.enemies:
		if e["kind"] == "moon_owl":
			game.kill_enemy(e)
			break
	check(game.moon_owl_kills == 1 and game.coins == poi_cq_coins_before_owl + 180, "coruja lunar conta na missao e paga 180 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (moon_boss["node"] as Node3D).position
	game.start_boss_windup(moon_boss)
	check((moon_boss["indicator"] as MeshInstance3D).visible, "rajada lunar mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(moon_boss)
	check(absf(game.hp - (1000.0 - 62.475 * (1.0 - game.level_defense_pct()))) < 0.01, "rajada acerta quem fica no circulo (-98, armadura e escudo reduzem)")
	game.hp = 1000.0
	game.player.position = (moon_boss["node"] as Node3D).position
	game.start_boss_windup(moon_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(moon_boss)
	check(game.hp == 1000.0, "sair do circulo evita a rajada lunar")
	check(not (moon_boss["indicator"] as MeshInstance3D).visible, "circulo da rajada some apos o impacto")
	game.kill_enemy(moon_boss)
	check(game.moon_boss_killed and game.moon_feathers == 3, "coruja ancestral derrotada deixa 3 penas lunares")
	var poi_cq_coins_before_moon_chest: int = game.coins
	var big_before_moon: int = game.big_potions
	game.open_moon_chest()
	check(game.has_moon_heart and game.coins == poi_cq_coins_before_moon_chest + 900, "bau entrega Coracao da Lua Cheia e 900 moedas")
	check(game.big_potions == big_before_moon + 2 and game.moon_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.moon_heart_node.visible, "coracao da lua some do bau apos pegar")
	var poi_cq_coins_before_moon_done: int = game.coins
	var big_before_moon_done: int = game.big_potions
	var elixirs_before_moon: int = game.elixirs
	game.complete_moon_mission()
	check(game.guild_rank == "Divino", "entrega sobe patente para Divino")
	check(game.coins == poi_cq_coins_before_moon_done + 2800 and game.big_potions == big_before_moon_done + 2 and game.elixirs == elixirs_before_moon + 2, "missao do bosque paga 2800 moedas, 2 pocoes maiores e 2 elixires")
	var inv_moon := "\n".join(game.inventory_items())
	check(inv_moon.contains("Coração da Lua Cheia"), "inventario lista coracao da lua cheia")
	check(inv_moon.contains("Penas lunares"), "inventario lista penas lunares")
	check(inv_moon.contains("Broche de Penas de Grifo equipado"), "inventario lista broche equipado")
	check(game.save_game(), "salvar bosque lunar funciona")
	game.moon_stage = 0
	game.guild_rank = "Celestial"
	game.has_moon_heart = false
	game.moon_feathers = 0
	game.griffin_brooch_crafted = false
	game.griffin_brooch_node.visible = false
	check(game.load_game(), "carregar bosque lunar funciona")
	check(game.moon_stage == 3 and game.guild_rank == "Divino" and game.has_moon_heart, "save/load preserva patente Divino, bosque e coracao da lua")
	check(game.moon_feathers == 3, "save/load preserva penas lunares")
	check(game.griffin_brooch_crafted and game.griffin_brooch_node.visible, "save/load preserva broche equipado e visivel")
	game.moon_stage = 1
	game.moon_owl_kills = 1
	game.moon_boss_killed = false
	game.moon_chest_open = false
	game.has_moon_heart = false
	check(game.save_game(), "salvar meio da missao do bosque funciona")
	check(game.load_game(), "carregar meio da missao do bosque funciona")
	var owls_left := 0
	var moon_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "moon_owl":
			owls_left += 1
		if e["kind"] == "moon_owl_boss":
			moon_bosses_left += 1
	check(owls_left == 2 and moon_bosses_left == 1, "load recria guardioes restantes do Bosque Lunar")
	game.moon_stage = 3
	game.guild_rank = "Divino"
	game.has_moon_heart = true
	game.moon_boss_killed = true
	game.moon_chest_open = true



	# --- tiara lunar + vales da aurora (missao apos Divino) ---
	check(game._map_point(game._wpos(Vector3(-24, 0, -130)), Rect2(0, 0, 700, 470)).y < 100.0, "mapa posiciona Vales da Aurora no extremo norte")
	check(game._map_point(game._wpos(Vector3(-24, 0, -130)), Rect2(0, 0, 700, 470)).x > 260.0 and game._map_point(game._wpos(Vector3(-24, 0, -130)), Rect2(0, 0, 700, 470)).x < 340.0, "mapa posiciona Vales da Aurora ao norte, a leste dos Picos")
	game.moon_feathers = 1
	game.crystal_shards = 1
	game.coins = 1000
	check(not game.craft_item("tiara_lunar"), "bancada recusa tiara sem 2 penas lunares")
	game.moon_feathers = 3
	check(game._objective_text().contains("Tiara Lunar"), "objetivo aponta bancada para a tiara apos Divino")
	var hp_before_tiara: float = game.max_hp
	check(game.craft_item("tiara_lunar"), "bancada fabrica tiara lunar")
	check(game.moon_feathers == 1 and game.crystal_shards == 0 and game.coins == 550, "tiara consome 2 penas, 1 fragmento e 450 moedas")
	check(absf(game.max_hp - (hp_before_tiara + 50.0)) < 0.01, "tiara soma +50 de vida maxima permanente")
	check(game.moon_tiara_node.visible, "tiara fica visivel na cabeca")
	check(not game.craft_item("tiara_lunar"), "bancada nao fabrica tiara duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.aurora_stage == 1, "quadro aceita missao dos Vales da Aurora apos Divino")
	var deer := 0
	var aurora_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "aurora_deer":
			deer += 1
			check(float(e["hp"]) == 700.0, "cervo auroral nasce com 700 de vida")
		if e["kind"] == "aurora_boss":
			aurora_boss = e
	check(deer == 3, "missao da aurora nasce com 3 cervos aurorais")
	check(not aurora_boss.is_empty() and float(aurora_boss["hp"]) == 4400.0, "cervo ancestral nasce com 4400 de vida")
	check(game._objective_text().contains("Vales da Aurora"), "objetivo aponta os Vales da Aurora")
	check(game._objective_pos() == game._wpos(Vector3(-24, 0, -131)), "marcador do objetivo fica nos Vales da Aurora")
	game.open_aurora_chest()
	check(not game.aurora_chest_open, "bau do coracao da aurora selado com o cervo vivo")
	var poi_cq_coins_before_deer: int = game.coins
	for e in game.enemies:
		if e["kind"] == "aurora_deer":
			game.kill_enemy(e)
			break
	check(game.aurora_deer_kills == 1 and game.coins == poi_cq_coins_before_deer + 200, "cervo auroral conta na missao e paga 200 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (aurora_boss["node"] as Node3D).position
	game.start_boss_windup(aurora_boss)
	check((aurora_boss["indicator"] as MeshInstance3D).visible, "pisada auroral mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(aurora_boss)
	check(absf(game.hp - (1000.0 - 67.575 * (1.0 - game.level_defense_pct()))) < 0.01, "pisada acerta quem fica no circulo (-106, armadura e escudo reduzem)")
	game.hp = 1000.0
	game.player.position = (aurora_boss["node"] as Node3D).position
	game.start_boss_windup(aurora_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(aurora_boss)
	check(game.hp == 1000.0, "sair do circulo evita a pisada auroral")
	check(not (aurora_boss["indicator"] as MeshInstance3D).visible, "circulo da pisada some apos o impacto")
	game.kill_enemy(aurora_boss)
	check(game.aurora_boss_killed and game.aurora_antlers == 3, "cervo ancestral derrotado deixa 3 chifres aurorais")
	var poi_cq_coins_before_aurora_chest: int = game.coins
	var big_before_aurora: int = game.big_potions
	game.open_aurora_chest()
	check(game.has_aurora_heart and game.coins == poi_cq_coins_before_aurora_chest + 1000, "bau entrega Coracao da Aurora e 1000 moedas")
	check(game.big_potions == big_before_aurora + 2 and game.aurora_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.aurora_heart_node.visible, "coracao da aurora some do bau apos pegar")
	var poi_cq_coins_before_aurora_done: int = game.coins
	var big_before_aurora_done: int = game.big_potions
	var elixirs_before_aurora: int = game.elixirs
	game.complete_aurora_mission()
	check(game.guild_rank == "Absoluto", "entrega sobe patente para Absoluto")
	check(game.coins == poi_cq_coins_before_aurora_done + 3200 and game.big_potions == big_before_aurora_done + 2 and game.elixirs == elixirs_before_aurora + 2, "missao da aurora paga 3200 moedas, 2 pocoes maiores e 2 elixires")
	var inv_aurora := "\n".join(game.inventory_items())
	check(inv_aurora.contains("Coração da Aurora"), "inventario lista coracao da aurora")
	check(inv_aurora.contains("Chifres aurorais"), "inventario lista chifres aurorais")
	check(inv_aurora.contains("Tiara Lunar equipada"), "inventario lista tiara equipada")
	check(game.save_game(), "salvar vales da aurora funciona")
	game.aurora_stage = 0
	game.guild_rank = "Divino"
	game.has_aurora_heart = false
	game.aurora_antlers = 0
	game.moon_tiara_crafted = false
	game.moon_tiara_node.visible = false
	check(game.load_game(), "carregar vales da aurora funciona")
	check(game.aurora_stage == 3 and game.guild_rank == "Absoluto" and game.has_aurora_heart, "save/load preserva patente Absoluto, aurora e coracao")
	check(game.aurora_antlers == 3, "save/load preserva chifres aurorais")
	check(game.moon_tiara_crafted and game.moon_tiara_node.visible, "save/load preserva tiara equipada e visivel")
	game.aurora_stage = 1
	game.aurora_deer_kills = 1
	game.aurora_boss_killed = false
	game.aurora_chest_open = false
	game.has_aurora_heart = false
	game.player.position = game._wpos(Vector3(-24, 0.1, -128))
	check(game.save_game(), "salvar meio da missao da aurora funciona")
	check(game.load_game(), "carregar meio da missao da aurora funciona")
	var deer_left := 0
	var aurora_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "aurora_deer":
			deer_left += 1
		if e["kind"] == "aurora_boss":
			aurora_bosses_left += 1
	check(deer_left == 2 and aurora_bosses_left == 1, "load recria guardioes restantes dos Vales da Aurora")
	check(game.player.position.z < -660.0, "load preserva posicao no extremo norte")
	game.aurora_stage = 3
	game.guild_rank = "Absoluto"
	game.has_aurora_heart = true
	game.aurora_boss_killed = true
	game.aurora_chest_open = true

	# --- arco de chifre + campos de vidro do eclipse (missao apos Absoluto) ---
	check(game._map_point(game._wpos(Vector3(-92, 0, -122)), Rect2(0, 0, 700, 470)).x < 90.0, "mapa posiciona Campos de Vidro no extremo noroeste")
	check(game._map_point(game._wpos(Vector3(-92, 0, -122)), Rect2(0, 0, 700, 470)).y < 110.0, "mapa posiciona Campos de Vidro ao norte")
	game.aurora_antlers = 1
	game.crystal_shards = 1
	game.coins = 1000
	check(not game.craft_item("arco_chifre"), "bancada recusa arco sem 2 chifres aurorais")
	game.aurora_antlers = 3
	check(game._objective_text().contains("Arco de Chifre Auroral"), "objetivo aponta bancada para o arco apos Absoluto")
	var dmg_before_bow: float = game.weapon_damage
	check(game.craft_item("arco_chifre"), "bancada fabrica arco de chifre auroral")
	check(game.aurora_antlers == 1 and game.crystal_shards == 0 and game.coins == 500, "arco consome 2 chifres, 1 fragmento e 500 moedas")
	check(absf(game.weapon_damage - (dmg_before_bow + 6.0)) < 0.01, "arco soma +6 de dano permanente")
	check(game.aurora_bow_node.visible, "arco fica visivel nas costas")
	check(not game.craft_item("arco_chifre"), "bancada nao fabrica arco duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.eclipse_stage == 1, "quadro aceita missao dos Campos de Vidro apos Absoluto")
	var chimeras := 0
	var eclipse_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "eclipse_chimera":
			chimeras += 1
			check(float(e["hp"]) == 800.0, "quimera de vidro nasce com 800 de vida")
		if e["kind"] == "eclipse_boss":
			eclipse_boss = e
	check(chimeras == 3, "missao do eclipse nasce com 3 quimeras de vidro")
	check(not eclipse_boss.is_empty() and float(eclipse_boss["hp"]) == 5000.0, "quimera ancestral nasce com 5000 de vida")
	check(game._objective_text().contains("Campos de Vidro"), "objetivo aponta os Campos de Vidro")
	check(game._objective_pos() == game._wpos(Vector3(-94, 0, -124)), "marcador do objetivo fica nos Campos de Vidro")
	game.open_eclipse_chest()
	check(not game.eclipse_chest_open, "bau do coracao do eclipse selado com a quimera viva")
	var poi_cq_coins_before_chimera: int = game.coins
	for e in game.enemies:
		if e["kind"] == "eclipse_chimera":
			game.kill_enemy(e)
			break
	check(game.eclipse_chimera_kills == 1 and game.coins == poi_cq_coins_before_chimera + 220, "quimera de vidro conta na missao e paga 220 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (eclipse_boss["node"] as Node3D).position
	game.start_boss_windup(eclipse_boss)
	check((eclipse_boss["indicator"] as MeshInstance3D).visible, "queda do eclipse mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(eclipse_boss)
	check(absf(game.hp - (1000.0 - 72.675 * (1.0 - game.level_defense_pct()))) < 0.01, "queda acerta quem fica no circulo (-114, armadura e escudo reduzem)")
	game.hp = 1000.0
	game.player.position = (eclipse_boss["node"] as Node3D).position
	game.start_boss_windup(eclipse_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(eclipse_boss)
	check(game.hp == 1000.0, "sair do circulo evita a queda do eclipse")
	check(not (eclipse_boss["indicator"] as MeshInstance3D).visible, "circulo da queda some apos o impacto")
	game.kill_enemy(eclipse_boss)
	check(game.eclipse_boss_killed and game.eclipse_shards == 3, "quimera ancestral derrotada deixa 3 fragmentos de eclipse")
	var poi_cq_coins_before_eclipse_chest: int = game.coins
	var big_before_eclipse: int = game.big_potions
	game.open_eclipse_chest()
	check(game.has_eclipse_heart and game.coins == poi_cq_coins_before_eclipse_chest + 1100, "bau entrega Coracao do Eclipse e 1100 moedas")
	check(game.big_potions == big_before_eclipse + 2 and game.eclipse_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.eclipse_heart_node.visible, "coracao do eclipse some do bau apos pegar")
	var poi_cq_coins_before_eclipse_done: int = game.coins
	var big_before_eclipse_done: int = game.big_potions
	var elixirs_before_eclipse: int = game.elixirs
	game.complete_eclipse_mission()
	check(game.guild_rank == "Infinito", "entrega sobe patente para Infinito")
	check(game.coins == poi_cq_coins_before_eclipse_done + 3600 and game.big_potions == big_before_eclipse_done + 2 and game.elixirs == elixirs_before_eclipse + 2, "missao do eclipse paga 3600 moedas, 2 pocoes maiores e 2 elixires")
	var inv_eclipse := "\n".join(game.inventory_items())
	check(inv_eclipse.contains("Coração do Eclipse"), "inventario lista coracao do eclipse")
	check(inv_eclipse.contains("Fragmentos de eclipse"), "inventario lista fragmentos de eclipse")
	check(inv_eclipse.contains("Arco de Chifre Auroral equipado"), "inventario lista arco equipado")
	check(game.save_game(), "salvar campos de vidro funciona")
	game.eclipse_stage = 0
	game.guild_rank = "Absoluto"
	game.has_eclipse_heart = false
	game.eclipse_shards = 0
	game.aurora_bow_crafted = false
	game.aurora_bow_node.visible = false
	check(game.load_game(), "carregar campos de vidro funciona")
	check(game.eclipse_stage == 3 and game.guild_rank == "Infinito" and game.has_eclipse_heart, "save/load preserva patente Infinito, eclipse e coracao")
	check(game.eclipse_shards == 3, "save/load preserva fragmentos de eclipse")
	check(game.aurora_bow_crafted and game.aurora_bow_node.visible, "save/load preserva arco equipado e visivel")
	game.eclipse_stage = 1
	game.eclipse_chimera_kills = 1
	game.eclipse_boss_killed = false
	game.eclipse_chest_open = false
	game.has_eclipse_heart = false
	game.player.position = game._wpos(Vector3(-92, 0.1, -122))
	check(game.save_game(), "salvar meio da missao do eclipse funciona")
	check(game.load_game(), "carregar meio da missao do eclipse funciona")
	var chimeras_left := 0
	var eclipse_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "eclipse_chimera":
			chimeras_left += 1
		if e["kind"] == "eclipse_boss":
			eclipse_bosses_left += 1
	check(chimeras_left == 2 and eclipse_bosses_left == 1, "load recria guardioes restantes dos Campos de Vidro")
	check(game.player.position.x < -440.0 and game.player.position.z < -605.0, "load preserva posicao no extremo noroeste")
	game.eclipse_stage = 3
	game.guild_rank = "Infinito"
	game.has_eclipse_heart = true
	game.eclipse_boss_killed = true
	game.eclipse_chest_open = true

	# --- coroa do eclipse + alturas do firmamento (missao apos Infinito) ---
	check(game._map_point(game._wpos(Vector3(88, 0, -122)), Rect2(0, 0, 700, 470)).x > 600.0, "mapa posiciona Alturas do Firmamento no extremo nordeste")
	check(game._map_point(game._wpos(Vector3(88, 0, -122)), Rect2(0, 0, 700, 470)).y < 110.0, "mapa posiciona Alturas do Firmamento ao norte")
	game.eclipse_shards = 1
	game.crystal_shards = 1
	game.coins = 1000
	check(not game.craft_item("coroa_eclipse"), "bancada recusa coroa sem 2 fragmentos de eclipse")
	game.eclipse_shards = 3
	check(game._objective_text().contains("Coroa do Eclipse"), "objetivo aponta bancada para a coroa apos Infinito")
	var mp_before_crown: float = game.max_mp
	check(game.craft_item("coroa_eclipse"), "bancada fabrica coroa do eclipse")
	check(game.eclipse_shards == 1 and game.crystal_shards == 0 and game.coins == 450, "coroa consome 2 fragmentos de eclipse, 1 fragmento e 550 moedas")
	check(absf(game.max_mp - (mp_before_crown + 60.0)) < 0.01, "coroa soma +60 de mana maxima permanente")
	check(game.eclipse_crown_node.visible, "coroa fica visivel na cabeca")
	check(not game.craft_item("coroa_eclipse"), "bancada nao fabrica coroa duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.firmament_stage == 1, "quadro aceita missao das Alturas do Firmamento apos Infinito")
	var falcons := 0
	var roc_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "firmament_falcon":
			falcons += 1
			check(float(e["hp"]) == 900.0, "falcao do firmamento nasce com 900 de vida")
		if e["kind"] == "roc_boss":
			roc_boss = e
	check(falcons == 3, "missao do firmamento nasce com 3 falcoes")
	check(not roc_boss.is_empty() and float(roc_boss["hp"]) == 5600.0, "roc ancestral nasce com 5600 de vida")
	check(game._objective_text().contains("Alturas do Firmamento"), "objetivo aponta as Alturas do Firmamento")
	check(game._objective_pos() == game._wpos(Vector3(90, 0, -124)), "marcador do objetivo fica nas Alturas do Firmamento")
	game.open_firmament_chest()
	check(not game.firmament_chest_open, "bau do coracao do firmamento selado com o roc vivo")
	var poi_cq_coins_before_falcon: int = game.coins
	for e in game.enemies:
		if e["kind"] == "firmament_falcon":
			game.kill_enemy(e)
			break
	check(game.falcon_kills == 1 and game.coins == poi_cq_coins_before_falcon + 240, "falcao conta na missao e paga 240 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (roc_boss["node"] as Node3D).position
	game.start_boss_windup(roc_boss)
	check((roc_boss["indicator"] as MeshInstance3D).visible, "queda do firmamento mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(roc_boss)
	check(absf(game.hp - (1000.0 - 77.775 * (1.0 - game.level_defense_pct()))) < 0.01, "queda acerta quem fica no circulo (-122, armadura e escudo reduzem)")
	game.hp = 1000.0
	game.player.position = (roc_boss["node"] as Node3D).position
	game.start_boss_windup(roc_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(roc_boss)
	check(game.hp == 1000.0, "sair do circulo evita a queda do firmamento")
	check(not (roc_boss["indicator"] as MeshInstance3D).visible, "circulo da queda some apos o impacto")
	game.kill_enemy(roc_boss)
	check(game.roc_boss_killed and game.roc_feathers == 3, "roc ancestral derrotado deixa 3 penas do roc")
	var poi_cq_coins_before_firmament_chest: int = game.coins
	var big_before_firmament: int = game.big_potions
	game.open_firmament_chest()
	check(game.has_firmament_heart and game.coins == poi_cq_coins_before_firmament_chest + 1200, "bau entrega Coracao do Firmamento e 1200 moedas")
	check(game.big_potions == big_before_firmament + 2 and game.firmament_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.firmament_heart_node.visible, "coracao do firmamento some do bau apos pegar")
	var poi_cq_coins_before_firmament_done: int = game.coins
	var big_before_firmament_done: int = game.big_potions
	var elixirs_before_firmament: int = game.elixirs
	game.complete_firmament_mission()
	check(game.guild_rank == "Supremo", "entrega sobe patente para Supremo")
	check(game.coins == poi_cq_coins_before_firmament_done + 4000 and game.big_potions == big_before_firmament_done + 2 and game.elixirs == elixirs_before_firmament + 2, "missao do firmamento paga 4000 moedas, 2 pocoes maiores e 2 elixires")
	var inv_firmament := "\n".join(game.inventory_items())
	check(inv_firmament.contains("Coração do Firmamento"), "inventario lista coracao do firmamento")
	check(inv_firmament.contains("Penas do Roc"), "inventario lista penas do roc")
	check(inv_firmament.contains("Coroa do Eclipse equipada"), "inventario lista coroa equipada")
	check(game.save_game(), "salvar alturas do firmamento funciona")
	game.firmament_stage = 0
	game.guild_rank = "Infinito"
	game.has_firmament_heart = false
	game.roc_feathers = 0
	game.eclipse_crown_crafted = false
	game.eclipse_crown_node.visible = false
	check(game.load_game(), "carregar alturas do firmamento funciona")
	check(game.firmament_stage == 3 and game.guild_rank == "Supremo" and game.has_firmament_heart, "save/load preserva patente Supremo, firmamento e coracao")
	check(game.roc_feathers == 3, "save/load preserva penas do roc")
	check(game.eclipse_crown_crafted and game.eclipse_crown_node.visible, "save/load preserva coroa equipada e visivel")
	game.firmament_stage = 1
	game.falcon_kills = 1
	game.roc_boss_killed = false
	game.firmament_chest_open = false
	game.has_firmament_heart = false
	game.player.position = game._wpos(Vector3(88, 0.1, -122))
	check(game.save_game(), "salvar meio da missao do firmamento funciona")
	check(game.load_game(), "carregar meio da missao do firmamento funciona")
	var falcons_left := 0
	var roc_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "firmament_falcon":
			falcons_left += 1
		if e["kind"] == "roc_boss":
			roc_bosses_left += 1
	check(falcons_left == 2 and roc_bosses_left == 1, "load recria guardioes restantes das Alturas do Firmamento")
	check(game.player.position.x > 440.0 and game.player.position.z < -605.0, "load preserva posicao no extremo nordeste")
	game.firmament_stage = 3
	game.guild_rank = "Supremo"
	game.has_firmament_heart = true
	game.roc_boss_killed = true
	game.firmament_chest_open = true


	# --- asas do roc + lago espelhado (missao apos Supremo) ---
	check(game._map_point(game._wpos(Vector3(-86, 0, 106)), Rect2(0, 0, 700, 470)).x < 100.0, "mapa posiciona Lago Espelhado no extremo sudoeste")
	check(game._map_point(game._wpos(Vector3(-86, 0, 106)), Rect2(0, 0, 700, 470)).y > 390.0, "mapa posiciona Lago Espelhado ao sul")
	game.roc_feathers = 1
	game.crystal_shards = 1
	game.coins = 1000
	check(not game.craft_item("asas_roc"), "bancada recusa asas sem 2 penas do roc")
	game.roc_feathers = 3
	check(game._objective_text().contains("Asas do Roc"), "objetivo aponta bancada para as asas apos Supremo")
	var mp_before_wings: float = game.max_mp
	var speed_before_wings: float = game._cloak_speed_multiplier()
	check(game.craft_item("asas_roc"), "bancada fabrica asas do roc")
	check(game.roc_feathers == 1 and game.crystal_shards == 0 and game.coins == 400, "asas consomem 2 penas do roc, 1 fragmento e 600 moedas")
	check(absf(game.max_mp - (mp_before_wings + 30.0)) < 0.01, "asas somam +30 de mana maxima permanente")
	check(absf(game._cloak_speed_multiplier() - speed_before_wings * 1.08) < 0.001, "asas somam +8% de velocidade")
	check(game.roc_wings_node.visible, "asas ficam visiveis nas costas")
	check(not game.craft_item("asas_roc"), "bancada nao fabrica asas duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.lake_stage == 1, "quadro aceita missao do Lago Espelhado apos Supremo")
	var lizards := 0
	var hydra_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "mirror_lizard":
			lizards += 1
			check(float(e["hp"]) == 980.0, "lagarto de cristal nasce com 980 de vida")
		if e["kind"] == "hydra_boss":
			hydra_boss = e
	check(lizards == 3, "missao do lago nasce com 3 lagartos de cristal")
	check(not hydra_boss.is_empty() and float(hydra_boss["hp"]) == 6200.0, "hidra ancestral nasce com 6200 de vida")
	check(game._objective_text().contains("Lago Espelhado"), "objetivo aponta o Lago Espelhado")
	check(game._objective_pos() == game._wpos(Vector3(-88, 0, 108)), "marcador do objetivo fica no Lago Espelhado")
	game.open_lake_chest()
	check(not game.lake_chest_open, "bau do coracao do lago selado com a hidra viva")
	var poi_cq_coins_before_lizard: int = game.coins
	for e in game.enemies:
		if e["kind"] == "mirror_lizard":
			game.kill_enemy(e)
			break
	check(game.lizard_kills == 1 and game.coins == poi_cq_coins_before_lizard + 260, "lagarto conta na missao e paga 260 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (hydra_boss["node"] as Node3D).position
	game.start_boss_windup(hydra_boss)
	check((hydra_boss["indicator"] as MeshInstance3D).visible, "jato abissal mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(hydra_boss)
	check(absf(game.hp - (1000.0 - 82.875 * (1.0 - game.level_defense_pct()))) < 0.01, "jato acerta quem fica no circulo (-130, armadura e escudo reduzem)")
	game.hp = 1000.0
	game.player.position = (hydra_boss["node"] as Node3D).position
	game.start_boss_windup(hydra_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(hydra_boss)
	check(game.hp == 1000.0, "sair do circulo evita o jato abissal")
	check(not (hydra_boss["indicator"] as MeshInstance3D).visible, "circulo do jato some apos o impacto")
	game.kill_enemy(hydra_boss)
	check(game.hydra_boss_killed and game.hydra_scales == 3, "hidra ancestral derrotada deixa 3 escamas da hidra")
	var poi_cq_coins_before_lake_chest: int = game.coins
	var big_before_lake: int = game.big_potions
	game.open_lake_chest()
	check(game.has_lake_heart and game.coins == poi_cq_coins_before_lake_chest + 1300, "bau entrega Coracao do Lago e 1300 moedas")
	check(game.big_potions == big_before_lake + 2 and game.lake_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.lake_heart_node.visible, "coracao do lago some do bau apos pegar")
	var poi_cq_coins_before_lake_done: int = game.coins
	var big_before_lake_done: int = game.big_potions
	var elixirs_before_lake: int = game.elixirs
	game.complete_lake_mission()
	check(game.guild_rank == "Onipotente", "entrega sobe patente para Onipotente")
	check(game.coins == poi_cq_coins_before_lake_done + 4400 and game.big_potions == big_before_lake_done + 2 and game.elixirs == elixirs_before_lake + 2, "missao do lago paga 4400 moedas, 2 pocoes maiores e 2 elixires")
	var inv_lake := "\n".join(game.inventory_items())
	check(inv_lake.contains("Coração do Lago"), "inventario lista coracao do lago")
	check(inv_lake.contains("Escamas da hidra"), "inventario lista escamas da hidra")
	check(inv_lake.contains("Asas do Roc equipadas"), "inventario lista asas equipadas")
	check(game.save_game(), "salvar lago espelhado funciona")
	game.lake_stage = 0
	game.guild_rank = "Supremo"
	game.has_lake_heart = false
	game.hydra_scales = 0
	game.roc_wings_crafted = false
	game.roc_wings_node.visible = false
	check(game.load_game(), "carregar lago espelhado funciona")
	check(game.lake_stage == 3 and game.guild_rank == "Onipotente" and game.has_lake_heart, "save/load preserva patente Onipotente, lago e coracao")
	check(game.hydra_scales == 3, "save/load preserva escamas da hidra")
	check(game.roc_wings_crafted and game.roc_wings_node.visible, "save/load preserva asas equipadas e visiveis")
	game.lake_stage = 1
	game.lizard_kills = 1
	game.hydra_boss_killed = false
	game.lake_chest_open = false
	game.has_lake_heart = false
	game.player.position = game._wpos(Vector3(-86, 0.1, 106))
	check(game.save_game(), "salvar meio da missao do lago funciona")
	check(game.load_game(), "carregar meio da missao do lago funciona")
	var lizards_left := 0
	var hydra_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "mirror_lizard":
			lizards_left += 1
		if e["kind"] == "hydra_boss":
			hydra_bosses_left += 1
	check(lizards_left == 2 and hydra_bosses_left == 1, "load recria guardioes restantes do Lago Espelhado")
	check(game.player.position.x < -440.0 and game.player.position.z > 550.0, "load preserva posicao no extremo sudoeste")
	game.lake_stage = 3
	game.guild_rank = "Onipotente"
	game.has_lake_heart = true
	game.hydra_boss_killed = true
	game.lake_chest_open = true


	# --- elmo da hidra + jardins primordiais (missao apos Onipotente) ---
	check(game._map_point(game._wpos(Vector3(86, 0, 108)), Rect2(0, 0, 700, 470)).x > 600.0, "mapa posiciona Jardins da Arvore Primordial no extremo sudeste")
	check(game._map_point(game._wpos(Vector3(86, 0, 108)), Rect2(0, 0, 700, 470)).y > 390.0, "mapa posiciona Jardins ao sul")
	game.hydra_scales = 1
	game.crystal_shards = 1
	game.coins = 1000
	check(not game.craft_item("elmo_hidra"), "bancada recusa elmo sem 2 escamas da hidra")
	game.hydra_scales = 3
	check(game._objective_text().contains("Elmo de Escamas da Hidra"), "objetivo aponta bancada para o elmo apos Onipotente")
	var hp_before_helm: float = game.max_hp
	check(game.craft_item("elmo_hidra"), "bancada fabrica elmo de escamas da hidra")
	check(game.hydra_scales == 1 and game.crystal_shards == 0 and game.coins == 300, "elmo consome 2 escamas da hidra, 1 fragmento e 700 moedas")
	check(absf(game.max_hp - (hp_before_helm + 60.0)) < 0.01, "elmo soma +60 de vida maxima permanente")
	check(game.hydra_helm_node.visible, "elmo fica visivel na cabeca")
	check(not game.craft_item("elmo_hidra"), "bancada nao fabrica elmo duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.garden_stage == 1, "quadro aceita missao dos Jardins apos Onipotente")
	var treants := 0
	var tree_guardian: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "primordial_treant":
			treants += 1
			check(float(e["hp"]) == 1080.0, "treant jovem nasce com 1080 de vida")
		if e["kind"] == "tree_guardian":
			tree_guardian = e
	check(treants == 3, "missao dos jardins nasce com 3 treants jovens")
	check(not tree_guardian.is_empty() and float(tree_guardian["hp"]) == 7000.0, "guardiao da arvore nasce com 7000 de vida")
	check(game._objective_text().contains("Jardins da Árvore Primordial"), "objetivo aponta os Jardins da Arvore Primordial")
	check(game._objective_pos() == game._wpos(Vector3(90, 0, 108)), "marcador do objetivo fica nos Jardins")
	game.open_garden_chest()
	check(not game.garden_chest_open, "bau do coracao da arvore selado com o guardiao vivo")
	var poi_cq_coins_before_treant: int = game.coins
	for e in game.enemies:
		if e["kind"] == "primordial_treant":
			game.kill_enemy(e)
			break
	check(game.treant_kills == 1 and game.coins == poi_cq_coins_before_treant + 300, "treant conta na missao e paga 300 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (tree_guardian["node"] as Node3D).position
	game.start_boss_windup(tree_guardian)
	check((tree_guardian["indicator"] as MeshInstance3D).visible, "chuva de sementes mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(tree_guardian)
	check(absf(game.hp - (1000.0 - 80.325 * (1.0 - game.level_defense_pct()))) < 0.01, "sementes acertam quem fica no circulo (-140, armadura, escudo e elmo reduzem)")
	game.hp = 1000.0
	game.player.position = (tree_guardian["node"] as Node3D).position
	game.start_boss_windup(tree_guardian)
	game.player.position += Vector3(-30, 0, 0)
	game.resolve_boss_slam(tree_guardian)
	check(game.hp == 1000.0, "sair do circulo evita a chuva de sementes")
	check(not (tree_guardian["indicator"] as MeshInstance3D).visible, "circulo das sementes some apos o impacto")
	game.kill_enemy(tree_guardian)
	check(game.tree_guardian_killed and game.primordial_seeds == 3, "guardiao derrotado deixa 3 sementes primordiais")
	var poi_cq_coins_before_garden_chest: int = game.coins
	var big_before_garden: int = game.big_potions
	game.open_garden_chest()
	check(game.has_garden_heart and game.coins == poi_cq_coins_before_garden_chest + 1500, "bau entrega Coracao da Arvore e 1500 moedas")
	check(game.big_potions == big_before_garden + 2 and game.garden_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.garden_heart_node.visible, "coracao da arvore some do bau apos pegar")
	var poi_cq_coins_before_garden_done: int = game.coins
	var big_before_garden_done: int = game.big_potions
	var elixirs_before_garden: int = game.elixirs
	game.complete_garden_mission()
	check(game.guild_rank == "Onisciente", "entrega sobe patente para Onisciente")
	check(game.coins == poi_cq_coins_before_garden_done + 4800 and game.big_potions == big_before_garden_done + 2 and game.elixirs == elixirs_before_garden + 2, "missao dos jardins paga 4800 moedas, 2 pocoes maiores e 2 elixires")
	var inv_garden := "\n".join(game.inventory_items())
	check(inv_garden.contains("Coração da Árvore"), "inventario lista coracao da arvore")
	check(inv_garden.contains("Sementes primordiais"), "inventario lista sementes primordiais")
	check(inv_garden.contains("Elmo de Escamas da Hidra equipado"), "inventario lista elmo equipado")
	check(game.save_game(), "salvar jardins primordiais funciona")
	game.garden_stage = 0
	game.guild_rank = "Onipotente"
	game.has_garden_heart = false
	game.primordial_seeds = 0
	game.hydra_helm_crafted = false
	game.hydra_helm_node.visible = false
	check(game.load_game(), "carregar jardins primordiais funciona")
	check(game.garden_stage == 3 and game.guild_rank == "Onisciente" and game.has_garden_heart, "save/load preserva patente Onisciente, jardins e coracao")
	check(game.primordial_seeds == 3, "save/load preserva sementes primordiais")
	check(game.hydra_helm_crafted and game.hydra_helm_node.visible, "save/load preserva elmo equipado e visivel")
	game.garden_stage = 1
	game.treant_kills = 1
	game.tree_guardian_killed = false
	game.garden_chest_open = false
	game.has_garden_heart = false
	game.player.position = game._wpos(Vector3(86, 0.1, 108))
	check(game.save_game(), "salvar meio da missao dos jardins funciona")
	check(game.load_game(), "carregar meio da missao dos jardins funciona")
	var treants_left := 0
	var guardians_left := 0
	for e in game.enemies:
		if e["kind"] == "primordial_treant":
			treants_left += 1
		if e["kind"] == "tree_guardian":
			guardians_left += 1
	check(treants_left == 2 and guardians_left == 1, "load recria guardioes restantes dos Jardins")
	check(game.player.position.x > 440.0 and game.player.position.z > 550.0, "load preserva posicao no extremo sudeste")
	game.garden_stage = 3
	game.guild_rank = "Onisciente"
	game.has_garden_heart = true
	game.tree_guardian_killed = true
	game.garden_chest_open = true


	# --- cajado da semente + monte prisma (missao apos Onisciente) ---
	check(game._map_point(game._wpos(Vector3(28, 0, -126)), Rect2(0, 0, 700, 470)).x > 400.0 and game._map_point(game._wpos(Vector3(28, 0, -126)), Rect2(0, 0, 700, 470)).x < 500.0, "mapa posiciona Monte Prisma no norte central")
	check(game._map_point(game._wpos(Vector3(28, 0, -126)), Rect2(0, 0, 700, 470)).y < 105.0, "mapa posiciona Monte Prisma ao norte")
	game.primordial_seeds = 1
	game.crystal_shards = 1
	game.coins = 1000
	check(not game.craft_item("cajado_semente"), "bancada recusa cajado sem 2 sementes primordiais")
	game.primordial_seeds = 3
	check(game._objective_text().contains("Cajado da Semente Primordial"), "objetivo aponta bancada para o cajado apos Onisciente")
	var dmg_before_staff: float = game.weapon_damage
	var mp_before_staff: float = game.max_mp
	check(game.craft_item("cajado_semente"), "bancada fabrica cajado da semente primordial")
	check(game.primordial_seeds == 1 and game.crystal_shards == 0 and game.coins == 200, "cajado consome 2 sementes, 1 fragmento e 800 moedas")
	check(absf(game.weapon_damage - (dmg_before_staff + 8.0)) < 0.01, "cajado soma +8 de dano permanente")
	check(absf(game.max_mp - (mp_before_staff + 40.0)) < 0.01, "cajado soma +40 de mana maxima permanente")
	check(game.seed_staff_node.visible, "cajado fica visivel nas costas")
	check(not game.craft_item("cajado_semente"), "bancada nao fabrica cajado duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.prism_stage == 1, "quadro aceita missao do Monte Prisma apos Onisciente")
	var foxes := 0
	var prism_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "prism_fox":
			foxes += 1
			check(float(e["hp"]) == 1180.0, "raposa de prisma nasce com 1180 de vida")
		if e["kind"] == "prism_boss":
			prism_boss = e
	check(foxes == 3, "missao do monte nasce com 3 raposas de prisma")
	check(not prism_boss.is_empty() and float(prism_boss["hp"]) == 7800.0, "raposa ancestral nasce com 7800 de vida")
	check(game._objective_text().contains("Monte Prisma"), "objetivo aponta o Monte Prisma")
	check(game._objective_pos() == game._wpos(Vector3(30, 0, -126)), "marcador do objetivo fica no Monte Prisma")
	game.open_prism_chest()
	check(not game.prism_chest_open, "bau do coracao do prisma selado com a raposa viva")
	var poi_cq_coins_before_fox: int = game.coins
	for e in game.enemies:
		if e["kind"] == "prism_fox":
			game.kill_enemy(e)
			break
	check(game.fox_kills == 1 and game.coins == poi_cq_coins_before_fox + 320, "raposa conta na missao e paga 320 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.hydra_helm_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (prism_boss["node"] as Node3D).position
	game.start_boss_windup(prism_boss)
	check((prism_boss["indicator"] as MeshInstance3D).visible, "refracao prismatica mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(prism_boss)
	check(absf(game.hp - (1000.0 - 86.0625 * (1.0 - game.level_defense_pct()))) < 0.01, "refracao acerta quem fica no circulo (-150, armadura, escudo e elmo reduzem)")
	game.hp = 1000.0
	game.player.position = (prism_boss["node"] as Node3D).position
	game.start_boss_windup(prism_boss)
	game.player.position += Vector3(-30, 0, 0)
	game.resolve_boss_slam(prism_boss)
	check(game.hp == 1000.0, "sair do circulo evita a refracao prismatica")
	check(not (prism_boss["indicator"] as MeshInstance3D).visible, "circulo da refracao some apos o impacto")
	game.kill_enemy(prism_boss)
	check(game.prism_boss_killed and game.prism_shards == 3, "raposa ancestral derrotada deixa 3 fragmentos de prisma")
	var poi_cq_coins_before_prism_chest: int = game.coins
	var big_before_prism: int = game.big_potions
	game.open_prism_chest()
	check(game.has_prism_heart and game.coins == poi_cq_coins_before_prism_chest + 1700, "bau entrega Coracao do Prisma e 1700 moedas")
	check(game.big_potions == big_before_prism + 2 and game.prism_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.prism_heart_node.visible, "coracao do prisma some do bau apos pegar")
	var poi_cq_coins_before_prism_done: int = game.coins
	var big_before_prism_done: int = game.big_potions
	var elixirs_before_prism: int = game.elixirs
	game.complete_prism_mission()
	check(game.guild_rank == "Semideus", "entrega sobe patente para Semideus")
	check(game.coins == poi_cq_coins_before_prism_done + 5200 and game.big_potions == big_before_prism_done + 2 and game.elixirs == elixirs_before_prism + 2, "missao do monte paga 5200 moedas, 2 pocoes maiores e 2 elixires")
	var inv_prism := "\n".join(game.inventory_items())
	check(inv_prism.contains("Coração do Prisma"), "inventario lista coracao do prisma")
	check(inv_prism.contains("Fragmentos de prisma"), "inventario lista fragmentos de prisma")
	check(inv_prism.contains("Cajado da Semente Primordial equipado"), "inventario lista cajado equipado")
	check(game.save_game(), "salvar monte prisma funciona")
	game.prism_stage = 0
	game.guild_rank = "Onisciente"
	game.has_prism_heart = false
	game.prism_shards = 0
	game.seed_staff_crafted = false
	game.seed_staff_node.visible = false
	check(game.load_game(), "carregar monte prisma funciona")
	check(game.prism_stage == 3 and game.guild_rank == "Semideus" and game.has_prism_heart, "save/load preserva patente Semideus, monte e coracao")
	check(game.prism_shards == 3, "save/load preserva fragmentos de prisma")
	check(game.seed_staff_crafted and game.seed_staff_node.visible, "save/load preserva cajado equipado e visivel")
	game.prism_stage = 1
	game.fox_kills = 1
	game.prism_boss_killed = false
	game.prism_chest_open = false
	game.has_prism_heart = false
	game.player.position = game._wpos(Vector3(28, 0.1, -126))
	check(game.save_game(), "salvar meio da missao do monte funciona")
	check(game.load_game(), "carregar meio da missao do monte funciona")
	var foxes_left := 0
	var prism_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "prism_fox":
			foxes_left += 1
		if e["kind"] == "prism_boss":
			prism_bosses_left += 1
	check(foxes_left == 2 and prism_bosses_left == 1, "load recria guardioes restantes do Monte Prisma")
	check(game.player.position.x > 110.0 and game.player.position.z < -660.0, "load preserva posicao no norte central")
	game.prism_stage = 3
	game.guild_rank = "Semideus"
	game.has_prism_heart = true
	game.prism_boss_killed = true
	game.prism_chest_open = true


	# --- lente prismatica + recife coralino (missao apos Semideus) ---
	check(game._map_point(game._wpos(Vector3(92, 0, 18)), Rect2(0, 0, 700, 470)).x > 600.0, "mapa posiciona Recife Coralino no leste")
	check(game._map_point(game._wpos(Vector3(92, 0, 18)), Rect2(0, 0, 700, 470)).y > 200.0 and game._map_point(game._wpos(Vector3(92, 0, 18)), Rect2(0, 0, 700, 470)).y < 340.0, "mapa posiciona Recife Coralino ao sul da costa")
	game.prism_shards = 1
	game.crystal_shards = 1
	game.coins = 1000
	check(not game.craft_item("lente_prisma"), "bancada recusa lente sem 2 fragmentos de prisma")
	game.prism_shards = 3
	check(game._objective_text().contains("Lente Prismática"), "objetivo aponta bancada para a lente apos Semideus")
	var dmg_before_lens: float = game.weapon_damage
	var mp_before_lens: float = game.max_mp
	check(game.craft_item("lente_prisma"), "bancada fabrica lente prismatica")
	check(game.prism_shards == 1 and game.crystal_shards == 0 and game.coins == 100, "lente consome 2 fragmentos de prisma, 1 fragmento e 900 moedas")
	check(absf(game.weapon_damage - (dmg_before_lens + 5.0)) < 0.01, "lente soma +5 de dano permanente")
	check(absf(game.max_mp - (mp_before_lens + 70.0)) < 0.01, "lente soma +70 de mana maxima permanente")
	check(game.prism_lens_node.visible, "lente fica visivel nos olhos")
	check(not game.craft_item("lente_prisma"), "bancada nao fabrica lente duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.reef_stage == 1, "quadro aceita missao do Recife Coralino apos Semideus")
	var sirens := 0
	var reef_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "reef_siren":
			sirens += 1
			check(float(e["hp"]) == 1280.0, "sirena do recife nasce com 1280 de vida")
		if e["kind"] == "reef_boss":
			reef_boss = e
	check(sirens == 3, "missao do recife nasce com 3 sirenas")
	check(not reef_boss.is_empty() and float(reef_boss["hp"]) == 8600.0, "sereia ancestral nasce com 8600 de vida")
	check(game._objective_text().contains("Recife Coralino"), "objetivo aponta o Recife Coralino")
	check(game._objective_pos() == game._wpos(Vector3(92, 0, 18)), "marcador do objetivo fica no Recife Coralino")
	game.open_reef_chest()
	check(not game.reef_chest_open, "bau do coracao do recife selado com a sereia viva")
	var poi_cq_coins_before_siren: int = game.coins
	for e in game.enemies:
		if e["kind"] == "reef_siren":
			game.kill_enemy(e)
			break
	check(game.siren_kills == 1 and game.coins == poi_cq_coins_before_siren + 340, "sirena conta na missao e paga 340 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.hydra_helm_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (reef_boss["node"] as Node3D).position
	game.start_boss_windup(reef_boss)
	check((reef_boss["indicator"] as MeshInstance3D).visible, "canto abissal mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(reef_boss)
	check(absf(game.hp - (1000.0 - 91.8 * (1.0 - game.level_defense_pct()))) < 0.01, "canto acerta quem fica no circulo (-160, armadura, escudo e elmo reduzem)")
	game.hp = 1000.0
	game.player.position = (reef_boss["node"] as Node3D).position
	game.start_boss_windup(reef_boss)
	game.player.position += Vector3(-30, 0, 0)
	game.resolve_boss_slam(reef_boss)
	check(game.hp == 1000.0, "sair do circulo evita o canto abissal")
	check(not (reef_boss["indicator"] as MeshInstance3D).visible, "circulo do canto some apos o impacto")
	game.kill_enemy(reef_boss)
	check(game.reef_boss_killed and game.coral_shards == 3, "sereia ancestral derrotada deixa 3 fragmentos de coral")
	var poi_cq_coins_before_reef_chest: int = game.coins
	var big_before_reef: int = game.big_potions
	game.open_reef_chest()
	check(game.has_reef_heart and game.coins == poi_cq_coins_before_reef_chest + 1900, "bau entrega Coracao do Recife e 1900 moedas")
	check(game.big_potions == big_before_reef + 2 and game.reef_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.reef_heart_node.visible, "coracao do recife some do bau apos pegar")
	var poi_cq_coins_before_reef_done: int = game.coins
	var big_before_reef_done: int = game.big_potions
	var elixirs_before_reef: int = game.elixirs
	game.complete_reef_mission()
	check(game.guild_rank == "Divindade", "entrega sobe patente para Divindade")
	check(game.coins == poi_cq_coins_before_reef_done + 5600 and game.big_potions == big_before_reef_done + 2 and game.elixirs == elixirs_before_reef + 2, "missao do recife paga 5600 moedas, 2 pocoes maiores e 2 elixires")
	var inv_reef := "\n".join(game.inventory_items())
	check(inv_reef.contains("Coração do Recife"), "inventario lista coracao do recife")
	check(inv_reef.contains("Fragmentos de coral"), "inventario lista fragmentos de coral")
	check(inv_reef.contains("Lente Prismática equipada"), "inventario lista lente equipada")
	check(game.save_game(), "salvar recife coralino funciona")
	game.reef_stage = 0
	game.guild_rank = "Semideus"
	game.has_reef_heart = false
	game.coral_shards = 0
	game.prism_lens_crafted = false
	game.prism_lens_node.visible = false
	check(game.load_game(), "carregar recife coralino funciona")
	check(game.reef_stage == 3 and game.guild_rank == "Divindade" and game.has_reef_heart, "save/load preserva patente Divindade, recife e coracao")
	check(game.coral_shards == 3, "save/load preserva fragmentos de coral")
	check(game.prism_lens_crafted and game.prism_lens_node.visible, "save/load preserva lente equipada e visivel")
	game.reef_stage = 1
	game.siren_kills = 1
	game.reef_boss_killed = false
	game.reef_chest_open = false
	game.has_reef_heart = false
	game.player.position = game._wpos(Vector3(92, 0.1, 18))
	check(game.save_game(), "salvar meio da missao do recife funciona")
	check(game.load_game(), "carregar meio da missao do recife funciona")
	var sirens_left := 0
	var reef_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "reef_siren":
			sirens_left += 1
		if e["kind"] == "reef_boss":
			reef_bosses_left += 1
	check(sirens_left == 2 and reef_bosses_left == 1, "load recria guardioes restantes do Recife Coralino")
	check(game.player.position.x > 467.5 and game.player.position.z > 55.0, "load preserva posicao no leste")
	game.reef_stage = 3
	game.guild_rank = "Divindade"
	game.has_reef_heart = true
	game.reef_boss_killed = true
	game.reef_chest_open = true


	# --- tridente de coral + labirinto de onix (missao apos Divindade) ---
	check(game._map_point(game._wpos(Vector3(-88, 0, -68)), Rect2(0, 0, 700, 470)).x < 130.0, "mapa posiciona Labirinto de Onix no oeste")
	check(game._map_point(game._wpos(Vector3(-88, 0, -68)), Rect2(0, 0, 700, 470)).y > 90.0 and game._map_point(game._wpos(Vector3(-88, 0, -68)), Rect2(0, 0, 700, 470)).y < 190.0, "mapa posiciona Labirinto de Onix entre deserto e picos")
	game.coral_shards = 1
	game.crystal_shards = 1
	game.coins = 2000
	check(not game.craft_item("tridente_coral"), "bancada recusa tridente sem 2 fragmentos de coral")
	game.coral_shards = 3
	check(game._objective_text().contains("Tridente de Coral"), "objetivo aponta bancada para o tridente apos Divindade")
	var dmg_before_trident: float = game.weapon_damage
	check(game.craft_item("tridente_coral"), "bancada fabrica tridente de coral")
	check(game.coral_shards == 1 and game.crystal_shards == 0 and game.coins == 1000, "tridente consome 2 fragmentos de coral, 1 fragmento e 1000 moedas")
	check(absf(game.weapon_damage - (dmg_before_trident + 7.0)) < 0.01, "tridente soma +7 de dano permanente")
	check(game.coral_trident_node.visible, "tridente fica visivel nas costas")
	check(not game.craft_item("tridente_coral"), "bancada nao fabrica tridente duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.labyrinth_stage == 1, "quadro aceita missao do Labirinto de Onix apos Divindade")
	var minotaurs := 0
	var minotaur_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "labyrinth_minotaur":
			minotaurs += 1
			check(float(e["hp"]) == 1380.0, "minotauro jovem nasce com 1380 de vida")
		if e["kind"] == "minotaur_boss":
			minotaur_boss = e
	check(minotaurs == 3, "missao do labirinto nasce com 3 minotauros jovens")
	check(not minotaur_boss.is_empty() and float(minotaur_boss["hp"]) == 9400.0, "minotauro ancestral nasce com 9400 de vida")
	check(game._objective_text().contains("Labirinto de Ônix"), "objetivo aponta o Labirinto de Onix")
	check(game._objective_pos() == game._wpos(Vector3(-88, 0, -68)), "marcador do objetivo fica no Labirinto de Onix")
	game.open_labyrinth_chest()
	check(not game.labyrinth_chest_open, "bau do coracao de onix selado com o minotauro vivo")
	var poi_cq_coins_before_minotaur: int = game.coins
	for e in game.enemies:
		if e["kind"] == "labyrinth_minotaur":
			game.kill_enemy(e)
			break
	check(game.minotaur_kills == 1 and game.coins == poi_cq_coins_before_minotaur + 360, "minotauro jovem conta na missao e paga 360 moedas")
	game.dragon_armor_crafted = true
	game.jade_shield_crafted = true
	game.hydra_helm_crafted = true
	game.max_hp = 2000.0
	game.hp = 1000.0
	game.player.position = (minotaur_boss["node"] as Node3D).position
	game.start_boss_windup(minotaur_boss)
	check((minotaur_boss["indicator"] as MeshInstance3D).visible, "investida sismica mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(minotaur_boss)
	check(absf(game.hp - (1000.0 - 97.5375 * (1.0 - game.level_defense_pct()))) < 0.01, "investida acerta quem fica no circulo (-170, armadura, escudo e elmo reduzem)")
	game.hp = 1000.0
	game.player.position = (minotaur_boss["node"] as Node3D).position
	game.start_boss_windup(minotaur_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(minotaur_boss)
	check(game.hp == 1000.0, "sair do circulo evita a investida sismica")
	check(not (minotaur_boss["indicator"] as MeshInstance3D).visible, "circulo da investida some apos o impacto")
	game.kill_enemy(minotaur_boss)
	check(game.minotaur_boss_killed and game.onyx_horns == 3, "minotauro ancestral derrotado deixa 3 chifres de onix")
	var poi_cq_coins_before_lab_chest: int = game.coins
	var big_before_lab: int = game.big_potions
	game.open_labyrinth_chest()
	check(game.has_onyx_heart and game.coins == poi_cq_coins_before_lab_chest + 2100, "bau entrega Coracao de Onix e 2100 moedas")
	check(game.big_potions == big_before_lab + 2 and game.labyrinth_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.onyx_heart_node.visible, "coracao de onix some do bau apos pegar")
	var poi_cq_coins_before_lab_done: int = game.coins
	var big_before_lab_done: int = game.big_potions
	var elixirs_before_lab: int = game.elixirs
	game.complete_labyrinth_mission()
	check(game.guild_rank == "Criador", "entrega sobe patente para Criador")
	check(game.coins == poi_cq_coins_before_lab_done + 6000 and game.big_potions == big_before_lab_done + 2 and game.elixirs == elixirs_before_lab + 2, "missao do labirinto paga 6000 moedas, 2 pocoes maiores e 2 elixires")
	var inv_lab := "\n".join(game.inventory_items())
	check(inv_lab.contains("Coração de Ônix"), "inventario lista coracao de onix")
	check(inv_lab.contains("Chifres de ônix"), "inventario lista chifres de onix")
	check(inv_lab.contains("Tridente de Coral equipado"), "inventario lista tridente equipado")
	check(game.save_game(), "salvar labirinto de onix funciona")
	game.labyrinth_stage = 0
	game.guild_rank = "Divindade"
	game.has_onyx_heart = false
	game.onyx_horns = 0
	game.coral_trident_crafted = false
	game.coral_trident_node.visible = false
	check(game.load_game(), "carregar labirinto de onix funciona")
	check(game.labyrinth_stage == 3 and game.guild_rank == "Criador" and game.has_onyx_heart, "save/load preserva patente Criador, labirinto e coracao")
	check(game.onyx_horns == 3, "save/load preserva chifres de onix")
	check(game.coral_trident_crafted and game.coral_trident_node.visible, "save/load preserva tridente equipado e visivel")
	game.labyrinth_stage = 1
	game.minotaur_kills = 1
	game.minotaur_boss_killed = false
	game.labyrinth_chest_open = false
	game.has_onyx_heart = false
	game.player.position = game._wpos(Vector3(-88, 0.1, -68))
	check(game.save_game(), "salvar meio da missao do labirinto funciona")
	check(game.load_game(), "carregar meio da missao do labirinto funciona")
	var minotaurs_left := 0
	var minotaur_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "labyrinth_minotaur":
			minotaurs_left += 1
		if e["kind"] == "minotaur_boss":
			minotaur_bosses_left += 1
	check(minotaurs_left == 2 and minotaur_bosses_left == 1, "load recria guardioes restantes do Labirinto de Onix")
	check(game.player.position.x < -440.0 and game.player.position.z < -330.0, "load preserva posicao no oeste")
	game.labyrinth_stage = 3
	game.guild_rank = "Criador"
	game.has_onyx_heart = true
	game.minotaur_boss_killed = true
	game.labyrinth_chest_open = true

	# --- egide de onix + planicie de sal (missao apos Criador) ---
	check(game._map_point(game._wpos(Vector3(-88, 0, 16)), Rect2(0, 0, 700, 470)).x < 130.0, "mapa posiciona Planicie de Sal no oeste")
	check(game._map_point(game._wpos(Vector3(-88, 0, 16)), Rect2(0, 0, 700, 470)).y > 230.0 and game._map_point(game._wpos(Vector3(-88, 0, 16)), Rect2(0, 0, 700, 470)).y < 320.0, "mapa posiciona Planicie de Sal entre deserto e planalto")
	game.onyx_horns = 1
	game.crystal_shards = 1
	game.coins = 2000
	check(not game.craft_item("egide_onix"), "bancada recusa egide sem 2 chifres de onix")
	game.onyx_horns = 3
	check(game._objective_text().contains("Égide de Ônix"), "objetivo aponta bancada para a egide apos Criador")
	var max_hp_before_aegis: float = game.max_hp
	var max_mp_before_aegis: float = game.max_mp
	check(game.craft_item("egide_onix"), "bancada fabrica egide de onix")
	check(game.onyx_horns == 1 and game.crystal_shards == 0 and game.coins == 900, "egide consome 2 chifres de onix, 1 fragmento e 1100 moedas")
	check(absf(game.max_hp - (max_hp_before_aegis + 60.0)) < 0.01 and absf(game.max_mp - (max_mp_before_aegis + 40.0)) < 0.01, "egide soma +60 de vida maxima e +40 de mana maxima permanentes")
	check(game.onyx_aegis_node.visible, "egide fica visivel no braco")
	check(not game.craft_item("egide_onix"), "bancada nao fabrica egide duas vezes")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.salt_stage == 1, "quadro aceita missao da Planicie de Sal apos Criador")
	var spiders := 0
	var salt_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "salt_spider":
			spiders += 1
			check(float(e["hp"]) == 1480.0, "aranha de sal nasce com 1480 de vida")
		if e["kind"] == "salt_boss":
			salt_boss = e
	check(spiders == 3, "missao da planicie nasce com 3 aranhas de sal")
	check(not salt_boss.is_empty() and float(salt_boss["hp"]) == 10200.0, "basilisco de sal ancestral nasce com 10200 de vida")
	check(game._objective_text().contains("Planície de Sal"), "objetivo aponta a Planicie de Sal")
	check(game._objective_pos() == game._wpos(Vector3(-88, 0, 16)), "marcador do objetivo fica na Planicie de Sal")
	game.open_salt_chest()
	check(not game.salt_chest_open, "bau do coracao de sal selado com o basilisco vivo")
	var poi_cq_coins_before_spider: int = game.coins
	for e in game.enemies:
		if e["kind"] == "salt_spider":
			game.kill_enemy(e)
			break
	check(game.spider_kills == 1 and game.coins == poi_cq_coins_before_spider + 380, "aranha de sal conta na missao e paga 380 moedas")
	game.hp = 1000.0
	game.player.position = (salt_boss["node"] as Node3D).position
	game.start_boss_windup(salt_boss)
	check((salt_boss["indicator"] as MeshInstance3D).visible, "olhar petrificante mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(salt_boss)
	check(absf(game.hp - (1000.0 - 103.275 * (1.0 - game.level_defense_pct()))) < 0.01, "olhar acerta quem fica no circulo (-180, armadura, escudo e elmo reduzem)")
	game.hp = 1000.0
	game.player.position = (salt_boss["node"] as Node3D).position
	game.start_boss_windup(salt_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(salt_boss)
	check(game.hp == 1000.0, "sair do circulo evita o olhar petrificante")
	check(not (salt_boss["indicator"] as MeshInstance3D).visible, "circulo do olhar some apos o impacto")
	game.kill_enemy(salt_boss)
	check(game.salt_boss_killed and game.salt_eyes == 3, "basilisco ancestral derrotado deixa 3 olhos de sal")
	var poi_cq_coins_before_salt_chest: int = game.coins
	var big_before_salt: int = game.big_potions
	game.open_salt_chest()
	check(game.has_salt_heart and game.coins == poi_cq_coins_before_salt_chest + 2300, "bau entrega Coracao de Sal e 2300 moedas")
	check(game.big_potions == big_before_salt + 2 and game.salt_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.salt_heart_node.visible, "coracao de sal some do bau apos pegar")
	var poi_cq_coins_before_salt_done: int = game.coins
	var big_before_salt_done: int = game.big_potions
	var elixirs_before_salt: int = game.elixirs
	game.complete_salt_mission()
	check(game.guild_rank == "Origem", "entrega sobe patente para Origem")
	check(game.coins == poi_cq_coins_before_salt_done + 6400 and game.big_potions == big_before_salt_done + 2 and game.elixirs == elixirs_before_salt + 2, "missao da planicie paga 6400 moedas, 2 pocoes maiores e 2 elixires")
	var inv_salt := "\n".join(game.inventory_items())
	check(inv_salt.contains("Coração de Sal"), "inventario lista coracao de sal")
	check(inv_salt.contains("Olhos de sal"), "inventario lista olhos de sal")
	check(inv_salt.contains("Égide de Ônix equipada"), "inventario lista egide equipada")
	check(game.save_game(), "salvar planicie de sal funciona")
	game.salt_stage = 0
	game.guild_rank = "Criador"
	game.has_salt_heart = false
	game.salt_eyes = 0
	game.onyx_aegis_crafted = false
	game.onyx_aegis_node.visible = false
	check(game.load_game(), "carregar planicie de sal funciona")
	check(game.salt_stage == 3 and game.guild_rank == "Origem" and game.has_salt_heart, "save/load preserva patente Origem, planicie e coracao")
	check(game.salt_eyes == 3, "save/load preserva olhos de sal")
	check(game.onyx_aegis_crafted and game.onyx_aegis_node.visible, "save/load preserva egide equipada e visivel")
	game.salt_stage = 1
	game.spider_kills = 1
	game.salt_boss_killed = false
	game.salt_chest_open = false
	game.has_salt_heart = false
	game.player.position = game._wpos(Vector3(-88, 0.1, 16))
	check(game.save_game(), "salvar meio da missao da planicie funciona")
	check(game.load_game(), "carregar meio da missao da planicie funciona")
	var spiders_left := 0
	var salt_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "salt_spider":
			spiders_left += 1
		if e["kind"] == "salt_boss":
			salt_bosses_left += 1
	check(spiders_left == 2 and salt_bosses_left == 1, "load recria guardioes restantes da Planicie de Sal")
	check(game.player.position.x < -440.0 and game.player.position.z > 55.0, "load preserva posicao no centro-oeste")
	game.salt_stage = 3
	game.guild_rank = "Origem"
	game.has_salt_heart = true
	game.salt_boss_killed = true
	game.salt_chest_open = true
	# --- amuleto de sal + ruinas de marfim (missao apos Origem) ---
	check(game._map_point(game._wpos(Vector3(58, 0, -124)), Rect2(0, 0, 700, 470)).x > 500.0 and game._map_point(game._wpos(Vector3(58, 0, -124)), Rect2(0, 0, 700, 470)).x < 560.0, "mapa posiciona Ruinas de Marfim no centro-norte")
	check(game._map_point(game._wpos(Vector3(58, 0, -124)), Rect2(0, 0, 700, 470)).y < 110.0, "mapa posiciona Ruinas de Marfim ao norte")
	game.salt_eyes = 1
	game.crystal_shards = 1
	game.coins = 3000
	check(not game.craft_item("amuleto_sal"), "bancada recusa amuleto sem 2 olhos de sal")
	game.salt_eyes = 3
	check(game._objective_text().contains("Amuleto do Olhar de Sal"), "objetivo aponta bancada para o amuleto apos Origem")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do amuleto fica na bancada")
	var damage_before_amulet: float = game.weapon_damage
	check(game.craft_item("amuleto_sal"), "bancada fabrica amuleto do olhar de sal")
	check(game.salt_eyes == 1 and game.crystal_shards == 0 and game.coins == 1800, "amuleto consome 2 olhos de sal, 1 fragmento e 1200 moedas")
	check(absf(game.weapon_damage - (damage_before_amulet + 10.0)) < 0.01, "amuleto soma +10 de dano permanente")
	check(game.salt_amulet_node.visible, "amuleto fica visivel no peito")
	check(not game.craft_item("amuleto_sal"), "bancada nao fabrica amuleto duas vezes")
	check(game._objective_text().contains("Ruínas de Marfim"), "objetivo anuncia missao das Ruinas de Marfim apos Origem")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.ivory_stage == 1, "quadro aceita missao das Ruinas de Marfim apos Origem")
	var ivory_gargoyles := 0
	var ivory_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "ivory_gargoyle":
			ivory_gargoyles += 1
			check(float(e["hp"]) == 1600.0, "gargula de marfim nasce com 1600 de vida")
		if e["kind"] == "ivory_boss":
			ivory_boss = e
	check(ivory_gargoyles == 3, "missao das ruinas nasce com 3 gargulas de marfim")
	check(not ivory_boss.is_empty() and float(ivory_boss["hp"]) == 11000.0, "esfinge de marfim ancestral nasce com 11000 de vida")
	check(game._objective_text().contains("Ruínas de Marfim"), "objetivo aponta as Ruinas de Marfim")
	check(game._objective_pos() == game._wpos(Vector3(58, 0, -122)), "marcador do objetivo fica nas Ruinas de Marfim")
	game.open_ivory_chest()
	check(not game.ivory_chest_open, "bau do coracao de marfim selado com a esfinge viva")
	var poi_cq_coins_before_gargoyle: int = game.coins
	for e in game.enemies:
		if e["kind"] == "ivory_gargoyle":
			game.kill_enemy(e)
			break
	check(game.gargoyle_ivory_kills == 1 and game.coins == poi_cq_coins_before_gargoyle + 400, "gargula de marfim conta na missao e paga 400 moedas")
	game.hp = 1000.0
	game.player.position = (ivory_boss["node"] as Node3D).position
	game.start_boss_windup(ivory_boss)
	check((ivory_boss["indicator"] as MeshInstance3D).visible, "rugido do enigma mostra circulo vermelho telegrafado")
	game.resolve_boss_slam(ivory_boss)
	check(absf(game.hp - (1000.0 - 109.0125 * (1.0 - game.level_defense_pct()))) < 0.01, "rugido acerta quem fica no circulo (-190, armadura, escudo e elmo reduzem)")
	game.hp = 1000.0
	game.player.position = (ivory_boss["node"] as Node3D).position
	game.start_boss_windup(ivory_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(ivory_boss)
	check(game.hp == 1000.0, "sair do circulo evita o rugido do enigma")
	check(not (ivory_boss["indicator"] as MeshInstance3D).visible, "circulo do rugido some apos o impacto")
	game.kill_enemy(ivory_boss)
	check(game.ivory_boss_killed and game.ivory_feathers == 3, "esfinge ancestral derrotada deixa 3 penas de marfim")
	var poi_cq_coins_before_ivory_chest: int = game.coins
	var big_before_ivory: int = game.big_potions
	game.open_ivory_chest()
	check(game.has_ivory_heart and game.coins == poi_cq_coins_before_ivory_chest + 2500, "bau entrega Coracao de Marfim e 2500 moedas")
	check(game.big_potions == big_before_ivory + 2 and game.ivory_stage == 2, "bau entrega 2 pocoes maiores e avanca para entregar na guilda")
	check(not game.ivory_heart_node.visible, "coracao de marfim some do bau apos pegar")
	var poi_cq_coins_before_ivory_done: int = game.coins
	var big_before_ivory_done: int = game.big_potions
	var elixirs_before_ivory: int = game.elixirs
	game.complete_ivory_mission()
	check(game.guild_rank == "Gênesis", "entrega sobe patente para Genesis")
	check(game.coins == poi_cq_coins_before_ivory_done + 6800 and game.big_potions == big_before_ivory_done + 2 and game.elixirs == elixirs_before_ivory + 2, "missao das ruinas paga 6800 moedas, 2 pocoes maiores e 2 elixires")
	var inv_ivory := "\n".join(game.inventory_items())
	check(inv_ivory.contains("Coração de Marfim"), "inventario lista coracao de marfim")
	check(inv_ivory.contains("Penas de marfim"), "inventario lista penas de marfim")
	check(inv_ivory.contains("Amuleto do Olhar de Sal equipado"), "inventario lista amuleto equipado")
	check(game.save_game(), "salvar ruinas de marfim funciona")
	game.ivory_stage = 0
	game.guild_rank = "Origem"
	game.has_ivory_heart = false
	game.ivory_feathers = 0
	game.salt_amulet_crafted = false
	game.salt_amulet_node.visible = false
	check(game.load_game(), "carregar ruinas de marfim funciona")
	check(game.ivory_stage == 3 and game.guild_rank == "Gênesis" and game.has_ivory_heart, "save/load preserva patente Genesis, ruinas e coracao")
	check(game.ivory_feathers == 3, "save/load preserva penas de marfim")
	check(game.salt_amulet_crafted and game.salt_amulet_node.visible, "save/load preserva amuleto equipado e visivel")
	game.ivory_stage = 1
	game.gargoyle_ivory_kills = 1
	game.ivory_boss_killed = false
	game.ivory_chest_open = false
	game.has_ivory_heart = false
	game.player.position = game._wpos(Vector3(58, 0.1, -122))
	check(game.save_game(), "salvar meio da missao das ruinas funciona")
	check(game.load_game(), "carregar meio da missao das ruinas funciona")
	var marfim_gargoyles_left := 0
	var ivory_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "ivory_gargoyle":
			marfim_gargoyles_left += 1
		if e["kind"] == "ivory_boss":
			ivory_bosses_left += 1
	check(marfim_gargoyles_left == 2 and ivory_bosses_left == 1, "load recria guardioes restantes das Ruinas de Marfim")
	check(game.player.position.x > 220.0 and game.player.position.x < 385.0 and game.player.position.z < -605.0, "load preserva posicao no centro-norte")
	game.ivory_stage = 3
	game.guild_rank = "Gênesis"
	game.has_ivory_heart = true
	game.ivory_boss_killed = true
	game.ivory_chest_open = true

	# --- capa de marfim + cataratas de safira (missao apos Genesis) ---
	check(game._map_point(game._wpos(Vector3(58, 0, 108)), Rect2(0, 0, 700, 470)).x > 500.0 and game._map_point(game._wpos(Vector3(58, 0, 108)), Rect2(0, 0, 700, 470)).x < 560.0, "mapa posiciona Cataratas de Safira no sul-centro")
	check(game._map_point(game._wpos(Vector3(58, 0, 108)), Rect2(0, 0, 700, 470)).y > 400.0, "mapa posiciona Cataratas de Safira ao sul")
	game.ivory_feathers = 1
	game.crystal_shards = 1
	game.coins = 4000
	check(not game.craft_item("capa_marfim"), "bancada recusa capa sem 2 penas de marfim")
	game.ivory_feathers = 3
	check(game._objective_text().contains("Capa de Penas de Marfim"), "objetivo aponta bancada para a capa apos Genesis")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador da capa fica na bancada")
	var max_mp_before_cape: float = game.max_mp
	var speed_before_cape: float = game._cloak_speed_multiplier()
	check(game.craft_item("capa_marfim"), "bancada fabrica capa de penas de marfim")
	check(game.ivory_feathers == 1 and game.crystal_shards == 0 and game.coins == 2700, "capa consome 2 penas, 1 fragmento e 1300 moedas")
	check(absf(game.max_mp - (max_mp_before_cape + 50.0)) < 0.01, "capa soma +50 de mana maxima")
	check(absf(game._cloak_speed_multiplier() - speed_before_cape * 1.10) < 0.001, "capa soma +10% de velocidade")
	check(game.ivory_cape_node.visible, "capa fica visivel nas costas")
	check(not game.craft_item("capa_marfim"), "bancada nao fabrica capa duas vezes")
	check(game._objective_text().contains("Cataratas de Safira"), "objetivo anuncia Cataratas apos Genesis")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.sapphire_stage == 1, "quadro aceita Cataratas apos Genesis")
	var ondines := 0
	var sapphire_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "sapphire_ondine":
			ondines += 1
			check(float(e["hp"]) == 1720.0, "ondina nasce com 1720 de vida")
		if e["kind"] == "sapphire_boss":
			sapphire_boss = e
	check(ondines == 3, "missao nasce com 3 ondinas")
	check(not sapphire_boss.is_empty() and float(sapphire_boss["hp"]) == 11800.0, "unicornio nasce com 11800 de vida")
	check(game._objective_text().contains("Cataratas de Safira"), "objetivo aponta Cataratas")
	check(game._objective_pos() == game._wpos(Vector3(62, 0, 110)), "marcador fica nas Cataratas")
	game.open_sapphire_chest()
	check(not game.sapphire_chest_open, "bau selado com unicornio vivo")
	var poi_cq_coins_before_ondine: int = game.coins
	for e in game.enemies:
		if e["kind"] == "sapphire_ondine":
			game.kill_enemy(e)
			break
	check(game.ondine_kills == 1 and game.coins == poi_cq_coins_before_ondine + 420, "ondina conta e paga 420")
	game.hp = 1000.0
	game.player.position = (sapphire_boss["node"] as Node3D).position
	game.start_boss_windup(sapphire_boss)
	check((sapphire_boss["indicator"] as MeshInstance3D).visible, "chuva mostra circulo telegrafado")
	game.resolve_boss_slam(sapphire_boss)
	check(absf(game.hp - (1000.0 - 114.75 * (1.0 - game.level_defense_pct()))) < 0.01, "chuva acerta no circulo (-200 reduzido)")
	game.hp = 1000.0
	game.player.position = (sapphire_boss["node"] as Node3D).position
	game.start_boss_windup(sapphire_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(sapphire_boss)
	check(game.hp == 1000.0, "sair do circulo evita a chuva")
	check(not (sapphire_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto")
	game.kill_enemy(sapphire_boss)
	check(game.sapphire_boss_killed and game.sapphire_horns == 3, "unicornio deixa 3 chifres")
	var poi_cq_coins_before_sapphire_chest: int = game.coins
	var big_before_sapphire: int = game.big_potions
	game.open_sapphire_chest()
	check(game.has_sapphire_heart and game.coins == poi_cq_coins_before_sapphire_chest + 2700, "bau entrega Coracao e 2700")
	check(game.big_potions == big_before_sapphire + 2 and game.sapphire_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.sapphire_heart_node.visible, "coracao some do bau")
	var poi_cq_coins_before_sapphire_done: int = game.coins
	var big_before_sapphire_done: int = game.big_potions
	var elixirs_before_sapphire: int = game.elixirs
	game.complete_sapphire_mission()
	check(game.guild_rank == "Éden", "entrega sobe patente para Eden")
	check(game.coins == poi_cq_coins_before_sapphire_done + 7200 and game.big_potions == big_before_sapphire_done + 2 and game.elixirs == elixirs_before_sapphire + 2, "missao paga 7200, 2 pocoes e 2 elixires")
	var inv_sapphire := "\n".join(game.inventory_items())
	check(inv_sapphire.contains("Coração de Safira"), "inventario lista coracao")
	check(inv_sapphire.contains("Chifres de safira"), "inventario lista chifres")
	check(inv_sapphire.contains("Capa de Penas de Marfim equipada"), "inventario lista capa")
	check(game.save_game(), "salvar cataratas funciona")
	game.sapphire_stage = 0
	game.guild_rank = "Gênesis"
	game.has_sapphire_heart = false
	game.sapphire_horns = 0
	game.ivory_cape_crafted = false
	game.ivory_cape_node.visible = false
	check(game.load_game(), "carregar cataratas funciona")
	check(game.sapphire_stage == 3 and game.guild_rank == "Éden" and game.has_sapphire_heart, "save/load preserva Eden e coracao")
	check(game.sapphire_horns == 3, "save/load preserva chifres")
	check(game.ivory_cape_crafted and game.ivory_cape_node.visible, "save/load preserva capa visivel")
	game.sapphire_stage = 1
	game.ondine_kills = 1
	game.sapphire_boss_killed = false
	game.sapphire_chest_open = false
	game.has_sapphire_heart = false
	game.player.position = game._wpos(Vector3(62, 0.1, 110))
	check(game.save_game(), "salvar meio da missao funciona")
	check(game.load_game(), "carregar meio da missao funciona")
	var ondines_left := 0
	var sapphire_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "sapphire_ondine":
			ondines_left += 1
		if e["kind"] == "sapphire_boss":
			sapphire_bosses_left += 1
	check(ondines_left == 2 and sapphire_bosses_left == 1, "load recria guardioes restantes")
	check(game.player.position.x > 275.0 and game.player.position.z > 550.0, "load preserva posicao sul-centro")
	game.sapphire_stage = 3
	game.guild_rank = "Éden"
	game.has_sapphire_heart = true
	game.sapphire_boss_killed = true
	game.sapphire_chest_open = true



	# --- lanca de safira + campos de lavanda (missao apos Eden) ---
	check(game._map_point(game._wpos(Vector3(-48, 0, 96)), Rect2(0, 0, 700, 470)).x > 170.0 and game._map_point(game._wpos(Vector3(-48, 0, 96)), Rect2(0, 0, 700, 470)).x < 230.0, "mapa posiciona Campos de Lavanda no sudoeste")
	check(game._map_point(game._wpos(Vector3(-48, 0, 96)), Rect2(0, 0, 700, 470)).y > 380.0, "mapa posiciona Campos de Lavanda ao sul")
	game.sapphire_horns = 1
	game.crystal_shards = 1
	game.coins = 4000
	check(not game.craft_item("lanca_safira"), "bancada recusa lanca sem 2 chifres de safira")
	game.sapphire_horns = 3
	check(game._objective_text().contains("Lança de Safira"), "objetivo aponta bancada para a lanca apos Eden")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador da lanca fica na bancada")
	var damage_before_spear: float = game.weapon_damage
	var max_hp_before_spear: float = game.max_hp
	check(game.craft_item("lanca_safira"), "bancada fabrica lanca de safira")
	check(game.sapphire_horns == 1 and game.crystal_shards == 0 and game.coins == 2600, "lanca consome 2 chifres, 1 fragmento e 1400 moedas")
	check(absf(game.weapon_damage - (damage_before_spear + 11.0)) < 0.01, "lanca soma +11 de dano")
	check(absf(game.max_hp - (max_hp_before_spear + 60.0)) < 0.01, "lanca soma +60 de vida maxima")
	check(game.sapphire_spear_node.visible, "lanca fica visivel nas costas")
	check(not game.craft_item("lanca_safira"), "bancada nao fabrica lanca duas vezes")
	check(game._objective_text().contains("Campos de Lavanda"), "objetivo anuncia Campos de Lavanda apos Eden")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.lavender_stage == 1, "quadro aceita Campos de Lavanda apos Eden")
	var moths := 0
	var lavender_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "lavender_moth":
			moths += 1
			check(float(e["hp"]) == 1840.0, "mariposa nasce com 1840 de vida")
		if e["kind"] == "lavender_boss":
			lavender_boss = e
	check(moths == 3, "missao nasce com 3 mariposas")
	check(not lavender_boss.is_empty() and float(lavender_boss["hp"]) == 12600.0, "mariposa ancestral nasce com 12600 de vida")
	check(game._objective_text().contains("Campos de Lavanda"), "objetivo aponta Campos de Lavanda")
	check(game._objective_pos() == game._wpos(Vector3(-48, 0, 98)), "marcador fica nos Campos de Lavanda")
	game.open_lavender_chest()
	check(not game.lavender_chest_open, "bau selado com mariposa ancestral viva")
	var poi_cq_coins_before_moth: int = game.coins
	for e in game.enemies:
		if e["kind"] == "lavender_moth":
			game.kill_enemy(e)
			break
	check(game.moth_kills == 1 and game.coins == poi_cq_coins_before_moth + 440, "mariposa conta e paga 440")
	game.hp = 1000.0
	game.player.position = (lavender_boss["node"] as Node3D).position
	game.start_boss_windup(lavender_boss)
	check((lavender_boss["indicator"] as MeshInstance3D).visible, "nuvem de polen mostra circulo telegrafado")
	game.resolve_boss_slam(lavender_boss)
	check(absf(game.hp - (1000.0 - 120.4875 * (1.0 - game.level_defense_pct()))) < 0.01, "nuvem de polen acerta no circulo (-210 reduzido)")
	game.hp = 1000.0
	game.player.position = (lavender_boss["node"] as Node3D).position
	game.start_boss_windup(lavender_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(lavender_boss)
	check(game.hp == 1000.0, "sair do circulo evita a nuvem de polen")
	check(not (lavender_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto")
	game.kill_enemy(lavender_boss)
	check(game.lavender_boss_killed and game.lavender_wings == 3, "mariposa ancestral deixa 3 asas")
	var poi_cq_coins_before_lavender_chest: int = game.coins
	var big_before_lavender: int = game.big_potions
	game.open_lavender_chest()
	check(game.has_lavender_heart and game.coins == poi_cq_coins_before_lavender_chest + 2900, "bau entrega Coracao e 2900")
	check(game.big_potions == big_before_lavender + 2 and game.lavender_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.lavender_heart_node.visible, "coracao some do bau")
	var poi_cq_coins_before_lavender_done: int = game.coins
	var big_before_lavender_done: int = game.big_potions
	var elixirs_before_lavender: int = game.elixirs
	game.complete_lavender_mission()
	check(game.guild_rank == "Elísio", "entrega sobe patente para Elisio")
	check(game.coins == poi_cq_coins_before_lavender_done + 7600 and game.big_potions == big_before_lavender_done + 2 and game.elixirs == elixirs_before_lavender + 2, "missao paga 7600, 2 pocoes e 2 elixires")
	var inv_lavender := "\n".join(game.inventory_items())
	check(inv_lavender.contains("Coração de Lavanda"), "inventario lista coracao")
	check(inv_lavender.contains("Asas de lavanda"), "inventario lista asas")
	check(inv_lavender.contains("Lança de Safira equipada"), "inventario lista lanca")
	check(game.save_game(), "salvar campos de lavanda funciona")
	game.lavender_stage = 0
	game.guild_rank = "Éden"
	game.has_lavender_heart = false
	game.lavender_wings = 0
	game.sapphire_spear_crafted = false
	game.sapphire_spear_node.visible = false
	check(game.load_game(), "carregar campos de lavanda funciona")
	check(game.lavender_stage == 3 and game.guild_rank == "Elísio" and game.has_lavender_heart, "save/load preserva Elisio e coracao")
	check(game.lavender_wings == 3, "save/load preserva asas")
	check(game.sapphire_spear_crafted and game.sapphire_spear_node.visible, "save/load preserva lanca visivel")
	game.lavender_stage = 1
	game.moth_kills = 1
	game.lavender_boss_killed = false
	game.lavender_chest_open = false
	game.has_lavender_heart = false
	game.player.position = game._wpos(Vector3(-48, 0.1, 98))
	check(game.save_game(), "salvar meio da missao de lavanda funciona")
	check(game.load_game(), "carregar meio da missao de lavanda funciona")
	var moths_left := 0
	var lavender_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "lavender_moth":
			moths_left += 1
		if e["kind"] == "lavender_boss":
			lavender_bosses_left += 1
	check(moths_left == 2 and lavender_bosses_left == 1, "load recria guardioes restantes dos Campos de Lavanda")
	check(game.player.position.x < -220.0 and game.player.position.z > 495.0, "load preserva posicao no sudoeste")
	game.lavender_stage = 3
	game.guild_rank = "Elísio"
	game.has_lavender_heart = true
	game.lavender_boss_killed = true
	game.lavender_chest_open = true

	# --- veu de lavanda + bosque de bambu (missao apos Elisio) ---
	check(game._map_point(game._wpos(Vector3(16, 0, 72)), Rect2(0, 0, 700, 470)).x > 370.0 and game._map_point(game._wpos(Vector3(16, 0, 72)), Rect2(0, 0, 700, 470)).x < 430.0, "mapa posiciona Bosque de Bambu no centro-sul")
	check(game._map_point(game._wpos(Vector3(16, 0, 72)), Rect2(0, 0, 700, 470)).y > 340.0, "mapa posiciona Bosque de Bambu ao sul")
	game.lavender_wings = 1
	game.crystal_shards = 1
	game.coins = 5000
	check(not game.craft_item("veu_lavanda"), "bancada recusa veu sem 2 asas de lavanda")
	game.lavender_wings = 3
	check(game._objective_text().contains("Véu de Asas de Lavanda"), "objetivo aponta bancada para o veu apos Elisio")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do veu fica na bancada")
	var damage_before_veil: float = game.weapon_damage
	var max_mp_before_veil: float = game.max_mp
	check(game.craft_item("veu_lavanda"), "bancada fabrica veu de asas de lavanda")
	check(game.lavender_wings == 1 and game.crystal_shards == 0 and game.coins == 3500, "veu consome 2 asas, 1 fragmento e 1500 moedas")
	check(absf(game.weapon_damage - (damage_before_veil + 12.0)) < 0.01, "veu soma +12 de dano")
	check(absf(game.max_mp - (max_mp_before_veil + 60.0)) < 0.01, "veu soma +60 de mana maxima")
	check(game.lavender_veil_node.visible, "veu fica visivel nas costas")
	check(not game.craft_item("veu_lavanda"), "bancada nao fabrica veu duas vezes")
	check(game._objective_text().contains("Bosque de Bambu"), "objetivo anuncia Bosque de Bambu apos Elisio")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.bamboo_stage == 1, "quadro aceita Bosque de Bambu apos Elisio")
	var pandas := 0
	var bamboo_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "bamboo_panda":
			pandas += 1
			check(float(e["hp"]) == 1960.0, "panda nasce com 1960 de vida")
		if e["kind"] == "bamboo_boss":
			bamboo_boss = e
	check(pandas == 3, "missao nasce com 3 pandas")
	check(not bamboo_boss.is_empty() and float(bamboo_boss["hp"]) == 13600.0, "panda ancestral nasce com 13600 de vida")
	check(game._objective_text().contains("Bosque de Bambu"), "objetivo aponta Bosque de Bambu")
	check(game._objective_pos() == game._wpos(Vector3(16, 0, 72)), "marcador fica no Bosque de Bambu")
	game.open_bamboo_chest()
	check(not game.bamboo_chest_open, "bau selado com panda ancestral vivo")
	var poi_cq_coins_before_panda: int = game.coins
	for e in game.enemies:
		if e["kind"] == "bamboo_panda":
			game.kill_enemy(e)
			break
	check(game.panda_kills == 1 and game.coins == poi_cq_coins_before_panda + 460, "panda conta e paga 460")
	game.hp = 1000.0
	game.player.position = (bamboo_boss["node"] as Node3D).position
	game.start_boss_windup(bamboo_boss)
	check((bamboo_boss["indicator"] as MeshInstance3D).visible, "queda de bambu mostra circulo telegrafado")
	game.resolve_boss_slam(bamboo_boss)
	check(absf(game.hp - (1000.0 - 126.225 * (1.0 - game.level_defense_pct()))) < 0.01, "queda de bambu acerta no circulo (-220 reduzido)")
	game.hp = 1000.0
	game.player.position = (bamboo_boss["node"] as Node3D).position
	game.start_boss_windup(bamboo_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(bamboo_boss)
	check(game.hp == 1000.0, "sair do circulo evita a queda de bambu")
	check(not (bamboo_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto")
	game.kill_enemy(bamboo_boss)
	check(game.bamboo_boss_killed and game.bamboo_shoots == 3, "panda ancestral deixa 3 brotos")
	var poi_cq_coins_before_bamboo_chest: int = game.coins
	var big_before_bamboo: int = game.big_potions
	game.open_bamboo_chest()
	check(game.has_bamboo_heart and game.coins == poi_cq_coins_before_bamboo_chest + 3100, "bau entrega Coracao e 3100")
	check(game.big_potions == big_before_bamboo + 2 and game.bamboo_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.bamboo_heart_node.visible, "coracao some do bau")
	var poi_cq_coins_before_bamboo_done: int = game.coins
	var big_before_bamboo_done: int = game.big_potions
	var elixirs_before_bamboo: int = game.elixirs
	game.complete_bamboo_mission()
	check(game.guild_rank == "Olimpo", "entrega sobe patente para Olimpo")
	check(game.coins == poi_cq_coins_before_bamboo_done + 8000 and game.big_potions == big_before_bamboo_done + 2 and game.elixirs == elixirs_before_bamboo + 2, "missao paga 8000, 2 pocoes e 2 elixires")
	var inv_bamboo := "\n".join(game.inventory_items())
	check(inv_bamboo.contains("Coração de Bambu"), "inventario lista coracao")
	check(inv_bamboo.contains("Brotos de bambu"), "inventario lista brotos")
	check(inv_bamboo.contains("Véu de Asas de Lavanda equipado"), "inventario lista veu")
	check(game.save_game(), "salvar bosque de bambu funciona")
	game.bamboo_stage = 0
	game.guild_rank = "Elísio"
	game.has_bamboo_heart = false
	game.bamboo_shoots = 0
	game.lavender_veil_crafted = false
	game.lavender_veil_node.visible = false
	check(game.load_game(), "carregar bosque de bambu funciona")
	check(game.bamboo_stage == 3 and game.guild_rank == "Olimpo" and game.has_bamboo_heart, "save/load preserva Olimpo e coracao")
	check(game.bamboo_shoots == 3, "save/load preserva brotos")
	check(game.lavender_veil_crafted and game.lavender_veil_node.visible, "save/load preserva veu visivel")
	game.bamboo_stage = 1
	game.panda_kills = 1
	game.bamboo_boss_killed = false
	game.bamboo_chest_open = false
	game.has_bamboo_heart = false
	game.player.position = game._wpos(Vector3(16, 0.1, 72))
	check(game.save_game(), "salvar meio da missao de bambu funciona")
	check(game.load_game(), "carregar meio da missao de bambu funciona")
	var pandas_left := 0
	var bamboo_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "bamboo_panda":
			pandas_left += 1
		if e["kind"] == "bamboo_boss":
			bamboo_bosses_left += 1
	check(pandas_left == 2 and bamboo_bosses_left == 1, "load recria guardioes restantes do Bosque de Bambu")
	check(game.player.position.x > 55.0 and game.player.position.z > 357.5, "load preserva posicao no centro-sul")
	game.bamboo_stage = 3
	game.guild_rank = "Olimpo"
	game.has_bamboo_heart = true
	game.bamboo_boss_killed = true
	game.bamboo_chest_open = true


	# --- armadura de bambu + vale das cerejeiras (missao apos Olimpo) ---
	check(game._map_point(game._wpos(Vector3(-30, 0, -40)), Rect2(0, 0, 700, 470)).x > 220.0 and game._map_point(game._wpos(Vector3(-30, 0, -40)), Rect2(0, 0, 700, 470)).x < 300.0, "mapa posiciona Vale das Cerejeiras no centro-norte")
	check(game._map_point(game._wpos(Vector3(-30, 0, -40)), Rect2(0, 0, 700, 470)).y > 150.0 and game._map_point(game._wpos(Vector3(-30, 0, -40)), Rect2(0, 0, 700, 470)).y < 240.0, "mapa posiciona Vale das Cerejeiras entre Ruinas e goblins")
	game.bamboo_shoots = 1
	game.crystal_shards = 1
	game.coins = 5000
	check(not game.craft_item("armadura_bambu"), "bancada recusa armadura sem 2 brotos de bambu")
	game.bamboo_shoots = 3
	check(game._objective_text().contains("Armadura de Bambu"), "objetivo aponta bancada para a armadura apos Olimpo")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador da armadura fica na bancada")
	var damage_before_armor: float = game.weapon_damage
	var max_hp_before_armor: float = game.max_hp
	check(game.craft_item("armadura_bambu"), "bancada fabrica armadura de bambu")
	check(game.bamboo_shoots == 1 and game.crystal_shards == 0 and game.coins == 3400, "armadura consome 2 brotos, 1 fragmento e 1600 moedas")
	check(absf(game.weapon_damage - (damage_before_armor + 13.0)) < 0.01, "armadura soma +13 de dano")
	check(absf(game.max_hp - (max_hp_before_armor + 70.0)) < 0.01, "armadura soma +70 de vida maxima")
	check(game.bamboo_armor_node.visible, "armadura fica visivel no tronco")
	check(not game.craft_item("armadura_bambu"), "bancada nao fabrica armadura duas vezes")
	check(game._objective_text().contains("Vale das Cerejeiras"), "objetivo anuncia Vale das Cerejeiras apos Olimpo")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.cherry_stage == 1, "quadro aceita Vale das Cerejeiras apos Olimpo")
	var cranes := 0
	var cherry_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "cherry_crane":
			cranes += 1
			check(float(e["hp"]) == 2080.0, "garca nasce com 2080 de vida")
		if e["kind"] == "cherry_boss":
			cherry_boss = e
	check(cranes == 3, "missao nasce com 3 garcas")
	check(not cherry_boss.is_empty() and float(cherry_boss["hp"]) == 14400.0, "garca ancestral nasce com 14400 de vida")
	check(game._objective_text().contains("Vale das Cerejeiras"), "objetivo aponta Vale das Cerejeiras")
	check(game._objective_pos() == game._wpos(Vector3(-30, 0, -40)), "marcador fica no Vale das Cerejeiras")
	game.open_cherry_chest()
	check(not game.cherry_chest_open, "bau selado com garca ancestral viva")
	var poi_cq_coins_before_crane: int = game.coins
	for e in game.enemies:
		if e["kind"] == "cherry_crane":
			game.kill_enemy(e)
			break
	check(game.crane_kills == 1 and game.coins == poi_cq_coins_before_crane + 480, "garca conta e paga 480")
	game.hp = 1000.0
	game.player.position = (cherry_boss["node"] as Node3D).position
	game.start_boss_windup(cherry_boss)
	check((cherry_boss["indicator"] as MeshInstance3D).visible, "tempestade de petalas mostra circulo telegrafado")
	game.resolve_boss_slam(cherry_boss)
	check(absf(game.hp - (1000.0 - 131.9625 * (1.0 - game.level_defense_pct()))) < 0.01, "tempestade acerta no circulo (-230 reduzido)")
	game.hp = 1000.0
	game.player.position = (cherry_boss["node"] as Node3D).position
	game.start_boss_windup(cherry_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(cherry_boss)
	check(game.hp == 1000.0, "sair do circulo evita a tempestade de petalas")
	check(not (cherry_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto")
	game.kill_enemy(cherry_boss)
	check(game.cherry_boss_killed and game.cherry_petals == 3, "garca ancestral deixa 3 petalas eternas")
	var poi_cq_coins_before_cherry_chest: int = game.coins
	var big_before_cherry: int = game.big_potions
	game.open_cherry_chest()
	check(game.has_cherry_heart and game.coins == poi_cq_coins_before_cherry_chest + 3300, "bau entrega Coracao e 3300")
	check(game.big_potions == big_before_cherry + 2 and game.cherry_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.cherry_heart_node.visible, "coracao some do bau")
	var poi_cq_coins_before_cherry_done: int = game.coins
	var big_before_cherry_done: int = game.big_potions
	var elixirs_before_cherry: int = game.elixirs
	game.complete_cherry_mission()
	check(game.guild_rank == "Apoteose", "entrega sobe patente para Apoteose")
	check(game.coins == poi_cq_coins_before_cherry_done + 8400 and game.big_potions == big_before_cherry_done + 2 and game.elixirs == elixirs_before_cherry + 2, "missao paga 8400, 2 pocoes e 2 elixires")
	var inv_cherry := "\n".join(game.inventory_items())
	check(inv_cherry.contains("Coração das Cerejeiras"), "inventario lista coracao")
	check(inv_cherry.contains("Pétalas eternas"), "inventario lista petalas")
	check(inv_cherry.contains("Armadura de Bambu equipada"), "inventario lista armadura")
	check(game.save_game(), "salvar vale das cerejeiras funciona")
	game.cherry_stage = 0
	game.guild_rank = "Olimpo"
	game.has_cherry_heart = false
	game.cherry_petals = 0
	game.bamboo_armor_crafted = false
	game.bamboo_armor_node.visible = false
	check(game.load_game(), "carregar vale das cerejeiras funciona")
	check(game.cherry_stage == 3 and game.guild_rank == "Apoteose" and game.has_cherry_heart, "save/load preserva Apoteose e coracao")
	check(game.cherry_petals == 3, "save/load preserva petalas")
	check(game.bamboo_armor_crafted and game.bamboo_armor_node.visible, "save/load preserva armadura visivel")
	game.cherry_stage = 1
	game.crane_kills = 1
	game.cherry_boss_killed = false
	game.cherry_chest_open = false
	game.has_cherry_heart = false
	game.player.position = game._wpos(Vector3(-30, 0.1, -40))
	check(game.save_game(), "salvar meio da missao de cerejeiras funciona")
	check(game.load_game(), "carregar meio da missao de cerejeiras funciona")
	var cranes_left := 0
	var cherry_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "cherry_crane":
			cranes_left += 1
		if e["kind"] == "cherry_boss":
			cherry_bosses_left += 1
	check(cranes_left == 2 and cherry_bosses_left == 1, "load recria guardioes restantes do Vale das Cerejeiras")
	check(game.player.position.x < -110.0 and game.player.position.z < -165.0, "load preserva posicao no centro-norte")
	game.cherry_stage = 3
	game.guild_rank = "Apoteose"
	game.has_cherry_heart = true
	game.cherry_boss_killed = true
	game.cherry_chest_open = true


	# --- manto de petalas + vale das orquideas (missao apos Apoteose) ---
	check(game._map_point(game._wpos(Vector3(-58, 0, -8)), Rect2(0, 0, 700, 470)).x > 130.0 and game._map_point(game._wpos(Vector3(-58, 0, -8)), Rect2(0, 0, 700, 470)).x < 210.0, "mapa posiciona Vale das Orquideas no centro-oeste")
	check(game._map_point(game._wpos(Vector3(-58, 0, -8)), Rect2(0, 0, 700, 470)).y > 220.0 and game._map_point(game._wpos(Vector3(-58, 0, -8)), Rect2(0, 0, 700, 470)).y < 300.0, "mapa posiciona Vale das Orquideas entre Deserto e Masmorra")
	game.cherry_petals = 1
	game.crystal_shards = 1
	game.coins = 6000
	check(not game.craft_item("manto_petalas"), "bancada recusa manto sem 2 petalas eternas")
	game.cherry_petals = 3
	check(game._objective_text().contains("Manto de Pétalas Eternas"), "objetivo aponta bancada para o manto apos Apoteose")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do manto fica na bancada")
	var damage_before_mantle: float = game.weapon_damage
	var max_mp_before_mantle: float = game.max_mp
	check(game.craft_item("manto_petalas"), "bancada fabrica manto de petalas eternas")
	check(game.cherry_petals == 1 and game.crystal_shards == 0 and game.coins == 4200, "manto consome 2 petalas, 1 fragmento e 1800 moedas")
	check(absf(game.weapon_damage - (damage_before_mantle + 14.0)) < 0.01, "manto soma +14 de dano")
	check(absf(game.max_mp - (max_mp_before_mantle + 70.0)) < 0.01, "manto soma +70 de mana maxima")
	check(game.petal_mantle_node.visible, "manto fica visivel nas costas")
	check(not game.craft_item("manto_petalas"), "bancada nao fabrica manto duas vezes")
	check(game._objective_text().contains("Vale das Orquídeas"), "objetivo anuncia Vale das Orquideas apos Apoteose")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.orchid_stage == 1, "quadro aceita Vale das Orquideas apos Apoteose")
	var dragonflies := 0
	var orchid_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "orchid_dragonfly":
			dragonflies += 1
			check(float(e["hp"]) == 2200.0, "libelula nasce com 2200 de vida")
		if e["kind"] == "orchid_boss":
			orchid_boss = e
	check(dragonflies == 3, "missao nasce com 3 libelulas")
	check(not orchid_boss.is_empty() and float(orchid_boss["hp"]) == 15500.0, "libelula ancestral nasce com 15500 de vida")
	check(game._objective_text().contains("Vale das Orquídeas"), "objetivo aponta Vale das Orquideas")
	check(game._objective_pos() == game._wpos(Vector3(-58, 0, -8)), "marcador fica no Vale das Orquideas")
	game.open_orchid_chest()
	check(not game.orchid_chest_open, "bau selado com libelula ancestral viva")
	var poi_cq_coins_before_dragonfly: int = game.coins
	for e in game.enemies:
		if e["kind"] == "orchid_dragonfly":
			game.kill_enemy(e)
			break
	check(game.dragonfly_kills == 1 and game.coins == poi_cq_coins_before_dragonfly + 500, "libelula conta e paga 500")
	game.hp = 1000.0
	game.player.position = (orchid_boss["node"] as Node3D).position
	game.start_boss_windup(orchid_boss)
	check((orchid_boss["indicator"] as MeshInstance3D).visible, "vendaval de orquideas mostra circulo telegrafado")
	game.resolve_boss_slam(orchid_boss)
	check(absf(game.hp - (1000.0 - 137.7 * (1.0 - game.level_defense_pct()))) < 0.01, "vendaval acerta no circulo (-240 reduzido)")
	game.hp = 1000.0
	game.player.position = (orchid_boss["node"] as Node3D).position
	game.start_boss_windup(orchid_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(orchid_boss)
	check(game.hp == 1000.0, "sair do circulo evita o vendaval de orquideas")
	check(not (orchid_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto")
	game.kill_enemy(orchid_boss)
	check(game.orchid_boss_killed and game.orchid_wings == 3, "libelula ancestral deixa 3 asas de orquidea")
	var poi_cq_coins_before_orchid_chest: int = game.coins
	var big_before_orchid: int = game.big_potions
	game.open_orchid_chest()
	check(game.has_orchid_heart and game.coins == poi_cq_coins_before_orchid_chest + 3500, "bau entrega Coracao e 3500")
	check(game.big_potions == big_before_orchid + 2 and game.orchid_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.orchid_heart_node.visible, "coracao some do bau")
	var poi_cq_coins_before_orchid_done: int = game.coins
	var big_before_orchid_done: int = game.big_potions
	var elixirs_before_orchid: int = game.elixirs
	game.complete_orchid_mission()
	check(game.guild_rank == "Eternidade", "entrega sobe patente para Eternidade")
	check(game.coins == poi_cq_coins_before_orchid_done + 8800 and game.big_potions == big_before_orchid_done + 2 and game.elixirs == elixirs_before_orchid + 2, "missao paga 8800, 2 pocoes e 2 elixires")
	var inv_orchid := "\n".join(game.inventory_items())
	check(inv_orchid.contains("Coração das Orquídeas"), "inventario lista coracao")
	check(inv_orchid.contains("Asas de orquídea"), "inventario lista asas")
	check(inv_orchid.contains("Manto de Pétalas Eternas equipado"), "inventario lista manto")
	check(game.save_game(), "salvar vale das orquideas funciona")
	game.orchid_stage = 0
	game.guild_rank = "Apoteose"
	game.has_orchid_heart = false
	game.orchid_wings = 0
	game.petal_mantle_crafted = false
	game.petal_mantle_node.visible = false
	check(game.load_game(), "carregar vale das orquideas funciona")
	check(game.orchid_stage == 3 and game.guild_rank == "Eternidade" and game.has_orchid_heart, "save/load preserva Eternidade e coracao")
	check(game.orchid_wings == 3, "save/load preserva asas")
	check(game.petal_mantle_crafted and game.petal_mantle_node.visible, "save/load preserva manto visivel")
	game.orchid_stage = 1
	game.dragonfly_kills = 1
	game.orchid_boss_killed = false
	game.orchid_chest_open = false
	game.has_orchid_heart = false
	game.player.position = game._wpos(Vector3(-58, 0.1, -8))
	check(game.save_game(), "salvar meio da missao de orquideas funciona")
	check(game.load_game(), "carregar meio da missao de orquideas funciona")
	var dragonflies_left := 0
	var orchid_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "orchid_dragonfly":
			dragonflies_left += 1
		if e["kind"] == "orchid_boss":
			orchid_bosses_left += 1
	check(dragonflies_left == 2 and orchid_bosses_left == 1, "load recria guardioes restantes do Vale das Orquideas")
	check(game.player.position.x < -275.0 and game.player.position.z > -82.5, "load preserva posicao no centro-oeste")
	game.orchid_stage = 3
	game.guild_rank = "Eternidade"
	game.has_orchid_heart = true
	game.orchid_boss_killed = true
	game.orchid_chest_open = true

	# --- asas da libelula + colinas dos girassois (missao apos Eternidade) ---
	check(game._map_point(game._wpos(Vector3(-58, 0, 58)), Rect2(0, 0, 700, 470)).x > 140.0 and game._map_point(game._wpos(Vector3(-58, 0, 58)), Rect2(0, 0, 700, 470)).x < 200.0, "mapa posiciona Colinas dos Girassois a sudoeste")
	check(game._map_point(game._wpos(Vector3(-58, 0, 58)), Rect2(0, 0, 700, 470)).y > 320.0 and game._map_point(game._wpos(Vector3(-58, 0, 58)), Rect2(0, 0, 700, 470)).y < 390.0, "mapa posiciona Colinas dos Girassois entre Masmorra e Planalto")
	game.orchid_wings = 1
	game.crystal_shards = 1
	game.coins = 6000
	check(not game.craft_item("asas_orquidea"), "bancada recusa asas sem 2 asas de orquidea")
	game.orchid_wings = 3
	check(game._objective_text().contains("Asas da Libélula Ancestral"), "objetivo aponta bancada para as asas apos Eternidade")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador das asas fica na bancada")
	var damage_before_wings: float = game.weapon_damage
	var max_mp_before_wings: float = game.max_mp
	check(game.craft_item("asas_orquidea"), "bancada fabrica asas da libelula ancestral")
	check(game.orchid_wings == 1 and game.crystal_shards == 0 and game.coins == 4000, "asas consomem 2 asas de orquidea, 1 fragmento e 2000 moedas")
	check(absf(game.weapon_damage - (damage_before_wings + 15.0)) < 0.01, "asas somam +15 de dano")
	check(absf(game.max_mp - (max_mp_before_wings + 80.0)) < 0.01, "asas somam +80 de mana maxima")
	check(game.orchid_wings_node.visible, "asas ficam visiveis nas costas")
	check(not game.craft_item("asas_orquidea"), "bancada nao fabrica asas duas vezes")
	check(game._objective_text().contains("Colinas dos Girassóis"), "objetivo anuncia Colinas dos Girassois apos Eternidade")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.sunflower_stage == 1, "quadro aceita Colinas dos Girassois apos Eternidade")
	var bees := 0
	var sunflower_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "sunflower_bee":
			bees += 1
			check(float(e["hp"]) == 2350.0, "abelha nasce com 2350 de vida")
		if e["kind"] == "sunflower_boss":
			sunflower_boss = e
	check(bees == 3, "missao nasce com 3 abelhas douradas")
	check(not sunflower_boss.is_empty() and float(sunflower_boss["hp"]) == 16400.0, "abelha rainha ancestral nasce com 16400 de vida")
	check(game._objective_text().contains("Colinas dos Girassóis"), "objetivo aponta Colinas dos Girassois")
	check(game._objective_pos() == game._wpos(Vector3(-58, 0, 58)), "marcador fica nas Colinas dos Girassois")
	game.open_sunflower_chest()
	check(not game.sunflower_chest_open, "bau selado com abelha rainha viva")
	var poi_cq_coins_before_bee: int = game.coins
	for e in game.enemies:
		if e["kind"] == "sunflower_bee":
			game.kill_enemy(e)
			break
	check(game.bee_kills == 1 and game.coins == poi_cq_coins_before_bee + 520, "abelha conta e paga 520")
	game.hp = 1000.0
	game.player.position = (sunflower_boss["node"] as Node3D).position
	game.start_boss_windup(sunflower_boss)
	check((sunflower_boss["indicator"] as MeshInstance3D).visible, "enxame dourado mostra circulo telegrafado")
	game.resolve_boss_slam(sunflower_boss)
	check(absf(game.hp - (1000.0 - 143.44 * (1.0 - game.level_defense_pct()))) < 0.01, "enxame acerta no circulo (-250 reduzido)")
	game.hp = 1000.0
	game.player.position = (sunflower_boss["node"] as Node3D).position
	game.start_boss_windup(sunflower_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(sunflower_boss)
	check(game.hp == 1000.0, "sair do circulo evita o enxame dourado")
	check(not (sunflower_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto do enxame")
	game.kill_enemy(sunflower_boss)
	check(game.sunflower_boss_killed and game.golden_honeycombs == 3, "abelha rainha deixa 3 favos dourados")
	var poi_cq_coins_before_sunflower_chest: int = game.coins
	var big_before_sunflower: int = game.big_potions
	game.open_sunflower_chest()
	check(game.has_sunflower_heart and game.coins == poi_cq_coins_before_sunflower_chest + 3700, "bau entrega Coracao dos Girassois e 3700")
	check(game.big_potions == big_before_sunflower + 2 and game.sunflower_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.sunflower_heart_node.visible, "coracao dos girassois some do bau")
	var poi_cq_coins_before_sunflower_done: int = game.coins
	var big_before_sunflower_done: int = game.big_potions
	var elixirs_before_sunflower: int = game.elixirs
	game.complete_sunflower_mission()
	check(game.guild_rank == "Ômega", "entrega sobe patente para Omega")
	check(game.coins == poi_cq_coins_before_sunflower_done + 9200 and game.big_potions == big_before_sunflower_done + 2 and game.elixirs == elixirs_before_sunflower + 2, "missao paga 9200, 2 pocoes e 2 elixires")
	var inv_sunflower := "\n".join(game.inventory_items())
	check(inv_sunflower.contains("Coração dos Girassóis"), "inventario lista coracao dos girassois")
	check(inv_sunflower.contains("Favos dourados"), "inventario lista favos dourados")
	check(inv_sunflower.contains("Asas da Libélula Ancestral equipadas"), "inventario lista asas equipadas")
	check(game.save_game(), "salvar colinas dos girassois funciona")
	game.sunflower_stage = 0
	game.guild_rank = "Eternidade"
	game.has_sunflower_heart = false
	game.golden_honeycombs = 0
	game.orchid_wings_crafted = false
	game.orchid_wings_node.visible = false
	check(game.load_game(), "carregar colinas dos girassois funciona")
	check(game.sunflower_stage == 3 and game.guild_rank == "Ômega" and game.has_sunflower_heart, "save/load preserva Omega e coracao")
	check(game.golden_honeycombs == 3, "save/load preserva favos dourados")
	check(game.orchid_wings_crafted and game.orchid_wings_node.visible, "save/load preserva asas visiveis")
	game.sunflower_stage = 1
	game.bee_kills = 1
	game.sunflower_boss_killed = false
	game.sunflower_chest_open = false
	game.has_sunflower_heart = false
	game.player.position = game._wpos(Vector3(-58, 0.1, 58))
	check(game.save_game(), "salvar meio da missao dos girassois funciona")
	check(game.load_game(), "carregar meio da missao dos girassois funciona")
	var bees_left := 0
	var sunflower_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "sunflower_bee":
			bees_left += 1
		if e["kind"] == "sunflower_boss":
			sunflower_bosses_left += 1
	check(bees_left == 2 and sunflower_bosses_left == 1, "load recria guardioes restantes das Colinas dos Girassois")
	check(game.player.position.x < -275.0 and game.player.position.z > 275.0, "load preserva posicao a sudoeste")
	game.sunflower_stage = 3
	game.guild_rank = "Ômega"
	game.has_sunflower_heart = true
	game.sunflower_boss_killed = true
	game.sunflower_chest_open = true



	# --- armadura de favos + pedreira de ametista (missao apos Omega) ---
	check(game._map_point(game._wpos(Vector3(-58, 0, -42)), Rect2(0, 0, 700, 470)).x > 140.0 and game._map_point(game._wpos(Vector3(-58, 0, -42)), Rect2(0, 0, 700, 470)).x < 200.0, "mapa posiciona Pedreira de Ametista no centro-oeste")
	check(game._map_point(game._wpos(Vector3(-58, 0, -42)), Rect2(0, 0, 700, 470)).y > 150.0 and game._map_point(game._wpos(Vector3(-58, 0, -42)), Rect2(0, 0, 700, 470)).y < 240.0, "mapa posiciona Pedreira de Ametista entre Deserto e Cerejeiras")
	game.golden_honeycombs = 1
	game.crystal_shards = 1
	game.coins = 6000
	check(not game.craft_item("armadura_favos"), "bancada recusa armadura sem 2 favos dourados")
	game.golden_honeycombs = 3
	check(game._objective_text().contains("Armadura de Favos Dourados"), "objetivo aponta bancada para a armadura apos Omega")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador da armadura fica na bancada")
	var damage_before_honeycomb: float = game.weapon_damage
	var max_hp_before_honeycomb: float = game.max_hp
	check(game.craft_item("armadura_favos"), "bancada fabrica armadura de favos dourados")
	check(game.golden_honeycombs == 1 and game.crystal_shards == 0 and game.coins == 3900, "armadura consome 2 favos, 1 fragmento e 2100 moedas")
	check(absf(game.weapon_damage - (damage_before_honeycomb + 16.0)) < 0.01, "armadura soma +16 de dano")
	check(absf(game.max_hp - (max_hp_before_honeycomb + 80.0)) < 0.01, "armadura soma +80 de vida maxima")
	check(game.honeycomb_armor_node.visible, "armadura fica visivel no tronco")
	check(not game.craft_item("armadura_favos"), "bancada nao fabrica armadura duas vezes")
	check(game._objective_text().contains("Pedreira de Ametista"), "objetivo anuncia Pedreira de Ametista apos Omega")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.amethyst_stage == 1, "quadro aceita Pedreira de Ametista apos Omega")
	var amethyst_golems := 0
	var amethyst_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "amethyst_golem":
			amethyst_golems += 1
			check(float(e["hp"]) == 2500.0, "golem nasce com 2500 de vida")
		if e["kind"] == "amethyst_boss":
			amethyst_boss = e
	check(amethyst_golems == 3, "missao nasce com 3 golems de ametista")
	check(not amethyst_boss.is_empty() and float(amethyst_boss["hp"]) == 17500.0, "colosso ancestral nasce com 17500 de vida")
	check(game._objective_text().contains("Pedreira de Ametista"), "objetivo aponta Pedreira de Ametista")
	check(game._objective_pos() == game._wpos(Vector3(-58, 0, -42)), "marcador fica na Pedreira de Ametista")
	game.open_amethyst_chest()
	check(not game.amethyst_chest_open, "bau selado com colosso vivo")
	var poi_cq_coins_before_golem: int = game.coins
	for e in game.enemies:
		if e["kind"] == "amethyst_golem":
			game.kill_enemy(e)
			break
	check(game.golem_kills == 1 and game.coins == poi_cq_coins_before_golem + 540, "golem conta e paga 540")
	game.hp = 1000.0
	game.player.position = (amethyst_boss["node"] as Node3D).position
	game.start_boss_windup(amethyst_boss)
	check((amethyst_boss["indicator"] as MeshInstance3D).visible, "avalanche mostra circulo telegrafado")
	game.resolve_boss_slam(amethyst_boss)
	check(absf(game.hp - (1000.0 - 149.175 * (1.0 - game.level_defense_pct()))) < 0.01, "avalanche acerta no circulo (-260 reduzido)")
	game.hp = 1000.0
	game.player.position = (amethyst_boss["node"] as Node3D).position
	game.start_boss_windup(amethyst_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(amethyst_boss)
	check(game.hp == 1000.0, "sair do circulo evita a avalanche de ametista")
	check(not (amethyst_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto da avalanche")
	game.kill_enemy(amethyst_boss)
	check(game.amethyst_boss_killed and game.amethyst_cores == 3, "colosso deixa 3 nucleos de ametista")
	var poi_cq_coins_before_amethyst_chest: int = game.coins
	var big_before_amethyst: int = game.big_potions
	game.open_amethyst_chest()
	check(game.has_amethyst_heart and game.coins == poi_cq_coins_before_amethyst_chest + 3900, "bau entrega Coracao de Ametista e 3900")
	check(game.big_potions == big_before_amethyst + 2 and game.amethyst_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.amethyst_heart_node.visible, "coracao de ametista some do bau")
	var poi_cq_coins_before_amethyst_done: int = game.coins
	var big_before_amethyst_done: int = game.big_potions
	var elixirs_before_amethyst: int = game.elixirs
	game.complete_amethyst_mission()
	check(game.guild_rank == "Alfa", "entrega sobe patente para Alfa")
	check(game.coins == poi_cq_coins_before_amethyst_done + 9600 and game.big_potions == big_before_amethyst_done + 2 and game.elixirs == elixirs_before_amethyst + 2, "missao paga 9600, 2 pocoes e 2 elixires")
	var inv_amethyst := "\n".join(game.inventory_items())
	check(inv_amethyst.contains("Coração de Ametista"), "inventario lista coracao de ametista")
	check(inv_amethyst.contains("Núcleos de ametista"), "inventario lista nucleos de ametista")
	check(inv_amethyst.contains("Armadura de Favos Dourados equipada"), "inventario lista armadura equipada")
	check(game.save_game(), "salvar pedreira de ametista funciona")
	game.amethyst_stage = 0
	game.guild_rank = "Ômega"
	game.has_amethyst_heart = false
	game.amethyst_cores = 0
	game.honeycomb_armor_crafted = false
	game.honeycomb_armor_node.visible = false
	check(game.load_game(), "carregar pedreira de ametista funciona")
	check(game.amethyst_stage == 3 and game.guild_rank == "Alfa" and game.has_amethyst_heart, "save/load preserva Alfa e coracao")
	check(game.amethyst_cores == 3, "save/load preserva nucleos de ametista")
	check(game.honeycomb_armor_crafted and game.honeycomb_armor_node.visible, "save/load preserva armadura visivel")
	game.amethyst_stage = 1
	game.golem_kills = 1
	game.amethyst_boss_killed = false
	game.amethyst_chest_open = false
	game.has_amethyst_heart = false
	game.player.position = game._wpos(Vector3(-58, 0.1, -42))
	check(game.save_game(), "salvar meio da missao da ametista funciona")
	check(game.load_game(), "carregar meio da missao da ametista funciona")
	var amethyst_golems_left := 0
	var amethyst_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "amethyst_golem":
			amethyst_golems_left += 1
		if e["kind"] == "amethyst_boss":
			amethyst_bosses_left += 1
	check(amethyst_golems_left == 2 and amethyst_bosses_left == 1, "load recria guardioes restantes da Pedreira de Ametista")
	check(game.player.position.x < -275.0 and game.player.position.z < -192.5, "load preserva posicao no centro-oeste")
	game.amethyst_stage = 3
	game.guild_rank = "Alfa"
	game.has_amethyst_heart = true
	game.amethyst_boss_killed = true
	game.amethyst_chest_open = true


	# --- coroa de ametista + mirante do arco-iris (missao apos Alfa, fecha nivel 100) ---
	check(game._map_point(game._wpos(Vector3(0, 0, -121)), Rect2(0, 0, 700, 470)).x > 320.0 and game._map_point(game._wpos(Vector3(0, 0, -121)), Rect2(0, 0, 700, 470)).x < 380.0, "mapa posiciona Mirante do Arco-Iris no norte central")
	check(game._map_point(game._wpos(Vector3(0, 0, -121)), Rect2(0, 0, 700, 470)).y > 20.0 and game._map_point(game._wpos(Vector3(0, 0, -121)), Rect2(0, 0, 700, 470)).y < 115.0, "mapa posiciona Mirante entre Aurora e Prisma")
	game.amethyst_cores = 1
	game.crystal_shards = 1
	game.coins = 6000
	check(not game.craft_item("coroa_ametista"), "bancada recusa coroa sem 2 nucleos de ametista")
	game.amethyst_cores = 3
	check(game._objective_text().contains("Coroa de Ametista"), "objetivo aponta bancada para a coroa apos Alfa")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador da coroa fica na bancada")
	var damage_before_crown: float = game.weapon_damage
	var max_mp_before_crown: float = game.max_mp
	check(game.craft_item("coroa_ametista"), "bancada fabrica coroa de ametista")
	check(game.amethyst_cores == 1 and game.crystal_shards == 0 and game.coins == 3800, "coroa consome 2 nucleos, 1 fragmento e 2200 moedas")
	check(absf(game.weapon_damage - (damage_before_crown + 17.0)) < 0.01, "coroa soma +17 de dano")
	check(absf(game.max_mp - (max_mp_before_crown + 80.0)) < 0.01, "coroa soma +80 de mana maxima")
	check(game.amethyst_crown_node.visible, "coroa fica visivel na cabeca")
	check(not game.craft_item("coroa_ametista"), "bancada nao fabrica coroa duas vezes")
	check(game._objective_text().contains("Mirante do Arco-Íris"), "objetivo anuncia Mirante do Arco-Iris apos Alfa")
	# estado de XP apos todo o conteudo anterior sem farm: 192431 XP = nivel 98 (1341/3930)
	game.level = 98
	game.xp = 1341
	check(192431 + 3 * 1400 + 4700 + 2000 + 5200 == 208531 and 208531 >= 198990, "XP sem farm total 208531 alcanca os 198990 do nivel 100")
	game.stage = game.STAGE_DONE
	game._use_mission_board()
	check(game.rainbow_stage == 1, "quadro aceita Mirante do Arco-Iris apos Alfa")
	var rainbow_fairies := 0
	var rainbow_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "rainbow_fairy":
			rainbow_fairies += 1
			check(float(e["hp"]) == 2650.0, "fada nasce com 2650 de vida")
		if e["kind"] == "rainbow_boss":
			rainbow_boss = e
	check(rainbow_fairies == 3, "missao nasce com 3 fadas do arco-iris")
	check(not rainbow_boss.is_empty() and float(rainbow_boss["hp"]) == 18500.0, "rainha ancestral nasce com 18500 de vida")
	check(game._objective_text().contains("Mirante do Arco-Íris"), "objetivo aponta Mirante do Arco-Iris")
	check(game._objective_pos() == game._wpos(Vector3(0, 0, -121)), "marcador fica no Mirante do Arco-Iris")
	game.open_rainbow_chest()
	check(not game.rainbow_chest_open, "bau selado com rainha viva")
	var poi_cq_coins_before_fairy: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "rainbow_fairy":
			game.kill_enemy(e)
	check(game.fairy_kills == 3 and game.coins == poi_cq_coins_before_fairy + 3 * 560, "fadas contam e pagam 560 cada")
	game.hp = 1000.0
	game.player.position = (rainbow_boss["node"] as Node3D).position
	game.start_boss_windup(rainbow_boss)
	check((rainbow_boss["indicator"] as MeshInstance3D).visible, "chuva do arco-iris mostra circulo telegrafado")
	game.resolve_boss_slam(rainbow_boss)
	check(absf(game.hp - (1000.0 - 154.9125 * (1.0 - game.level_defense_pct()))) < 0.01, "chuva acerta no circulo (-270 reduzido)")
	game.hp = 1000.0
	game.player.position = (rainbow_boss["node"] as Node3D).position
	game.start_boss_windup(rainbow_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(rainbow_boss)
	check(game.hp == 1000.0, "sair do circulo evita a chuva do arco-iris")
	check(not (rainbow_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto da chuva")
	game.kill_enemy(rainbow_boss)
	check(game.rainbow_boss_killed and game.rainbow_wings == 3, "rainha deixa 3 asas de arco-iris")
	var poi_cq_coins_before_rainbow_chest: int = game.coins
	var big_before_rainbow: int = game.big_potions
	game.open_rainbow_chest()
	check(game.has_rainbow_heart and game.coins == poi_cq_coins_before_rainbow_chest + 4100, "bau entrega Coracao do Arco-Iris e 4100")
	check(game.big_potions == big_before_rainbow + 2 and game.rainbow_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.rainbow_heart_node.visible, "coracao do arco-iris some do bau")
	var poi_cq_coins_before_rainbow_done: int = game.coins
	var big_before_rainbow_done: int = game.big_potions
	var elixirs_before_rainbow: int = game.elixirs
	game.complete_rainbow_mission()
	check(game.guild_rank == "Beta", "entrega sobe patente para Beta")
	check(game.coins == poi_cq_coins_before_rainbow_done + 10000 and game.big_potions == big_before_rainbow_done + 2 and game.elixirs == elixirs_before_rainbow + 2, "missao paga 10000, 2 pocoes e 2 elixires")
	check(game.level == 100, "conteudo sem farm leva ao nivel 100 jogando")
	var inv_rainbow := "\n".join(game.inventory_items())
	check(inv_rainbow.contains("Coração do Arco-Íris"), "inventario lista coracao do arco-iris")
	check(inv_rainbow.contains("Asas de arco-íris"), "inventario lista asas de arco-iris")
	check(inv_rainbow.contains("Coroa de Ametista equipada"), "inventario lista coroa equipada")
	check(game.save_game(), "salvar mirante do arco-iris funciona")
	game.rainbow_stage = 0
	game.guild_rank = "Alfa"
	game.has_rainbow_heart = false
	game.rainbow_wings = 0
	game.amethyst_crown_crafted = false
	game.amethyst_crown_node.visible = false
	check(game.load_game(), "carregar mirante do arco-iris funciona")
	check(game.rainbow_stage == 3 and game.guild_rank == "Beta" and game.has_rainbow_heart, "save/load preserva Beta e coracao")
	check(game.rainbow_wings == 3, "save/load preserva asas de arco-iris")
	check(game.amethyst_crown_crafted and game.amethyst_crown_node.visible, "save/load preserva coroa visivel")
	game.rainbow_stage = 1
	game.fairy_kills = 1
	game.rainbow_boss_killed = false
	game.rainbow_chest_open = false
	game.has_rainbow_heart = false
	game.player.position = game._wpos(Vector3(0, 0.1, -121))
	check(game.save_game(), "salvar meio da missao do arco-iris funciona")
	check(game.load_game(), "carregar meio da missao do arco-iris funciona")
	var rainbow_fairies_left := 0
	var rainbow_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "rainbow_fairy":
			rainbow_fairies_left += 1
		if e["kind"] == "rainbow_boss":
			rainbow_bosses_left += 1
	check(rainbow_fairies_left == 2 and rainbow_bosses_left == 1, "load recria guardioes restantes do Mirante do Arco-Iris")
	check(absf(game.player.position.x) < 27.5 and game.player.position.z < -632.5, "load preserva posicao no norte central")
	game.rainbow_stage = 3
	game.guild_rank = "Beta"
	game.has_rainbow_heart = true
	game.rainbow_boss_killed = true
	game.rainbow_chest_open = true


	# --- auditoria pos-Beta: Asas do Arco-Iris + UI rolavel ---
	game.stage = game.STAGE_DONE
	game.rainbow_stage = 3
	game.guild_rank = "Beta"
	game.rainbow_wings = 3
	game.rainbow_wings_crafted = false
	game.rainbow_wings_node.visible = false
	game._update_objective()
	check(game._objective_text().contains("Asas do Arco-Íris"), "objetivo aponta bancada para asas apos Beta")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador das asas fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Beta com tudo concluido")
	game.rainbow_wings = 1
	check(not game.craft_item("asas_arco_iris"), "bancada recusa asas sem 2 asas de arco-iris")
	game.rainbow_wings = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_rainbow: float = game.weapon_damage
	var hp_before_rainbow: float = game.max_hp
	check(game.craft_item("asas_arco_iris"), "bancada fabrica asas do arco-iris")
	check(game.rainbow_wings == 1 and game.crystal_shards == 1 and game.coins == 9999 - 2300, "asas consomem 2 asas, 1 fragmento e 2300 moedas")
	check(game.weapon_damage == dmg_before_rainbow + 18.0 and game.max_hp == hp_before_rainbow + 90.0, "asas dao +18 de dano e +90 de vida maxima")
	check(game.rainbow_wings_crafted and game.rainbow_wings_node.visible, "asas equipadas e visiveis nas costas")
	check(not game.craft_item("asas_arco_iris"), "bancada nao fabrica asas duas vezes")
	var inv_audit := "\n".join(game.inventory_items())
	check(inv_audit.contains("Asas do Arco-Íris equipadas"), "inventario lista asas equipadas")
	check(game.inventory_items().size() > 40, "inventario de fim de jogo tem dezenas de linhas")
	check(game.char_grid != null and game.char_grid.get_child_count() == 30 and game.craft_scroll != null, "menu em grade de quadrados e bancada tem rolagem (auditoria UI)")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas")
	check((game.craft_buttons[28] as Button).get_theme_font_size("font_size") >= 13, "botoes da bancada legiveis (fonte >= 13)")
	check(game.save_game(), "salvar asas do arco-iris funciona")
	game.rainbow_wings_crafted = false
	game.rainbow_wings_node.visible = false
	game.rainbow_wings = 0
	check(game.load_game(), "carregar asas do arco-iris funciona")
	check(game.rainbow_wings_crafted and game.rainbow_wings_node.visible and game.rainbow_wings == 1, "save/load preserva asas equipadas e restantes")


	# --- Jardim das Borboletas Azuis / patente Gama (pos-Beta, nivel 100) ---
	game.stage = game.STAGE_DONE
	game.rainbow_stage = 3
	game.guild_rank = "Beta"
	game.level = 100
	game.xp = 0
	game.butterfly_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Borboleta Monarca Ancestral"), "objetivo anuncia missao apos Beta")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da nova missao fica no quadro da Guilda")
	game.accept_butterfly_mission()
	check(game.butterfly_stage == 1, "missao das borboletas aceita apos Beta")
	var butterflies := 0
	var butterfly_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "butterfly_guardian":
			butterflies += 1
			check(float(e["hp"]) == 2850.0, "borboleta azul nasce com 2850 de vida")
		if e["kind"] == "butterfly_boss":
			butterfly_boss = e
	check(butterflies == 3, "missao nasce com 3 borboletas azuis")
	check(not butterfly_boss.is_empty() and float(butterfly_boss["hp"]) == 19800.0, "monarca ancestral nasce com 19800 de vida")
	check(game._objective_text().contains("Jardim das Borboletas Azuis"), "objetivo aponta Jardim das Borboletas Azuis")
	check(game._objective_pos() == game._wpos(Vector3(-64, 0, -74)), "marcador fica no Jardim das Borboletas Azuis")
	game.open_butterfly_chest()
	check(not game.butterfly_chest_open, "bau selado com monarca viva")
	var poi_cq_coins_before_butterfly: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "butterfly_guardian":
			game.kill_enemy(e)
	check(game.butterfly_kills == 3 and game.coins == poi_cq_coins_before_butterfly + 3 * 580, "borboletas contam e pagam 580 cada")
	game.hp = 1000.0
	game.player.position = (butterfly_boss["node"] as Node3D).position
	game.start_boss_windup(butterfly_boss)
	check((butterfly_boss["indicator"] as MeshInstance3D).visible, "vendaval de escamas mostra circulo telegrafado")
	game.resolve_boss_slam(butterfly_boss)
	check(absf(game.hp - (1000.0 - 160.65 * (1.0 - game.level_defense_pct()))) < 0.01, "vendaval acerta no circulo (-280 reduzido)")
	game.hp = 1000.0
	game.player.position = (butterfly_boss["node"] as Node3D).position
	game.start_boss_windup(butterfly_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(butterfly_boss)
	check(game.hp == 1000.0, "sair do circulo evita o vendaval de escamas")
	check(not (butterfly_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto do vendaval")
	game.kill_enemy(butterfly_boss)
	check(game.butterfly_boss_killed and game.butterfly_scales == 3, "monarca deixa 3 escamas de borboleta")
	var poi_cq_coins_before_butterfly_chest: int = game.coins
	var big_before_butterfly: int = game.big_potions
	game.open_butterfly_chest()
	check(game.has_butterfly_heart and game.coins == poi_cq_coins_before_butterfly_chest + 4300, "bau entrega Coracao das Borboletas e 4300")
	check(game.big_potions == big_before_butterfly + 2 and game.butterfly_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.butterfly_heart_node.visible, "coracao das borboletas some do bau")
	var poi_cq_coins_before_butterfly_done: int = game.coins
	var big_before_butterfly_done: int = game.big_potions
	var elixirs_before_butterfly: int = game.elixirs
	game.complete_butterfly_mission()
	check(game.guild_rank == "Gama", "entrega sobe patente para Gama")
	check(game.coins == poi_cq_coins_before_butterfly_done + 10400 and game.big_potions == big_before_butterfly_done + 2 and game.elixirs == elixirs_before_butterfly + 2, "missao paga 10400, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Beta")
	var inv_butterfly := "\n".join(game.inventory_items())
	check(inv_butterfly.contains("Coração das Borboletas"), "inventario lista coracao das borboletas")
	check(inv_butterfly.contains("Escamas de borboleta"), "inventario lista escamas de borboleta")
	check(game.save_game(), "salvar jardim das borboletas funciona")
	game.butterfly_stage = 0
	game.guild_rank = "Beta"
	game.has_butterfly_heart = false
	game.butterfly_scales = 0
	check(game.load_game(), "carregar jardim das borboletas funciona")
	check(game.butterfly_stage == 3 and game.guild_rank == "Gama" and game.has_butterfly_heart, "save/load preserva Gama e coracao")
	check(game.butterfly_scales == 3, "save/load preserva escamas de borboleta")
	game.butterfly_stage = 1
	game.butterfly_kills = 1
	game.butterfly_boss_killed = false
	game.butterfly_chest_open = false
	game.has_butterfly_heart = false
	game.player.position = game._wpos(Vector3(-64, 0.1, -74))
	check(game.save_game(), "salvar meio da missao das borboletas funciona")
	check(game.load_game(), "carregar meio da missao das borboletas funciona")
	var butterflies_left := 0
	var butterfly_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "butterfly_guardian":
			butterflies_left += 1
		if e["kind"] == "butterfly_boss":
			butterfly_bosses_left += 1
	check(butterflies_left == 2 and butterfly_bosses_left == 1, "load recria guardioes restantes do Jardim das Borboletas")
	check(absf(game.player.position.x + 352.0) < 27.5 and game.player.position.z < -374.0, "load preserva posicao no noroeste")
	game.butterfly_stage = 3
	game.guild_rank = "Gama"
	game.has_butterfly_heart = true
	game.butterfly_boss_killed = true
	game.butterfly_chest_open = true



	# --- Manto de Escamas Azuis + Terraco dos Ipes / patente Delta ---
	game.stage = game.STAGE_DONE
	game.butterfly_stage = 3
	game.guild_rank = "Gama"
	game.level = 100
	game.xp = 0
	game.butterfly_scales = 3
	game.butterfly_mantle_crafted = false
	game.butterfly_mantle_node.visible = false
	game.ipe_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Manto de Escamas Azuis"), "objetivo aponta bancada para manto apos Gama")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do manto fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Gama")
	game.butterfly_scales = 1
	check(not game.craft_item("manto_escamas_azuis"), "bancada recusa manto sem 2 escamas")
	game.butterfly_scales = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_mantle: float = game.weapon_damage
	var mp_before_mantle: float = game.max_mp
	check(game.craft_item("manto_escamas_azuis"), "bancada fabrica manto de escamas azuis")
	check(game.butterfly_scales == 1 and game.crystal_shards == 1 and game.coins == 9999 - 2400, "manto consome 2 escamas, 1 fragmento e 2400 moedas")
	check(game.weapon_damage == dmg_before_mantle + 19.0 and game.max_mp == mp_before_mantle + 90.0, "manto da +19 de dano e +90 de mana maxima")
	check(game.butterfly_mantle_crafted and game.butterfly_mantle_node.visible, "manto equipado e visivel nas costas")
	check(not game.craft_item("manto_escamas_azuis"), "bancada nao fabrica manto duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com o manto")
	game._update_objective()
	check(game._objective_text().contains("Tucano Ancestral"), "objetivo anuncia missao apos Gama e manto")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao dos ipes fica no quadro da Guilda")
	game.accept_ipe_mission()
	check(game.ipe_stage == 1, "missao dos ipes aceita apos Gama")
	var toucans := 0
	var ipe_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "ipe_toucan":
			toucans += 1
			check(float(e["hp"]) == 3050.0, "tucano de ipe nasce com 3050 de vida")
		if e["kind"] == "ipe_boss":
			ipe_boss = e
	check(toucans == 3, "missao nasce com 3 tucanos de ipe")
	check(not ipe_boss.is_empty() and float(ipe_boss["hp"]) == 21100.0, "tucano ancestral nasce com 21100 de vida")
	check(game._objective_text().contains("Terraço dos Ipês"), "objetivo aponta Terraco dos Ipes")
	check(game._objective_pos() == game._wpos(Vector3(62, 0, 88)), "marcador fica no Terraco dos Ipes")
	game.open_ipe_chest()
	check(not game.ipe_chest_open, "bau selado com tucano ancestral vivo")
	var poi_cq_coins_before_ipe: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "ipe_toucan":
			game.kill_enemy(e)
	check(game.toucan_kills == 3 and game.coins == poi_cq_coins_before_ipe + 3 * 600, "tucanos contam e pagam 600 cada")
	game.hp = 1000.0
	game.player.position = (ipe_boss["node"] as Node3D).position
	game.start_boss_windup(ipe_boss)
	check((ipe_boss["indicator"] as MeshInstance3D).visible, "chuva de flores mostra circulo telegrafado")
	game.resolve_boss_slam(ipe_boss)
	check(absf(game.hp - (1000.0 - 166.3875 * (1.0 - game.level_defense_pct()))) < 0.01, "chuva de flores acerta no circulo (-290 reduzido)")
	game.hp = 1000.0
	game.player.position = (ipe_boss["node"] as Node3D).position
	game.start_boss_windup(ipe_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(ipe_boss)
	check(game.hp == 1000.0, "sair do circulo evita a chuva de flores")
	check(not (ipe_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto da chuva de flores")
	game.kill_enemy(ipe_boss)
	check(game.ipe_boss_killed and game.ipe_feathers == 3, "tucano ancestral deixa 3 penas de ipe")
	var poi_cq_coins_before_ipe_chest: int = game.coins
	var big_before_ipe: int = game.big_potions
	game.open_ipe_chest()
	check(game.has_ipe_heart and game.coins == poi_cq_coins_before_ipe_chest + 4500, "bau entrega Coracao dos Ipes e 4500")
	check(game.big_potions == big_before_ipe + 2 and game.ipe_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.ipe_heart_node.visible, "coracao dos ipes some do bau")
	var poi_cq_coins_before_ipe_done: int = game.coins
	var big_before_ipe_done: int = game.big_potions
	var elixirs_before_ipe: int = game.elixirs
	game.complete_ipe_mission()
	check(game.guild_rank == "Delta", "entrega sobe patente para Delta")
	check(game.coins == poi_cq_coins_before_ipe_done + 10800 and game.big_potions == big_before_ipe_done + 2 and game.elixirs == elixirs_before_ipe + 2, "missao paga 10800, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Gama")
	var inv_ipe := "\n".join(game.inventory_items())
	check(inv_ipe.contains("Coração dos Ipês"), "inventario lista coracao dos ipes")
	check(inv_ipe.contains("Penas de ipê"), "inventario lista penas de ipe")
	check(inv_ipe.contains("Manto de Escamas Azuis equipado"), "inventario lista manto equipado")
	check(game.save_game(), "salvar terraco dos ipes funciona")
	game.ipe_stage = 0
	game.guild_rank = "Gama"
	game.has_ipe_heart = false
	game.ipe_feathers = 0
	game.butterfly_mantle_crafted = false
	game.butterfly_mantle_node.visible = false
	check(game.load_game(), "carregar terraco dos ipes funciona")
	check(game.ipe_stage == 3 and game.guild_rank == "Delta" and game.has_ipe_heart, "save/load preserva Delta e coracao")
	check(game.ipe_feathers == 3, "save/load preserva penas de ipe")
	check(game.butterfly_mantle_crafted and game.butterfly_mantle_node.visible, "save/load preserva manto visivel")
	game.ipe_stage = 1
	game.toucan_kills = 1
	game.ipe_boss_killed = false
	game.ipe_chest_open = false
	game.has_ipe_heart = false
	game.player.position = game._wpos(Vector3(62, 0.1, 88))
	check(game.save_game(), "salvar meio da missao dos ipes funciona")
	check(game.load_game(), "carregar meio da missao dos ipes funciona")
	var toucans_left := 0
	var ipe_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "ipe_toucan":
			toucans_left += 1
		if e["kind"] == "ipe_boss":
			ipe_bosses_left += 1
	check(toucans_left == 2 and ipe_bosses_left == 1, "load recria guardioes restantes do Terraco dos Ipes")
	check(absf(game.player.position.x - 341.0) < 27.5 and game.player.position.z > 451.0, "load preserva posicao no sul")
	game.ipe_stage = 3
	game.guild_rank = "Delta"
	game.has_ipe_heart = true
	game.ipe_boss_killed = true
	game.ipe_chest_open = true


	# --- Coroa de Penas de Ipe + Claro das Hortensias / patente Epsilon ---
	game.stage = game.STAGE_DONE
	game.ipe_stage = 3
	game.guild_rank = "Delta"
	game.level = 100
	game.xp = 0
	game.ipe_feathers = 3
	game.ipe_crown_crafted = false
	game.ipe_crown_node.visible = false
	game.hydrangea_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Coroa de Penas de Ipê"), "objetivo aponta bancada para coroa apos Delta")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador da coroa fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Delta")
	game.ipe_feathers = 1
	check(not game.craft_item("coroa_penas_ipe"), "bancada recusa coroa sem 2 penas")
	game.ipe_feathers = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_crown: float = game.weapon_damage
	var hp_before_crown: float = game.max_hp
	check(game.craft_item("coroa_penas_ipe"), "bancada fabrica coroa de penas de ipe")
	check(game.ipe_feathers == 1 and game.crystal_shards == 1 and game.coins == 9999 - 2500, "coroa consome 2 penas, 1 fragmento e 2500 moedas")
	check(game.weapon_damage == dmg_before_crown + 20.0 and game.max_hp == hp_before_crown + 100.0, "coroa da +20 de dano e +100 de vida maxima")
	check(game.ipe_crown_crafted and game.ipe_crown_node.visible, "coroa equipada e visivel na cabeca")
	check(not game.craft_item("coroa_penas_ipe"), "bancada nao fabrica coroa duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com as luvas")
	game._update_objective()
	check(game._objective_text().contains("Jaguatirica Ancestral"), "objetivo anuncia missao apos Delta e coroa")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao das hortensias fica no quadro da Guilda")
	game.accept_hydrangea_mission()
	check(game.hydrangea_stage == 1, "missao das hortensias aceita apos Delta")
	var hydrangea_jaguars := 0
	var hydrangea_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "hydrangea_jaguar":
			hydrangea_jaguars += 1
			check(float(e["hp"]) == 3250.0, "jaguatirica de hortensia nasce com 3250 de vida")
		if e["kind"] == "hydrangea_boss":
			hydrangea_boss = e
	check(hydrangea_jaguars == 3, "missao nasce com 3 jaguatiricas de hortensia")
	check(not hydrangea_boss.is_empty() and float(hydrangea_boss["hp"]) == 22400.0, "jaguatirica ancestral nasce com 22400 de vida")
	check(game._objective_text().contains("Claro das Hortênsias"), "objetivo aponta Claro das Hortensias")
	check(game._objective_pos() == game._wpos(Vector3(18, 0, 44)), "marcador fica no Claro das Hortensias")
	game.open_hydrangea_chest()
	check(not game.hydrangea_chest_open, "bau selado com jaguatirica ancestral viva")
	var poi_cq_coins_before_hydrangea: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "hydrangea_jaguar":
			game.kill_enemy(e)
	check(game.jaguatirica_kills == 3 and game.coins == poi_cq_coins_before_hydrangea + 3 * 620, "jaguatiricas contam e pagam 620 cada")
	game.hp = 1000.0
	game.player.position = (hydrangea_boss["node"] as Node3D).position
	game.start_boss_windup(hydrangea_boss)
	check((hydrangea_boss["indicator"] as MeshInstance3D).visible, "salto floral mostra circulo telegrafado")
	game.resolve_boss_slam(hydrangea_boss)
	check(absf(game.hp - (1000.0 - 172.125 * (1.0 - game.level_defense_pct()))) < 0.01, "salto floral acerta no circulo (-300 reduzido)")
	game.hp = 1000.0
	game.player.position = (hydrangea_boss["node"] as Node3D).position
	game.start_boss_windup(hydrangea_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(hydrangea_boss)
	check(game.hp == 1000.0, "sair do circulo evita o salto floral")
	check(not (hydrangea_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto do salto floral")
	game.kill_enemy(hydrangea_boss)
	check(game.hydrangea_boss_killed and game.hydrangea_claws == 3, "jaguatirica ancestral deixa 3 garras de hortensia")
	var poi_cq_coins_before_hydrangea_chest: int = game.coins
	var big_before_hydrangea: int = game.big_potions
	game.open_hydrangea_chest()
	check(game.has_hydrangea_heart and game.coins == poi_cq_coins_before_hydrangea_chest + 4700, "bau entrega Coracao das Hortensias e 4700")
	check(game.big_potions == big_before_hydrangea + 2 and game.hydrangea_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.hydrangea_heart_node.visible, "coracao das hortensias some do bau")
	var poi_cq_coins_before_hydrangea_done: int = game.coins
	var big_before_hydrangea_done: int = game.big_potions
	var elixirs_before_hydrangea: int = game.elixirs
	game.complete_hydrangea_mission()
	check(game.guild_rank == "Épsilon", "entrega sobe patente para Epsilon")
	check(game.coins == poi_cq_coins_before_hydrangea_done + 11200 and game.big_potions == big_before_hydrangea_done + 2 and game.elixirs == elixirs_before_hydrangea + 2, "missao paga 11200, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Delta")
	var inv_hydrangea := "\n".join(game.inventory_items())
	check(inv_hydrangea.contains("Coração das Hortênsias"), "inventario lista coracao das hortensias")
	check(inv_hydrangea.contains("Garras de hortênsia"), "inventario lista garras de hortensia")
	check(inv_hydrangea.contains("Coroa de Penas de Ipê equipada"), "inventario lista coroa equipada")
	check(game.save_game(), "salvar claro das hortensias funciona")
	game.hydrangea_stage = 0
	game.guild_rank = "Delta"
	game.has_hydrangea_heart = false
	game.hydrangea_claws = 0
	game.ipe_crown_crafted = false
	game.ipe_crown_node.visible = false
	check(game.load_game(), "carregar claro das hortensias funciona")
	check(game.hydrangea_stage == 3 and game.guild_rank == "Épsilon" and game.has_hydrangea_heart, "save/load preserva Epsilon e coracao")
	check(game.hydrangea_claws == 3, "save/load preserva garras de hortensia")
	check(game.ipe_crown_crafted and game.ipe_crown_node.visible, "save/load preserva coroa visivel")
	game.hydrangea_stage = 1
	game.jaguatirica_kills = 1
	game.hydrangea_boss_killed = false
	game.hydrangea_chest_open = false
	game.has_hydrangea_heart = false
	game.player.position = game._wpos(Vector3(18, 0.1, 44))
	check(game.save_game(), "salvar meio da missao das hortensias funciona")
	check(game.load_game(), "carregar meio da missao das hortensias funciona")
	var hydrangea_jaguars_left := 0
	var hydrangea_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "hydrangea_jaguar":
			hydrangea_jaguars_left += 1
		if e["kind"] == "hydrangea_boss":
			hydrangea_bosses_left += 1
	check(hydrangea_jaguars_left == 2 and hydrangea_bosses_left == 1, "load recria guardioes restantes do Claro das Hortensias")
	check(absf(game.player.position.x - 99.0) < 27.5 and game.player.position.z > 209.0, "load preserva posicao no centro-sul")
	game.hydrangea_stage = 3
	game.guild_rank = "Épsilon"
	game.has_hydrangea_heart = true
	game.hydrangea_boss_killed = true
	game.hydrangea_chest_open = true


	# --- Luvas de Garras de Hortensia + Vale das Dalias / patente Zeta ---
	game.stage = game.STAGE_DONE
	game.hydrangea_stage = 3
	game.guild_rank = "Épsilon"
	game.level = 100
	game.xp = 0
	game.hydrangea_claws = 3
	game.hydrangea_gloves_crafted = false
	game.hydrangea_gloves_node.visible = false
	game.dahlia_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Luvas de Garras de Hortênsia"), "objetivo aponta bancada para luvas apos Epsilon")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador das luvas fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Epsilon")
	game.hydrangea_claws = 1
	check(not game.craft_item("luvas_garras_hortensia"), "bancada recusa luvas sem 2 garras")
	game.hydrangea_claws = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_gloves: float = game.weapon_damage
	var mp_before_gloves: float = game.max_mp
	check(game.craft_item("luvas_garras_hortensia"), "bancada fabrica luvas de garras de hortensia")
	check(game.hydrangea_claws == 1 and game.crystal_shards == 1 and game.coins == 9999 - 2600, "luvas consomem 2 garras, 1 fragmento e 2600 moedas")
	check(game.weapon_damage == dmg_before_gloves + 21.0 and game.max_mp == mp_before_gloves + 100.0, "luvas dao +21 de dano e +100 de mana maxima")
	check(game.hydrangea_gloves_crafted and game.hydrangea_gloves_node.visible, "luvas equipadas e visiveis nas maos")
	check(not game.craft_item("luvas_garras_hortensia"), "bancada nao fabrica luvas duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com as luvas")
	game.dahlia_feathers = 0
	game._update_objective()
	check(game._objective_text().contains("Beija-flor Ancestral"), "objetivo anuncia missao apos Epsilon e luvas")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao das dalias fica no quadro da Guilda")
	game.accept_dahlia_mission()
	check(game.dahlia_stage == 1, "missao das dalias aceita apos Epsilon")
	var dahlia_birds := 0
	var dahlia_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "dahlia_hummingbird":
			dahlia_birds += 1
			check(float(e["hp"]) == 3450.0, "beija-flor de dalia nasce com 3450 de vida")
		if e["kind"] == "dahlia_boss":
			dahlia_boss = e
	check(dahlia_birds == 3, "missao nasce com 3 beija-flores de dalia")
	check(not dahlia_boss.is_empty() and float(dahlia_boss["hp"]) == 23700.0, "beija-flor ancestral nasce com 23700 de vida")
	check(game._objective_text().contains("Vale das Dálias"), "objetivo aponta Vale das Dalias")
	check(game._objective_pos() == game._wpos(Vector3(-28, 0, 44)), "marcador fica no Vale das Dalias")
	game.open_dahlia_chest()
	check(not game.dahlia_chest_open, "bau selado com beija-flor ancestral vivo")
	var poi_cq_coins_before_dahlia: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "dahlia_hummingbird":
			game.kill_enemy(e)
	check(game.hummingbird_kills == 3 and game.coins == poi_cq_coins_before_dahlia + 3 * 640, "beija-flores contam e pagam 640 cada")
	game.hp = 1000.0
	game.player.position = (dahlia_boss["node"] as Node3D).position
	game.start_boss_windup(dahlia_boss)
	check((dahlia_boss["indicator"] as MeshInstance3D).visible, "chuva de petalas mostra circulo telegrafado")
	game.resolve_boss_slam(dahlia_boss)
	check(absf(game.hp - (1000.0 - 177.8625 * (1.0 - game.level_defense_pct()))) < 0.01, "chuva de petalas acerta no circulo (-310 reduzido)")
	game.hp = 1000.0
	game.player.position = (dahlia_boss["node"] as Node3D).position
	game.start_boss_windup(dahlia_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(dahlia_boss)
	check(game.hp == 1000.0, "sair do circulo evita a chuva de petalas")
	check(not (dahlia_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto da chuva de petalas")
	game.kill_enemy(dahlia_boss)
	check(game.dahlia_boss_killed and game.dahlia_feathers == 3, "beija-flor ancestral deixa 3 penas de dalia")
	var poi_cq_coins_before_dahlia_chest: int = game.coins
	var big_before_dahlia: int = game.big_potions
	game.open_dahlia_chest()
	check(game.has_dahlia_heart and game.coins == poi_cq_coins_before_dahlia_chest + 4900, "bau entrega Coracao das Dalias e 4900")
	check(game.big_potions == big_before_dahlia + 2 and game.dahlia_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.dahlia_heart_node.visible, "coracao das dalias some do bau")
	var poi_cq_coins_before_dahlia_done: int = game.coins
	var big_before_dahlia_done: int = game.big_potions
	var elixirs_before_dahlia: int = game.elixirs
	game.complete_dahlia_mission()
	check(game.guild_rank == "Zeta", "entrega sobe patente para Zeta")
	check(game.coins == poi_cq_coins_before_dahlia_done + 11600 and game.big_potions == big_before_dahlia_done + 2 and game.elixirs == elixirs_before_dahlia + 2, "missao paga 11600, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Epsilon")
	var inv_dahlia := "\n".join(game.inventory_items())
	check(inv_dahlia.contains("Coração das Dálias"), "inventario lista coracao das dalias")
	check(inv_dahlia.contains("Penas de dália"), "inventario lista penas de dalia")
	check(inv_dahlia.contains("Luvas de Garras de Hortênsia equipadas"), "inventario lista luvas equipadas")
	check(game.save_game(), "salvar vale das dalias funciona")
	game.dahlia_stage = 0
	game.guild_rank = "Épsilon"
	game.has_dahlia_heart = false
	game.dahlia_feathers = 0
	game.hydrangea_gloves_crafted = false
	game.hydrangea_gloves_node.visible = false
	check(game.load_game(), "carregar vale das dalias funciona")
	check(game.dahlia_stage == 3 and game.guild_rank == "Zeta" and game.has_dahlia_heart, "save/load preserva Zeta e coracao")
	check(game.dahlia_feathers == 3, "save/load preserva penas de dalia")
	check(game.hydrangea_gloves_crafted and game.hydrangea_gloves_node.visible, "save/load preserva luvas visiveis")
	game.dahlia_stage = 1
	game.hummingbird_kills = 1
	game.dahlia_boss_killed = false
	game.dahlia_chest_open = false
	game.has_dahlia_heart = false
	game.player.position = game._wpos(Vector3(-28, 0.1, 44))
	check(game.save_game(), "salvar meio da missao das dalias funciona")
	check(game.load_game(), "carregar meio da missao das dalias funciona")
	var dahlia_birds_left := 0
	var dahlia_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "dahlia_hummingbird":
			dahlia_birds_left += 1
		if e["kind"] == "dahlia_boss":
			dahlia_bosses_left += 1
	check(dahlia_birds_left == 2 and dahlia_bosses_left == 1, "load recria guardioes restantes do Vale das Dalias")
	check(absf(game.player.position.x + 154.0) < 27.5 and game.player.position.z > 209.0, "load preserva posicao no oeste")
	game.dahlia_stage = 3
	game.guild_rank = "Zeta"
	game.has_dahlia_heart = true
	game.dahlia_boss_killed = true
	game.dahlia_chest_open = true


	# --- Manto de Penas de Dalia + Lago das Magnolias / patente Eta ---
	game.stage = game.STAGE_DONE
	game.dahlia_stage = 3
	game.guild_rank = "Zeta"
	game.level = 100
	game.xp = 0
	game.dahlia_feathers = 3
	game.dahlia_mantle_crafted = false
	game.dahlia_mantle_node.visible = false
	game.magnolia_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Manto de Penas de Dália"), "objetivo aponta bancada para manto apos Zeta")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do manto fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Zeta")
	game.dahlia_feathers = 1
	check(not game.craft_item("manto_penas_dalia"), "bancada recusa manto sem 2 penas de dalia")
	game.dahlia_feathers = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_dahlia_mantle: float = game.weapon_damage
	var hp_before_dahlia_mantle: float = game.max_hp
	check(game.craft_item("manto_penas_dalia"), "bancada fabrica manto de penas de dalia")
	check(game.dahlia_feathers == 1 and game.crystal_shards == 1 and game.coins == 9999 - 2700, "manto consome 2 penas, 1 fragmento e 2700 moedas")
	check(game.weapon_damage == dmg_before_dahlia_mantle + 22.0 and game.max_hp == hp_before_dahlia_mantle + 110.0, "manto da +22 de dano e +110 de vida maxima")
	check(game.dahlia_mantle_crafted and game.dahlia_mantle_node.visible, "manto equipado e visivel nas costas")
	check(not game.craft_item("manto_penas_dalia"), "bancada nao fabrica manto duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com o manto")
	game._update_objective()
	check(game._objective_text().contains("Flamingo Ancestral"), "objetivo anuncia missao apos Zeta e manto")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao das magnolias fica no quadro da Guilda")
	game.accept_magnolia_mission()
	check(game.magnolia_stage == 1, "missao das magnolias aceita apos Zeta")
	var magnolia_birds := 0
	var magnolia_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "magnolia_flamingo":
			magnolia_birds += 1
			check(float(e["hp"]) == 3650.0, "flamingo de magnolia nasce com 3650 de vida")
		if e["kind"] == "magnolia_boss":
			magnolia_boss = e
	check(magnolia_birds == 3, "missao nasce com 3 flamingos de magnolia")
	check(not magnolia_boss.is_empty() and float(magnolia_boss["hp"]) == 25100.0, "flamingo ancestral nasce com 25100 de vida")
	check(game._objective_text().contains("Lago das Magnólias"), "objetivo aponta Lago das Magnolias")
	check(game._objective_pos() == game._wpos(Vector3(36, 0, 84)), "marcador fica no Lago das Magnolias")
	game.open_magnolia_chest()
	check(not game.magnolia_chest_open, "bau selado com flamingo ancestral vivo")
	var poi_cq_coins_before_magnolia: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "magnolia_flamingo":
			game.kill_enemy(e)
	check(game.flamingo_kills == 3 and game.coins == poi_cq_coins_before_magnolia + 3 * 660, "flamingos contam e pagam 660 cada")
	game.hp = 1000.0
	game.player.position = (magnolia_boss["node"] as Node3D).position
	game.start_boss_windup(magnolia_boss)
	check((magnolia_boss["indicator"] as MeshInstance3D).visible, "vendaval de magnolias mostra circulo telegrafado")
	game.resolve_boss_slam(magnolia_boss)
	check(absf(game.hp - (1000.0 - 183.6 * (1.0 - game.level_defense_pct()))) < 0.01, "vendaval acerta no circulo (-320 reduzido)")
	game.hp = 1000.0
	game.player.position = (magnolia_boss["node"] as Node3D).position
	game.start_boss_windup(magnolia_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(magnolia_boss)
	check(game.hp == 1000.0, "sair do circulo evita o vendaval de magnolias")
	check(not (magnolia_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto do vendaval")
	game.kill_enemy(magnolia_boss)
	check(game.magnolia_boss_killed and game.magnolia_feathers == 3, "flamingo ancestral deixa 3 penas de magnolia")
	var poi_cq_coins_before_magnolia_chest: int = game.coins
	var big_before_magnolia: int = game.big_potions
	game.open_magnolia_chest()
	check(game.has_magnolia_heart and game.coins == poi_cq_coins_before_magnolia_chest + 5100, "bau entrega Coracao das Magnolias e 5100")
	check(game.big_potions == big_before_magnolia + 2 and game.magnolia_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.magnolia_heart_node.visible, "coracao das magnolias some do bau")
	var poi_cq_coins_before_magnolia_done: int = game.coins
	var big_before_magnolia_done: int = game.big_potions
	var elixirs_before_magnolia: int = game.elixirs
	game.complete_magnolia_mission()
	check(game.guild_rank == "Eta", "entrega sobe patente para Eta")
	check(game.coins == poi_cq_coins_before_magnolia_done + 12000 and game.big_potions == big_before_magnolia_done + 2 and game.elixirs == elixirs_before_magnolia + 2, "missao paga 12000, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Zeta")
	var inv_magnolia := "\n".join(game.inventory_items())
	check(inv_magnolia.contains("Coração das Magnólias"), "inventario lista coracao das magnolias")
	check(inv_magnolia.contains("Penas de magnólia"), "inventario lista penas de magnolia")
	check(inv_magnolia.contains("Manto de Penas de Dália equipado"), "inventario lista manto equipado")
	check(game.save_game(), "salvar lago das magnolias funciona")
	game.magnolia_stage = 0
	game.guild_rank = "Zeta"
	game.has_magnolia_heart = false
	game.magnolia_feathers = 0
	game.dahlia_mantle_crafted = false
	game.dahlia_mantle_node.visible = false
	check(game.load_game(), "carregar lago das magnolias funciona")
	check(game.magnolia_stage == 3 and game.guild_rank == "Eta" and game.has_magnolia_heart, "save/load preserva Eta e coracao")
	check(game.magnolia_feathers == 3, "save/load preserva penas de magnolia")
	check(game.dahlia_mantle_crafted and game.dahlia_mantle_node.visible, "save/load preserva manto visivel")
	game.magnolia_stage = 1
	game.flamingo_kills = 1
	game.magnolia_boss_killed = false
	game.magnolia_chest_open = false
	game.has_magnolia_heart = false
	game.player.position = game._wpos(Vector3(36, 0.1, 84))
	check(game.save_game(), "salvar meio da missao das magnolias funciona")
	check(game.load_game(), "carregar meio da missao das magnolias funciona")
	var magnolia_birds_left := 0
	var magnolia_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "magnolia_flamingo":
			magnolia_birds_left += 1
		if e["kind"] == "magnolia_boss":
			magnolia_bosses_left += 1
	check(magnolia_birds_left == 2 and magnolia_bosses_left == 1, "load recria guardioes restantes do Lago das Magnolias")
	check(absf(game.player.position.x - 198.0) < 27.5 and game.player.position.z > 429.0, "load preserva posicao no sul")
	game.magnolia_stage = 3
	game.guild_rank = "Eta"
	game.has_magnolia_heart = true
	game.magnolia_boss_killed = true
	game.magnolia_chest_open = true


	# --- Leque de Penas de Magnolia + Bosque das Camelias / patente Teta ---
	game.stage = game.STAGE_DONE
	game.camellia_stage = 3
	game.guild_rank = "Teta"
	game.level = 100
	game.xp = 0
	game.magnolia_feathers = 3
	game.magnolia_fan_crafted = false
	game.magnolia_fan_node.visible = false
	game.camellia_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Leque de Penas de Magnólia"), "objetivo aponta bancada para leque apos Eta")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do leque fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Eta")
	game.magnolia_feathers = 1
	check(not game.craft_item("leque_penas_magnolia"), "bancada recusa leque sem 2 penas de magnolia")
	game.magnolia_feathers = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_magnolia_fan: float = game.weapon_damage
	var mp_before_magnolia_fan: float = game.max_mp
	check(game.craft_item("leque_penas_magnolia"), "bancada fabrica leque de penas de magnolia")
	check(game.magnolia_feathers == 1 and game.crystal_shards == 1 and game.coins == 9999 - 2800, "leque consome 2 penas, 1 fragmento e 2800 moedas")
	check(game.weapon_damage == dmg_before_magnolia_fan + 23.0 and game.max_mp == mp_before_magnolia_fan + 110.0, "leque da +23 de dano e +110 de mana maxima")
	check(game.magnolia_fan_crafted and game.magnolia_fan_node.visible, "leque equipado e visivel nas costas")
	check(not game.craft_item("leque_penas_magnolia"), "bancada nao fabrica leque duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com o leque")
	game._update_objective()
	check(game._objective_text().contains("Cisne Ancestral"), "objetivo anuncia missao apos Eta e leque")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao das camelias fica no quadro da Guilda")
	game.accept_camellia_mission()
	check(game.camellia_stage == 1, "missao das camelias aceita apos Eta")
	var camellia_birds := 0
	var camellia_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "camellia_swan":
			camellia_birds += 1
			check(float(e["hp"]) == 3850.0, "cisne de camelia nasce com 3850 de vida")
		if e["kind"] == "camellia_boss":
			camellia_boss = e
	check(camellia_birds == 3, "missao nasce com 3 cisnes de camelia")
	check(not camellia_boss.is_empty() and float(camellia_boss["hp"]) == 26500.0, "cisne ancestral nasce com 26500 de vida")
	check(game._objective_text().contains("Bosque das Camélias"), "objetivo aponta Bosque das Camelias")
	check(game._objective_pos() == game._wpos(Vector3(-64, 0, 78)), "marcador fica no Bosque das Camelias")
	game.open_camellia_chest()
	check(not game.camellia_chest_open, "bau selado com cisne ancestral vivo")
	var poi_cq_coins_before_camellia: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "camellia_swan":
			game.kill_enemy(e)
	check(game.swan_kills == 3 and game.coins == poi_cq_coins_before_camellia + 3 * 680, "cisnes contam e pagam 680 cada")
	game.hp = 1000.0
	game.player.position = (camellia_boss["node"] as Node3D).position
	game.start_boss_windup(camellia_boss)
	check((camellia_boss["indicator"] as MeshInstance3D).visible, "vendaval de camelias mostra circulo telegrafado")
	game.resolve_boss_slam(camellia_boss)
	check(absf(game.hp - (1000.0 - 189.3375 * (1.0 - game.level_defense_pct()))) < 0.01, "vendaval acerta no circulo (-330 reduzido)")
	game.hp = 1000.0
	game.player.position = (camellia_boss["node"] as Node3D).position
	game.start_boss_windup(camellia_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(camellia_boss)
	check(game.hp == 1000.0, "sair do circulo evita o vendaval de camelias")
	check(not (camellia_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto do vendaval")
	game.kill_enemy(camellia_boss)
	check(game.camellia_boss_killed and game.camellia_feathers == 3, "cisne ancestral deixa 3 penas de camelia")
	var poi_cq_coins_before_camellia_chest: int = game.coins
	var big_before_camellia: int = game.big_potions
	game.open_camellia_chest()
	check(game.has_camellia_heart and game.coins == poi_cq_coins_before_camellia_chest + 5300, "bau entrega Coracao das Camelias e 5300")
	check(game.big_potions == big_before_camellia + 2 and game.camellia_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.camellia_heart_node.visible, "coracao das camelias some do bau")
	var poi_cq_coins_before_camellia_done: int = game.coins
	var big_before_camellia_done: int = game.big_potions
	var elixirs_before_camellia: int = game.elixirs
	game.complete_camellia_mission()
	check(game.guild_rank == "Teta", "entrega sobe patente para Teta")
	check(game.coins == poi_cq_coins_before_camellia_done + 12400 and game.big_potions == big_before_camellia_done + 2 and game.elixirs == elixirs_before_camellia + 2, "missao paga 12400, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Eta")
	var inv_camellia := "\n".join(game.inventory_items())
	check(inv_camellia.contains("Coração das Camélias"), "inventario lista coracao das camelias")
	check(inv_camellia.contains("Penas de camélia"), "inventario lista penas de camelia")
	check(inv_camellia.contains("Leque de Penas de Magnólia equipado"), "inventario lista leque equipado")
	check(game.save_game(), "salvar bosque das camelias funciona")
	game.camellia_stage = 0
	game.guild_rank = "Teta"
	game.has_camellia_heart = false
	game.camellia_feathers = 0
	game.magnolia_fan_crafted = false
	game.magnolia_fan_node.visible = false
	check(game.load_game(), "carregar bosque das camelias funciona")
	check(game.camellia_stage == 3 and game.guild_rank == "Teta" and game.has_camellia_heart, "save/load preserva Teta e coracao")
	check(game.camellia_feathers == 3, "save/load preserva penas de camelia")
	check(game.magnolia_fan_crafted and game.magnolia_fan_node.visible, "save/load preserva leque visivel")
	game.camellia_stage = 1
	game.swan_kills = 1
	game.camellia_boss_killed = false
	game.camellia_chest_open = false
	game.has_camellia_heart = false
	game.player.position = game._wpos(Vector3(-64, 0.1, 78))
	check(game.save_game(), "salvar meio da missao das camelias funciona")
	check(game.load_game(), "carregar meio da missao das camelias funciona")
	var camellia_birds_left := 0
	var camellia_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "camellia_swan":
			camellia_birds_left += 1
		if e["kind"] == "camellia_boss":
			camellia_bosses_left += 1
	check(camellia_birds_left == 2 and camellia_bosses_left == 1, "load recria guardioes restantes do Bosque das Camelias")
	check(absf(game.player.position.x + 352.0) < 27.5 and game.player.position.z > 396.0, "load preserva posicao no sudoeste")
	game.camellia_stage = 3
	game.guild_rank = "Teta"
	game.has_camellia_heart = true
	game.camellia_boss_killed = true
	game.camellia_chest_open = true

	# --- Manto de Penas de Camelia + Pomar das Gardenias / patente Iota ---
	game.stage = game.STAGE_DONE
	game.gardenia_stage = 3
	game.guild_rank = "Iota"
	game.level = 100
	game.xp = 0
	game.camellia_feathers = 3
	game.camellia_mantle_crafted = false
	game.camellia_mantle_node.visible = false
	game.gardenia_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Manto de Penas de Camélia"), "objetivo aponta bancada para manto apos Teta")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do manto fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Teta")
	game.camellia_feathers = 1
	check(not game.craft_item("manto_penas_camelia"), "bancada recusa manto sem 2 penas de camelia")
	game.camellia_feathers = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_camellia_mantle: float = game.weapon_damage
	var hp_before_camellia_mantle: float = game.max_hp
	check(game.craft_item("manto_penas_camelia"), "bancada fabrica manto de penas de camelia")
	check(game.camellia_feathers == 1 and game.crystal_shards == 1 and game.coins == 9999 - 2900, "manto consome 2 penas, 1 fragmento e 2900 moedas")
	check(game.weapon_damage == dmg_before_camellia_mantle + 24.0 and game.max_hp == hp_before_camellia_mantle + 120.0, "manto da +24 de dano e +120 de vida maxima")
	check(game.camellia_mantle_crafted and game.camellia_mantle_node.visible, "manto equipado e visivel nas costas")
	check(not game.craft_item("manto_penas_camelia"), "bancada nao fabrica manto duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com o manto")
	game._update_objective()
	check(game._objective_text().contains("Pavão Ancestral"), "objetivo anuncia missao apos Teta e manto")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao das gardenias fica no quadro da Guilda")
	game.accept_gardenia_mission()
	check(game.gardenia_stage == 1, "missao das gardenias aceita apos Teta")
	var gardenia_birds := 0
	var gardenia_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "gardenia_peacock":
			gardenia_birds += 1
			check(float(e["hp"]) == 4050.0, "pavao de gardenia nasce com 4050 de vida")
		if e["kind"] == "gardenia_boss":
			gardenia_boss = e
	check(gardenia_birds == 3, "missao nasce com 3 pavoes de gardenia")
	check(not gardenia_boss.is_empty() and float(gardenia_boss["hp"]) == 28100.0, "pavao ancestral nasce com 28100 de vida")
	check(game._objective_text().contains("Pomar das Gardênias"), "objetivo aponta Pomar das Gardenias")
	check(game._objective_pos() == game._wpos(Vector3(84, 0, -58)), "marcador fica no Pomar das Gardenias")
	game.open_gardenia_chest()
	check(not game.gardenia_chest_open, "bau selado com pavao ancestral vivo")
	var poi_cq_coins_before_gardenia: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "gardenia_peacock":
			game.kill_enemy(e)
	check(game.peacock_kills == 3 and game.coins == poi_cq_coins_before_gardenia + 3 * 700, "pavoes contam e pagam 700 cada")
	game.hp = 1000.0
	game.player.position = (gardenia_boss["node"] as Node3D).position
	game.start_boss_windup(gardenia_boss)
	check((gardenia_boss["indicator"] as MeshInstance3D).visible, "vendaval de gardenias mostra circulo telegrafado")
	game.resolve_boss_slam(gardenia_boss)
	check(absf(game.hp - (1000.0 - 195.075 * (1.0 - game.level_defense_pct()))) < 0.01, "vendaval acerta no circulo (-340 reduzido)")
	game.hp = 1000.0
	game.player.position = (gardenia_boss["node"] as Node3D).position
	game.start_boss_windup(gardenia_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(gardenia_boss)
	check(game.hp == 1000.0, "sair do circulo evita o vendaval de gardenias")
	check(not (gardenia_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto do vendaval")
	game.kill_enemy(gardenia_boss)
	check(game.gardenia_boss_killed and game.gardenia_feathers == 3, "pavao ancestral deixa 3 penas de gardenia")
	var poi_cq_coins_before_gardenia_chest: int = game.coins
	var big_before_gardenia: int = game.big_potions
	game.open_gardenia_chest()
	check(game.has_gardenia_heart and game.coins == poi_cq_coins_before_gardenia_chest + 5500, "bau entrega Coracao das Gardenias e 5500")
	check(game.big_potions == big_before_gardenia + 2 and game.gardenia_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.gardenia_heart_node.visible, "coracao das gardenias some do bau")
	var poi_cq_coins_before_gardenia_done: int = game.coins
	var big_before_gardenia_done: int = game.big_potions
	var elixirs_before_gardenia: int = game.elixirs
	game.complete_gardenia_mission()
	check(game.guild_rank == "Iota", "entrega sobe patente para Iota")
	check(game.coins == poi_cq_coins_before_gardenia_done + 12800 and game.big_potions == big_before_gardenia_done + 2 and game.elixirs == elixirs_before_gardenia + 2, "missao paga 12800, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Teta")
	var inv_gardenia := "\n".join(game.inventory_items())
	check(inv_gardenia.contains("Coração das Gardênias"), "inventario lista coracao das gardenias")
	check(inv_gardenia.contains("Penas de gardênia"), "inventario lista penas de gardenia")
	check(inv_gardenia.contains("Manto de Penas de Camélia equipado"), "inventario lista manto equipado")
	check(game.save_game(), "salvar pomar das gardenias funciona")
	game.gardenia_stage = 0
	game.guild_rank = "Teta"
	game.has_gardenia_heart = false
	game.gardenia_feathers = 0
	game.camellia_mantle_crafted = false
	game.camellia_mantle_node.visible = false
	check(game.load_game(), "carregar pomar das gardenias funciona")
	check(game.gardenia_stage == 3 and game.guild_rank == "Iota" and game.has_gardenia_heart, "save/load preserva Iota e coracao")
	check(game.gardenia_feathers == 3, "save/load preserva penas de gardenia")
	check(game.camellia_mantle_crafted and game.camellia_mantle_node.visible, "save/load preserva manto visivel")
	game.gardenia_stage = 1
	game.peacock_kills = 1
	game.gardenia_boss_killed = false
	game.gardenia_chest_open = false
	game.has_gardenia_heart = false
	game.player.position = game._wpos(Vector3(84, 0.1, -58))
	check(game.save_game(), "salvar meio da missao das gardenias funciona")
	check(game.load_game(), "carregar meio da missao das gardenias funciona")
	var gardenia_birds_left := 0
	var gardenia_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "gardenia_peacock":
			gardenia_birds_left += 1
		if e["kind"] == "gardenia_boss":
			gardenia_bosses_left += 1
	check(gardenia_birds_left == 2 and gardenia_bosses_left == 1, "load recria guardioes restantes do Pomar das Gardenias")
	check(absf(game.player.position.x - 462.0) < 27.5 and game.player.position.z < -286.0, "load preserva posicao no leste")
	game.gardenia_stage = 3
	game.guild_rank = "Iota"
	game.has_gardenia_heart = true
	game.gardenia_boss_killed = true
	game.gardenia_chest_open = true



	# --- Diadema de Penas de Gardenia + Recanto das Figueiras / patente Capa ---
	game.gardenia_diadem_crafted = false
	game.gardenia_diadem_node.visible = false
	game.figueira_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Diadema de Penas de Gardênia"), "objetivo aponta bancada para diadema apos Iota")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do diadema fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Iota")
	game.gardenia_feathers = 1
	check(not game.craft_item("diadema_penas_gardenia"), "bancada recusa diadema sem 2 penas de gardenia")
	game.gardenia_feathers = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_diadem: float = game.weapon_damage
	var hp_before_diadem: float = game.max_hp
	check(game.craft_item("diadema_penas_gardenia"), "bancada fabrica diadema de penas de gardenia")
	check(game.gardenia_feathers == 1 and game.crystal_shards == 1 and game.coins == 9999 - 3000, "diadema consome 2 penas, 1 fragmento e 3000 moedas")
	check(game.weapon_damage == dmg_before_diadem + 25.0 and game.max_hp == hp_before_diadem + 130.0, "diadema da +25 de dano e +130 de vida maxima")
	check(game.gardenia_diadem_crafted and game.gardenia_diadem_node.visible, "diadema equipado e visivel na cabeca")
	check(not game.craft_item("diadema_penas_gardenia"), "bancada nao fabrica diadema duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com o diadema")
	game._update_objective()
	check(game._objective_text().contains("Arara Ancestral"), "objetivo anuncia missao apos Iota e diadema")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao das figueiras fica no quadro da Guilda")
	game.accept_figueira_mission()
	check(game.figueira_stage == 1, "missao das figueiras aceita apos Iota")
	var figueira_birds := 0
	var figueira_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "figueira_macaw":
			figueira_birds += 1
			check(float(e["hp"]) == 4250.0, "arara de figueira nasce com 4250 de vida")
		if e["kind"] == "figueira_boss":
			figueira_boss = e
	check(figueira_birds == 3, "missao nasce com 3 araras de figueira")
	check(not figueira_boss.is_empty() and float(figueira_boss["hp"]) == 29800.0, "arara ancestral nasce com 29800 de vida")
	check(game._objective_text().contains("Recanto das Figueiras"), "objetivo aponta Recanto das Figueiras")
	check(game._objective_pos() == game._wpos(Vector3(96, 0, 40)), "marcador fica no Recanto das Figueiras")
	game.open_figueira_chest()
	check(not game.figueira_chest_open, "bau selado com arara ancestral viva")
	var poi_cq_coins_before_figueira: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "figueira_macaw":
			game.kill_enemy(e)
	check(game.macaw_kills == 3 and game.coins == poi_cq_coins_before_figueira + 3 * 720, "araras contam e pagam 720 cada")
	game.hp = 1000.0
	game.player.position = (figueira_boss["node"] as Node3D).position
	game.start_boss_windup(figueira_boss)
	check((figueira_boss["indicator"] as MeshInstance3D).visible, "vendaval de penas mostra circulo telegrafado")
	game.resolve_boss_slam(figueira_boss)
	check(absf(game.hp - (1000.0 - 200.8125 * (1.0 - game.level_defense_pct()))) < 0.01, "vendaval acerta no circulo (-350 reduzido)")
	game.hp = 1000.0
	game.player.position = (figueira_boss["node"] as Node3D).position
	game.start_boss_windup(figueira_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(figueira_boss)
	check(game.hp == 1000.0, "sair do circulo evita o vendaval de penas")
	check(not (figueira_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto do vendaval")
	game.kill_enemy(figueira_boss)
	check(game.figueira_boss_killed and game.figueira_feathers == 3, "arara ancestral deixa 3 penas de arara")
	var poi_cq_coins_before_figueira_chest: int = game.coins
	var big_before_figueira: int = game.big_potions
	game.open_figueira_chest()
	check(game.has_figueira_heart and game.coins == poi_cq_coins_before_figueira_chest + 5700, "bau entrega Coracao das Figueiras e 5700")
	check(game.big_potions == big_before_figueira + 2 and game.figueira_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.figueira_heart_node.visible, "coracao das figueiras some do bau")
	var poi_cq_coins_before_figueira_done: int = game.coins
	var big_before_figueira_done: int = game.big_potions
	var elixirs_before_figueira: int = game.elixirs
	game.complete_figueira_mission()
	check(game.guild_rank == "Capa", "entrega sobe patente para Capa")
	check(game.coins == poi_cq_coins_before_figueira_done + 13200 and game.big_potions == big_before_figueira_done + 2 and game.elixirs == elixirs_before_figueira + 2, "missao paga 13200, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Iota")
	var inv_figueira := "\n".join(game.inventory_items())
	check(inv_figueira.contains("Coração das Figueiras"), "inventario lista coracao das figueiras")
	check(inv_figueira.contains("Penas de arara"), "inventario lista penas de arara")
	check(inv_figueira.contains("Diadema de Penas de Gardênia equipado"), "inventario lista diadema equipado")
	check(game.save_game(), "salvar recanto das figueiras funciona")
	game.figueira_stage = 0
	game.guild_rank = "Iota"
	game.has_figueira_heart = false
	game.figueira_feathers = 0
	game.gardenia_diadem_crafted = false
	game.gardenia_diadem_node.visible = false
	check(game.load_game(), "carregar recanto das figueiras funciona")
	check(game.figueira_stage == 3 and game.guild_rank == "Capa" and game.has_figueira_heart, "save/load preserva Capa e coracao")
	check(game.figueira_feathers == 3, "save/load preserva penas de arara")
	check(game.gardenia_diadem_crafted and game.gardenia_diadem_node.visible, "save/load preserva diadema visivel")
	game.figueira_stage = 1
	game.macaw_kills = 1
	game.figueira_boss_killed = false
	game.figueira_chest_open = false
	game.has_figueira_heart = false
	game.player.position = game._wpos(Vector3(96, 0.1, 40))
	check(game.save_game(), "salvar meio da missao das figueiras funciona")
	check(game.load_game(), "carregar meio da missao das figueiras funciona")
	var figueira_birds_left := 0
	var figueira_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "figueira_macaw":
			figueira_birds_left += 1
		if e["kind"] == "figueira_boss":
			figueira_bosses_left += 1
	check(figueira_birds_left == 2 and figueira_bosses_left == 1, "load recria guardioes restantes do Recanto das Figueiras")
	check(absf(game.player.position.x - 528.0) < 27.5 and game.player.position.z > 187.0, "load preserva posicao no leste")
	game.figueira_stage = 3
	game.guild_rank = "Capa"
	game.has_figueira_heart = true
	game.figueira_boss_killed = true
	game.figueira_chest_open = true

	# --- Asas de Arara Ancestral + Charco dos Cogumelos / patente Lambda ---
	game.macaw_wings_crafted = false
	game.macaw_wings_node.visible = false
	game.cogumelo_stage = 0
	game._update_objective()
	check(game._objective_text().contains("Asas de Arara Ancestral"), "objetivo aponta bancada para asas de arara apos Capa")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador das asas fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Capa")
	game.figueira_feathers = 1
	check(not game.craft_item("asas_arara_ancestral"), "bancada recusa asas sem 2 penas de arara")
	game.figueira_feathers = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_wings: float = game.weapon_damage
	var hp_before_wings: float = game.max_hp
	check(game.craft_item("asas_arara_ancestral"), "bancada fabrica asas de arara ancestral")
	check(game.figueira_feathers == 1 and game.crystal_shards == 1 and game.coins == 9999 - 3100, "asas consomem 2 penas, 1 fragmento e 3100 moedas")
	check(game.weapon_damage == dmg_before_wings + 26.0 and game.max_hp == hp_before_wings + 140.0, "asas dao +26 de dano e +140 de vida maxima")
	check(game.macaw_wings_crafted and game.macaw_wings_node.visible, "asas equipadas e visiveis nas costas")
	check(not game.craft_item("asas_arara_ancestral"), "bancada nao fabrica asas duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com as asas")
	game._update_objective()
	check(game._objective_text().contains("Rei Cogumelo Ancestral"), "objetivo anuncia missao apos Capa e asas")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao dos cogumelos fica no quadro da Guilda")
	game.accept_cogumelo_mission()
	check(game.cogumelo_stage == 1, "missao dos cogumelos aceita apos Capa")
	var cogumelo_guards := 0
	var cogumelo_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "cogumelo_guardian":
			cogumelo_guards += 1
			check(float(e["hp"]) == 4450.0, "cogumelo vagante nasce com 4450 de vida")
		if e["kind"] == "cogumelo_boss":
			cogumelo_boss = e
	check(cogumelo_guards == 3, "missao nasce com 3 cogumelos vagantes")
	check(not cogumelo_boss.is_empty() and float(cogumelo_boss["hp"]) == 30600.0, "rei cogumelo ancestral nasce com 30600 de vida")
	check(game._objective_text().contains("Charco dos Cogumelos"), "objetivo aponta Charco dos Cogumelos")
	check(game._objective_pos() == game._wpos(Vector3(-50, 0, 44)), "marcador fica no Charco dos Cogumelos")
	game.open_cogumelo_chest()
	check(not game.cogumelo_chest_open, "bau selado com rei cogumelo vivo")
	var poi_cq_coins_before_cogu: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "cogumelo_guardian":
			game.kill_enemy(e)
	check(game.mushroom_kills == 3 and game.coins == poi_cq_coins_before_cogu + 3 * 740, "cogumelos contam e pagam 740 cada")
	game.hp = 1000.0
	game.player.position = (cogumelo_boss["node"] as Node3D).position
	game.start_boss_windup(cogumelo_boss)
	check((cogumelo_boss["indicator"] as MeshInstance3D).visible, "explosao de esporos mostra circulo telegrafado")
	game.resolve_boss_slam(cogumelo_boss)
	check(absf(game.hp - (1000.0 - 206.55 * (1.0 - game.level_defense_pct()))) < 0.01, "explosao de esporos acerta no circulo (-360 reduzido)")
	game.hp = 1000.0
	game.player.position = (cogumelo_boss["node"] as Node3D).position
	game.start_boss_windup(cogumelo_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(cogumelo_boss)
	check(game.hp == 1000.0, "sair do circulo evita a explosao de esporos")
	check(not (cogumelo_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto dos esporos")
	game.kill_enemy(cogumelo_boss)
	check(game.cogumelo_boss_killed and game.cogumelo_spores == 3, "rei cogumelo ancestral deixa 3 esporos luminosos")
	var poi_cq_coins_before_cogu_chest: int = game.coins
	var big_before_cogu: int = game.big_potions
	game.open_cogumelo_chest()
	check(game.has_cogumelo_heart and game.coins == poi_cq_coins_before_cogu_chest + 5900, "bau entrega Coracao dos Cogumelos e 5900")
	check(game.big_potions == big_before_cogu + 2 and game.cogumelo_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.cogumelo_heart_node.visible, "coracao dos cogumelos some do bau")
	var poi_cq_coins_before_cogu_done: int = game.coins
	var big_before_cogu_done: int = game.big_potions
	var elixirs_before_cogu: int = game.elixirs
	game.complete_cogumelo_mission()
	check(game.guild_rank == "Lambda", "entrega sobe patente para Lambda")
	check(game.coins == poi_cq_coins_before_cogu_done + 13600 and game.big_potions == big_before_cogu_done + 2 and game.elixirs == elixirs_before_cogu + 2, "missao paga 13600, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Capa")
	var inv_cogu := "\n".join(game.inventory_items())
	check(inv_cogu.contains("Coração dos Cogumelos"), "inventario lista coracao dos cogumelos")
	check(inv_cogu.contains("Esporos luminosos"), "inventario lista esporos luminosos")
	check(inv_cogu.contains("Asas de Arara Ancestral equipadas"), "inventario lista asas equipadas")
	check(game.save_game(), "salvar charco dos cogumelos funciona")
	game.cogumelo_stage = 0
	game.guild_rank = "Capa"
	game.has_cogumelo_heart = false
	game.cogumelo_spores = 0
	game.macaw_wings_crafted = false
	game.macaw_wings_node.visible = false
	check(game.load_game(), "carregar charco dos cogumelos funciona")
	check(game.cogumelo_stage == 3 and game.guild_rank == "Lambda" and game.has_cogumelo_heart, "save/load preserva Lambda e coracao")
	check(game.cogumelo_spores == 3, "save/load preserva esporos luminosos")
	check(game.macaw_wings_crafted and game.macaw_wings_node.visible, "save/load preserva asas visiveis")
	game.cogumelo_stage = 1
	game.mushroom_kills = 1
	game.cogumelo_boss_killed = false
	game.cogumelo_chest_open = false
	game.has_cogumelo_heart = false
	game.player.position = game._wpos(Vector3(-50, 0.1, 44))
	check(game.save_game(), "salvar meio da missao dos cogumelos funciona")
	check(game.load_game(), "carregar meio da missao dos cogumelos funciona")
	var cogumelo_guards_left := 0
	var cogumelo_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "cogumelo_guardian":
			cogumelo_guards_left += 1
		if e["kind"] == "cogumelo_boss":
			cogumelo_bosses_left += 1
	check(cogumelo_guards_left == 2 and cogumelo_bosses_left == 1, "load recria guardioes restantes do Charco dos Cogumelos")
	check(absf(game.player.position.x + 275.0) < 27.5 and game.player.position.z > 209.0, "load preserva posicao no centro-oeste")
	game.cogumelo_stage = 3
	game.guild_rank = "Lambda"
	game.has_cogumelo_heart = true
	game.cogumelo_boss_killed = true
	game.cogumelo_chest_open = true

	# --- Manto de Esporos Luminosos + Clareira das Azaleias / patente Mu ---
	game.spore_mantle_crafted = false
	game.spore_mantle_node.visible = false
	game.cogumelo_stage = 3
	game.cogumelo_spores = 3
	game._update_objective()
	check(game._objective_text().contains("Manto de Esporos Luminosos"), "objetivo aponta bancada para manto de esporos apos Lambda")
	check(game._objective_pos() == game._wpos(Vector3(59.5, 0, 14.5)), "marcador do manto fica na bancada")
	check(game.beacon.visible, "feixe visivel para receita pos-Lambda")
	game.cogumelo_spores = 1
	check(not game.craft_item("manto_esporos"), "bancada recusa manto sem 2 esporos luminosos")
	game.cogumelo_spores = 3
	game.crystal_shards = 2
	game.coins = 9999
	var dmg_before_spore: float = game.weapon_damage
	var mp_before_spore: float = game.max_mp
	check(game.craft_item("manto_esporos"), "bancada fabrica manto de esporos luminosos")
	check(game.cogumelo_spores == 1 and game.crystal_shards == 1 and game.coins == 9999 - 3200, "manto consome 2 esporos, 1 fragmento e 3200 moedas")
	check(game.weapon_damage == dmg_before_spore + 27.0 and game.max_mp == mp_before_spore + 150.0, "manto da +27 de dano e +150 de mana maxima")
	check(game.spore_mantle_crafted and game.spore_mantle_node.visible, "manto equipado e visivel nas costas")
	check(not game.craft_item("manto_esporos"), "bancada nao fabrica manto duas vezes")
	check(game.craft_buttons.size() == 38, "bancada tem 38 receitas com o manto")
	game._update_objective()
	check(game._objective_text().contains("Veado Ancestral das Azaleias"), "objetivo anuncia missao apos Lambda e manto")
	check(game._objective_pos() == game._wpos(Vector3(5.2, 0, -91.5)), "marcador da missao das azaleias fica no quadro da Guilda")
	game.azaleia_antlers = 0
	game.accept_azaleia_mission()
	check(game.azaleia_stage == 1, "missao das azaleias aceita apos Lambda")
	var azaleia_guards := 0
	var azaleia_boss: Dictionary = {}
	for e in game.enemies:
		if e["kind"] == "azaleia_deer":
			azaleia_guards += 1
			check(float(e["hp"]) == 4650.0, "veado de azaleia nasce com 4650 de vida")
		if e["kind"] == "azaleia_boss":
			azaleia_boss = e
	check(azaleia_guards == 3, "missao nasce com 3 veados de azaleia")
	check(not azaleia_boss.is_empty() and float(azaleia_boss["hp"]) == 31600.0, "veado ancestral das azaleias nasce com 31600 de vida")
	check(game._objective_text().contains("Clareira das Azaleias"), "objetivo aponta Clareira das Azaleias")
	check(game._objective_pos() == game._wpos(Vector3(72, 0, 34)), "marcador fica na Clareira das Azaleias")
	game.open_azaleia_chest()
	check(not game.azaleia_chest_open, "bau selado com veado ancestral vivo")
	var poi_cq_coins_before_aza: int = game.coins
	for e in game.enemies.duplicate():
		if e["kind"] == "azaleia_deer":
			game.kill_enemy(e)
	check(game.azaleia_kills == 3 and game.coins == poi_cq_coins_before_aza + 3 * 760, "veados contam e pagam 760 cada")
	game.hp = 1000.0
	game.player.position = (azaleia_boss["node"] as Node3D).position
	game.start_boss_windup(azaleia_boss)
	check((azaleia_boss["indicator"] as MeshInstance3D).visible, "pisada floral mostra circulo telegrafado")
	game.resolve_boss_slam(azaleia_boss)
	check(absf(game.hp - (1000.0 - 212.2875 * (1.0 - game.level_defense_pct()))) < 0.01, "pisada floral acerta no circulo (-370 reduzido)")
	game.hp = 1000.0
	game.player.position = (azaleia_boss["node"] as Node3D).position
	game.start_boss_windup(azaleia_boss)
	game.player.position += Vector3(30, 0, 0)
	game.resolve_boss_slam(azaleia_boss)
	check(game.hp == 1000.0, "sair do circulo evita a pisada floral")
	check(not (azaleia_boss["indicator"] as MeshInstance3D).visible, "circulo some apos impacto da pisada")
	game.kill_enemy(azaleia_boss)
	check(game.azaleia_boss_killed and game.azaleia_antlers == 3, "veado ancestral deixa 3 chifres de azaleia")
	var poi_cq_coins_before_aza_chest: int = game.coins
	var big_before_aza: int = game.big_potions
	game.open_azaleia_chest()
	check(game.has_azaleia_heart and game.coins == poi_cq_coins_before_aza_chest + 6100, "bau entrega Coracao das Azaleias e 6100")
	check(game.big_potions == big_before_aza + 2 and game.azaleia_stage == 2, "bau entrega 2 pocoes e avanca")
	check(not game.azaleia_heart_node.visible, "coracao das azaleias some do bau")
	var poi_cq_coins_before_aza_done: int = game.coins
	var big_before_aza_done: int = game.big_potions
	var elixirs_before_aza: int = game.elixirs
	game.complete_azaleia_mission()
	check(game.guild_rank == "Mu", "entrega sobe patente para Mu")
	check(game.coins == poi_cq_coins_before_aza_done + 14000 and game.big_potions == big_before_aza_done + 2 and game.elixirs == elixirs_before_aza + 2, "missao paga 14000, 2 pocoes e 2 elixires")
	check(game.level == 100, "nivel 100 mantido apos missao pos-Lambda")
	var inv_aza := "\n".join(game.inventory_items())
	check(inv_aza.contains("Coração das Azaleias"), "inventario lista coracao das azaleias")
	check(inv_aza.contains("Chifres de azaleia"), "inventario lista chifres de azaleia")
	check(inv_aza.contains("Manto de Esporos Luminosos equipado"), "inventario lista manto de esporos equipado")
	check(game.save_game(), "salvar clareira das azaleias funciona")
	game.azaleia_stage = 0
	game.guild_rank = "Lambda"
	game.has_azaleia_heart = false
	game.azaleia_antlers = 0
	game.spore_mantle_crafted = false
	game.spore_mantle_node.visible = false
	check(game.load_game(), "carregar clareira das azaleias funciona")
	check(game.azaleia_stage == 3 and game.guild_rank == "Mu" and game.has_azaleia_heart, "save/load preserva Mu e coracao")
	check(game.azaleia_antlers == 3, "save/load preserva chifres de azaleia")
	check(game.spore_mantle_crafted and game.spore_mantle_node.visible, "save/load preserva manto visivel")
	game.azaleia_stage = 1
	game.azaleia_kills = 1
	game.azaleia_boss_killed = false
	game.azaleia_chest_open = false
	game.has_azaleia_heart = false
	game.player.position = game._wpos(Vector3(72, 0.1, 34))
	check(game.save_game(), "salvar meio da missao das azaleias funciona")
	check(game.load_game(), "carregar meio da missao das azaleias funciona")
	var azaleia_guards_left := 0
	var azaleia_bosses_left := 0
	for e in game.enemies:
		if e["kind"] == "azaleia_deer":
			azaleia_guards_left += 1
		if e["kind"] == "azaleia_boss":
			azaleia_bosses_left += 1
	check(azaleia_guards_left == 2 and azaleia_bosses_left == 1, "load recria guardioes restantes da Clareira das Azaleias")
	check(absf(game.player.position.x - 396.0) < 27.5 and game.player.position.z > 154.0, "load preserva posicao no sudeste-central")
	game.azaleia_stage = 3
	game.guild_rank = "Mu"
	game.has_azaleia_heart = true
	game.azaleia_boss_killed = true
	game.azaleia_chest_open = true

	# --- otimizacao mobile: culling por distancia ---
	check(game.cull_entries.size() > 1000, "culling classifica a decoracao estatica do mundo")
	game.player.position = game._wpos(Vector3(0, 0.1, 20))
	game.update_region_culling(true)
	var stats_spawn: Dictionary = game.culling_stats()
	check(int(stats_spawn["culled"]) > 0, "regioes distantes saem da renderizacao no spawn")
	check(int(stats_spawn["visible_meshes"]) < int(stats_spawn["meshes"]), "malhas visiveis caem com culling ativo")
	game.stage = 0
	game._update_objective()
	game.update_region_culling(true)
	check(game.beacon.visible and game.player.visible, "culling nao esconde objetivo nem jogador")
	game.stage = 10
	game._update_objective()
	var enemy_culled := false
	for entry in game.cull_entries:
		for e in game.enemies:
			if entry["node"] == e["node"]:
				enemy_culled = true
	check(not enemy_culled, "culling nao classifica inimigos")
	game.herb_nodes[0].visible = false
	game.player.position = game.herb_nodes[0].position + Vector3(0, 0.1, 2)
	game.update_region_culling(true)
	check(not game.herb_nodes[0].visible, "culling nao reexibe coletavel ja pego")
	game.player.position = game._wpos(Vector3(0, 0.1, -80))
	game.update_region_culling(true)
	var stats_city: Dictionary = game.culling_stats()
	check(int(stats_city["culled"]) > 0 and int(stats_city["visible_meshes"]) < int(stats_city["meshes"]), "culling ativo tambem na cidade")
	game.player.position = game._wpos(Vector3(-54, -29.9, 0))
	game.update_region_culling(true)
	var stats_dungeon: Dictionary = game.culling_stats()
	check(int(stats_dungeon["culled"]) > 0 and int(stats_dungeon["visible_meshes"]) < int(stats_dungeon["meshes"]), "culling separa masmorra subterranea da superficie")
	game.player.position = game._wpos(Vector3(0, 0.1, 20))
	game.update_region_culling(true)

	# --- guilda fechada: interior, atendente e aventureiros vivos ---
	check(game.guild_adventurer_count >= 10, "guilda e praca tem aventureiros/moradores vivos")
	var has_attendant := false
	var has_guild_enter := false
	var has_guild_exit := false
	for it in game.interactables:
		if it["id"] == "guild_attendant":
			has_attendant = true
		if it["id"] == "guild_enter":
			has_guild_enter = true
		if it["id"] == "guild_exit":
			has_guild_exit = true
	check(has_attendant and has_guild_enter and has_guild_exit, "interacoes da guilda existem (porta, saida, atendente)")
	game.enter_guild()
	check(game.player.position.y < -50.0, "entrar na guilda leva ao interior fechado")
	game.exit_guild()
	check(game.player.position.y > -5.0, "sair da guilda volta para a cidade")
	game.stage = 5 # STAGE_ACCEPT_MISSION
	game._talk_attendant()
	check(game.stage == 6, "atendente do balcao entrega missao nova")
	game.stage = 7 # STAGE_RETURN_GUILD
	var coins_guild: int = game.coins
	game._talk_attendant()
	check(game.coins > coins_guild and game.stage == 8, "atendente do balcao recebe missao concluida")
	game.enter_guild()
	check(game.save_game("user://test_guild_save.json"), "save dentro da guilda funciona")
	check(game.load_game("user://test_guild_save.json"), "load dentro da guilda funciona")
	game.exit_guild()
	check(game.grass_instance_count > 3000, "grama e flores 3D espalhadas com instanciamento (%d)" % game.grass_instance_count)


	# --- sistemas: folego/esquiva/bloqueio/status/poderes/mana/mapas ---
	game.stamina = 100.0
	game.dodge_timer = 0.0
	game.dodge_cooldown = 0.0
	game.set_blocking(false)
	check(game.try_dodge(Vector3(1, 0, 0)), "esquiva consome folego e funciona")
	check(game.stamina == 75.0 and game.dodge_timer > 0.0, "esquiva custa 25 de folego")
	var hp_dodge: float = game.hp
	game.hurt_cooldown = 0.0
	game._hurt_player(50.0)
	check(game.hp == hp_dodge, "esquiva perfeita anula o dano")
	game.dodge_timer = 0.0
	game.stamina = 10.0
	check(not game.try_dodge(Vector3(1, 0, 0)), "esquiva falha sem folego")
	game.stamina = 100.0
	game.hp = game.max_hp
	game.set_blocking(true)
	game.hurt_cooldown = 0.0
	game._hurt_player(40.0)
	var blocked_loss: float = game.max_hp - game.hp
	check(game.stamina < 100.0, "bloqueio drena folego ao apanhar")
	game.set_blocking(false)
	game.hp = game.max_hp
	game.hurt_cooldown = 0.0
	game._hurt_player(40.0)
	var open_loss: float = game.max_hp - game.hp
	check(blocked_loss > 0.0 and blocked_loss < open_loss * 0.5, "bloqueio reduz o dano recebido")
	# status em inimigo: queimadura/veneno tiram vida; lentidao reduz fator
	var st_enemy: Dictionary = {}
	var st_hp := 0.0
	for e in game.enemies:
		if float(e["hp"]) > 50.0:
			st_enemy = e
			st_hp = float(e["hp"])
			break
	check(not st_enemy.is_empty(), "inimigo alvo para testes de status existe")
	if not st_enemy.is_empty():
		game.apply_enemy_status(st_enemy, "burn", 3.0)
		check(float(st_enemy.get("burn_t", 0.0)) > 0.0, "queimadura aplicada no inimigo")
		game._tick_enemy_status(st_enemy, 1.0)
		check(absf(float(st_enemy["hp"]) - (st_hp - 5.0)) < 0.01, "queimadura tira 5 de vida por segundo")
		game.apply_enemy_status(st_enemy, "slow", 2.0)
		check(game._enemy_slow_factor(st_enemy) < 1.0, "lentidao reduz a velocidade do inimigo")
		game.apply_enemy_status(st_enemy, "poison", 3.0)
		var hp_before_poison: float = float(st_enemy["hp"])
		game._tick_enemy_status(st_enemy, 1.0)
		check(float(st_enemy["hp"]) < hp_before_poison, "veneno tira vida do inimigo ao longo do tempo")
	# status no jogador: veneno/queimadura/lentidao tickam
	game.hp = game.max_hp
	game.player_poison_t = 4.0
	var hp_before_ptick: float = game.hp
	game._tick_player_status(1.0)
	check(absf(game.hp - (hp_before_ptick - 4.0)) < 0.01, "veneno no jogador tira 4 de vida por segundo")
	game.player_burn_t = 3.0
	game.hp = game.max_hp
	game._tick_player_status(1.0)
	check(game.hp < game.max_hp, "queimadura no jogador tira vida")
	game.player_burn_t = 0.0
	game.player_poison_t = 0.0
	check(game.player_status_text() == "", "sem efeitos ativos, texto de status fica vazio")
	# poderes: cooldown, custo e tiers por classe
	game.level = 1
	check(game._ability_tier() == 1, "poder comeca no tier 1")
	game.level = 100
	check(game._ability_tier() == 5, "poder chega ao tier 5 no nivel 100")
	game.level = 50
	game.player_class = "guerreiro"
	game.ability_cooldown = 0.0
	game.mp = 100.0
	game.player.position = game._wpos(Vector3(0, 0.1, 20))
	game.ability()
	check(game.mp == 90.0, "habilidade do guerreiro custa 10 de mana")
	check(game.ability_cooldown == 6.0 and not game.ability_ready(), "habilidade entra em cooldown de 6s")
	game.ability()
	check(game.mp == 90.0, "habilidade em cooldown nao gasta mana")
	game.ability_cooldown = 0.0
	check(game.ability_ready(), "habilidade volta a ficar pronta")
	game.player_class = "mago"
	var mage_info: Dictionary = game.ability_info()
	check(float(mage_info["cost"]) == 16.0 and float(mage_info["cooldown"]) == 5.0, "mago: custo 16 e cooldown 5s")
	game.player_class = "assassino"
	var asn_info: Dictionary = game.ability_info()
	check(float(asn_info["cost"]) == 8.0 and float(asn_info["cooldown"]) == 4.0, "assassino: custo 8 e cooldown 4s")
	# mana: curva de maxima, regeneracao por nivel/classe/combate e pocao
	check(game._max_mp_at_level(1, "mago", 0) == 90.0, "mana maxima do mago no nivel 1 = 90")
	check(game._max_mp_at_level(50, "mago", 0) == 384.0, "mana maxima do mago no nivel 50 = 384")
	check(game._max_mp_at_level(100, "mago", 0) == 684.0, "mana maxima do mago no nivel 100 = 684")
	check(game._max_mp_at_level(100, "guerreiro", 5) == 694.0, "mana maxima do guerreiro nv100 com loja = 694")
	game.level = 1
	game.player_class = "guerreiro"
	game.last_combat_at = -100.0
	var regen_nv1: float = game._mana_regen_rate()
	game.level = 50
	var regen_nv50: float = game._mana_regen_rate()
	check(regen_nv50 > regen_nv1, "regeneracao de mana cresce com o nivel")
	game.player_class = "mago"
	var regen_mage: float = game._mana_regen_rate()
	game.player_class = "guerreiro"
	check(regen_mage > regen_nv50, "mago regenera mana mais rapido que o guerreiro")
	game.player.position = game._wpos(Vector3(0, 0.1, -72))
	game.spawn_wild_enemy("rat", Vector3(2, 0, -72))
	game.last_combat_at = game.time_alive
	check(game._mana_regen_rate() < regen_nv50, "regeneracao cai em combate")
	game.last_combat_at = -100.0
	game.mana_potions = 1
	game.mp = game.max_mp - 10.0
	game.use_mana_potion()
	check(game.mana_potions == 0 and game.mp == game.max_mp, "pocao de mana restaura ate o teto")
	game.coins += 500
	check(game.buy_item("pocao_mana") and game.mana_potions == 1, "loja vende pocao de mana")
	# descanso no Cristal restaura vida/mana/folego e limpa status
	game.hp = 1.0
	game.mp = 0.0
	game.stamina = 0.0
	game.player_poison_t = 5.0
	game.player.position = game._wpos(Vector3(-5.5, 0.1, -91))
	game._interact()
	check(game.hp == game.max_hp and game.mp == game.max_mp and game.stamina == game.max_stamina, "Cristal de Salvamento descansa e restaura tudo")
	check(game.player_poison_t == 0.0, "descanso limpa efeitos de status")
	# mapas completos: regioes unicas, dentro do mundo, com interiores e bussola
	var giant_regs: Array = game.map_regions()
	check(giant_regs.size() >= 46, "mapa lista todas as regioes (%d)" % giant_regs.size())
	var reg_names := {}
	var regs_ok := true
	for r in giant_regs:
		var c: Vector3 = r[0]
		if c.x < -560.0 or c.x > 560.0 or c.z < -760.0 or c.z > 660.0:
			regs_ok = false
		if reg_names.has(String(r[3])):
			regs_ok = false
		reg_names[String(r[3])] = true
	check(regs_ok, "regioes do mapa sao unicas e ficam dentro do mundo")
	check(reg_names.has("Cidade de Lúmina") and reg_names.has("Floresta do Despertar"), "mapa nomeia cidade e floresta inicial")
	game.stage = 6
	game.player.position = game._wpos(Vector3(0, 0.1, 20))
	check(game._objective_compass_text().contains("Objetivo"), "bussola aponta o objetivo atual com distancia")
	# save/load dos sistemas novos
	game.stamina = 42.0
	game.mana_potions = 3
	check(game.save_game("user://test_sistemas_save.json"), "salvar sistemas funciona")
	game.stamina = 0.0
	game.mana_potions = 0
	check(game.load_game("user://test_sistemas_save.json"), "carregar sistemas funciona")
	check(game.stamina == 42.0 and game.mana_potions == 3, "save/load preserva folego e pocoes de mana")


	# --- estruturas, dungeons escondidas, controles e variedade de inimigos ---
	var hidden_ids := {}
	for it in game.interactables:
		hidden_ids[String(it["id"])] = it
	check(hidden_ids.has("crypt_enter") and hidden_ids.has("burrow_enter") and hidden_ids.has("tower_loot") and hidden_ids.has("campfire") and hidden_ids.has("altar"), "estruturas e entradas escondidas existem")
	# torre: saque unico
	var coins_tower: int = game.coins
	game.player.position = game._wpos(Vector3(66, 0.1, -59.8))
	game._interact()
	check(game.coins > coins_tower and game.tower_loot_taken, "bau da Torre de Vigia da recompensa")
	var coins_tower2: int = game.coins
	game._interact()
	check(game.coins == coins_tower2, "bau da torre nao paga duas vezes")
	# fogueira e altar descansam
	game.hp = 1.0
	game.mp = 0.0
	game.player.position = game._wpos(Vector3(-24, 0.1, 30))
	game._interact()
	check(game.hp == game.max_hp and game.mp == game.max_mp, "fogueira do acampamento descansa e restaura")
	game.hp = 1.0
	game.player.position = game._wpos(Vector3(-44, 0.1, -81.6))
	game._interact()
	check(game.hp == game.max_hp, "Altar Antigo restaura com a bencao")
	# cripta escondida: entrar, guardas, bau selado, limpar, abrir, sair, save dentro
	game.enter_crypt()
	check(game.player.position.y < -80.0 and game.crypt_found, "entrar na Cripta Escondida leva ao subterraneo")
	var crypt_guards: Array = []
	for e in game.enemies:
		if e["kind"] == "crypt_guard":
			crypt_guards.append(e)
	check(crypt_guards.size() >= 3, "cripta tem guardas mortos-vivos (%d)" % crypt_guards.size())
	var coins_crypt: int = game.coins
	game.open_crypt_chest()
	check(game.coins == coins_crypt and not game.crypt_chest_open, "bau da cripta selado com guardas vivos")
	for e in crypt_guards:
		game.damage_enemy(e, 9999.0)
	check(game.crypt_kills == 3, "guardas da cripta derrotados contam")
	game.open_crypt_chest()
	check(game.crypt_chest_open and game.coins > coins_crypt, "bau da cripta abre e recompensa")
	check(game.save_game("user://test_crypt_save.json"), "save dentro da cripta funciona")
	game.exit_crypt()
	check(game.player.position.y > -5.0, "sair da cripta volta a superficie")
	check(game.load_game("user://test_crypt_save.json"), "load de dentro da cripta funciona")
	check(game.player.position.y < -80.0 and game.crypt_chest_open, "load preserva posicao na cripta e bau aberto")
	game.exit_crypt()
	# toca dos goblins
	game.enter_burrow()
	check(game.player.position.y < -110.0 and game.burrow_found, "entrar na Toca dos Goblins leva ao subterraneo")
	var burrow_goblins: Array = []
	for e in game.enemies:
		if e["kind"] == "burrow_goblin":
			burrow_goblins.append(e)
	check(burrow_goblins.size() >= 2, "toca tem goblins guardioes (%d)" % burrow_goblins.size())
	for e in burrow_goblins:
		game.damage_enemy(e, 9999.0)
	var coins_burrow: int = game.coins
	game.open_burrow_chest()
	check(game.burrow_chest_open and game.coins > coins_burrow, "bau da toca abre apos limpar os goblins")
	game.exit_burrow()
	check(game.player.position.y > -5.0, "sair da toca volta a superficie")
	# controles: ajuda, gamepad, mouse, foco de menus
	game.toggle_help()
	check(game.help_panel.visible, "tela de ajuda/controles abre")
	game.toggle_help()
	check(not game.help_panel.visible, "tela de ajuda/controles fecha")
	game.stamina = 100.0
	game.dodge_cooldown = 0.0
	game.dodge_timer = 0.0
	check(game.handle_gamepad_button(JOY_BUTTON_B, true) and game.stamina == 75.0, "controle: B faz dash/esquiva")
	game.dodge_timer = 0.0
	game.attack_cooldown = 0.0
	game.mp = game.max_mp
	game.handle_gamepad_button(JOY_BUTTON_X, true)
	check(game.attack_cooldown > 0.0, "controle: X ataca")
	game.touch_jump_queued = false
	game.handle_gamepad_button(JOY_BUTTON_A, true)
	check(game.touch_jump_queued, "controle: A pula")
	game.touch_jump_queued = false
	game.handle_gamepad_button(JOY_BUTTON_LEFT_SHOULDER, true)
	check(game.pad_blocking, "controle: LB segura o bloqueio")
	game.handle_gamepad_button(JOY_BUTTON_LEFT_SHOULDER, false)
	check(not game.pad_blocking, "controle: soltar LB para de bloquear")
	game.handle_gamepad_button(JOY_BUTTON_START, true)
	check(game.help_panel.visible, "controle: Start abre a ajuda")
	game.handle_gamepad_button(JOY_BUTTON_START, true)
	check(game._gamepad_move() == Vector2.ZERO, "sem controle conectado, analógico fica zero sem erro")
	game.cam_dist = 10.5
	game.handle_mouse_wheel(MOUSE_BUTTON_WHEEL_UP)
	check(game.cam_dist == 9.5, "mouse: rodinha aproxima a câmera")
	game.handle_mouse_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check(game.cam_dist == 10.5, "mouse: rodinha afasta a câmera")
	game.toggle_shop()
	check(game.shop_panel.visible and game.shop_buttons.size() >= 10, "loja abre com catalogo completo (touch/controle)")
	check(game.shop_buttons[0].has_focus(), "loja foca o primeiro item para D-pad/teclado")
	game.toggle_shop()
	check(game.touch_buttons.has("esquiva") and game.touch_buttons.has("defesa") and game.touch_buttons.has("ajuda") and game.touch_buttons.has("pocao_mana"), "interface mobile tem dash, defesa, ajuda e mana")
	# variedade de inimigos: arquétipos e comportamentos
	check(game.wild_enemy_count >= 13, "inimigos variados espalhados pelo mundo (%d)" % game.wild_enemy_count)
	game.player.position = game._wpos(Vector3(0, 0.1, -68))
	var rat_e: Dictionary = game.spawn_wild_enemy("rat", Vector3(1, 0, -70))
	check(String(rat_e["behavior"]) == "melee_fast" and float(rat_e["speed"]) > 5.0, "rato veloz: corpo a corpo rapido")
	var tank_e: Dictionary = game.spawn_wild_enemy("cyclops", Vector3(3, 0, -70))
	var tank_pos_before: Vector3 = (tank_e["node"] as Node3D).position
	game.damage_enemy(tank_e, 1.0)
	check((tank_e["node"] as Node3D).position.distance_to(tank_pos_before) < 0.2, "tanque resiste ao empurrao")
	var archer_e: Dictionary = game.spawn_wild_enemy("archer", Vector3(0, 0, -80))
	var proj_before: int = game.enemy_projectiles.size()
	game._enemy_shoot(archer_e)
	check(game.enemy_projectiles.size() == proj_before + 1, "arqueiro esqueleto atira projetil")
	game.hp = game.max_hp
	game.hurt_cooldown = 0.0
	game.dodge_timer = 0.0
	game.set_blocking(false)
	var hp_before_shot: float = game.hp
	for i in 40:
		game._update_enemy_projectiles(0.1)
	check(game.hp < hp_before_shot, "projetil inimigo acerta o jogador")
	var ghost_e: Dictionary = game.spawn_wild_enemy("ghost", Vector3(2, 0, -72))
	check(String(ghost_e["behavior"]) == "summoner", "fantasma invocador existe")
	var bomber_e: Dictionary = game.spawn_wild_enemy("mushroom", Vector3(0.5, 0, -68.5))
	game.hp = game.max_hp
	game.hurt_cooldown = 0.0
	var hp_before_boom: float = game.hp
	game._update_enemies(0.1)
	game._update_enemies(0.9)
	check(game.hp < hp_before_boom, "cogumelo explosivo explode perto do jogador")
	var spider_e: Dictionary = game.spawn_wild_enemy("spider", Vector3(1, 0, -69))
	game.hp = game.max_hp
	game.hurt_cooldown = 0.0
	game.player_poison_t = 0.0
	game._hurt_player(5.0, "wild_spider")
	check(game.player_poison_t > 0.0, "aranha venenosa envenena o jogador")
	game.player_poison_t = 0.0
	var wasp_e: Dictionary = game.spawn_wild_enemy("wasp", Vector3(2, 0, -69))
	check(String(wasp_e["behavior"]) == "flyer", "vespa voadora existe")
	game._update_enemies(0.1)
	check((wasp_e["node"] as Node3D).position.y > 0.5, "vespa voa acima do chao")
	var elite_e: Dictionary = game.spawn_wild_enemy("demon", Vector3(4, 0, -72), true)
	check(bool(elite_e["elite"]) and float(elite_e["max_hp"]) > 1000.0 and String(elite_e["name"]).contains("Elite"), "variante elite tem atributos e nome proprios")
	var coins_elite: int = game.coins
	game.damage_enemy(elite_e, 99999.0)
	check(game.coins >= coins_elite + 120, "elite derrotado paga bonus de moedas")
	game.combo_count = 0
	game.damage_enemy(rat_e, 1.0)
	check(game.combo_count == 1 and game.damage_numbers.size() >= 1, "acerto gera combo e numero de dano flutuante")

	# animais com modelos reais animados (Kenney Cube Pets, CC0)
	var wolf_t: Dictionary = game._spawn_wolf(Vector3(0, 0, -60))
	check(_visible_meshes(wolf_t["node"]) >= 1, "lobo usa modelo animado Cube Pets")
	var snow_t: Dictionary = game._spawn_snow_wolf(Vector3(2, 0, -60))
	check(_visible_meshes(snow_t["node"]) >= 1, "lobo da neve usa modelo animado")
	var jag_t: Dictionary = game._spawn_jungle_jaguar(Vector3(4, 0, -60))
	check(_visible_meshes(jag_t["node"]) >= 1, "onca da selva usa modelo de tigre animado")
	var fox_t: Dictionary = game._spawn_prism_fox(Vector3(6, 0, -60))
	check(_visible_meshes(fox_t["node"]) >= 1, "raposa de prisma usa modelo de raposa animado")
	var macaw_t: Dictionary = game._spawn_figueira_guardian(Vector3(8, 0, -60))
	check(_visible_meshes(macaw_t["node"]) >= 1, "arara usa modelo de papagaio animado")
	var hum_t: Dictionary = game._spawn_dahlia_guardian(Vector3(10, 0, -60))
	check(_visible_meshes(hum_t["node"]) >= 1, "beija-flor usa modelo de ave animado")
	var tou_t: Dictionary = game._spawn_ipe_guardian(Vector3(12, 0, -60))
	check(_visible_meshes(tou_t["node"]) >= 1, "tucano usa modelo de papagaio escuro animado")
	var jagu_t: Dictionary = game._spawn_hydrangea_guardian(Vector3(14, 0, -60))
	check(_visible_meshes(jagu_t["node"]) >= 1, "jaguatirica usa modelo de gato animado")
	# gruta escondida da costa: entrar, guardas, bau selado, limpar, abrir, save dentro
	game.enter_grotto()
	check(game.player.position.y < -140.0 and game.grotto_found, "entrar na Gruta Escondida leva ao subterraneo")
	var grotto_guards: Array = []
	for e in game.enemies:
		if e["kind"] == "grotto_guard":
			grotto_guards.append(e)
	check(grotto_guards.size() >= 2, "gruta tem caranguejos guardas (%d)" % grotto_guards.size())
	var coins_grotto: int = game.coins
	game.open_grotto_chest()
	check(game.coins == coins_grotto and not game.grotto_chest_open, "bau da gruta selado com guardas vivos")
	for e in grotto_guards:
		game.damage_enemy(e, 9999.0)
	check(game.grotto_kills == 2, "guardas da gruta derrotados contam")
	game.open_grotto_chest()
	check(game.grotto_chest_open and game.coins > coins_grotto, "bau da gruta abre e recompensa")
	check(game.save_game("user://test_grotto_save.json"), "save dentro da gruta funciona")
	game.exit_grotto()
	check(game.player.position.y > -5.0, "sair da gruta volta a superficie")
	check(game.load_game("user://test_grotto_save.json"), "load de dentro da gruta funciona")
	check(game.player.position.y < -140.0 and game.grotto_chest_open, "load preserva posicao na gruta e bau aberto")
	game.exit_grotto()
	# esconderijo da cachoeira
	game.enter_falls()
	check(game.player.position.y < -170.0 and game.falls_found, "entrar no Esconderijo da Cachoeira leva ao subterraneo")
	var falls_guards: Array = []
	for e in game.enemies:
		if e["kind"] == "falls_guard":
			falls_guards.append(e)
	check(falls_guards.size() >= 2, "esconderijo tem guardas (%d)" % falls_guards.size())
	var coins_falls: int = game.coins
	game.open_falls_chest()
	check(game.coins == coins_falls and not game.falls_chest_open, "bau do esconderijo selado com guardas vivos")
	for e in falls_guards:
		game.damage_enemy(e, 9999.0)
	check(game.falls_kills == 2, "guardas do esconderijo derrotados contam")
	game.open_falls_chest()
	check(game.falls_chest_open and game.coins > coins_falls, "bau do esconderijo abre e recompensa")
	game.exit_falls()
	check(game.player.position.y > -5.0, "sair do esconderijo volta a superficie")
	# mapa: rotulos sem sobreposicao e dentro do retangulo
	var map_rect := Rect2(Vector2(28, 58), Vector2(1224, 624))
	var layout: Array = game._map_label_layout(map_rect)
	check(layout.size() == game.map_regions().size(), "mapa mantem todas as regioes (%d rotulos)" % layout.size())
	var overlaps := 0
	var outside := 0
	var displaced := 0
	for i in layout.size():
		var ra: Rect2 = layout[i]["rect"]
		if ra.position.x < map_rect.position.x or ra.position.y < map_rect.position.y or ra.end.x > map_rect.end.x or ra.end.y > map_rect.end.y:
			outside += 1
		if absf((layout[i]["pos"] as Vector2).y - ((layout[i]["c"] as Vector2).y + 6.0)) > 6.0 or absf((layout[i]["pos"] as Vector2).x - ((layout[i]["c"] as Vector2).x - ra.size.x / 2.0)) > 8.0:
			displaced += 1
		for j in range(i + 1, layout.size()):
			if ra.intersects(layout[j]["rect"]):
				overlaps += 1
	check(overlaps == 0, "rotulos do mapa nao se sobrepoem (%d pares)" % overlaps)
	check(outside == 0, "rotulos do mapa dentro do retangulo (%d fora)" % outside)
	var placed_rects: Array = []
	for lay in layout:
		placed_rects.append(lay["rect"])
	var inner: Array = game._map_interior_placements(map_rect, placed_rects)
	var inner_clash := 0
	for i in inner.size():
		for pr in placed_rects:
			if (inner[i]["rect"] as Rect2).intersects(pr):
				inner_clash += 1
		for j in range(i + 1, inner.size()):
			if (inner[i]["rect"] as Rect2).intersects(inner[j]["rect"]):
				inner_clash += 1
	check(inner.size() >= 6, "mapa tem rotulos de interiores (%d)" % inner.size())
	check(inner_clash == 0, "rotulos de interiores nao sobrepoem regioes (%d)" % inner_clash)
	print("MAPA rotulos deslocados: %d de %d" % [displaced, layout.size()])
	# contagem de malhas/instancias por regiao (relatorio, nao FPS)
	var counts: Dictionary = game.region_mesh_counts()
	var total_meshes := 0
	var total_instances := 0
	var regions_with_meshes := 0
	for k in counts.keys():
		var v: Dictionary = counts[k]
		total_meshes += int(v["meshes"])
		total_instances += int(v["instances"])
		if int(v["meshes"]) > 0:
			regions_with_meshes += 1
		print("REGIAO %s: malhas=%d instancias=%d" % [k, int(v["meshes"]), int(v["instances"])])
	check(counts.size() == game.map_regions().size() + 1, "contagem cobre todas as regioes + fora")
	check(total_meshes > 2000, "malhas de superficie contadas (%d)" % total_meshes)
	check(total_instances >= 3000, "instancias multimesh contadas (%d)" % total_instances)
	check(regions_with_meshes >= 40, "quase todas as regioes tem malhas (%d)" % regions_with_meshes)

	# --- dungeons por portais ---
	check(game.portal_defs.size() == 5, "cinco dungeons de portal no mapa")
	game.enter_portal_dungeon("cripta_profunda")
	check(game.player.position.y < -200.0 and game.active_portal_id == "cripta_profunda", "portal leva ao interior grande da dungeon")
	check(not (game.portal_exit_nodes["cripta_profunda"] as Node3D).visible, "portal de saida invisivel antes do objetivo")
	check(not game.exit_portal_dungeon("cripta_profunda") and game.player.position.y < -200.0, "sem sair antes de concluir o objetivo")
	var portal_enemies: Array = []
	for e in game.enemies:
		if String(e["kind"]).begins_with("portal_") and String(e["kind"]).ends_with("cripta_profunda"):
			portal_enemies.append(e)
	check(portal_enemies.size() == 5, "dungeon tem 4 guardas + chefe (%d)" % portal_enemies.size())
	for e in portal_enemies:
		game.damage_enemy(e, 99999.0)
	check(bool(game._portal_st("cripta_profunda").get("done", false)), "objetivo da dungeon concluido")
	check((game.portal_exit_nodes["cripta_profunda"] as Node3D).visible, "portal de saida aparece apos o objetivo")
	var coins_portal: int = game.coins
	game.open_portal_chest("cripta_profunda")
	check(game.coins > coins_portal, "bau da dungeon recompensa apos objetivo")
	check(game.exit_portal_dungeon("cripta_profunda") and game.player.position.y > -5.0, "portal de saida devolve ao mapa")
	check(game.player.position.distance_to(game._wpos(Vector3(26, 0.1, -40.6))) < 1.5, "saida volta ao ponto de entrada do portal")
	# --- classes novas ---
	game.player_class = ""
	var mp_before_necro: float = game.max_mp
	game.choose_class("necromante")
	check(game.player_class == "necromante" and game.max_mp > mp_before_necro, "necromante escolhe com mana extra")
	check(String(game.ability_info().get("name", "")) == "Invocar Esqueletos", "necromante tem magia propria")
	game.mp = game.max_mp
	game.ability_cooldown = 0.0
	game.player_visual.rotation.y = 0.0
	game.ability()
	check(game.allies.size() >= 1, "necromante invoca esqueleto servo (%d)" % game.allies.size())
	var ally_target: Dictionary = game._spawn_skeleton(game.player.position + game._player_forward() * 5.0)
	ally_target["hp"] = 10000.0
	ally_target["max_hp"] = 10000.0
	(game.allies[0]["node"] as Node3D).position = (ally_target["node"] as Node3D).position + Vector3(1.5, 0, 0)
	game._update_allies_traps_shield(1.0)
	check(float(ally_target["hp"]) < 10000.0, "servo esqueleto luta pelo necromante")
	game.hp = game.max_hp - 40.0
	var hp_before_drain: float = game.hp
	game.attack_cooldown = 0.0
	game.attack()
	for i in 30:
		game._update_projectiles(0.05)
	check(game.hp > hp_before_drain, "ataque necromante drena vida")
	# save/load dentro de portal com classe nova
	game.enter_portal_dungeon("mares_abissais")
	check(game.save_game("user://test_portal_save.json"), "save dentro da dungeon de portal funciona")
	game.player.position = game._wpos(Vector3(0, 0.1, 20))
	check(game.load_game("user://test_portal_save.json"), "load de dentro da dungeon de portal funciona")
	check(game.player.position.y < -230.0 and game.player_class == "necromante", "load preserva posicao na dungeon e classe nova")
	check(bool(game._portal_st("mares_abissais").get("found", false)), "load preserva estado do portal")
	game.player.position = game._wpos(Vector3(52, 0.1, -30))
	game.player_visual.rotation.y = 0.0
	# curandeiro: cura + escudo + luz sagrada
	game.player_class = ""
	game.choose_class("curandeiro")
	check(String(game.ability_info().get("name", "")) == "Luz Sagrada", "curandeiro tem magia propria")
	game.hp = game.max_hp - 80.0
	game.mp = game.max_mp
	game.ability_cooldown = 0.0
	var hp_before_heal: float = game.hp
	game.ability()
	check(game.hp > hp_before_heal and game.shield_hp > 0.0, "curandeiro cura e cria escudo")
	game.hurt_cooldown = 0.0
	game.dodge_timer = 0.0
	game.blocking = false
	var hp_before_shield: float = game.hp
	game._hurt_player(10.0, "test")
	check(game.hp == hp_before_shield, "escudo sagrado absorve dano")
	# arqueiro: flecha perfurante + habilidade com armadilha
	game.player_class = ""
	game.choose_class("arqueiro")
	check(String(game.ability_info().get("name", "")) == "Flechas Perfurantes", "arqueiro tem magia propria")
	game.player_visual.rotation.y = 0.0
	var fwd: Vector3 = game._player_forward()
	var arrow_a: Dictionary = game._spawn_skeleton(game.player.position + fwd * 5.0)
	var arrow_b: Dictionary = game._spawn_skeleton(game.player.position + fwd * 8.0)
	arrow_a["hp"] = 10000.0
	arrow_b["hp"] = 10000.0
	game.attack_cooldown = 0.0
	game.attack()
	for i in 20:
		game._update_projectiles(0.05)
	check(float(arrow_a["hp"]) < 10000.0 and float(arrow_b["hp"]) < 10000.0, "flecha do arqueiro perfura dois inimigos")
	game.mp = game.max_mp
	game.ability_cooldown = 0.0
	var traps_before: int = game.traps.size()
	game.ability()
	check(game.projectiles.size() >= 3 and game.traps.size() > traps_before, "habilidade do arqueiro dispara leque e poe armadilha")

	# --- ferraria: comprar/forjar/equipar por classe ---
	check(game.forge_catalog().size() == 60, "catalogo da ferraria tem 10 itens 1-5 estrelas x 6 classes")
	var forge_dmg_before := 0.0
	for cls in ["guerreiro", "mago", "assassino", "necromante", "curandeiro", "arqueiro"]:
		game.player_class = ""
		game.choose_class(cls)
		game.level = 30
		game.coins = 9000
		game.dragon_scales = 4
		game.jade_scales = 4
		game.astral_shards = 4
		game.prism_shards = 4
		game.swamp_essence = 4
		game.crystal_shards = 4
		game.sea_pearls = 4
		game.herbs_material = 4
		game.phoenix_feathers = 4
		forge_dmg_before = game.weapon_damage
		check(game.buy_equipment(cls + "_arma_1"), "compra arma T1 de " + cls)
		check(game.equipped_weapon_id == cls + "_arma_1" and game.weapon_damage > forge_dmg_before, "arma T1 equipada aumenta dano de " + cls)
		check(game.forge_equipment(cls + "_arma_3"), "forja arma T3 de " + cls)
		check(game.equipped_weapon_id == cls + "_arma_3", "arma T3 equipada de " + cls)
		check(game.buy_equipment(cls + "_armadura_1"), "compra armadura T1 de " + cls)
		check(game.forge_defense_pct > 0.0, "armadura da defesa a " + cls)
		check(game.forge_equipment(cls + "_armadura_3"), "forja armadura T3 de " + cls)
		check(game.equipped_armor_id == cls + "_armadura_3" and game.forge_defense_pct >= 0.26, "armadura T3 equipada de " + cls)
	# sem moedas / sem material / sem nivel nao compra nem forja
	game.player_class = ""
	game.choose_class("guerreiro")
	game.level = 30
	game.coins = 0
	game.owned_equipment.erase("guerreiro_arma_2")
	check(not game.buy_equipment("guerreiro_arma_2"), "sem moedas nao compra equipamento")
	game.coins = 9000
	game.level = 5
	check(not game.buy_equipment("guerreiro_arma_2"), "sem nivel nao compra equipamento T2")
	game.level = 30
	game.owned_equipment.erase("guerreiro_arma_3")
	game.dragon_scales = 0
	check(not game.forge_equipment("guerreiro_arma_3"), "sem material nao forja equipamento T3")
	game.dragon_scales = 4
	check(game.forge_equipment("guerreiro_arma_3"), "com material forja de novo")
	# equipar item ja comprado e save/load
	check(game.equip_equipment("guerreiro_arma_1") and game.equipped_weapon_id == "guerreiro_arma_1", "reequipa arma ja comprada")
	game.equip_equipment("guerreiro_arma_3")
	var dmg_saved: float = game.weapon_damage
	check(game.save_game("user://test_forge_save.json"), "save com equipamentos funciona")
	game.equipped_weapon_id = ""
	game.owned_equipment.clear()
	check(game.load_game("user://test_forge_save.json"), "load com equipamentos funciona")
	check(game.equipped_weapon_id == "guerreiro_arma_3" and game.owned_equipment.has("guerreiro_armadura_3"), "load preserva equipamentos equipados/comprados")
	check(absf(game.weapon_damage - dmg_saved) < 0.01, "load nao duplica bonus de dano do equipamento")

	# --- rodada: 2 dungeons de portal novas (vulcão Nv.60 / gelo Nv.75) ---
	for pid in ["forja_abissal", "corredor_glacial"]:
		var pdef: Dictionary = game._portal_def(pid)
		check(not pdef.is_empty() and int(pdef["level"]) >= 60, "portal novo existe: " + pid)
		game.enter_portal_dungeon(pid)
		check(game.player.position.y < -290.0 and game.active_portal_id == pid, "portal novo leva ao interior: " + pid)
		check(not (game.portal_exit_nodes[pid] as Node3D).visible, "saida invisivel antes do objetivo: " + pid)
		var penemies: Array = []
		for e in game.enemies:
			if String(e["kind"]).begins_with("portal_") and String(e["kind"]).ends_with(pid):
				penemies.append(e)
		check(penemies.size() == 5, "dungeon nova tem 4 guardas + chefe: " + pid)
		var mat_before: int = game._material_count(String(pdef["mat"]))
		for e in penemies:
			game.damage_enemy(e, 99999.0)
		check(bool(game._portal_st(pid).get("done", false)), "objetivo concluido: " + pid)
		check((game.portal_exit_nodes[pid] as Node3D).visible, "portal de saida aparece: " + pid)
		game.open_portal_chest(pid)
		check(game._material_count(String(pdef["mat"])) == mat_before + int(pdef["mat_qty"]), "bau da dungeon nova da material da ferraria: " + pid)
		check(game.exit_portal_dungeon(pid) and game.player.position.y > -5.0, "portal de saida devolve ao mapa: " + pid)

	# --- rodada: segundo poder por classe (V) ---
	for cls2 in ["guerreiro", "mago", "assassino", "necromante", "curandeiro", "arqueiro"]:
		game.player_class = ""
		game.choose_class(cls2)
		game.player.position = game._wpos(Vector3(52, 0.1, -30))
		game.player_visual.rotation.y = 0.0
		game.mp = game.max_mp
		game.weapon_damage = 20.0
		game.ability2_cooldown = 0.0
		var info2: Dictionary = game.ability2_info()
		check(String(info2.get("name", "")) != "" and float(info2.get("cost", 0.0)) > 0.0 and float(info2.get("cooldown", 0.0)) > 0.0, "segundo poder definido: " + cls2)
		var target2: Dictionary = game._spawn_skeleton(game.player.position + game._player_forward() * 3.0)
		target2["hp"] = 10000.0
		target2["max_hp"] = 10000.0
		game.hp = game.max_hp - 60.0
		var hp2_before: float = game.hp
		var mp2_before: float = game.mp
		var proj2_before: int = game.projectiles.size()
		game.ability2()
		check(game.ability2_cooldown > 0.0 and game.mp < mp2_before, "segundo poder gasta mana e entra em cooldown: " + cls2)
		match cls2:
			"guerreiro":
				check(game.shield_hp > 0.0, "guerreiro Escudo de Guerra da escudo")
			"mago":
				check(float(target2["hp"]) < 10000.0 and float(target2.get("burn_t", 0.0)) > 0.0, "mago Nova Arcana dana e queima (hp=%.0f burn=%.1f dist=%.1f)" % [float(target2["hp"]), float(target2.get("burn_t", 0.0)), (target2["node"] as Node3D).position.distance_to(game.player.position)])
			"assassino":
				check(game.projectiles.size() > proj2_before, "assassino Chuva de Adagas lanca projeteis")
			"necromante":
				check(float(target2["hp"]) < 10000.0 and game.hp > hp2_before, "necromante Dreno Sombrio dana e drena vida")
			"curandeiro":
				check(game.hp > hp2_before, "curandeiro Bencao Restauradora cura")
			"arqueiro":
				check(game.projectiles.size() > proj2_before, "arqueiro Tiro Carregado lanca flecha")

	# --- rodada: HUD só 3 barras finas (vida/mana azul/estamina branca) ---
	var visible_bars: Array = []
	for c in game.hud_layer.get_children():
		if c is ProgressBar and (c as ProgressBar).visible:
			visible_bars.append(c)
	check(visible_bars.size() == 3, "HUD tem exatamente 3 barras visiveis (%d)" % visible_bars.size())
	check(game.hp_bar.visible and game.mp_bar.visible and game.stamina_bar.visible, "barras de vida/mana/estamina visiveis")
	check(not game.xp_bar.visible and not game.ability_bar.visible and not game.ability2_bar.visible, "sem barra extra de XP/cooldown")
	check(game.hp_bar.size.y <= 10.0 and game.mp_bar.size.y <= 10.0 and game.stamina_bar.size.y <= 10.0, "barras finas (altura <= 10, atual %.0f/%.0f/%.0f min %.0f)" % [game.hp_bar.size.y, game.mp_bar.size.y, game.stamina_bar.size.y, game.hp_bar.get_combined_minimum_size().y])
	var mp_fill: Color = (game.mp_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	check(mp_fill.b > mp_fill.r and mp_fill.b > mp_fill.g, "barra de mana e azul")
	var st_fill: Color = (game.stamina_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	check(st_fill.r > 0.9 and st_fill.g > 0.9 and st_fill.b > 0.9, "barra de estamina e branca")
	# estamina drena na esquiva/rolar e a barra reflete
	game.stamina = game.max_stamina
	game.dodge_cooldown = 0.0
	game._refresh_hud()
	check(game.stamina_bar.modulate.a < 0.6, "estamina cheia esmaece na HUD")
	check(game.try_dodge(game._player_forward()), "esquiva/rolar funciona")
	check(game.stamina < game.max_stamina, "esquiva drena estamina")
	game._refresh_hud()
	check(absf(game.stamina_bar.value - game.stamina) < 0.01 and game.stamina_bar.modulate.a > 0.9, "barra de estamina mostra o dreno e aparece")
	# estamina drena correndo (Shift + W por alguns frames de fisica)
	game.stamina = game.max_stamina
	game.dodge_timer = 0.0
	var ev_w := InputEventKey.new()
	ev_w.keycode = KEY_W
	ev_w.physical_keycode = KEY_W
	ev_w.pressed = true
	Input.parse_input_event(ev_w)
	var ev_shift := InputEventKey.new()
	ev_shift.keycode = KEY_SHIFT
	ev_shift.physical_keycode = KEY_SHIFT
	ev_shift.pressed = true
	Input.parse_input_event(ev_shift)
	for i in 12:
		await physics_frame
	var ev_w_up := InputEventKey.new()
	ev_w_up.keycode = KEY_W
	ev_w_up.physical_keycode = KEY_W
	ev_w_up.pressed = false
	Input.parse_input_event(ev_w_up)
	var ev_shift_up := InputEventKey.new()
	ev_shift_up.keycode = KEY_SHIFT
	ev_shift_up.physical_keycode = KEY_SHIFT
	ev_shift_up.pressed = false
	Input.parse_input_event(ev_shift_up)
	check(game.stamina < game.max_stamina, "correr drena estamina (%.1f)" % game.stamina)
	game._refresh_hud()
	check(absf(game.stamina_bar.value - game.stamina) < 0.01, "barra de estamina reflete dreno da corrida")

	# --- rodada: progressão de atributos por nível/classe ---
	for cls3 in ["guerreiro", "mago", "assassino", "necromante", "curandeiro", "arqueiro"]:
		var b1: Dictionary = game.level_bonuses(cls3, 1)
		var b50: Dictionary = game.level_bonuses(cls3, 50)
		var b100: Dictionary = game.level_bonuses(cls3, 100)
		check(float(b1["dmg"]) == 0.0 and float(b50["dmg"]) > 0.0 and float(b100["dmg"]) > float(b50["dmg"]), "dano sobe com nivel 1/50/100: " + cls3)
		check(float(b100["defense"]) > float(b50["defense"]) and float(b50["defense"]) > 0.0, "defesa sobe com nivel: " + cls3)
		check(float(b100["stamina"]) > float(b50["stamina"]) and float(b50["stamina"]) > 0.0, "estamina maxima sobe com nivel: " + cls3)
	check(absf(float(game.level_bonuses("guerreiro", 100)["dmg"]) - 34.65) < 0.01, "guerreiro Nv100 ganha +34.65 de dano de nivel")
	check(absf(float(game.level_bonuses("guerreiro", 100)["defense"]) - 0.1485) < 0.0001, "guerreiro Nv100 ganha 14.85% de defesa de nivel")
	check(float(game.level_bonuses("assassino", 100)["speed"]) > 0.0 and float(game.level_bonuses("arqueiro", 100)["speed"]) > 0.0, "assassino/arqueiro ganham velocidade de nivel")
	game.level = 1
	game.xp = 0
	game.player_class = ""
	game.choose_class("guerreiro")
	var dmg_lvl1: float = game.weapon_damage
	var sta_lvl1: float = game.max_stamina
	game._gain_xp(50)
	check(game.level == 2 and absf(game.weapon_damage - (dmg_lvl1 + 0.35)) < 0.01, "level up aplica +dano da classe")
	check(absf(game.max_stamina - (sta_lvl1 + 0.8)) < 0.01, "level up aplica +estamina maxima da classe")
	check("Nível 2" in game.last_levelup_text and "dano" in game.last_levelup_text and "defesa" in game.last_levelup_text, "toast de level up detalha os ganhos")
	# ferraria + nível sem duplicar
	game.coins = 9000
	game.owned_equipment.erase("guerreiro_arma_1")
	check(game.buy_equipment("guerreiro_arma_1"), "compra arma T1 para testar progressao+ferraria")
	var dmg_forge_lvl: float = game.weapon_damage
	game._gain_xp(game._xp_needed())
	check(absf(game.weapon_damage - (dmg_forge_lvl + 0.35)) < 0.01, "level up com equipamento soma so o ganho de nivel")
	var dmg_saved_lvl: float = game.weapon_damage
	var sta_saved_lvl: float = game.max_stamina
	check(game.save_game("user://test_level_save.json"), "save com atributos de nivel funciona")
	game.weapon_damage = 1.0
	game.max_stamina = 100.0
	check(game.load_game("user://test_level_save.json"), "load com atributos de nivel funciona")
	check(absf(game.weapon_damage - dmg_saved_lvl) < 0.01 and absf(game.max_stamina - sta_saved_lvl) < 0.01, "save/load nao duplica bonus de nivel")
	# defesa de nível reduz dano recebido
	game.level = 100
	game._recalc_level_bonuses()
	game.forge_defense_pct = 0.0
	game.dragon_armor_crafted = false
	game.jade_shield_crafted = false
	game.hydra_helm_crafted = false
	game.shield_hp = 0.0
	game.blocking = false
	game.hurt_cooldown = 0.0
	game.dodge_timer = 0.0
	game.hp = game.max_hp
	var hp_def_before: float = game.hp
	game._hurt_player(100.0)
	check(absf((hp_def_before - game.hp) - 85.15) < 0.5, "defesa de nivel reduz dano recebido (perdeu %.1f de 100)" % (hp_def_before - game.hp))
	var status_found := false
	for it in game.inventory_items():
		if "📊 Status:" in String(it):
			status_found = true
	check(status_found, "painel de status mostra atributos")

	# --- rodada: árvore/pontos/reset, 1-5 estrelas/drop, menu, interiores, aves, balanceamento ---
	game.player_class = "guerreiro"
	game.level = 50
	game.skill_points = 0
	game.skill_nodes.clear()
	game.stat_alloc.clear()
	game._apply_skill_bonuses()
	game.ruins_stage = 2
	var pts_before: int = game.skill_points
	game.complete_ruins_mission()
	check(game.skill_points == pts_before + 3, "missao completa da +3 pontos de habilidade")
	game._on_enemy_killed_rewards({"kind": "moon_owl_boss"}, game.player.position)
	check(game.skill_points == pts_before + 8, "chefe da +5 pontos de habilidade")
	game._on_enemy_killed_rewards({"kind": "wild_rat", "elite": true}, game.player.position)
	check(game.skill_points == pts_before + 11, "elite da +3 pontos de habilidade")
	game.skill_kill_counter = 0
	for i in 5:
		game._on_enemy_killed_rewards({"kind": "slime"}, game.player.position)
	check(game.skill_points == pts_before + 12, "5 inimigos comuns dao +1 ponto")
	check(not game.spend_skill_node("p1_fluxo"), "pre-requisito bloqueia no da arvore")
	var mult_before: float = float(game.ability_info()["mult"])
	check(game.spend_skill_node("p1_potencia"), "gasta ponto em no da arvore")
	check(float(game.ability_info()["mult"]) > mult_before, "no Potencia aumenta efeito real do poder 1")
	var maxhp_before: float = game.max_hp
	check(game.spend_stat("vida"), "gasta ponto em estatistica vida")
	check(absf(game.max_hp - (maxhp_before + 10.0)) < 0.01, "estatistica vida da +10 de vida maxima")
	var spent_now: int = game.skill_points_spent()
	var saldo_before_reset: int = game.skill_points
	check(not game.reset_skills(), "reset pede confirmacao")
	check(game.reset_skills(true), "reset confirmado devolve pontos")
	check(game.skill_points == saldo_before_reset + spent_now and game.skill_points_spent() == 0, "reset devolve todos os pontos gastos")
	check(absf(game.max_hp - maxhp_before) < 0.01, "reset remove bonus sem duplicar")
	# equipamentos 1-5 estrelas
	check(game.forge_catalog().size() == 60, "catalogo tem arma+armadura 1-5 estrelas x 6 classes")
	check(int(game.forge_item("guerreiro_arma_1")["stars"]) == 1 and int(game.forge_item("guerreiro_arma_2")["stars"]) == 3 and int(game.forge_item("guerreiro_arma_3")["stars"]) == 5, "IDs antigos mapeiam T1=1, T2=3, T3=5 estrelas")
	var w1: Dictionary = game.forge_item(game.equipment_id_for_stars("guerreiro", "weapon", 1))
	var w5: Dictionary = game.forge_item(game.equipment_id_for_stars("guerreiro", "weapon", 5))
	check(int(w5["price"]) > int(w1["price"]) and float(w5["dmg"]) > float(w1["dmg"]), "5 estrelas mais caro e mais forte que 1 estrela")
	game.coins = 20000
	game.dragon_scales = 4
	game.owned_equipment.erase("guerreiro_arma_3")
	check(game.forge_equipment("guerreiro_arma_3") and game.equipped_weapon_id == "guerreiro_arma_3", "forja e equipa arma 5 estrelas")
	# chances de drop + simulacao
	for tk in ["common", "elite", "boss"]:
		var total_chance := 0.0
		for c in game.drop_chances(tk):
			total_chance += float(c)
		check(total_chance > 0.0 and total_chance < 1.0, "chances de drop somam menos de 100%: " + tk)
	check(game.roll_drop_star("boss", 0.001) == 1 and game.roll_drop_star("boss", 0.625) == 5 and game.roll_drop_star("boss", 0.99) == 0, "rolagem de drop mapeia estrelas")
	var sim_rng := RandomNumberGenerator.new()
	sim_rng.seed = 42
	var sim_counts := [0, 0, 0, 0, 0, 0]
	for i in 20000:
		sim_counts[game.roll_drop_star("common", sim_rng.randf())] += 1
	check(sim_counts[1] > sim_counts[3] and sim_counts[3] > sim_counts[5] and sim_counts[5] > 0, "simulacao: drop 5 estrelas e mais raro que 1 estrela")
	game.owned_equipment.erase("guerreiro_armadura_2s")
	var drop_id: String = game.spawn_equipment_drop("guerreiro_armadura_2s", game.player.position + Vector3(1, 0, 0))
	check(drop_id != "" and game.equipment_drops.size() > 0, "drop cai no mundo")
	check(game.collect_equipment_drop(drop_id) and game.owned_equipment.has("guerreiro_armadura_2s"), "coletar drop entra no inventario")
	# menu PERSONAGEM/INVENTARIO
	game.toggle_inventory()
	check(game.inventory_panel.visible, "menu personagem/inventario abre")
	check(game.char_grid.get_child_count() == 30, "grade de inventario tem 30 quadrados")
	game.select_char_item("guerreiro_armadura_2s")
	check(game.equip_selected_char_item() and game.equipped_armor_id == "guerreiro_armadura_2s", "equipar pelo menu funciona")
	check("Pontos de habilidade" in game.char_status_label.text, "status essencial visivel no menu")
	game.toggle_inventory()
	check(game.touch_buttons.has("habilidades"), "botao touch de habilidades existe")
	game.toggle_skill_tree()
	check(game.skill_panel.visible, "tela da arvore abre")
	game.toggle_skill_tree()
	# interiores: entrar -> tarefa dentro -> sair
	game.enter_establishment("forge")
	check(game.current_interior == "forge" and game.player.position.y < -70.0, "entra na Ferraria")
	game.toggle_forge()
	check(game.forge_panel.visible, "comprar/forjar dentro da Ferraria")
	game.toggle_forge()
	check(game.save_game("user://test_interior_save.json"), "save dentro da Ferraria")
	game.exit_establishment("forge")
	check(game.player.position.y > -5.0 and game.current_interior == "", "sai da Ferraria")
	check(game.load_game("user://test_interior_save.json") and game.player.position.y < -70.0 and game.current_interior == "forge", "load volta para dentro da Ferraria")
	game.exit_establishment("forge")
	game.enter_establishment("shop")
	game.upgrade_bought = true
	game.coins = 5000
	var pot_before: int = game.potions
	game.toggle_shop()
	check(game.shop_panel.visible and game.buy_item("pocao") and game.potions == pot_before + 1, "comprar dentro da Loja da Mira")
	game.toggle_shop()
	game.exit_establishment("shop")
	game.enter_establishment("inn")
	game.hp = 1.0
	game._rest_full("teste")
	check(game.hp == game.max_hp, "descansar dentro da Estalagem restaura")
	game.exit_establishment("inn")
	game.enter_establishment("workshop")
	game.toggle_craft()
	check(game.craft_panel.visible, "fabricar dentro da Oficina do Bram")
	game.toggle_craft()
	game.exit_establishment("workshop")
	game.enter_guild()
	check(game.current_interior == "guild" and game.player.position.y < -50.0, "Guilda continua com interior")
	game.exit_guild()
	# save/load pontos/nos/alocacoes
	game.skill_points = 7
	game.skill_nodes = {"p1_potencia": 2}
	game.stat_alloc = {"vida": 2}
	game._apply_skill_bonuses()
	var maxhp_skill_save: float = game.max_hp
	check(game.save_game("user://test_skill_save.json"), "save com arvore funciona")
	game.skill_points = 0
	game.skill_nodes.clear()
	game.stat_alloc.clear()
	check(game.load_game("user://test_skill_save.json"), "load com arvore funciona")
	check(game.skill_points == 7 and int(game.skill_nodes.get("p1_potencia", 0)) == 2 and int(game.stat_alloc.get("vida", 0)) == 2, "save/load preserva pontos, nos e alocacoes")
	check(absf(game.max_hp - maxhp_skill_save) < 0.01, "save/load nao duplica bonus da arvore")
	# aves com modelo real
	for bird in ["horned_owl", "falcon", "heron", "flamingo", "swan", "peacock", "golden_eagle", "eagle_wings_spread"]:
		check(ResourceLoader.exists("res://assets/models/birds3d/%s.glb" % bird), "modelo de ave existe: " + bird)
	var owl_test: Dictionary = game._spawn_moon_owl(Vector3(0, 0, -60))
	check(_visible_meshes(owl_test["node"]) > 0, "coruja usa modelo real visivel")
	# casas dos moradores: portas, interiores e moradores conversando
	check(game.home_defs().size() == 9, "9 casas de moradores (cidade+vila) com interior")
	var home_doors := 0
	for it in game.interactables:
		if String(it["id"]).begins_with("home_enter_"):
			home_doors += 1
	check(home_doors == 9, "9 portas de casa interagiveis")
	var home_ys: Array = []
	for hi in range(1, 10):
		var hd: Dictionary = game.home_defs()[hi - 1]
		var hdef: Dictionary = game.establishment_def(String(hd["id"]))
		check(not hdef.is_empty(), "definicao da casa %d existe" % hi)
		home_ys.append(float((hdef["center"] as Vector3).y))
	check(home_ys[0] == -400.0 and home_ys[8] == -560.0, "interiores das casas em camadas proprias")
	game.player.position = game._wpos(game.home_defs()[0]["outside"])
	game._interact()
	check(game.current_interior == "home1" and game.player.position.y < -380.0, "porta entra na casa da cidade")
	for it in game.interactables:
		if String(it["id"]) == "home_talk_1":
			game.player.position = game._wpos(it["pos"])
	game._interact()
	check(game.dialogue_panel.visible and "Aldo" in game.dialogue_label.text, "morador dentro conversa")
	check(game.save_game("user://test_home_save.json"), "save dentro de casa")
	game.exit_establishment("home1")
	check(game.current_interior == "" and game.player.position.y > -5.0, "sai da casa para a rua")
	check(game.load_game("user://test_home_save.json") and game.current_interior == "home1" and game.player.position.y < -380.0, "load volta para dentro da casa")
	game.exit_establishment("home1")
	game.enter_establishment("home9")
	check(game.current_interior == "home9" and game.player.position.y < -540.0, "ultima casa da vila tambem entra")
	game.exit_establishment("home9")
	# aves: voo animado por codigo (balanco de corpo/modelo muda com o tempo)
	var bird_e: Dictionary = game._spawn_moon_owl(Vector3(5, 0, -55))
	bird_e["phase"] = 0.0
	var bird_node: Node3D = bird_e["node"]
	check(bird_node.get_node_or_null("SwapVisual") != null, "ave tem modelo marcado p/ animacao")
	game.time_alive = 0.0
	game._animate_bird(bird_e)
	var bird_r1: float = bird_node.rotation.z
	var bird_m1: float = (bird_node.get_node("SwapVisual") as Node3D).rotation.z
	game.time_alive = 0.4
	game._animate_bird(bird_e)
	check(absf(bird_node.rotation.z - bird_r1) > 0.02, "corpo da ave balanca no voo")
	check(absf((bird_node.get_node("SwapVisual") as Node3D).rotation.z - bird_m1) > 0.02, "modelo da ave balanca no voo")
	var flam_e: Dictionary = game._spawn_magnolia_guardian(Vector3(9, 0, -55))
	flam_e["phase"] = 0.0
	game.time_alive = 0.0
	game._animate_bird(flam_e)
	var flam_r1: float = (flam_e["node"] as Node3D).rotation.z
	game.time_alive = 0.4
	game._animate_bird(flam_e)
	check(absf((flam_e["node"] as Node3D).rotation.z - flam_r1) > 0.005, "ave de chao tambem balanca leve")
	# --- playtest longo: guilda -> portal -> ferraria -> arvore/reset -> equip. 5* -> menu ---
	game.player_class = "guerreiro"
	game.level = 30
	# esquema teclado: E entra e sai da Guilda
	game.player.position = game._wpos(Vector3(0, 0, -92.9))
	var ev_e := InputEventKey.new()
	ev_e.keycode = KEY_E
	ev_e.physical_keycode = KEY_E
	ev_e.pressed = true
	game._input(ev_e)
	check(game.current_interior == "guild", "playtest teclado: E entra na Guilda")
	game.player.position = game._wpos(Vector3(0, game.GUILD_Y, -91.2))
	var ev_e2 := InputEventKey.new()
	ev_e2.keycode = KEY_E
	ev_e2.physical_keycode = KEY_E
	ev_e2.pressed = true
	game._input(ev_e2)
	check(game.current_interior == "" and game.player.position.y > -5.0, "playtest teclado: E sai da Guilda")
	# esquema gamepad: Y entra no portal, mata guardas+chefe e sai pelo portal de saida
	var cripta_ent: Vector3 = Vector3.ZERO
	for pd in game.portal_defs:
		if String(pd["id"]) == "cripta_profunda":
			cripta_ent = pd["entrance"]
	game.player.position = game._wpos(cripta_ent)
	var ev_y := InputEventJoypadButton.new()
	ev_y.button_index = JOY_BUTTON_Y
	ev_y.pressed = true
	game._input(ev_y)
	check(game.active_portal_id == "cripta_profunda" and game.player.position.y < -200.0, "playtest gamepad: Y entra no portal")
	var pt_enemies: Array = []
	for e in game.enemies:
		if String(e["kind"]).begins_with("portal_") and String(e["kind"]).ends_with("cripta_profunda"):
			pt_enemies.append(e)
	for e in pt_enemies:
		game.damage_enemy(e, 99999.0)
	check(bool(game._portal_st("cripta_profunda").get("done", false)), "playtest: objetivo do portal concluido")
	game.player.position = (game.portal_exit_nodes["cripta_profunda"] as Node3D).position
	var ev_y2 := InputEventJoypadButton.new()
	ev_y2.button_index = JOY_BUTTON_Y
	ev_y2.pressed = true
	game._input(ev_y2)
	check(game.active_portal_id == "" and game.player.position.y > -5.0, "playtest gamepad: Y sai pelo portal de saida")
	# esquema touch: botao interagir entra na Ferraria
	game.player.position = game._wpos(Vector3(12.4, 0.1, -80))
	game.touch_buttons["interagir"].pressed.emit()
	check(game.current_interior == "forge", "playtest touch: botao entrar na Ferraria")
	# arvore de habilidades + reset (gamepad: analógico esquerdo abre)
	game.reset_skills(true)
	game.skill_points = 6
	var ev_ls := InputEventJoypadButton.new()
	ev_ls.button_index = JOY_BUTTON_LEFT_STICK
	ev_ls.pressed = true
	game._input(ev_ls)
	check(game.skill_panel.visible, "playtest gamepad: analogico esquerdo abre a arvore")
	check(game.spend_skill_node("p1_potencia") and game.spend_stat("vida"), "playtest: aloca no e estatistica")
	game.reset_skills()
	check(game.skill_reset_armed, "playtest: reset pede confirmacao")
	game.reset_skills()
	check(game.skill_nodes.is_empty() and game.stat_alloc.is_empty() and game.skill_points == 6, "playtest: reset devolve todos os pontos")
	game._input(ev_ls)
	# equipamento 5 estrelas na Ferraria
	game.coins = 20000
	game.dragon_scales = 4
	game.owned_equipment.erase("guerreiro_arma_3")
	check(game.forge_equipment("guerreiro_arma_3") and game.equipped_weapon_id == "guerreiro_arma_3", "playtest: forja e equipa arma 5 estrelas")
	check(int(game.forge_item("guerreiro_arma_3")["stars"]) == 5, "playtest: arma equipada e 5 estrelas")
	game.exit_establishment("forge")
	# menu personagem/inventario (gamepad: D-pad baixo)
	var ev_dd := InputEventJoypadButton.new()
	ev_dd.button_index = JOY_BUTTON_DPAD_DOWN
	ev_dd.pressed = true
	game._input(ev_dd)
	check(game.inventory_panel.visible, "playtest gamepad: D-pad abre o menu")
	game._input(ev_dd)
	check(not game.inventory_panel.visible, "playtest gamepad: D-pad fecha o menu")
	# cada uma das 60 pecas com visual e icone proprios
	var spec_keys := {}
	var icon_keys := {}
	var visual_keys := {}
	for it in game.forge_catalog():
		var sp: Dictionary = game.equipment_visual_spec(it)
		spec_keys["%s|%s|%s|%.3f|%d" % [String(sp["shape"]), str(sp["main"]), str(sp["accent"]), float(sp["scale"]), int(sp["ornaments"])]] = true
		var isp: Dictionary = game._item_icon_spec(it)
		icon_keys["%s%s|%s|%s" % [String(isp["symbol"]), String(isp["ornament"]), str(isp["bg"]), str(isp["border"])]] = true
		var holder := Node3D.new()
		game._build_equipment_visual(holder, it)
		visual_keys[_visual_signature(holder)] = true
		holder.free()
	check(game.forge_catalog().size() == 60, "catalogo tem 60 pecas")
	check(spec_keys.size() == 60, "60 specs visuais distintas (%d)" % spec_keys.size())
	check(icon_keys.size() == 60, "60 icones distintos (%d)" % icon_keys.size())
	check(visual_keys.size() == 60, "60 visuais construidos distintos (%d)" % visual_keys.size())
	check(game._item_icon(game.forge_item("guerreiro_arma_1")) != game._item_icon(game.forge_item("guerreiro_arma_3")), "icone 1 estrela difere do 5 estrelas")
	# mundo gigante: regioes espalhadas, estradas, viagem rapida, migracao
	var world_regs: Array = game.map_regions()
	var min_x := 1e9
	var max_x := -1e9
	var min_z := 1e9
	var max_z := -1e9
	for reg in world_regs:
		var c: Vector3 = reg[0]
		min_x = minf(min_x, c.x)
		max_x = maxf(max_x, c.x)
		min_z = minf(min_z, c.z)
		max_z = maxf(max_z, c.z)
	check(world_regs.size() == 46, "46 regioes no mundo gigante")
	check(max_x - min_x > 1000.0, "mundo gigante: largura dos centros > 1000 (%d)" % int(max_x - min_x))
	check(max_z - min_z > 1300.0, "mundo gigante: profundidade dos centros > 1300 (%d)" % int(max_z - min_z))
	check(game._wpos(Vector3(0, 0, 18)).distance_to(game._wpos(Vector3(0, 0, -82))) > 500.0, "floresta -> cidade virou viagem longa")
	check(game._wpos(Vector3(0, 0, -92.9)).distance_to(game._wpos(Vector3(0, 0, -97))) < 6.0, "layout local da guilda preservado")
	check(game.giant_road_count >= 40, "estradas longas entre regioes (%d)" % game.giant_road_count)
	check(game.giant_shrine_count >= 5, "santuarios de estrada (%d)" % game.giant_shrine_count)
	check(game.giant_encounter_count >= 10, "encontros nas estradas (%d)" % game.giant_encounter_count)
	game.visited_regions = []
	check(not game.fast_travel_to("Cidade de Lúmina"), "viagem rapida bloqueada sem visitar")
	game.player.position = game._wpos(Vector3(0, 0.1, -82))
	game.mark_visited_regions()
	check(game.visited_regions.has("Cidade de Lúmina"), "regiao visitada registrada")
	game.player.position = game._wpos(Vector3(0, 0.1, 20))
	check(game.fast_travel_to("Cidade de Lúmina") and game.player.position.z < -400.0, "viagem rapida leva a cidade visitada")
	# santuario cura
	for it in game.interactables:
		if String(it["id"]).begins_with("shrine_"):
			game.player.position = it["pos"]
			game.hp = 1.0
			game._interact()
			check(game.hp == game.max_hp, "santuario da estrada restaura")
			break
	# pontos descobriveis nos vazios + travessia completa + terreno variado
	check(game.poi_defs.size() >= 15, "POIs nos vazios criados (%d)" % game.poi_defs.size())
	var poi_kinds := {}
	for d in game.poi_defs:
		poi_kinds[String(d["kind"])] = true
	for k in ["ruins", "camp", "lake", "lookout", "treasure", "grove"]:
		check(poi_kinds.has(k), "POI tipo presente: " + k)
	var poi_far_ok := true
	for d in game.poi_defs:
		if not game._far_from_regions(d["pos"], game.map_regions(), 70.0):
			poi_far_ok = false
	check(poi_far_ok, "POIs longe dos aglomerados (>70u dos centros)")
	check(game.discovered_poi_defs().is_empty(), "mapa nao mostra POI nao descoberto")
	game.discovered_pois = []
	game.player.position = (game.poi_defs[0]["pos"] as Vector3) + Vector3(2, 0.1, 0)
	game.mark_discovered_pois()
	check(game.discovered_pois.has(String(game.poi_defs[0]["id"])), "POI descoberto por proximidade")
	check(game.discovered_poi_defs().size() == 1, "mapa mostra so POI descoberto")
	# acampamento descansa
	var camp_def: Dictionary = game._poi_def_of_kind("camp")
	check(not camp_def.is_empty(), "POI acampamento existe")
	if not camp_def.is_empty():
		game.player.position = camp_def["pos"]
		game.hp = 1.0
		game._interact()
		check(game.hp == game.max_hp, "acampamento de POI restaura")
	# tesouro vigiado: guardas vivos bloqueiam, mortos liberam
	var tr_def: Dictionary = game._poi_def_of_kind("treasure")
	check(not tr_def.is_empty() and (tr_def["guards"] as Array).size() >= 2, "tesouro tem guardas")
	if not tr_def.is_empty():
		var tidx := int(String(tr_def["id"]).trim_prefix("poi_"))
		game.player.position = tr_def["pos"]
		var treasure_cq_coins_before: int = game.coins
		game.open_poi_chest(tidx)
		check(game.coins == treasure_cq_coins_before and not game.poi_chests_open.has(String(tr_def["id"])), "bau vigiado bloqueado com guardas vivos")
		for g in tr_def["guards"]:
			g["hp"] = 0.0
		game.open_poi_chest(tidx)
		check(game.coins > treasure_cq_coins_before and game.poi_chests_open.has(String(tr_def["id"])), "bau vigiado abre apos guardas")
		game.open_poi_chest(tidx)
		check(game.coins == treasure_cq_coins_before + 350 + tidx * 75, "bau de POI nao duplica recompensa")
	# save/load preserva POIs
	game.save_game("user://test_poi.json")
	var saved_disc: Array = game.discovered_pois.duplicate()
	var saved_open: Array = game.poi_chests_open.duplicate()
	game.discovered_pois = []
	game.poi_chests_open = []
	check(game.load_game("user://test_poi.json"), "load do save de POI")
	check(game.discovered_pois == saved_disc and game.poi_chests_open == saved_open, "save preserva descobertas e baus de POI")
	check(game.void_feature_count >= 6, "terreno variado nos vazios (%d manchas)" % game.void_feature_count)
	# travessia completa pelo grafo de estradas
	var trav: Dictionary = game.traversal_report()
	check(int(trav["reachable"]) == int(trav["regions"]), "todas as regioes alcancaveis pela estrada (%d/%d)" % [int(trav["reachable"]), int(trav["regions"])])
	check(float(trav["path_units"]) > 1000.0, "travessia ate o extremo e longa (%du)" % int(float(trav["path_units"])))
	check(float(trav["time_s"]) > 60.0 and float(trav["time_s"]) < 600.0, "tempo de travessia correndo plausivel (%ds)" % int(float(trav["time_s"])))
	check(int(trav["shrines_on_path"]) >= 1, "santuarios no caminho da travessia (%d)" % int(trav["shrines_on_path"]))
	# migracao de save antigo (mapa apertado, sem world_scale)
	game.save_game("user://test_migration.json")
	var mf := FileAccess.open("user://test_migration.json", FileAccess.READ)
	var mdata: Dictionary = JSON.parse_string(mf.get_as_text())
	mf.close()
	mdata.erase("world_scale")
	mdata["player_pos"] = [0, 0.1, -72]
	var wf := FileAccess.open("user://test_migration.json", FileAccess.WRITE)
	wf.store_string(JSON.stringify(mdata))
	wf.close()
	check(game.load_game("user://test_migration.json") and game.player.position.z < -400.0, "save antigo migra posicao p/ mundo gigante")
	# balanceamento simulado
	var report: Dictionary = game.balance_report()
	check(int(report["xp_1_100"]) == 198990, "simulacao: XP total 1-100 confere")
	for p in report["portals"]:
		check(float(p["ttk_s"]) < 240.0 and float(p["hits_to_die"]) > 6.0, "portal sem parede impossivel: " + String(p["id"]))
	check(int(report["set_prices"][5]) > int(report["set_prices"][1]), "economia: conjunto 5 estrelas custa mais que 1 estrela")
	check(int(report["portal_coins_total"]) > int(report["set_prices"][5]), "economia: recompensas dos portais pagam conjunto 5 estrelas")
	# vida nas estradas: caravanas móveis, mercador, comboio, emboscadas, exploradores, trilhas
	check(game.caravan_defs.size() >= 3, "caravanas nas estradas (%d)" % game.caravan_defs.size())
	var merchant = null
	var convoy_c = null
	for c in game.caravan_defs:
		if String(c["kind"]) == "merchant":
			merchant = c
		if String(c["kind"]) == "convoy":
			convoy_c = c
	check(merchant != null and convoy_c != null, "mercador e comboio existem")
	if merchant != null:
		var m_before_t: float = float(merchant["t"])
		var m_before_pos: Vector3 = (merchant["node"] as Node3D).position
		game._update_caravans(5.0)
		check(float(merchant["t"]) != m_before_t and (merchant["node"] as Node3D).position.distance_to(m_before_pos) > 1.0, "caravana do mercador anda pela estrada")
		check((merchant["interact"]["pos"] as Vector3).distance_to((merchant["node"] as Node3D).position) < 0.5, "interacao do mercador acompanha a caravana")
		# loja ambulante: compra real, recusa sem moedas, preco maior que o da Mira
		game.coins = 1000
		var pots_before: int = game.potions
		check(game.buy_traveler_item("pocao") and game.potions == pots_before + 1 and game.coins == 960, "mercador vende pocao por 40")
		check(game.traveler_price("pocao") > game.shop_item_price("pocao"), "preco ambulante maior que o da loja fixa")
		game.coins = 1
		check(not game.buy_traveler_item("pocao_maior") and game.coins == 1, "mercador recusa sem moedas")
		game.coins = 1000
	# comboio escoltado: aceita, anda ate o fim, recompensa uma vez
	if convoy_c != null:
		game.convoy_state = "idle"
		game.player.position = (convoy_c["node"] as Node3D).position
		game._talk_convoy()
		check(game.convoy_state == "active", "escolta do comboio aceita")
		var convoy_coins: int = game.coins
		for step in 400:
			game._update_caravans(2.0)
			if game.convoy_state == "done":
				break
		check(game.convoy_state == "done" and game.coins >= convoy_coins + 450, "comboio chega e paga recompensa")
		check(float(convoy_c["t"]) >= 0.99, "comboio termina no fim da estrada")
		var done_coins: int = game.coins
		game._talk_convoy()
		check(game.coins == done_coins, "recompensa do comboio nao duplica")
	# emboscadas: guardas vivos, limpar paga uma vez
	check(game.ambush_defs.size() >= 3, "emboscadas de estrada (%d)" % game.ambush_defs.size())
	if not game.ambush_defs.is_empty():
		var amb: Dictionary = game.ambush_defs[0]
		check((amb["guards"] as Array).size() >= 3, "emboscada tem guardas")
		var amb_coins: int = game.coins
		for g in amb["guards"]:
			game.damage_enemy(g, 99999.0)
		check(game.ambushes_done.has(String(amb["id"])) and game.coins > amb_coins, "limpar emboscada paga recompensa")
		var amb_coins2: int = game.coins
		game._check_ambushes()
		check(game.coins == amb_coins2, "recompensa da emboscada nao duplica")
	# exploradores nos POIs e caçadora de tesouros
	check(game.explorer_defs.size() >= 4, "exploradores nos POIs (%d)" % game.explorer_defs.size())
	var hunter_guards_alive := 0
	var lookout2: Dictionary = game._poi_def_of_kind("lookout")
	if not lookout2.is_empty():
		for e in game.enemies:
			if (e["node"] as Node3D).position.distance_to(lookout2["pos"]) < 16.0 and float(e["hp"]) > 0.0:
				hunter_guards_alive += 1
	check(hunter_guards_alive >= 2, "bau da cacadora vigiado (%d guardas)" % hunter_guards_alive)
	var hunt_coins: int = game.coins
	game.open_hunter_chest()
	check(game.coins == hunt_coins and not game.hunter_chest_open, "bau da cacadora bloqueado com guardas")
	for e in game.enemies.duplicate():
		if (e["node"] as Node3D).position.distance_to(lookout2["pos"]) < 16.0:
			e["hp"] = 0.0
	game.open_hunter_chest()
	check(game.hunter_chest_open and game.coins == hunt_coins + 500, "bau da cacadora abre apos limpar")
	# trilhas secundarias ligam POIs as estradas sem quebrar o grafo
	check(game.trail_defs.size() >= 18, "trilhas secundarias (%d)" % game.trail_defs.size())
	var poi_trail_ok := true
	for d in game.poi_defs:
		var found := false
		for tr in game.trail_defs:
			if String(tr["kind"]) == "poi_road" and (tr["a"] as Vector3).distance_to(d["pos"]) < 0.5:
				found = true
				break
		if not found:
			poi_trail_ok = false
	check(poi_trail_ok, "todo POI tem trilha ate a estrada")
	var trav2: Dictionary = game.traversal_report()
	check(int(trav2["reachable"]) == int(trav2["regions"]), "grafo segue 46/46 com as trilhas")
	# save/load da vida nas estradas
	game.save_game("user://test_roadlife.json")
	var saved_amb: Array = game.ambushes_done.duplicate()
	var saved_convoy: String = game.convoy_state
	var saved_ts: Array = game.caravan_ts()
	game.ambushes_done = []
	game.convoy_state = "idle"
	game.hunter_chest_open = false
	for c in game.caravan_defs:
		c["t"] = 0.05
	check(game.load_game("user://test_roadlife.json"), "load do save de vida nas estradas")
	check(game.ambushes_done == saved_amb and game.convoy_state == saved_convoy and game.hunter_chest_open, "save preserva emboscadas, comboio e bau da cacadora")
	var ts_ok := true
	for ci in saved_ts.size():
		if absf(float(game.caravan_defs[ci]["t"]) - float(saved_ts[ci])) > 0.001:
			ts_ok = false
	check(ts_ok, "save preserva posicoes das caravanas")
	# armadura proporcional: placa nao cobre rosto/corpo (bug da captura 341)
	var armor_ok := true
	for it in game.forge_catalog():
		if String(it["slot"]) != "armor" or int(it["stars"]) not in [1, 5]:
			continue
		var holder := Node3D.new()
		game.add_child(holder)
		game._build_armor_visual(holder, it)
		for child in holder.get_children():
			if child is MeshInstance3D and (child as MeshInstance3D).mesh is BoxMesh:
				var bs: Vector3 = ((child as MeshInstance3D).mesh as BoxMesh).size
				var bp: Vector3 = (child as MeshInstance3D).position
				if bs.x > 0.75 or bp.y + bs.y * 0.5 > 1.62:
					armor_ok = false
			if child is MeshInstance3D and (child as MeshInstance3D).mesh is SphereMesh:
				var sr: float = ((child as MeshInstance3D).mesh as SphereMesh).radius
				if sr > 0.23 and (child as MeshInstance3D).position.y < 1.85:
					armor_ok = false
		holder.queue_free()
	check(armor_ok, "armaduras 1 e 5 estrelas das 6 classes proporcionais ao torso")
	# nome do monstro: aparece ao chegar perto, some, nao volta perto, volta apos sair
	var label_enemy = null
	for e in game.enemies:
		if String(e["kind"]) == "wild_rat":
			label_enemy = e
			break
	check(label_enemy != null, "inimigo para teste de label")
	if label_enemy != null:
		var enode: Node3D = label_enemy["node"]
		var elabel: Label3D = label_enemy["label"]
		label_enemy["label_state"] = "far"
		label_enemy["label_alpha"] = 0.0
		elabel.visible = false
		game.player.position = enode.position + Vector3(8, 0, 0)
		game._update_enemy_labels(0.4)
		check(elabel.visible and float(label_enemy["label_alpha"]) > 0.9, "nome aparece ao se aproximar")
		game._update_enemy_labels(3.5)
		game._update_enemy_labels(1.0)
		check(not elabel.visible and String(label_enemy["label_state"]) == "near_hidden", "nome some apos alguns segundos")
		game._update_enemy_labels(1.0)
		check(not elabel.visible, "nome nao reaparece continuando perto")
		game.player.position = enode.position + Vector3(40, 0, 0)
		game._update_enemy_labels(0.1)
		check(String(label_enemy["label_state"]) == "far", "sair do raio reseta o label")
		game.player.position = enode.position + Vector3(8, 0, 0)
		game._update_enemy_labels(0.4)
		check(elabel.visible, "nome volta ao se aproximar de novo")
		# dano reexibe nome+HP brevemente
		game._update_enemy_labels(3.5)
		game._update_enemy_labels(1.0)
		game.damage_enemy(label_enemy, 1.0)
		check(elabel.visible and elabel.text.contains("/"), "dano reexibe nome e HP")


	# miniaturas 3D do inventario: cada peca renderiza o objeto real, sem emoji
	var thumb_sigs := {}
	for it in game.forge_catalog():
		var th = game._item_thumbnail("test:" + String(it["id"]), String(it["id"]), it)
		var troot = th.get_child(0).get_node("ThumbRoot")
		thumb_sigs[_visual_signature(troot)] = true
	check(thumb_sigs.size() == 60, "60 pecas geram miniatura 3D propria distinta")
	var potion_sigs := {}
	for pid in ["item:pocao", "item:pocao_maior", "item:pocao_mana", "item:elixir"]:
		var pth = game._item_thumbnail("test:" + pid, pid, {})
		potion_sigs[_visual_signature(pth.get_child(0).get_node("ThumbRoot"))] = true
	check(potion_sigs.size() == 4, "pocoes geram miniatura 3D propria")
	check(game._item_thumbnail("test:guerreiro_arma_1", "guerreiro_arma_1", game.forge_item("guerreiro_arma_1")) == game.item_thumb_cache["test:guerreiro_arma_1"], "miniatura vem do cache por item")
	game.owned_equipment = ["guerreiro_arma_1", "mago_arma_3", "item:pocao"]
	game.equipped_weapon_id = "guerreiro_arma_1"
	game.potions = 3
	game._refresh_character_menu()
	var grid_thumb_ok := false
	for cell in game.char_grid.get_children():
		for cc in cell.get_children():
			if cc is SubViewportContainer:
				grid_thumb_ok = true
				check((cell as Button).text == "", "celula da grade sem emoji, so miniatura 3D")
				break
		if grid_thumb_ok:
			break
	check(grid_thumb_ok, "grade do inventario usa miniatura 3D renderizada")

	# historia principal: Cap. I Marco -> Helena -> Bronze; Cap. II portal -> Lenda; Cap. III retorno ao Marco
	game.stage = 10
	game.story_step = 0
	game.story_reward_claimed = false
	check(game._story_objective_text().contains("Véu Rasgado"), "historia Cap I objetivo inicial")
	check(game._story_objective_pos() == Vector3(-3, 0, 15), "historia mira no Marco do Despertar")
	game.ruins_stage = 0
	game.dragon_stage = 0
	for pdef0 in game.portal_defs:
		var spst0: Dictionary = game._portal_st(String(pdef0["id"]))
		spst0["done"] = false
	game._examine_story_marco()
	check(game.story_step == 1, "examinar o Marco avanca a historia")
	check(not game._story_talk_helena() and game.story_step == 1, "guilda/Helena nao dao historia principal")
	game.guild_rank = "Lenda"
	check(not game._story_talk_helena() and game.story_step == 1, "patente nao avanca historia principal")
	game.ruins_stage = 2
	game._advance_story_events()
	check(game.story_step == 3, "evento da reliquia abre Cap II fora da guilda")
	for pdef in game.portal_defs:
		var spst: Dictionary = game._portal_st(String(pdef["id"]))
		spst["done"] = false
	game._advance_story_events()
	check(game.story_step == 3, "sem portal concluido a historia nao avanca")
	var pst: Dictionary = game._portal_st("cripta_profunda")
	pst["done"] = true
	check(game._story_any_portal_done(), "portal concluido detectado")
	game._advance_story_events()
	check(game.story_step == 4, "evento do portal avanca historia")
	game.dragon_stage = 2
	game._advance_story_events()
	check(game.story_step == 5, "evento do dragao abre Cap III sem patente")
	var cq_coins_before_story: int = int(game.coins)
	game._examine_story_marco()
	check(game.story_step == 6 and game.story_reward_claimed, "retorno ao Marco fecha a historia com recompensa")
	check(game.coins > cq_coins_before_story, "recompensa final da historia paga em moedas")
	game._examine_story_marco()
	check(game.coins == cq_coins_before_story + 3000, "recompensa da historia nao duplica")
	game.story_step = 5
	game.story_reward_claimed = false
	var story_save := "user://test_story_save.json"
	check(game.save_game(story_save), "salvar historia funciona")
	game.story_step = 0
	check(game.load_game(story_save), "carregar historia funciona")
	check(game.story_step == 5, "save/load preserva o passo da historia")

	# --- atmosfera: ciclo dia/noite, clima por regiao, musica sintetizada ---
	var atmo_rep: Dictionary = game.atmosphere_report()
	check(int(atmo_rep["night_lights"]) > 10, "lanternas/fogueiras registradas para acender a noite")
	game.set_time_of_day(23.0)
	check(game.sun_light.light_energy < 0.3 and game.daylight_factor < 0.25, "noite escurece sol e ceu (lua fraca)")
	game.set_time_of_day(12.0)
	check(game.sun_light.light_energy > 0.8 and game.daylight_factor > 0.8, "meio-dia claro")
	game.advance_time(360.0)
	check(absf(game.game_time_h) < 0.01 or game.game_time_h > 23.9, "tempo avanca e vira o dia")
	game.force_weather("rain")
	check(game.weather_kind == "rain" and game.rain_particles.emitting, "chuva liga particulas")
	game.force_weather("snow")
	check(game.weather_kind == "snow" and game.snow_particles.emitting and not game.rain_particles.emitting, "neve liga particulas proprias")
	check(game.weather_suitability_at(game._wpos(Vector3(52, 0, 64))) == "rain", "pantano e regiao de chuva")
	check(game.weather_suitability_at(game._wpos(Vector3(-58, 0, -104))) == "snow", "Picos Gelados e regiao de neve")
	check(game._music_stream_for("exploration") != null and game._music_stream_for("exploration").data.size() > 100000, "musica de exploracao sintetizada em loop")
	check(game._music_stream_for("city") != null and game._music_stream_for("combat") != null, "musica de cidade e combate geradas")
	check(game._music_stream_for("combat").loop_mode == AudioStreamWAV.LOOP_FORWARD, "musica de combate em loop")
	game.set_music_volume(0.3)
	game.music_muted = true
	check(absf(game.music_volume - 0.3) < 0.001 and game.music_muted, "volume/mudo da musica ajustaveis")
	game.music_muted = false
	game._rest_full("teste")
	check(absf(game.game_time_h - 7.0) < 0.001, "descansar avanca ate de manha (07:00)")
	game.set_time_of_day(21.5)
	game.force_weather("rain")
	game.set_music_volume(0.25)
	game.music_muted = true
	var atmo_save := "user://test_atmo_save.json"
	check(game.save_game(atmo_save), "salvar com hora/clima/musica")
	game.set_time_of_day(9.0)
	game.force_weather("clear")
	game.set_music_volume(0.9)
	game.music_muted = false
	check(game.load_game(atmo_save), "carregar hora/clima/musica")
	check(absf(game.game_time_h - 21.5) < 0.001 and game.weather_kind == "rain" and absf(game.music_volume - 0.25) < 0.001 and game.music_muted, "save/load preserva hora, clima e musica")
	game.force_weather("clear")
	game.set_time_of_day(9.0)
	game.set_music_volume(0.7)

	# --- equipamento travado por classe (pedido do Lissandro) ---
	game.player_class = "mago"
	if not game.owned_equipment.has("guerreiro_arma_1"):
		game.owned_equipment.append("guerreiro_arma_1")
	if not game.owned_equipment.has("mago_arma_1"):
		game.owned_equipment.append("mago_arma_1")
	game.equipped_weapon_id = ""
	check(not game.equip_equipment("guerreiro_arma_1") and game.equipped_weapon_id == "", "mago nao equipa espada de guerreiro")
	check(game.equip_equipment("mago_arma_1") and game.equipped_weapon_id == "mago_arma_1", "mago equipa o proprio cajado")
	game.player_class = "guerreiro"
	game.owned_equipment = ["guerreiro_arma_1", "mago_arma_3", "guerreiro_armadura_1"]
	game.potions = 2
	var grid_ids: Array = []
	for gi in game._char_grid_items():
		grid_ids.append(String(gi["id"]))
	check(grid_ids.has("guerreiro_arma_1") and grid_ids.has("item:pocao") and not grid_ids.has("mago_arma_3"), "inventario do guerreiro nao mostra cajado (so classe + pocoes)")
	game._refresh_forge_panel()
	check(game.forge_list.get_child_count() == 10, "ferraria mostra so os 10 itens da classe atual")
	game.player_class = "mago"
	var class_drop_id: String = game.spawn_equipment_drop("guerreiro_arma_3", game.player.position + Vector3(1, 0, 0))
	var class_drop_item := ""
	for dd in game.equipment_drops:
		if String(dd["id"]) == class_drop_id:
			class_drop_item = String(dd["item_id"])
	check(class_drop_item.begins_with("mago_"), "drop cai sempre da classe do jogador")
	game.collect_equipment_drop(class_drop_id)
	game.owned_equipment = ["guerreiro_arma_3", "mago_arma_1"]
	game.equipped_weapon_id = "guerreiro_arma_3"
	game.forge_applied = {"dmg": 26.0, "hp": 0.0, "mp": 0.0}
	game.weapon_damage = 41.0
	var class_save := "user://test_class_lock_save.json"
	check(game.save_game(class_save), "salvar com item de outra classe equipado (save antigo)")
	game.equipped_weapon_id = "mago_arma_1"
	check(game.load_game(class_save), "carregar save antigo com item de outra classe")
	check(game.equipped_weapon_id == "" and game.owned_equipment.has("guerreiro_arma_3"), "save migra: desequipa outra classe sem perder o item")
	check(float(game.forge_applied.get("dmg", -1.0)) == 0.0 and game.weapon_damage < 41.0, "save migra: bonus do item de outra classe removido")

	# --- Asset Library: Sky3D, grama texturizada, particulas, impacto, chefe fase 2 ---
	check(game.sky3d_node != null, "Sky3D (MIT) integrado como ceu dinamico")
	game.set_time_of_day(12.0)
	check(absf(float(game.sky3d_node.get("current_time")) - 12.0) < 0.01, "Sky3D segue o relogio do jogo")
	game.set_time_of_day(23.0)
	check(game.daylight_factor < 0.25, "noite continua noite com Sky3D")
	game.set_time_of_day(10.0)
	check(game.textured_grass_count > 4000, "grama texturizada SimpleGrassTextured densa (%d)" % game.textured_grass_count)
	var burst_tex: CPUParticles3D = game.burst_particles(game, game.player.position, Color(1, 0.6, 0.4), 8)
	check(burst_tex.mesh != null and (burst_tex.mesh as QuadMesh).material != null and ((burst_tex.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture != null, "particulas com textura Kenney Particle Pack CC0")
	check(load("res://assets/audio/kenney_impact/impactMetal_medium_000.ogg") != null, "som de impacto Kenney CC0 carrega")
	check(load("res://assets/audio/kenney_impact/footstep_grass_000.ogg") != null, "passo na grama Kenney CC0 carrega")
	var boss2_node := Node3D.new()
	boss2_node.position = game.player.position + Vector3(3, 0, 0)
	game.add_child(boss2_node)
	var boss2_lbl := Label3D.new()
	boss2_node.add_child(boss2_lbl)
	var boss2 := {"node": boss2_node, "hp": 600.0, "max_hp": 1000.0, "kind": "test_boss", "damage": 20.0, "speed": 2.0, "home": boss2_node.position, "label": boss2_lbl, "name": "Chefe Teste", "attack_cd": 0.0, "phase": 0.0}
	game.enemies.append(boss2)
	game.damage_enemy(boss2, 150.0)
	check(bool(boss2.get("phase2", false)) and float(boss2["damage"]) > 20.0 and float(boss2["speed"]) > 2.0, "chefe entra na fase 2 a 50% (dano/velocidade sobem)")
	game.enemies.erase(boss2)
	boss2_node.queue_free()

	# --- natação + montaria + biblioteca de assets (MegaKit/freegameassets/Asset Library) ---
	game.set_time_of_day(10.0)
	game.force_weather("clear")
	game.player.position = game._wpos(Vector3(34, 0.1, -18))
	check(game.water_at(game.player.position), "rio e agua nadavel")
	check(not game.water_at(game._wpos(Vector3(0, 0.1, 20))), "floresta nao e agua")
	game.player.position = game._wpos(Vector3(104, 0.1, -38))
	check(game.water_at(game.player.position), "mar da Costa e agua nadavel")
	game.player.position = game._wpos(Vector3(0, 0.1, -52))
	game.mounted = false
	game.swimming = false
	check(game.mount_node != null, "cavalo da montaria existe no mundo")
	check(game.toggle_mount() and game.mounted, "J monta no cavalo (chama se longe)")
	check(game.toggle_mount() and not game.mounted, "J desmonta")
	game.player.position = game._wpos(Vector3(34, 0.1, -18))
	check(not game.toggle_mount() and not game.mounted, "nao monta dentro da agua")
	game.player.position = game._wpos(Vector3(0, 0.1, -52))
	game.toggle_mount()
	var mount_save := "user://test_mount_save.json"
	check(game.save_game(mount_save), "salvar com cavalo")
	game.mount_node.position = Vector3(999, 0, 999)
	check(game.load_game(mount_save) and not game.mounted and game.mount_node.position.x < 620.0, "load restaura posicao do cavalo desmontado")
	check(load("res://assets/models/quaternius_nature/CommonTree_1.gltf") != null, "MegaKit Quaternius CC0 carrega (CommonTree)")
	check(load("res://assets/models/quaternius_nature/Pine_1.gltf") != null, "MegaKit Quaternius CC0 carrega (Pine)")
	check(load("res://assets/models/freegameassets/pixel-fantasy-3d-models/palisade-wall.glb") != null, "Pixel Fantasy CC0 carrega (palisade)")
	check(load("res://assets/models/freegameassets/painterly-fantasy-3d-models/painterly-fantasy-owl-sentinel-statue.glb") != null, "Painterly Fantasy CC0 carrega (estatua)")
	check(FileAccess.file_exists("res://assets/library/terrain3d.zip"), "biblioteca Asset Library: Terrain3D baixado")
	check(FileAccess.file_exists("res://assets/library/protonscatter.zip"), "biblioteca Asset Library: ProtonScatter baixado")
	check(DirAccess.get_files_at("res://assets/models/freegameassets/pixel-fantasy-3d-models").size() >= 200, "biblioteca Pixel Fantasy com 200+ modelos")
	check(DirAccess.get_files_at("res://assets/models/quaternius_nature").size() >= 100, "biblioteca MegaKit com modelos+texturas")

	# --- biblioteca integrada + vegetacao do mundo inteiro por bioma ---
	check(game.library_prop_count >= 40, "props da biblioteca integrados cidade/vila/guilda/masmorra (%d)" % game.library_prop_count)
	check(load("res://assets/models/library/props/Barrel.gltf") != null, "Fantasy Props Quaternius CC0 carrega")
	check(load("res://assets/models/library/village/Prop_Chimney.gltf") != null, "Medieval Village Quaternius CC0 carrega")
	check(load("res://assets/models/library/dungeon_modular/Arch.fbx") != null, "dungeon modular Quaternius CC0 carrega")
	check(load("res://assets/models/library/bestiary/Imp.glb") != null, "Bestiary Imp CC0 carrega")
	check(load("res://assets/models/library/outfits/Female_Ranger.gltf") != null, "outfit Quaternius CC0 carrega")
	check(load("res://assets/audio/ci_sounds/sword_clash.wav") != null, "som 400+ Sounds Pack CC0 carrega")
	check(load("res://assets/skies_binbun/shader/main.gdshader") != null, "Godot Skies binbun CC0 carrega")
	var imp_found := false
	for e in game.enemies:
		if String(e.get("kind", "")) == "bestiary_imp":
			imp_found = true
	check(imp_found, "Imp do Bestiary spawnado na masmorra")
	var weapon_paths := {}
	for it in game.forge_catalog():
		if String(it["slot"]) == "weapon":
			weapon_paths[game.weapon_model_path(it)] = true
			check(load(game.weapon_model_path(it)) != null, "arma real KayKit carrega: " + String(it["name"]))
	check(weapon_paths.size() >= 12, "armas reais variadas por classe/estrela (%d modelos)" % weapon_paths.size())
	check(game.world_grass_count > 150000, "grama densa no mundo inteiro (%d tufos)" % game.world_grass_count)
	check(game.world_tree_count > 1200, "arvores espalhadas pelo mundo inteiro (%d)" % game.world_tree_count)
	check(game.world_accent_count > 800, "arbustos/flores/cactos por bioma (%d)" % game.world_accent_count)
	check(String(game._biome_style("Picos Gelados 🏔")["tree"]).begins_with("Pine"), "bioma neve: pinheiros nos Picos")
	check(String(game._biome_style("Deserto das Miragens 🔥")["accent"]) == "CACTUS", "bioma deserto: cactos")
	check(String(game._biome_style("Cogumelos 🍄")["accent"]).contains("Mushroom"), "bioma Charco: cogumelos")
	check(game._biome_style("Cerejeiras 🌸")["tint"] != game._biome_style("Bambu 🐼")["tint"], "biomas florais com tint proprio")

	# --- camera 1a/3a pessoa + slider nas configuracoes ---
	game.set_cam_dist(6.5)
	check(not game.first_person and absf(game.cam_dist - 6.5) < 0.01, "3a pessoa sobre o ombro a 6.5m")
	game.toggle_camera_mode()
	check(game.first_person and game.cam_dist < 0.6, "P alterna para 1a pessoa")
	game.toggle_camera_mode()
	check(not game.first_person and absf(game.cam_dist - 6.5) < 0.01, "P volta para 3a pessoa na distancia salva")
	game.set_cam_dist(0.0)
	check(game.first_person, "slider no minimo = 1a pessoa")
	game.handle_mouse_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check(not game.first_person and game.cam_dist > 0.6, "rodinha afasta da 1a para 3a pessoa")
	game.set_cam_dist(3.25)
	var cam_save := "user://test_cam_save.json"
	check(game.save_game(cam_save), "salvar com distancia de camera")
	game.set_cam_dist(12.0)
	check(game.load_game(cam_save) and absf(game.cam_dist - 3.25) < 0.01, "distancia da camera persiste no save")
	game.set_cam_dist(10.5)

	# --- bases inimigas, armadilhas e IA de esquadrao ---
	check(game.enemy_bases.size() >= 6, "bases inimigas pelo mundo (%d)" % game.enemy_bases.size())
	var trap_kinds := {}
	for tr in game.base_traps:
		trap_kinds[String(tr["kind"])] = true
	check(trap_kinds.size() >= 4, "armadilhas: espinhos/urso/caixa/alarme (%d tipos)" % trap_kinds.size())
	var squad_roles := {}
	var guard = null
	for e in game.enemies:
		if String(e.get("squad_id", "")) == "bandit_fort":
			squad_roles[String(e.get("role", ""))] = true
			guard = e
	check(squad_roles.has("tank") and squad_roles.has("archer") and squad_roles.has("flank_l"), "esquadrao com tanque/arqueiro/flanco")
	game.player.position = game._wpos(Vector3(38, 0.1, -70))
	game.cam_yaw = 0.0
	var squad_tank = null
	var squad_archer = null
	for e in game.enemies:
		if String(e.get("squad_id", "")) == "bandit_fort" and String(e.get("role", "")) == "tank":
			squad_tank = e
		if String(e.get("squad_id", "")) == "bandit_fort" and String(e.get("role", "")) == "archer":
			squad_archer = e
	check(game._squad_target(squad_tank).distance_to(game.player.position) < 2.5, "tanque fica na frente (perto)")
	check(game._squad_target(squad_archer).distance_to(game.player.position) > 9.0, "arqueiro fica atras (longe)")
	guard["hp"] = float(guard["max_hp"]) * 0.2
	check(game._squad_target(guard).distance_to(guard["base_center"]) < 0.1, "ferido recua para a base")
	guard["hp"] = guard["max_hp"]
	game.squad_alert["bandit_fort"] = true
	game.player.position = game._wpos(Vector3(38, 0.1, -70)) + Vector3(200, 0, 0)
	game._squad_ai(guard, 0.016, 200.0)
	check(String(guard["ai_state"]) == "return", "limite de perseguicao: volta ao posto")
	var cq_coins_before: int = game.coins
	game.open_base_chest("bandit_fort")
	check(game.coins == cq_coins_before + 350, "bau da base da recompensa")
	game.open_base_chest("bandit_fort")
	check(game.coins == cq_coins_before + 350, "bau da base nao repete recompensa")

	# --- animacoes por acao (KayKit + Universal Animation Library) ---
	check(game.player_anim != null and game.player_anim.has_animation("Dodge_Forward"), "animacao de dash existe")
	check(game.player_anim.has_animation("Blocking") and game.player_anim.has_animation("PickUp"), "animacoes de bloqueio/coletar existem")
	check(game.player_anim.has_animation("Sit_Chair_Idle"), "animacao de montar (sentado) existe")
	check(load("res://assets/models/library/animations/UAL1_Standard.glb") != null, "Universal Animation Library Quaternius CC0 carrega")
	check(game.living_objects.size() >= 6, "fogueiras vivas das bases (%d)" % game.living_objects.size())

	# --- visual anime ---
	check(game.mat(Color.RED).diffuse_mode == BaseMaterial3D.DIFFUSE_TOON, "cel shading toon nos materiais")
	check(game.odyron_castle_count >= 8, "etapa3 castelo modelo real + torres/janelas (%d)" % game.odyron_castle_count)
	check(game.odyron_plaza_count >= 10, "etapa3 praca/fonte/lanternas (%d)" % game.odyron_plaza_count)
	check(game.grass_aa_enabled, "grama com alpha-to-coverage anti-serrilhado")
	check(game.capital_wall_count >= 28, "etapa4 muralha/torres capital imperial (%d)" % game.capital_wall_count)
	check(game.capital_gate_count >= 3, "etapa4 portoes da capital (%d)" % game.capital_gate_count)
	check(game.capital_building_count >= 15, "etapa4 castelo/distrito imperial (%d)" % game.capital_building_count)
	check(game.capital_plaza_count >= 20, "etapa4 praca/fonte/avenidas capital (%d)" % game.capital_plaza_count)
	check(game.capital_tree_count >= 12, "etapa4 arvores texturizadas capital (%d)" % game.capital_tree_count)
	check(game.building_textured_count >= 8, "casas capital texturizadas 4K, nada liso (%d)" % game.building_textured_count)
	check(game.capital_castle_height >= 70.0, "458 castelo imperial dominante (%0.0f m)" % game.capital_castle_height)
	check(game.capital_plaza_radius >= 24.0, "458 praca/fonte ampla no meio (raio %0.0f)" % game.capital_plaza_radius)
	check(game.capital_avenue_width >= 14.0, "458 avenidas largas (%0.0f m)" % game.capital_avenue_width)
	check(game.capital_outer_wall_radius >= 68.0, "458 muralha externa extensa (raio %0.0f)" % game.capital_outer_wall_radius)
	check(game.synty_count >= 16, "460 Synty integrado na capital Starter/Pride/Bow/FX (%d)" % game.synty_count)
	check(load("res://Assets/Synty/PolygonStarter/Prefabs/SM_Generic_Tree_01.tscn") != null, "Synty Starter Godot carrega")
	check(load("res://assets/synty_converted/synty_crossbow.glb") != null, "Synty besta convertida carrega")
	check(game.capital_garden_count >= 40, "458 jardins/cerejeiras reais/flores/estatuas na capital (%d)" % game.capital_garden_count)
	check(load("res://assets/models/garden/cherry_tree_blossom_3dassets.glb") != null, "cerejeira real CC0 baixada carrega")
	check(game.capital_blue_tower_count >= 18, "458 muitas torres azuis na muralha (%d)" % game.capital_blue_tower_count)
	check(game.capital_branch_count >= 8, "etapa4 ruas ramificadas praca-instalacoes (%d)" % game.capital_branch_count)
	check(game.capital_life_count >= 12, "461 vida NPC na capital mercado/praca/portoes (%d)" % game.capital_life_count)
	check(game.capital_market_count >= 24, "461 mercado denso barracas/carrinhos/caixas capital (%d)" % game.capital_market_count)
	check(game.capital_street_detail_count >= 24, "461 ruas cheias lanternas/bancos/canteiros capital (%d)" % game.capital_street_detail_count)
	check(game.capital_garden_count >= 70, "461 jardins/cerejeiras densos dentro da capital (%d)" % game.capital_garden_count)
	check(game.capital_door_clear_count >= 8, "461 portas/acessos capital livres, casa nao bloqueia entrada (%d)" % game.capital_door_clear_count)
	check(game.capital_fountain_jet_count >= 17, "462 fonte jorra: jatos particulas c/ gravidade + respingo (%d)" % game.capital_fountain_jet_count)
	check(game.capital_interior_count >= 60, "463 interiores capital ricos mobilia texturizada guilda/ferraria/loja/estalagem/casas (%d)" % game.capital_interior_count)
	check(game.capital_interior_life_count >= 6, "463 vida NPC dentro das instalacoes da capital (%d)" % game.capital_interior_life_count)
	check(game.capital_district_count >= 10, "463 distritos capital sinalizados placas/estandartes (%d)" % game.capital_district_count)
	check(game.capital_door_clear_count >= 8, "463 portas capital seguem livres apos densificar (%d)" % game.capital_door_clear_count)
	check(game.capital_ring_street_count >= 24, "464 rua anelar pavimentada ligando distritos da capital (%d)" % game.capital_ring_street_count)
	check(game.capital_planter_count >= 8, "464 floreiras de pedra texturizadas na rua anelar (%d)" % game.capital_planter_count)
	check(game.capital_well_count >= 4, "464 pocos de pedra com telha nos quadrantes da capital (%d)" % game.capital_well_count)
	check(game.capital_festival_count >= 6, "464 varais de bandeirolas imperiais nas avenidas (%d)" % game.capital_festival_count)
	check(game.capital_life_count >= 18, "464 vida NPC ampliada ronda/mensageiro/padeira/musico (%d)" % game.capital_life_count)
	check(game.capital_door_clear_count >= 8, "464 portas capital livres apos rua anelar/pocos (%d)" % game.capital_door_clear_count)
	check(game.capital_triumphal_arch_count >= 3, "465 arcos triunfais imperiais avenidas sul/leste/oeste vao livre (%d)" % game.capital_triumphal_arch_count)
	check(game.capital_door_clear_count >= 8, "465 portas capital livres apos arcos triunfais (%d)" % game.capital_door_clear_count)
	check(game.capital_ceremonial_count >= 15, "466 praca cerimonial mosaico concentrico + 4 obeliscos capital (%d)" % game.capital_ceremonial_count)
	check(game.capital_door_clear_count >= 8, "466 portas capital livres apos praca cerimonial (%d)" % game.capital_door_clear_count)
	check(game.capital_brazier_count >= 8, "468 braseiros imperiais acesos ao redor da praca capital (%d)" % game.capital_brazier_count)
	check(game.capital_door_clear_count >= 8, "468 portas capital livres apos braseiros (%d)" % game.capital_door_clear_count)
	check(game.capital_canal_count >= 16, "470 canais ornamentais de agua avenida sul capital (%d)" % game.capital_canal_count)
	check(game.capital_door_clear_count >= 8, "470 portas capital livres apos canais (%d)" % game.capital_door_clear_count)
	check(game.capital_guard_post_count >= 6, "472 postos de guarda imperiais nos 3 portoes capital (%d)" % game.capital_guard_post_count)
	check(game.capital_door_clear_count >= 8, "472 portas capital livres apos postos de guarda (%d)" % game.capital_door_clear_count)
	check(game.capital_pavilion_count >= 4, "473 pavilhoes de jardim imperiais quadrantes capital (%d)" % game.capital_pavilion_count)
	check(game.capital_door_clear_count >= 8, "473 portas capital livres apos pavilhoes (%d)" % game.capital_door_clear_count)
	check(game.capital_pergola_count >= 8, "475 pergolados imperiais com rosas rua anelar capital (%d)" % game.capital_pergola_count)
	check(game.capital_door_clear_count >= 8, "475 portas capital livres apos pergolados (%d)" % game.capital_door_clear_count)
	check(game.capital_banner_count >= 10, "476 estandartes/escudos imperiais muralha externa capital (%d)" % game.capital_banner_count)
	check(game.capital_door_clear_count >= 8, "476 portas capital livres apos estandartes (%d)" % game.capital_door_clear_count)
	check(game.capital_reference_count >= 14, "477 referencias pedra clara fonte octogonal torres azuis janelas douradas pinheiros cerejeiras (%d)" % game.capital_reference_count)
	check(game.capital_door_clear_count >= 8, "477 portas capital livres apos referencias (%d)" % game.capital_door_clear_count)
	check(game.capital_palette_count >= 4, "478 paleta referencias pedra creme castelo claro telhado azul vivo (%d)" % game.capital_palette_count)
	check(game.capital_door_clear_count >= 8, "478 portas capital livres apos paleta (%d)" % game.capital_door_clear_count)
	check(game.capital_street_span_m >= 220.0 and game.capital_avenue_width >= 18.0 and game.capital_plaza_radius >= 30.0, "479 dimensoes ruas ponta a ponta %0.0f m largura %0.0f praca raio %0.0f" % [game.capital_street_span_m, game.capital_avenue_width, game.capital_plaza_radius])
	check(game.capital_span_count >= 20, "479 extensoes avenida fileiras/pilares de ponta (%d)" % game.capital_span_count)
	check(game.capital_door_clear_count >= 8, "479 portas capital livres apos ampliar ruas (%d)" % game.capital_door_clear_count)
	check(game.capital_avenue_finish_count >= 40, "480 acabamento extensoes meio-fio lanternas canteiros ponta a ponta (%d)" % game.capital_avenue_finish_count)
	check(game.capital_door_clear_count >= 8, "480 portas capital livres apos acabamento avenidas (%d)" % game.capital_door_clear_count)
	check(game.capital_castle_distance_m >= 80.0 and game.capital_outer_wall_radius >= 68.0 and game.capital_avenue_width >= 18.0, "481 espacoso fonte-castelo %0.0f m muralha raio %0.0f avenida %0.0f" % [game.capital_castle_distance_m, game.capital_outer_wall_radius, game.capital_avenue_width])
	check(game.capital_spacing_count >= 16, "481 jardins amplos entre ruas quadrantes (%d)" % game.capital_spacing_count)
	check(game.capital_door_clear_count >= 8, "481 portas capital livres apos espacar (%d)" % game.capital_door_clear_count)
	check(game.capital_castle_front_count >= 24, "482 frente castelo terraco escadaria gramados fachada dourada capital (%d)" % game.capital_castle_front_count)
	check(game.capital_door_clear_count >= 8, "482 portas capital livres apos frente castelo (%d)" % game.capital_door_clear_count)
	check(game.capital_stone_readability_count >= 18, "483 pedra creme legivel azul contido parterres avenida norte (%d)" % game.capital_stone_readability_count)
	check(game.capital_door_clear_count >= 8, "483 portas capital livres apos parterres (%d)" % game.capital_door_clear_count)
	check(game.capital_layout_outside_count >= 16 and game.capital_layout_min_building_radius > 68.0, "484 casas/instalacoes decorativas fora do circulo raio min %0.0f (%d)" % [game.capital_layout_min_building_radius, game.capital_layout_outside_count])
	check(Vector2(game._wpos(Vector3(0, 0, -92.9)).x, game._wpos(Vector3(0, 0, -92.9)).z + 449.0).length() > 68.0 and Vector2(game._wpos(Vector3(12.4, 0, -80)).x, game._wpos(Vector3(12.4, 0, -80)).z + 449.0).length() > 68.0, "484 guilda/ferraria fora do circulo, portas movidas juntas")
	check(game.capital_door_clear_count >= 8, "484 portas livres apos reorganizar layout (%d)" % game.capital_door_clear_count)
	check(game.capital_castle_garden_count >= 40, "485 jardim quintal ao redor todo castelo frente lados tras (%d)" % game.capital_castle_garden_count)
	check(game.capital_door_clear_count >= 8, "485 portas livres apos jardim do castelo (%d)" % game.capital_door_clear_count)
	check(game.capital_open_circle_count >= 24, "486 circulo aberto sem muralha interna, caminho de jardim (%d)" % game.capital_open_circle_count)
	check(game.capital_layout_min_building_radius > 68.0 and game.capital_castle_garden_count >= 40, "486 dentro so castelo/jardim/praca/fonte, casas fora")
	check(game.capital_giant_castle_count >= 24 and game.capital_castle_height >= 72.0, "487 castelo gigante alas claras telhado azul janelas douradas (%d)" % game.capital_giant_castle_count)
	check(game.capital_door_clear_count >= 8, "487 portas livres apos alas e mover instalacoes p fora (%d)" % game.capital_door_clear_count)
	check(game.capital_second_wall_radius >= 124.0 and game.capital_second_wall_count >= 60, "488 segunda muralha raio %0.0f em volta de tudo (%d)" % [game.capital_second_wall_radius, game.capital_second_wall_count])
	var ring_ok: bool = game.capital_ring_defs().size() >= 16
	var ring_min_gap := 999.0
	for rd in game.capital_ring_defs():
		var rr := Vector2((rd["pos"] as Vector3).x, (rd["pos"] as Vector3).z).length()
		if rr <= 68.0 or rr >= 124.0 or String(rd["service"]) == "" or String(rd["target"]) == "":
			ring_ok = false
	for i in game.capital_ring_defs().size():
		for j in range(i + 1, game.capital_ring_defs().size()):
			var pa: Vector3 = game.capital_ring_defs()[i]["pos"]
			var pb: Vector3 = game.capital_ring_defs()[j]["pos"]
			ring_min_gap = minf(ring_min_gap, Vector2(pa.x - pb.x, pa.z - pb.z).length())
	check(ring_ok and ring_min_gap >= 24.0, "488 anel casas/instalacoes entráveis com servico, espacadas min %0.0f m" % ring_min_gap)
	check(game.capital_ring_service_count >= 60 and game.capital_door_clear_count >= 8, "488 rua anelar/caminhos/portas do anel (%d)" % game.capital_ring_service_count)
	check(game.daysky_vivid_enabled and load("res://assets/skies_hdri/daysky_vivid.gdshader") != null, "472 ceu azul vibrante #2f8dca com nuvens DaySky brancas na frente, sem tingir nuvem")
	# 474 ciclo completo do ceu sem salto (paleta smoothstep)
	var pal_day: Dictionary = game.sky_cycle_palette(12.0)
	check((pal_day["top"] as Color).is_equal_approx(Color(0.20, 0.56, 0.80)) and float(pal_day["stars"]) == 0.0, "474 dia mantem azul vibrante aprovado sem estrelas")
	var pal_sunset: Dictionary = game.sky_cycle_palette(18.6)
	check((pal_sunset["horizon"] as Color).r > 0.9 and (pal_sunset["cloud_lit"] as Color).r > (pal_sunset["cloud_lit"] as Color).b + 0.35, "474 por do sol horizonte/nuvens quentes")
	var pal_night: Dictionary = game.sky_cycle_palette(22.0)
	check(float(pal_night["stars"]) > 0.9 and (pal_night["top"] as Color).b < 0.2 and float(pal_night["sun_energy"]) < 0.2, "474 noite escura com estrelas e sol fraco")
	var pal_dawn: Dictionary = game.sky_cycle_palette(6.0)
	check((pal_dawn["horizon"] as Color).r > 0.85 and (pal_dawn["cloud_lit"] as Color).r > (pal_dawn["cloud_lit"] as Color).b + 0.3, "474 amanhecer horizonte/nuvens quentes")
	var max_sky_step := 0.0
	var prev_pal: Dictionary = game.sky_cycle_palette(0.0)
	for step_i in range(1, 1201):
		var cur_pal: Dictionary = game.sky_cycle_palette(float(step_i) * 0.02)
		for key_name in ["top", "horizon", "cloud_lit", "cloud_shadow", "fog", "sun_color"]:
			var ca: Color = prev_pal[key_name]
			var cb: Color = cur_pal[key_name]
			max_sky_step = maxf(max_sky_step, maxf(absf(cb.r - ca.r), maxf(absf(cb.g - ca.g), absf(cb.b - ca.b))))
		max_sky_step = maxf(max_sky_step, absf(float(cur_pal["sun_energy"]) - float(prev_pal["sun_energy"])))
		prev_pal = cur_pal
	check(max_sky_step < 0.03, "474 gradiente continuo sem salto a cada 1,2 min (max %.3f)" % max_sky_step)
	game.set_time_of_day(12.0)
	var sky_day_res = game.world_environment.environment.sky
	game.set_time_of_day(22.0)
	check(game.world_environment.environment.sky == sky_day_res and game.hdri_active and game.sky_cycle_star_strength > 0.9, "474 mesmo ceu dia/noite, sem troca de env.sky")
	check(game.sun_light.light_energy < 0.2, "474 luz/sombra acompanham a noite")
	game.set_time_of_day(18.6)
	check(game.sun_light.light_color.r > game.sun_light.light_color.b + 0.4 and game.sky_cycle_horizon.r > 0.9, "474 luz/sombra acompanham o por do sol")
	game.set_time_of_day(10.0)
	check(game.conical_roof_count >= 12, "telhados conicos texturizados telha 4K, sem laranja chapado (%d)" % game.conical_roof_count)
	check(game.windmill_textured_count >= 2, "moinhos texturizados com pas de vela (%d)" % game.windmill_textured_count)
	check(game.hdri_loaded, "HDRI DaySkyHDRI054A 4K ambientCG CC0 carregado como ceu diurno")
	check(game.procedural_textured_count >= 300, "auditoria mundial: construcoes/props procedurais grandes ja texturizados 4K na entrada (%d)" % game.procedural_textured_count)
	check(game.model_prop_textured_count >= 30, "props Kenney/KayKit Dungeon chapados com detalhe 4K fora da capital (%d)" % game.model_prop_textured_count)
	var big_wall = game.add_box(game, Vector3(0, -500, 0), Vector3(6, 3, 0.4), Color(0.85, 0.80, 0.72))
	check((big_wall.mesh as BoxMesh).material is ShaderMaterial, "parede nova nasce texturizada (regra permanente)")
	var small_part = game.add_box(game, Vector3(0, -500, 0), Vector3(0.3, 0.3, 0.3), Color(0.85, 0.80, 0.72))
	check((small_part.mesh as BoxMesh).material is StandardMaterial3D, "peca pequena/personagem segue sem detalhe de construcao")
	var lit_window = game.add_box(game, Vector3(0, -500, 0), Vector3(2, 2, 0.2), Color(1.0, 0.76, 0.38), 0.0, 1.2)
	check((lit_window.mesh as BoxMesh).material is StandardMaterial3D, "janela emissiva segue acesa, sem textura de parede")
	check(game.world_environment.environment.adjustment_saturation >= 0.88 and game.world_environment.environment.adjustment_saturation <= 1.0, "grading cinematografico, saturacao contida sem neon")
	check(game.sparkles != null and game.sparkles.amount > 0, "particulas brilhantes no ar")

	# --- rodada 389: deserto limpo, morte animada, especializacoes, biblioteca ---
	check(game.desert_green_tree_count == 0, "deserto sem arvore verde (%d)" % game.desert_green_tree_count)
	check(game.desert_cactus_count >= 26, "deserto com cactos (%d)" % game.desert_cactus_count)
	check(game._is_arid_biome("Deserto das Miragens") and not game._is_arid_biome("Selva"), "bioma arido detectado")
	check(String(game._biome_style("Deserto das Miragens")["tree"]).begins_with("DeadTree"), "arvore do deserto e morta")
	var victim = game.spawn_wild_enemy("bandit", Vector3(2.5, 0, -70))
	var dying_before: int = game.dying_enemies.size()
	game.damage_enemy(victim, 99999.0)
	check(game.dying_enemies.size() == dying_before + 1, "morte entra na animacao de queda")
	check(not game.enemies.has(victim), "morto sai da lista de inimigos")
	var vnode = victim["node"]
	for step in 7:
		game._update_dying(0.09)
	check(is_instance_valid(vnode) and (absf(vnode.rotation.x) > 0.8 or game.dying_enemies.size() > 0), "inimigo tombou animado (rot %.2f)" % vnode.rotation.x)
	for step in 12:
		game._update_dying(0.09)
	check(game.dying_enemies.is_empty(), "corpo some apos a queda")
	check(game.spec_defs().size() == 12, "12 especializacoes (2 por classe)")
	game.player_class = "guerreiro"
	game.level = 19
	check(not game.choose_spec("berserker"), "especializacao bloqueada antes do Nv.20")
	game.level = 50
	var r389_dmg_before: float = game.weapon_damage
	check(game.choose_spec("berserker") and game.player_spec == "berserker", "escolhe especializacao")
	check(game.weapon_damage >= r389_dmg_before + 9.0, "berserker soma dano real")
	check(not game.choose_spec("piromante"), "nao escolhe especializacao de outra classe")
	check(game.choose_spec("guardiao") and game.player_spec == "guardiao", "troca de especializacao")
	check(load("res://assets/models/quaternius/cutemonsters__Penguin.glb") != null, "pinguim da biblioteca carrega")
	check(load("res://assets/models/quaternius/cutemonsters__Bat.glb") != null, "morcego cute da biblioteca carrega")
	check(game.library_prop_count >= 70, "props da biblioteca integrados (%d)" % game.library_prop_count)

	# --- DaySky padrao de dia: nuvem 3D oculta sob o HDRI (457) ---
	check(game.fluffy_clouds.size() >= 80, "nuvens cumulus 3D esparsas com volume (%d)" % game.fluffy_clouds.size())
	game.player.position = Vector3(0, 0.1, 0)
	game.set_time_of_day(10.5)
	game._update_clouds(0.1)
	var visible_clouds := 0
	for c in game.fluffy_clouds:
		if (c as Node3D).visible:
			visible_clouds += 1
	check(game.hdri_active, "DaySky HDRI ativo de dia (ceu padrao)")
	check(game.world_environment.environment.sky == game.hdri_sky_res, "ceu de dia e o panorama DaySky")
	check(visible_clouds == 0, "nuvens esfera/cumulus 3D ocultas sob o DaySky (%d visiveis)" % visible_clouds)
	var odyron_visible := 0
	for c in game.odyron_clouds:
		if (c as Node3D).visible:
			odyron_visible += 1
	check(game.odyron_clouds.size() >= 10 and odyron_visible == 0, "cumulus do Campo Odyron ocultas sob o DaySky (%d/%d)" % [odyron_visible, game.odyron_clouds.size()])
	if game.sky3d_node != null:
		check(not bool(game.sky3d_node.get("clouds_enabled")), "camadas de nuvem do Sky3D desligadas sob o DaySky")
	game.set_time_of_day(17.5)
	game._update_clouds(0.1)
	visible_clouds = 0
	for c in game.fluffy_clouds:
		if (c as Node3D).visible:
			visible_clouds += 1
	check(game.hdri_active and visible_clouds == 0 and game.world_environment.environment.sky == game.hdri_sky_res, "474 por do sol: mesmo ceu DaySky tingido, sem troca/nuvem esfera (%d)" % visible_clouds)
	game.set_time_of_day(10.5)
	if game.sky3d_node != null and game.sky3d_node.get("sky") != null:
		check(float(game.sky3d_node.get("sky").get("cumulus_coverage")) >= 0.7, "cumulus Sky3D denso")
		check(float(game.sky3d_node.get("sky").get("cirrus_coverage")) >= 0.7, "cirrus Sky3D denso")

	check(game.ref_cliff_count >= 60, "penhascos azul-acinzentados (%d)" % game.ref_cliff_count)
	check(game.ref_color_tree_count >= 80, "arvores grandes coloridas (%d)" % game.ref_color_tree_count)
	check(game.ref_fence_count >= 80, "cercas de madeira nas estradas (%d)" % game.ref_fence_count)

	# --- rodada 395: ceu anime azul vivo, 4K, OGA/Kenney, escala humana ---
	check(game.anime_sky_mat != null, "ceu anime original ativo (azul vivo + cumulus)")
	if game.anime_sky_mat != null:
		game.set_time_of_day(10.5)
		check(float(game.anime_sky_mat.get_shader_parameter("day_factor")) > 0.7, "ceu anime em modo dia")
		check(float(game.anime_sky_mat.get_shader_parameter("cloud_cover")) >= 0.5, "cobertura de nuvens cumulus")
	check(game.hires_ground_sets >= 10, "solos principais 4K integrados (%d)" % game.hires_ground_sets)
	var tex4k := load("res://assets/textures_hires/leafy_grass_diff_4k.jpg") as Texture2D
	check(tex4k != null and tex4k.get_width() >= 4096, "textura 4K carrega em 4096px")
	check(game.oga_ruin_count >= 12, "ruinas OGA/Kenney integradas (%d)" % game.oga_ruin_count)
	check(game.oga_monster_count >= 5, "monstros OGA/Kenney no mundo (%d)" % game.oga_monster_count)
	check(load("res://assets/models/oga_ruins/temple_ruin.glb") != null, "templo de ruina OGA carrega")
	check(load("res://assets/skies_kenney/skybox-day.png") != null, "skybox Kenney CC0 carrega")
	check(game.HUMAN_HEIGHT_M >= 1.75 and game.HUMAN_HEIGHT_M <= 1.85, "escala humana real preparada (1,8 m)")
	check(game.swap_protagonist_visual(game.PROTAGONIST_MODEL), "troca de modelo do protagonista funciona")
	check(game.player_visual.get_node_or_null("ProtagonistModel") != null, "modelo do protagonista substituivel")

	# --- rodada 399: copas texturizadas, sem tint chapado, cores naturais ---
	check(game.canopy_textured_count >= 100, "copas coloridas com textura de folhas (%d)" % game.canopy_textured_count)
	for tex_name in ["Leaves_twisted_orange.png", "Leaves_twisted_pink.png", "Leaves_twisted_yellow.png", "Leaves_normal_yellow.png"]:
		var lt := load("res://assets/models/quaternius_nature/" + tex_name) as Texture2D
		check(lt != null and lt.get_width() >= 1024, "textura de copa tingida carrega: " + tex_name)
	check(game.world_environment.environment.adjustment_saturation <= 1.15, "saturacao natural sem neon (%.2f)" % game.world_environment.environment.adjustment_saturation)

	# --- rodada 403: props/placas/santuarios texturizados, sem chapado ---
	check(game.flat_prop_replaced_count >= 150, "props procedurais chapados trocados por modelos texturizados (%d)" % game.flat_prop_replaced_count)
	check(game.textured_shrine_count >= 5, "santuarios da estrada com pilares/altar de pedra (%d)" % game.textured_shrine_count)
	check(game.textured_shrine_count == game.giant_shrine_count, "todos os santuarios da estrada texturizados (%d/%d)" % [game.textured_shrine_count, game.giant_shrine_count])
	for mp in ["sign.glb", "tent_detailedOpen.glb", "campfire_stones.glb", "fence_planksDouble.glb"]:
		check(load("res://assets/models/kenney_props/" + mp) != null, "modelo Kenney Nature integrado carrega: " + mp)
	var wood4k := load("res://assets/textures_hires/brown_planks_03_diff_4k.jpg") as Texture2D
	check(wood4k != null and wood4k.get_width() >= 4096, "textura de madeira 4K carrega em 4096px")

	# --- rodada 407: nuvens grandes/numerosas + verticalidade ---
	check(game.giant_cliff_count >= 250, "penhascos/paredes gigantes (%d)" % game.giant_cliff_count)
	check(game.giant_structure_count >= 6, "estruturas gigantes (%d)" % game.giant_structure_count)
	check(game.ravine_count >= 1, "vala profunda com ponte (%d)" % game.ravine_count)
	check(game.anime_sky_mat != null and float(game.anime_sky_mat.get_shader_parameter("cloud_cover")) >= 0.7, "cobertura de nuvens do ceu alta")

	# --- rodada 411: valas/terraços espalhados, nuvens com volume, rocha escura ---
	check(game.ravine_count >= 6, "valas/canions espalhados pelo mundo (%d)" % game.ravine_count)
	check(game.terrace_count >= 6, "terracos/desniveis jogaveis espalhados (%d)" % game.terrace_count)
	check(game.cloud_puff_volume >= 0.75, "nuvens com volume, sem disco achatado (escala Y media %.2f)" % game.cloud_puff_volume)
	var cliff4k := load("res://assets/textures_hires/rock058_diff_4k.jpg") as Texture2D
	check(cliff4k != null and cliff4k.get_width() >= 4096, "textura 4K de penhasco integrada")
	check(game.rock_mat().albedo_color.r < 0.55, "rocha gigante escura azul-acinzentada, nao palida")
	check(game.climbable_mountain_count >= 5, "montanhas escalaveis ate o topo (%d)" % game.climbable_mountain_count)
	check(game.mountain_summits.size() >= 5, "topos com recompensa (%d)" % game.mountain_summits.size())
	var coins_mtn: int = game.coins
	check(game.claim_summit(0) and game.coins == coins_mtn + 800, "recompensa do topo paga uma vez")
	check(not game.claim_summit(0), "recompensa do topo nao duplica")

	# --- rodada 418: montanha suavizada, rampa apoiada, agua anime, hi-res ---
	check(game.mountain_layer_count >= 25, "camadas/platos gramados nas montanhas (%d)" % game.mountain_layer_count)
	check(game.ramp_support_count >= 40, "apoios de pedra sob a rampa (%d)" % game.ramp_support_count)
	check(game.water_surface_count >= 15, "superficies com shader de agua anime (%d)" % game.water_surface_count)
	check(load("res://assets/water_anime/anime_water.gdshader") != null, "shader de agua anime carrega")
	var g004 := load("res://assets/textures_hires/grass004_diff_4k.jpg") as Texture2D
	check(g004 != null and g004.get_width() >= 4096, "grama ambientCG Grass004 4K integrada")
	var r064 := load("res://assets/textures_hires/rock064_diff_4k.jpg") as Texture2D
	check(r064 != null and r064.get_width() >= 4096, "pedra ambientCG Rock064 4K integrada")
	check(game.hires_ground_sets >= 12, "conjuntos hi-res integrados (%d)" % game.hires_ground_sets)
	check(game.water_mat() != null and game.water_mat(1.0) != null, "material de agua e cachoeira criam")

	# --- qualidade maxima: anti-aliasing, anisotropia, Full HD ---
	check(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")) >= 2, "MSAA 3D ativo contra serrilhado (%d)" % int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")))
	check(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa")) >= 1, "FXAA de tela ativo")
	check(int(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level")) >= 3, "anisotropia alta nas texturas 4K")
	check(int(ProjectSettings.get_setting("display/window/size/viewport_width")) >= 1920, "resolucao Full HD 1920x1080")

	# --- rodada 422: borda irregular dos platos, lagos enquadrados, hi-res ---
	check(game.plateau_edge_decor_count >= 400, "rochas/vegetacao quebrando disco dos platos (%d)" % game.plateau_edge_decor_count)
	check(game.lake_shore_decor_count >= 40, "margem baixa dos lagos das montanhas (%d)" % game.lake_shore_decor_count)
	var g001 := load("res://assets/textures_hires/grass001_diff_4k.jpg") as Texture2D
	check(g001 != null and g001.get_width() >= 4096, "grama ambientCG Grass001 4K integrada")
	var r058 := load("res://assets/textures_hires/rock058_diff_4k.jpg") as Texture2D
	check(r058 != null and r058.get_width() >= 4096, "pedra ambientCG Rock058 4K integrada")
	check(game.grass001_mat() != null and game.rock058_mat() != null, "materiais Grass001/Rock058 criam")

	# --- auditoria prompt: reputacao, faccoes, venda, respawn, streaming ---
	var rep0: int = game.guild_reputation
	check(game.gain_guild_reputation(25) == rep0 + 25 and int(game.faction_rep["guilda"]) == rep0 + 25, "reputacao na guilda sobe e sincroniza faccao")
	check(game.guild_reputation_title() != "", "titulo de reputacao (%s)" % game.guild_reputation_title())
	check(game.join_faction("cacadores") and game.player_faction == "cacadores", "faccao jogavel Cacadores")
	check(not game.join_faction("ordem_eclipse"), "Ordem do Eclipse nao e faccao jogavel")
	game.cycle_faction()
	check(game.player_faction == "moradores", "tecla U alterna faccao (%s)" % game.player_faction)
	game.potions = 2
	var coins_sell: int = game.coins
	check(game.sell_item("pocao") and game.potions == 1 and game.coins > coins_sell, "venda de item ao comerciante paga moedas")
	game.herbs_material = 0
	check(not game.sell_item("erva"), "nao vende item que nao tem")
	var wild: Dictionary = game.spawn_wild_enemy("rat", Vector3(-10, 0, 26))
	check(not wild.is_empty() and String(wild.get("archetype", "")) == "rat", "criatura selvagem com arquetipo p/ respawn")
	var queue0: int = game.respawn_queue.size()
	game.kill_enemy(wild)
	check(game.respawn_queue.size() == queue0 + 1, "morte de criatura selvagem agenda respawn")
	game.player.position = game._wpos(Vector3(0, 0.1, 120))
	for q in game.respawn_queue:
		q["t"] = 0.0
	var respawn0: int = game.respawn_count
	game._update_respawns(0.1)
	check(game.respawn_count > respawn0, "respawn recoloca criatura longe do jogador (%d)" % game.respawn_count)
	game.update_region_culling(true)
	check(game.active_stream_region != "" and game.streamed_visible_count > 0, "streaming por regiao ativa (%s, %d visiveis)" % [game.active_stream_region, game.streamed_visible_count])

	# --- rodada 426: clareira do Lago Espelhado (captura 424 tapada por copa) ---
	check(game.lake_shore_tree_count == 0, "nenhuma arvore plantada na clareira do Lago Espelhado (%d)" % game.lake_shore_tree_count)
	check(game.lake_shore_blocked_count > 0, "clareira do lago barrou candidatos a arvore (%d)" % game.lake_shore_blocked_count)
	check(game._near_mirror_lake(game._mirror_lake_world()), "centro do Lago Espelhado dentro da clareira")
	check(not game._near_mirror_lake(game._wpos(Vector3(0, 0.1, 20))), "Floresta do Despertar fora da clareira do lago")

	# --- rodada 426-429: horizonte visivel, nuvens altas, plato organico, hi-res ---
	check(game.horizon_peak_count >= 80, "picos/colinas do horizonte sempre visiveis (%d)" % game.horizon_peak_count)
	check(game.camera.far >= 1500.0, "camera alcanca o horizonte (far %.0f)" % game.camera.far)
	check(game.cloud_min_height >= 85.0, "nuvens 3D altas, sem tapar a vista (min %.0f m)" % game.cloud_min_height)
	var g037 := load("res://assets/textures_hires/ground037_diff_4k.jpg") as Texture2D
	check(g037 != null and g037.get_width() >= 4096, "terra umida ambientCG Ground037 4K integrada")
	var sn010 := load("res://assets/textures_hires/snow010a_diff_4k.jpg") as Texture2D
	check(sn010 != null and sn010.get_width() >= 4096, "neve ambientCG Snow010A 4K integrada")
	check(game.ground037_mat() != null and game.snow010a_mat() != null, "materiais Ground037/Snow010A criam")
	check(game.hires_ground_sets >= 16, "conjuntos hi-res integrados (%d)" % game.hires_ground_sets)

	# --- rodada 429-431: picos distantes texturizados + Ground110 hi-res ---
	check(game.horizon_textured_count >= 120, "picos/colinas/ombros do horizonte texturizados 4K (%d)" % game.horizon_textured_count)
	check(game.horizon_shoulder_count >= 48, "ombros rochosos quebrando silhueta dos picos (%d)" % game.horizon_shoulder_count)
	var g110 := load("res://assets/textures_hires/ground110_diff_4k.jpg") as Texture2D
	check(g110 != null and g110.get_width() >= 4096, "terra seca ambientCG Ground110 4K integrada da biblioteca")
	check(game.ground110_mat() != null and game.horizon_peak_mat(0).normal_enabled, "materiais Ground110/pico com normal (relevo)")

	# --- rodada 431-433: nuvens suaves, rochas proximas, hi-res novo ---
	check(game.cloud_min_height >= 120.0, "nuvens bem altas, sem tapar a vista (min %.0f m)" % game.cloud_min_height)
	check(game.cloud_soft_count >= 2000, "tufos de nuvem suaves/translucidos (%d)" % game.cloud_soft_count)
	check(game.cloud_mat(Color.WHITE).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "material de nuvem translucido, sem bolha toon")
	check(game.mountain_core_textured_count >= 25, "nucleos das montanhas com pedra 4K (%d)" % game.mountain_core_textured_count)
	check(game.plateau_skirt_count >= 25, "saias sob os platos escondendo borda de disco (%d)" % game.plateau_skirt_count)
	for set_name in ["ground054", "pavingstones153", "planks037a"]:
		var tex := load("res://assets/textures_hires/%s_diff_4k.jpg" % set_name) as Texture2D
		check(tex != null and tex.get_width() >= 4096, "ambientCG %s 4K integrada da biblioteca" % set_name)
	check(game.ground054_mat().normal_enabled and game.pavingstones153_mat().normal_enabled and game.planks037a_mat().normal_enabled, "materiais Ground054/PavingStones153/Planks037A com normal")
	check(game.hires_ground_sets >= 20, "conjuntos hi-res integrados (%d)" % game.hires_ground_sets)

	# --- rodada 434-436: dragao Sketchfab expressivo + arena tijolo 4K ---
	var pack: Dictionary = game.sketchfab_pack_status()
	check(int(pack["total"]) == 65, "registro Sketchfab com 65 modelos (19+46) (%d)" % int(pack["total"]))
	check(int(pack["integrated"]) >= 1, "pelo menos o dragao Sketchfab integrado (%d)" % int(pack["integrated"]))
	var dragon_e: Dictionary = game._spawn_dragon(Vector3(-18, 3.0, 78))
	var dnode := dragon_e["node"] as Node3D
	var sv := dnode.get_node_or_null("SketchfabVisual") as Node3D
	check(sv != null, "Dragao Ancestral usa modelo Sketchfab (nao Quaternius)")
	if sv != null:
		var dbb: AABB = game._visible_model_aabb(sv, sv)
		var wingspan: float = dbb.size.x * sv.scale.x * dnode.scale.x
		check(wingspan >= 24.0, "envergadura imponente do dragao (%.1f m)" % wingspan)
		var visible_meshes := 0
		var stack: Array = [sv]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D and (n as MeshInstance3D).visible:
				visible_meshes += 1
			for c in n.get_children():
				stack.append(c)
		check(visible_meshes == 3, "diorama isolado: so dragao+dentes visiveis (%d malhas)" % visible_meshes)
	check(float(dragon_e.get("hit_radius", 0.0)) >= 7.0, "raio de acerto proporcional ao dragao gigante")
	check(game.dragon_arena_count >= 12, "arena do ninho com torres/arcos (%d)" % game.dragon_arena_count)
	for set_name in ["bricks097", "roofingtiles013a"]:
		var tex := load("res://assets/textures_hires/%s_diff_4k.jpg" % set_name) as Texture2D
		check(tex != null and tex.get_width() >= 4096, "ambientCG %s 4K integrada da biblioteca" % set_name)
	check(game.bricks097_mat().normal_enabled and game.roofingtiles013a_mat().normal_enabled, "materiais Bricks097/RoofingTiles013A com normal")
	check(game.hires_ground_sets >= 22, "conjuntos hi-res integrados (%d)" % game.hires_ground_sets)
	game.kill_enemy(dragon_e)


	# --- rodada 437-439: Vale Dourado (referencia fim de tarde) ---
	check(game.vale_terrace_count >= 5, "Vale Dourado com 5 terraços em camadas (%d)" % game.vale_terrace_count)
	check(game.vale_autumn_tree_count >= 15, "aglomerados de outono laranja/amarelo (%d)" % game.vale_autumn_tree_count)
	check(game.vale_pine_count >= 14, "pinheiros verde-escuros altos (%d)" % game.vale_pine_count)
	check(game.vale_grass_count >= 160, "grama alta dourada em primeiro plano (%d)" % game.vale_grass_count)
	check(game.vale_cliff_count >= 5, "formações rochosas gigantes ao fundo (%d)" % game.vale_cliff_count)
	var rw := load("res://assets/textures_hires/cliff_side_diff_4k.jpg") as Texture2D
	check(rw != null and rw.get_width() >= 4096, "rocha quente usa Rock058 4K ja integrada")
	check(game.rock_wall_warm_mat().normal_enabled and game.rock_wall_warm_mat().albedo_color.r > game.rock_wall_warm_mat().albedo_color.b, "material de rocha quente bege-rosado com normal")
	check(game.hires_ground_sets >= 22, "conjuntos hi-res integrados (%d)" % game.hires_ground_sets)
	check(game.sun_light != null and game.sun_light.directional_shadow_max_distance >= 250.0, "sombras de longa distancia, qualidade maxima")
	# --- rodada 440+: lotes Sketchfab 62/65 com streaming ---
	var pack2: Dictionary = game.sketchfab_pack_status()
	check(int(pack2["integrated"]) >= 62, "62/65 modelos Sketchfab com arquivo no projeto (%d)" % int(pack2["integrated"]))
	check(game.sketchfab_placed_keys.size() >= 45, "locais Sketchfab no mundo criaturas/equip/mundo (%d)" % game.sketchfab_placed_keys.size())
	check(game.sketchfab_loaded_now <= 3, "streaming Sketchfab com teto anti-OOM (%d carregados)" % game.sketchfab_loaded_now)
	var gob: Dictionary = game._spawn_goblin(Vector3(-19, 0, -16))
	check((gob["node"] as Node3D).get_node_or_null("SketchfabVisual") != null, "goblin usa modelo Sketchfab")
	game.kill_enemy(gob)
	var sl2: Dictionary = game._spawn_slime(Vector3(-4, 0, 1), 30.0, "Slime Nv.1")
	check((sl2["node"] as Node3D).get_node_or_null("SketchfabVisual") != null, "slime usa modelo Sketchfab")
	game.kill_enemy(sl2)
	var sk2: Dictionary = game._spawn_skeleton(Vector3(-36, 0, -68))
	check((sk2["node"] as Node3D).get_node_or_null("SketchfabVisual") != null, "esqueleto usa modelo Sketchfab")
	game.kill_enemy(sk2)
	check(game.sketchfab_force_load("cavaleiro_gotico"), "streaming carrega cavaleiro gotico sob demanda")
	check(game.sketchfab_force_load("armadura_rei"), "streaming carrega armadura do rei sob demanda")
	check(game.sketchfab_loaded_now <= 3, "teto de carregados respeitado apos force_load (%d)" % game.sketchfab_loaded_now)
	# --- vila modular fundida por material (10339 -> 9 malhas) ---
	check(game.sketchfab_placed_keys.has("vila_modular"), "vila modular colocada no mundo (streaming)")
	check(game.sketchfab_force_load("vila_modular"), "streaming carrega vila modular fundida sob demanda")
	var vila_meshes := 0
	for site in game.sketchfab_lazy_sites:
		if String(site["key"]) == "vila_modular":
			var stack2: Array = [site["holder"]]
			while not stack2.is_empty():
				var n2: Node = stack2.pop_back()
				if n2 is MeshInstance3D:
					vila_meshes += 1
				for c2 in n2.get_children():
					stack2.append(c2)
	check(vila_meshes > 0 and vila_meshes <= 12, "vila modular com poucas malhas apos fusao (%d)" % vila_meshes)
	check(game.sketchfab_loaded_now <= 3, "teto de carregados respeitado com a vila (%d)" % game.sketchfab_loaded_now)
	check(game.odyron_grass_count >= 9000, "Campo Odyron com grama em laminas densa (%d)" % game.odyron_grass_count)
	check(game.odyron_pine_count >= 6, "Campo Odyron com pinheiros (%d)" % game.odyron_pine_count)
	check(game.get_node_or_null("CampoOdyron") != null, "Campo Odyron presente no mundo")
	check(game.odyron_hill_count >= 6, "Campo Odyron com relevo suave/colinas (%d)" % game.odyron_hill_count)
	check(game.odyron_cloud_count >= 10, "Campo Odyron com cumulus rosadas agrupadas (%d)" % game.odyron_cloud_count)
	check(game.odyron_decor_count >= 30, "Campo Odyron com densidade arbustos/flores/rochas/cerca (%d)" % game.odyron_decor_count)
	check(game.cumulus_puff_count >= 2000, "tufos cumulus com shader de borda suave (%d)" % game.cumulus_puff_count)
	check(game.cumulus_mat(Color.WHITE, Color.GRAY).shader != null, "shader cumulus carrega")
	check(game.cinematic_region_count >= 46, "etapa2 espalhada pelas regioes (%d)" % game.cinematic_region_count)
	check(game.cinematic_grass_count >= 60000, "etapa2 grama em laminas nas regioes (%d)" % game.cinematic_grass_count)
	check(game.cinematic_hill_count >= 70, "etapa2 relevo suave nas regioes (%d)" % game.cinematic_hill_count)
	check(game.cinematic_decor_count >= 250, "etapa2 densidade nas regioes (%d)" % game.cinematic_decor_count)
	check(game.cinematic_pond_count >= 12, "etapa2 lagoas refletindo nas regioes (%d)" % game.cinematic_pond_count)
	check(game.world_environment.environment.adjustment_saturation >= 0.88 and game.world_environment.environment.adjustment_saturation <= 1.0, "grading cinematografico etapa2 saturacao contida")
	# --- rodada 455: cumulus em torre + props irregulares texturizados ---
	check(game.cumulus_tower_count >= 100, "aglomerados cumulus em torre c/ base plana (%d)" % game.cumulus_tower_count)
	check(game.cloud_puff_volume >= 0.70 and game.cloud_puff_volume <= 1.0, "volume cumulus sem disco (escala Y media %.2f)" % game.cloud_puff_volume)
	check(game.irregular_peak_count >= 15, "picos irregulares texturizados, sem cone liso (%d)" % game.irregular_peak_count)
	check(game.irregular_rock_count >= 60, "rochas facetadas irregulares texturizadas (%d)" % game.irregular_rock_count)
	var cm: ShaderMaterial = game.cumulus_mat(Color.WHITE, Color(0.5, 0.58, 0.82))
	check(cm.shader != null and float(cm.get_shader_parameter("seed")) > 0.0, "shader cumulus v2 com semente por tufo")
	check(game.world_environment.environment.adjustment_saturation <= 1.0, "saturacao cinematografica contida (%.2f)" % game.world_environment.environment.adjustment_saturation)

	# --- 489 missoes variadas do anel + historia fora da guilda ---
	var cq_defs: Array = game.capital_quest_defs()
	check(cq_defs.size() == 16, "489 uma missao por casa/instalacao do anel (%d)" % cq_defs.size())
	var cq_types := {}
	for q in cq_defs:
		cq_types[String(q["type"])] = true
	check(cq_types.has("gato") and cq_types.has("resgate") and cq_types.has("defesa") and cq_types.has("erva") and cq_types.has("material"), "489 tipos variados gato/resgate/defesa/erva/material (%s)" % str(cq_types.keys()))
	var cq489_coins_before: int = game.coins
	game.talk_capital_quest_giver(4) # gato do Aldo
	check(game.capital_quest_active == 4, "489 aceita missao do gato")
	game.touch_capital_quest_target(4)
	check(game.capital_quest_ready, "489 encontra o gato")
	game.talk_capital_quest_giver(4)
	check(game.capital_quests_done.has(4) and game.coins > cq489_coins_before, "489 entrega gato e recebe recompensa")
	game.talk_capital_quest_giver(4)
	check(game.capital_quest_active == -1, "489 missao concluida nao repete recompensa")
	game.talk_capital_quest_giver(0) # defesa guilda
	var cq_def_count := 0
	for e in game.enemies.duplicate():
		if String(e.get("kind", "")) == "capital_defense":
			cq_def_count += 1
			game.kill_enemy(e)
	check(cq_def_count == 3 and game.capital_quest_ready, "489 defesa spawna e derrota 3 invasores (%d)" % cq_def_count)
	game.talk_capital_quest_giver(0)
	check(game.capital_quests_done.has(0), "489 defesa entregue")
	game.save_game("user://test_capital_quest.json")
	game.capital_quests_done = []
	game.load_game("user://test_capital_quest.json")
	check(game.capital_quests_done.has(4) and game.capital_quests_done.has(0), "489 missoes da capital no save/load")
	check(not game._story_talk_helena(), "489 guilda/Helena nao avancam historia principal")
	game.story_step = 1
	game.ruins_stage = 2
	game._advance_story_events()
	check(game.story_step >= 3, "489 historia avanca por evento fora da guilda")
	check(not game._story_objective_text().contains("patente") and not game._story_objective_text().contains("Guilda"), "489 objetivo da historia sem patente/guilda")
	check(game.capital_ring_layout_count >= 80, "490 layout anel quintais/jardins de bolso espacados (%d)" % game.capital_ring_layout_count)
	check(game.capital_door_clear_count >= 8 and game.capital_second_wall_radius >= 124.0, "490 portas livres e segunda muralha mantidas")
	check(game.capital_promenade_count >= 54, "491 passeio arborizado junto a segunda muralha (%d)" % game.capital_promenade_count)
	check(game.capital_quest_npc_count >= 16, "492 NPCs conversaveis que dao missao no anel (%d)" % game.capital_quest_npc_count)
	check(game.capital_inner_refine_count >= 90, "493 refino dentro das muralhas sebes/canteiros/bordas de caminho (%d)" % game.capital_inner_refine_count)
	check(game.capital_door_clear_count >= 8 and game.capital_second_wall_radius >= 124.0, "493 portas livres e muralhas mantidas apos refino")
	check(game.capital_wall_refine_count >= 48, "494 clusters arvore/arbusto/banco/lanterna no jardim interno (%d)" % game.capital_wall_refine_count)
	check(game.capital_door_clear_count >= 8 and game.capital_second_wall_radius >= 124.0, "494 portas livres e muralhas mantidas apos refino")
	check(game.capital_rest_refine_count >= 48, "495 recantos de descanso objetos estrategicos entre caminhos do anel (%d)" % game.capital_rest_refine_count)
	check(game.capital_door_clear_count >= 8 and game.capital_quest_npc_count >= 16, "495 portas livres e NPCs de missao mantidos apos refino")
	check(game.capital_path_refine_count >= 96, "496 aleias verdes arvore/arbusto/flores/marco nos caminhos radiais do anel (%d)" % game.capital_path_refine_count)
	check(game.capital_door_clear_count >= 8 and game.capital_second_wall_radius >= 124.0, "496 portas livres e muralhas mantidas apos aleias")
	check(game.capital_ring_bed_count >= 48, "497 canteiros formais pedra/arbusto/flores na rua anelar (%d)" % game.capital_ring_bed_count)
	check(game.capital_door_clear_count >= 8 and game.capital_quest_npc_count >= 16, "497 portas livres e NPCs de missao mantidos apos canteiros")
	check(game.capital_grass_count >= 45000, "498 grama em laminas densa em todo o verde dentro das muralhas (%d)" % game.capital_grass_count)
	check(game.grass_aa_enabled and game.capital_door_clear_count >= 8, "498 grama sem serrilhado (AA) e portas/ruas livres")
	check(game.capital_cherry_textured_count >= 40, "499 copas de cerejeira texturizadas petalas reais dentro das muralhas (%d)" % game.capital_cherry_textured_count)
	check(game.capital_door_clear_count >= 8 and game.capital_grass_count >= 45000, "499 portas livres e grama mantidas apos texturizar cerejeiras")
	check(game.capital_material_fix_count >= 40, "500 cerejeira folha/petala c/ recorte + pedra clara azul so telhado (%d)" % game.capital_material_fix_count)
	check(load("res://assets/foliage/cherry_canopy.gdshader") != null and load("res://assets/buildings/kaykit_detail.gdshader") != null, "500 shaders copa cerejeira e material elaborado carregam")
	check(game.capital_palace_gate_count >= 1 and game.capital_gate_count >= 7, "501 portao do palacio + portoes das duas muralhas (%d)" % game.capital_gate_count)
	check(game.capital_wall_gate_detail_count >= 300 and game.capital_gate_guard_count >= 14, "501 portoes elaborados pedra/arco/folhas/estandartes (%d pecas, %d guardas)" % [game.capital_wall_gate_detail_count, game.capital_gate_guard_count])
	check(game.capital_gate_clear_width_m >= 17.5 and game.capital_door_clear_count >= 8, "501 vao livre jogavel dos portoes %.1f m e portas livres" % game.capital_gate_clear_width_m)
	check(game.capital_forest_tree_count >= 350 and game.capital_forest_underbrush_count >= 250, "502 floresta segura densa ao redor da capital (%d arvores, %d sub-bosque)" % [game.capital_forest_tree_count, game.capital_forest_underbrush_count])
	check(game.capital_forest_grass_count >= 50000 and game.capital_forest_path_count >= 3, "502 grama em laminas em todo o verde e caminhos dos portoes (%d tufos)" % game.capital_forest_grass_count)
	check(game.capital_forest_safe_monster_count == 0, "502 floresta segura sem monstros comuns (%d)" % game.capital_forest_safe_monster_count)
	check(game._safe_forest_contains(Vector3(0, 0, -449 + 155)) and not game._safe_forest_contains(Vector3(0, 0, -449)), "502 anel seguro fora da muralha, praca fora dele")
	# 502 evento de mundo: aviso -> horda atravessa floresta/portao -> defesa
	game.player.position = Vector3(0, 0, 18) # longe: horda marcha sozinha
	game.start_capital_invasion_warning("sul")
	check(game.capital_invasion_phase == "aviso" and game.capital_invasion_gate == "sul", "502 aviso de invasao pelo portao sul")
	game.capital_invasion_timer = 0.01
	game._update_capital_invasion(0.02)
	var inv502: Array = []
	for e in game.enemies:
		if String(e.get("kind", "")) == "capital_invasion":
			inv502.append(e)
	check(game.capital_invasion_phase == "ativa" and inv502.size() >= 12 and game.capital_invasion_remaining == inv502.size(), "502 horda nasceu fora da floresta (%d monstros)" % inv502.size())
	var inv502_dist_before := 0.0
	for e in inv502:
		inv502_dist_before += (e["node"] as Node3D).position.distance_to(Vector3(0, 0, -325))
	game._update_capital_invasion(10.0)
	var inv502_dist_after := 0.0
	for e in inv502:
		inv502_dist_after += (e["node"] as Node3D).position.distance_to(Vector3(0, 0, -325))
	check(inv502_dist_after < inv502_dist_before, "502 horda marcha pelo caminho do portao (%.0f -> %.0f)" % [inv502_dist_before, inv502_dist_after])
	var inv502_coins: int = game.coins
	var inv502_wins: int = game.capital_invasion_wins
	for e in inv502:
		game.kill_enemy(e)
	check(game.capital_invasion_phase == "" and game.capital_invasion_wins == inv502_wins + 1 and game.coins > inv502_coins, "502 defesa concluida com recompensa (+%d moedas)" % (game.coins - inv502_coins))
	game.save_game("user://test_invasion502.json")
	game.capital_invasion_wins = 0
	game.load_game("user://test_invasion502.json")
	check(game.capital_invasion_wins == inv502_wins + 1 and game.capital_invasion_timer > 0.0, "502 vitorias/timer da invasao no save/load")
	# --- 503 floresta segura 3x + trilhas ramificadas + coletaveis ---
	check(game.capital_forest_area_ratio >= 2.9 and game.capital_forest_area_ratio <= 3.1 and game.capital_forest_outer_radius >= 255.0, "503 floresta com ~3x a area da 502 (%.2fx, raio %.0f)" % [game.capital_forest_area_ratio, game.capital_forest_outer_radius])
	check(game.capital_forest_tree_count >= 1050 and game.capital_forest_underbrush_count >= 780 and game.capital_forest_grass_count >= 165000, "503 densidade mantida na area 3x (%d arvores, %d sub-bosque, %d tufos)" % [game.capital_forest_tree_count, game.capital_forest_underbrush_count, game.capital_forest_grass_count])
	check(game.capital_forest_trail_branch_count >= 20 and game.capital_forest_trail_segment_count >= 150, "503 trilhas ramificadas + anelares (%d ramificacoes, %d trechos)" % [game.capital_forest_trail_branch_count, game.capital_forest_trail_segment_count])
	check(game.capital_forest_collectable_count >= 60 and game.capital_forest_medicinal_count >= 20, "503 coletaveis faceis nas trilhas/clareiras (%d, %d flores medicinais)" % [game.capital_forest_collectable_count, game.capital_forest_medicinal_count])
	check(game._safe_forest_contains(Vector3(0, 0, -449 + 240)) and not game._safe_forest_contains(Vector3(132, 0, -313)), "503 zona segura expandida, bolsao do Campo dos slimes fora dela")
	check(game.capital_forest_safe_monster_count == 0, "503 floresta expandida segue sem monstros comuns (%d)" % game.capital_forest_safe_monster_count)
	var fc_med := -1
	var fc_mush := -1
	var fc_berry := -1
	for i in game.forest_collectables.size():
		match String(game.forest_collectables[i]["kind"]):
			"flor_medicinal":
				if fc_med < 0: fc_med = i
			"cogumelo":
				if fc_mush < 0: fc_mush = i
			"frutinhas":
				if fc_berry < 0: fc_berry = i
	var fc_herbs: int = game.herbs_material
	game.collect_forest_collectable(fc_med)
	game.collect_forest_collectable(fc_mush)
	game.collect_forest_collectable(fc_berry)
	check(game.herbs_material == fc_herbs + 1 and game.forest_mushrooms >= 1 and game.forest_berries >= 1, "503 coletar flor/cogumelo/frutinhas vai p/ inventario")
	check(float(game.forest_collectables[fc_med]["timer"]) > 0.0 and not (game.forest_collectables[fc_med]["node"] as Node3D).visible, "503 coletavel some e entra em respawn")
	game.save_game("user://test_forest503.json")
	var fc_berries_saved: int = game.forest_berries
	game.forest_berries = 0
	game.forest_mushrooms = 0
	game.forest_collectables[fc_med]["timer"] = 0.0
	game.load_game("user://test_forest503.json")
	check(game.forest_berries == fc_berries_saved and game.forest_mushrooms >= 1 and float(game.forest_collectables[fc_med]["timer"]) > 0.0, "503 inventario/respawn dos coletaveis no save/load")
	game._update_forest_collectables(121.0)
	check(float(game.forest_collectables[fc_med]["timer"]) <= 0.0 and (game.forest_collectables[fc_med]["node"] as Node3D).visible, "503 coletavel renasce apos o timer")
	# --- 504 trilhas estreitas sinuosas (nao so retas) ---
	check(game.capital_forest_trail_max_width_m <= 7.0 and game.capital_forest_trail_max_width_m >= 3.0, "504 trilhas estreitas, sem avenida de 14 m (max %.1f m)" % game.capital_forest_trail_max_width_m)
	check(game.capital_forest_trail_max_segment_m <= 10.0 and game.capital_forest_trail_segment_count >= 600, "504 sem trecho reto longo (%d trechos curtos, max %.1f m)" % [game.capital_forest_trail_segment_count, game.capital_forest_trail_max_segment_m])
	check(game.capital_forest_trail_bend_count >= 150 and game.capital_forest_trail_curve_count >= 25 and game.capital_forest_trail_branch_count >= 20, "504 curvas de verdade c/ ramificacoes mantidas (%d curvas, %d mudancas de direcao, %d ramificacoes)" % [game.capital_forest_trail_curve_count, game.capital_forest_trail_bend_count, game.capital_forest_trail_branch_count])
	var trail504_mid: Vector2 = game._forest_main_trail_points["sul"][18]
	check(game._forest_trail_blocked(Vector3(trail504_mid.x, 0, trail504_mid.y), 0.0), "504 centro da trilha principal sul livre de arvores/grama")
	var inv504_wps: Array = game._capital_invasion_waypoints("sul")
	var inv504_lateral := 0.0
	for wp in inv504_wps:
		inv504_lateral = maxf(inv504_lateral, absf((wp as Vector3).x))
	check(inv504_wps.size() >= 14 and inv504_lateral > 5.0, "504 invasao segue as curvas da trilha (%d waypoints, desvio lateral %.0f m)" % [inv504_wps.size(), inv504_lateral])
	check(game.capital_forest_collectable_count >= 60 and game.capital_forest_safe_monster_count == 0 and game.capital_door_clear_count >= 8, "504 coletaveis/seguranca/portas mantidos apos refazer trilhas")
	# --- 505 seis biomas ao redor da Floresta Segura ---
	var biome_defs505: Array = game.capital_biome_defs()
	check(biome_defs505.size() == 6, "505 sao so 6 biomas ao redor da capital")
	check(game.capital_biome_inner_radius == 258.0 and game.capital_biome_outer_radius == 516.0 and game.capital_biome_outer_radius - game.capital_biome_inner_radius == game.capital_forest_outer_radius, "505 cada bioma avanca 258 m alem da floresta (raio 258-516, diametro total 1032)")
	var biome_names505 := {}
	var biome_plants505 := {}
	var biome_rares505 := {}
	for bdef505 in biome_defs505:
		biome_names505[String(bdef505["name"])] = true
		biome_plants505[String(bdef505["tree"]) + "/" + String(bdef505["accent"])] = true
		biome_rares505[String(bdef505["rare_id"])] = true
	check(biome_names505.size() == 6 and biome_plants505.size() == 6 and biome_rares505.size() == 6, "505 cada bioma tem nome, plantas e material raro proprios")
	var biome_counts_ok505 := true
	for bi505 in 6:
		if int(game.capital_biome_monster_counts[bi505]) < 18 or int(game.capital_biome_camp_counts[bi505]) != 5 or int(game.capital_biome_chest_counts[bi505]) != 30 or int(game.capital_biome_decor_counts[bi505]) < 120 or int(game.capital_biome_grass_counts[bi505]) < 2000:
			biome_counts_ok505 = false
	check(biome_counts_ok505 and game.capital_biome_monster_count >= 120, "505 cada bioma cheio: monstros %s, acampamentos %s, baus %s" % [str(game.capital_biome_monster_counts), str(game.capital_biome_camp_counts), str(game.capital_biome_chest_counts)])
	check(game.capital_biome_min_radius > 258.0 and game.capital_biome_max_radius > 490.0 and game.capital_biome_max_radius <= 520.0, "505 monstros fora da floresta ate a borda externa (%.0f-%.0f m)" % [game.capital_biome_min_radius, game.capital_biome_max_radius])
	check(game.capital_biome_boundary_count >= 36 and game.capital_biome_trail_curve_count >= 40 and game.capital_biome_trail_bend_count >= 150, "505 divisas e trilhas curvas dos biomas (%d marcos, %d curvas)" % [game.capital_biome_boundary_count, game.capital_biome_trail_curve_count])
	check(game.capital_biome_trail_max_width_m <= 3.6 and game.capital_biome_trail_max_segment_m <= 10.5, "505 trilhas estreitas sem trecho reto longo (max %.1f m, trecho %.1f m)" % [game.capital_biome_trail_max_width_m, game.capital_biome_trail_max_segment_m])
	check(game.capital_biome_feature_counts == [7, 7, 7, 7, 7, 7] and game.capital_biome_spirit_count >= 30, "505 elementos isekai por bioma: cristais/fonte/aldeia/arvore/santuario/ruinas/portal %s, %d espiritos" % [str(game.capital_biome_feature_counts), game.capital_biome_spirit_count])
	game.player.position = Vector3(300, 0.1, -449)
	game.use_biome_portal(3)
	check(game.player.position.distance_to(Vector3(0, 0.1, -325)) < 1.0, "505 portal do bioma volta ao portao sul da capital")
	check(game.capital_biome_village_house_counts == [3, 3, 3, 3, 3, 3] and game.capital_biome_village_npc_count >= 30, "505 vilarejos: 3 casas entraveis por bioma %s, %d NPCs (dentro+fora)" % [str(game.capital_biome_village_house_counts), game.capital_biome_village_npc_count])
	game.enter_biome_house(3, 1, Vector3(120, 0, -60))
	check(game.player.position.distance_to(game.biome_house_center(3, 1) + Vector3(0, 0.1, 2.8)) < 1.0, "505 entrar na casa do vilarejo leva ao interior")
	game.exit_biome_house()
	check(game.player.position.distance_to(Vector3(120, 0.1, -60)) < 1.0, "505 sair da casa volta pela mesma porta")
	check(game.biome_level_for_radius(258.0) == 5 and game.biome_level_for_radius(516.0) == 22 and game.biome_level_for_radius(390.0) > 5 and game.biome_level_for_radius(390.0) < 22, "505 nivel sobe com a distancia (Nv.5 na divisa, Nv.22 na borda)")
	var biome_alive505: Array = []
	var biome_bad505 := 0
	var biome_squads505 := {}
	for e in game.enemies:
		if int(e.get("monster_zone", 0)) > 0:
			biome_alive505.append(e)
			var ep505: Vector3 = (e["node"] as Node3D).position
			var er505 := Vector2(ep505.x, ep505.z + 449.0).length()
			if er505 <= 258.0 or er505 > 525.0 or game._safe_forest_contains(ep505) or int(e["monster_level"]) < 5 or int(e["monster_level"]) > 23:
				biome_bad505 += 1
			if String(e.get("squad_id", "")).begins_with("biome_camp_") or String(e.get("squad_id", "")).begins_with("biome_base_"):
				biome_squads505[String(e["squad_id"])] = int(biome_squads505.get(String(e["squad_id"]), 0)) + 1
	check(biome_alive505.size() >= 110 and biome_bad505 == 0 and game.capital_forest_safe_monster_count == 0, "505 auditoria: %d monstros de bioma fora da floresta segura" % biome_alive505.size())
	check(biome_squads505.size() >= 42, "505/506 acampamentos+bases com esquadrao coordenado (%d)" % biome_squads505.size())
	var biome_traps505 := 0
	var biome_trap_kinds505 := {}
	for t in game.base_traps:
		if String(t["squad_id"]).begins_with("biome_camp_") or String(t["squad_id"]).begins_with("biome_base_"):
			biome_traps505 += 1
			biome_trap_kinds505[String(t["kind"])] = true
	check(biome_traps505 >= 168 and biome_trap_kinds505.size() == 4, "505/506 armadilhas em acampamentos/bases (%d, 4 tipos)" % biome_traps505)
	# ataque em grupo: dano num guarda alerta o esquadrao inteiro
	var camp_guard505: Dictionary = {}
	for e in biome_alive505:
		if String(e.get("squad_id", "")).begins_with("biome_camp_"):
			camp_guard505 = e
			break
	var camp_squad505 := String(camp_guard505["squad_id"])
	game.squad_alert[camp_squad505] = false
	game.damage_enemy(camp_guard505, 1.0)
	check(bool(game.squad_alert.get(camp_squad505, false)), "505 grupo coordenado: um guarda apanha e o esquadrao alerta")
	# leash de divisa: jogador recua p/ dentro da floresta, monstro nao entra
	var leash505: Dictionary = biome_alive505[0]
	var leash_node505: Node3D = leash505["node"]
	var leash_pos505: Vector3 = leash_node505.position
	var leash_home505: Vector3 = leash505["home"]
	var player_pos505: Vector3 = game.player.position
	leash_node505.position = Vector3(0, 0, -449 + 270)
	leash505["home"] = Vector3(0, 0, -449 + 320)
	game.player.position = Vector3(0, 0, -449 + 240)
	game._update_enemies(0.1)
	var leash_r505 := Vector2(leash_node505.position.x, leash_node505.position.z + 449.0).length()
	check(leash_r505 >= 266.0 and leash_node505.position.z > -449.0 + 270.0, "505 monstro de bioma nao persegue p/ dentro da Floresta Segura (raio %.0f)" % leash_r505)
	leash_node505.position = Vector3(0, 0, -449 + 240)
	game.player.position = Vector3(0, 0, -449 + 285)
	game._update_enemies(0.1)
	leash_r505 = Vector2(leash_node505.position.x, leash_node505.position.z + 449.0).length()
	check(leash_r505 >= 266.0 and not game._safe_forest_contains(leash_node505.position), "505 monstro de bioma empurrado p/ fora da divisa (raio %.0f)" % leash_r505)
	leash_node505.position = leash_pos505
	leash505["home"] = leash_home505
	game.player.position = player_pos505
	# respawn mantem bioma/nivel/posicao/esquadrao
	var respawn505: Dictionary = camp_guard505
	var respawn_zone505 := int(respawn505["monster_zone"])
	var respawn_level505 := int(respawn505["monster_level"])
	var respawn_pos505: Vector3 = respawn505["spawn_pos"]
	game.kill_enemy(respawn505)
	var queue505 = null
	for q in game.respawn_queue:
		if int(q.get("monster_zone", 0)) == respawn_zone505 and String(q.get("squad_id", "")) == camp_squad505:
			queue505 = q
	check(queue505 != null, "505 respawn de guarda entra na fila com bioma/esquadrao")
	if queue505 != null:
		queue505["t"] = 0.01
		game.player.position = Vector3(0, 0, 18)
		game._update_respawns(0.02)
		var reborn505 = null
		for e in game.enemies:
			if String(e.get("squad_id", "")) == camp_squad505 and (e["spawn_pos"] as Vector3).distance_to(respawn_pos505) < 0.1:
				reborn505 = e
		check(reborn505 != null and int(reborn505["monster_level"]) == respawn_level505 and not game._safe_forest_contains((reborn505["node"] as Node3D).position), "505 guarda renasce no acampamento fora da floresta")
	game.player.position = player_pos505
	# material raro proprio: chance, drop no mundo, coleta, inventario, venda
	check(game.biome_rare_drop_chance(camp_guard505) > game.biome_rare_drop_chance(biome_alive505[biome_alive505.size() - 1]) or game.biome_rare_drop_chance(camp_guard505) >= 0.34, "505 chance de material raro maior em acampamento (%.2f)" % game.biome_rare_drop_chance(camp_guard505))
	var rare_id505 := String(biome_defs505[3]["rare_id"])
	var rare_before505 := int(game.biome_rare_materials.get(rare_id505, 0))
	var rare_drop505: String = game.spawn_biome_rare_drop(3, Vector3(0, 0, -449 + 330))
	check(game.collect_biome_rare_drop(rare_drop505) and int(game.biome_rare_materials.get(rare_id505, 0)) == rare_before505 + 1, "505 drop raro do bioma coletado p/ inventario")
	var inv_has_rare505 := false
	for line505 in game.inventory_items():
		if String(line505).contains(String(biome_defs505[3]["rare_name"])):
			inv_has_rare505 = true
	check(inv_has_rare505 and game.sell_price("biome_rare") > 100, "505 material raro aparece no inventario e vende caro na Mira (%d)" % game.sell_price("biome_rare"))
	# bau escondido: recompensa rara uma vez so + save/load
	var hidden505: Dictionary = {}
	for d in game.biome_chest_defs:
		if bool(d.get("hidden", false)):
			hidden505 = d
			break
	var coins_before505: int = game.coins
	game.open_biome_chest(String(hidden505["id"]))
	var coins_after505: int = game.coins
	game.open_biome_chest(String(hidden505["id"]))
	check(game.biome_chests_open.has(String(hidden505["id"])) and coins_after505 > coins_before505 and game.coins == coins_after505, "505 bau escondido paga recompensa rara uma vez so")
	game.save_game("user://test_biomes505.json")
	game.biome_chests_open = []
	game.biome_rare_materials = {}
	check(game.load_game("user://test_biomes505.json") and game.biome_chests_open.has(String(hidden505["id"])) and int(game.biome_rare_materials.get(rare_id505, 0)) >= 1, "505 baus e materiais raros persistem no save")
	# --- 506 densidade dos 6 biomas + 30 baus/bioma ---
	var density_ok506 := true
	var chest_total506 := 0
	for bi506 in 6:
		chest_total506 += int(game.capital_biome_chest_counts[bi506])
		var kinds506: Dictionary = game.capital_biome_chest_kind_counts[bi506]
		if int(game.capital_biome_tree_counts[bi506]) < 380 or int(game.capital_biome_accent_counts[bi506]) < 550 or int(game.capital_biome_rock_counts[bi506]) < 260 or int(game.capital_biome_prop_counts[bi506]) < 800 or int(game.capital_biome_grass_counts[bi506]) < 14000:
			density_ok506 = false
		if int(game.capital_biome_camp_counts[bi506]) != 5 or int(game.capital_biome_base_counts[bi506]) != 2 or int(game.capital_biome_ruin_counts[bi506]) != 8 or int(game.capital_biome_detail_counts[bi506]) < 10:
			density_ok506 = false
		if int(kinds506.get("camp", 0)) != 5 or int(kinds506.get("base", 0)) != 2 or int(kinds506.get("ruin", 0)) != 8 or int(kinds506.get("hidden", 0)) != 15:
			density_ok506 = false
	check(density_ok506, "506 densidade por bioma: arvores %s plantas %s rochas %s props %s grama %s" % [str(game.capital_biome_tree_counts), str(game.capital_biome_accent_counts), str(game.capital_biome_rock_counts), str(game.capital_biome_prop_counts), str(game.capital_biome_grass_counts)])
	check(chest_total506 == 180 and game.biome_chest_defs.size() == 180, "506 baus 30 por bioma, 180 total (5 camp + 2 base + 8 ruinas + 15 escondidos)")
	check(game.capital_biome_base_counts == [2, 2, 2, 2, 2, 2] and game.capital_biome_ruin_counts == [8, 8, 8, 8, 8, 8], "506 bases inimigas %s e ruinas antigas %s por bioma" % [str(game.capital_biome_base_counts), str(game.capital_biome_ruin_counts)])
	check(game.capital_biome_density_min_trail_m > 1.0 and game.capital_biome_density_min_site_m > 9.0, "506 densidade fora de trilhas/sitios (folga trilha %.1f m, sitio %.1f m)" % [game.capital_biome_density_min_trail_m, game.capital_biome_density_min_site_m])
	var chest_kinds_seen506 := {}
	var chest_ids506 := {}
	for d506 in game.biome_chest_defs:
		chest_kinds_seen506[String(d506.get("kind", ""))] = int(chest_kinds_seen506.get(String(d506.get("kind", "")), 0)) + 1
		chest_ids506[String(d506["id"])] = true
	check(chest_ids506.size() == 180 and int(chest_kinds_seen506.get("camp", 0)) == 30 and int(chest_kinds_seen506.get("base", 0)) == 12 and int(chest_kinds_seen506.get("ruin", 0)) == 48 and int(chest_kinds_seen506.get("hidden", 0)) == 90, "506 baus por tipo sem duplicar: %s" % str(chest_kinds_seen506))
	var ruin_chest506: Dictionary = {}
	for d506 in game.biome_chest_defs:
		if String(d506.get("kind", "")) == "ruin":
			ruin_chest506 = d506
			break
	var coins_ruin506: int = game.coins
	game.open_biome_chest(String(ruin_chest506["id"]))
	check(game.coins > coins_ruin506 and game.biome_chests_open.has(String(ruin_chest506["id"])), "506 bau de ruina abre e paga recompensa")
	# --- 507 arvores dos biomas grandes/variadas (nao minusculas) ---
	var tree_h_ok507 := true
	for bi507 in 6:
		var hmin507 := float(game.capital_biome_tree_height_mins[bi507])
		var hmax507 := float(game.capital_biome_tree_height_maxs[bi507])
		var havg507 := float(game.capital_biome_tree_height_avgs[bi507])
		if hmin507 < 11.9 or hmax507 > 26.1 or havg507 < 15.0 or hmax507 - hmin507 < 6.5:
			tree_h_ok507 = false
	check(tree_h_ok507, "507 arvores biomas altura real min %s max %s media %s" % [str(game.capital_biome_tree_height_mins), str(game.capital_biome_tree_height_maxs), str(game.capital_biome_tree_height_avgs)])
	check(game.capital_biome_tree_min_trail_m > 4.0, "507 troncos grandes fora das trilhas (folga %.1f m)" % game.capital_biome_tree_min_trail_m)
	# --- 508 Torre dos 100 Pisos ---
	var tower := TowerSystem.new()
	check(TowerSystem.TOTAL_FLOORS == 100 and TowerSystem.BOSS_COUNT == 20, "508 torre tem 100 pisos e 20 bosses")
	check(TowerSystem.BOSS_MODELS.size() == 49, "508 torre tem 49 modelos de boss Atahan3D (VORMAK fora)")
	var boss_ids508 := {}
	for b508 in TowerSystem.BOSS_MODELS:
		boss_ids508[String(b508["id"])] = true
	check(boss_ids508.size() == 49, "508 49 modelos sem id duplicado")
	check(not boss_ids508.has("vormak") and not TowerSystem.BOSS_SOURCE_FILES.has("vormak"), "508 VORMAK removido da Torre (copia de personagem protegido)")
	check(tower.boss_for_floor(70)["id"] == "drakforge", "508 piso 70 = DRAKFORGE (elite promovida no lugar do VORMAK)")
	check(String(TowerSystem.BOSS_MODELS[0]["name"]).contains("RAZEKRITH") and String(TowerSystem.BOSS_MODELS[1]["name"]).contains("VEXARITH") and String(TowerSystem.BOSS_MODELS[2]["name"]).contains("Solvarion") and String(TowerSystem.BOSS_MODELS[3]["name"]).contains("THALVARIS"), "508 5 modelos das fotos estao na lista")
	check(TowerSystem.is_boss_floor(5) and TowerSystem.is_boss_floor(100) and not TowerSystem.is_boss_floor(4) and not TowerSystem.is_boss_floor(99), "508 boss a cada 5 pisos (5..100)")
	check(tower.boss_for_floor(5)["id"] == "razekrith" and tower.boss_for_floor(100)["id"] == "vixella", "508 piso 5 = RAZEKRITH, piso 100 = VIXELLA")
	check(tower.theme_for_floor(1)["name"] != tower.theme_for_floor(6)["name"] and TowerSystem.THEMES.size() == 20, "508 visual muda a cada 5 pisos (20 temas)")
	check(tower.hp_mult(1) < tower.hp_mult(6) and tower.hp_mult(96) > tower.hp_mult(50) and tower.dmg_mult(100) > tower.dmg_mult(5), "508 dificuldade sobe a cada 5 pisos")
	check(tower.horde_size(1) == 4 and tower.horde_size(100) > tower.horde_size(1), "508 horda cresce com o piso (%d no piso 100)" % tower.horde_size(100))
	check(tower.boss_room_horde(10) == 0, "508 solo: sem horda extra na sala do boss")
	tower.set_party("bots", 3, ["guerreiro", "curandeiro"])
	check(tower.boss_room_horde(10) > 0 and tower.horde_size(10) > 4, "508 em equipe: horda entra junto com o boss")
	check(tower.has_healer_ally() and tower.healer_tick_hp(5.0) == 12.0, "508 aliado curandeiro cura 12 de vida a cada 5 s")
	check(not TowerSystem.hp_regen_allowed(), "508 sem regeneracao de vida sozinha na torre")
	check(not tower.can_enter_floor(6) and tower.can_enter_floor(1), "508 piso 6 trancado sem checkpoint")
	check(tower.enter(1) and tower.inside and tower.floor == 1, "508 entra no piso 1")
	var res508 := tower.defeat_boss(5)
	check(not res508.is_empty() and tower.buff_pending and tower.max_checkpoint_floor() == 5, "508 vencer boss do piso 5 abre painel de buff e checkpoint")
	check(tower.can_enter_floor(6) and tower.can_enter_floor(5), "508 checkpoint do piso 5 libera piso 6 e farm do 5")
	check(tower.choose_buff("atk_up") and not tower.buff_pending and tower.atk_bonus() == 0.10, "508 buff +10% ataque escolhido e aplicado")
	check(not tower.choose_buff("atk_up"), "508 sem buff pendente nao escolhe de novo")
	var chest508 := tower.open_boss_chest(5)
	check(int(chest508.get("coins", 0)) == 100 and int(chest508.get("equipment_stars", 0)) == 1, "508 bau unico do piso 5 paga 100 moedas")
	var chest508b := tower.open_boss_chest(5)
	check(bool(chest508b.get("already_open", false)), "508 bau unico nao paga duas vezes")
	check(tower.roll_boss_drop(100) in ["rare", "epic", "legendary"], "508 drop de boss e raro/epico/lendario")
	var drops508 := []
	for i in 200:
		drops508.append(tower.roll_horde_drop(1))
	check(drops508.has("common") and drops508.count("legendary") == 0, "508 drop de horda: comum existe, lendario nao cai de horda")
	var save508 := tower.to_save()
	var tower2 := TowerSystem.new()
	tower2.from_save(save508)
	check(tower2.bosses_defeated.has(5) and tower2.chests_opened.has(5) and tower2.atk_bonus() == 0.10, "508 progresso da torre persiste no save")
	check(game.tower != null and game.tower_inside == false, "508 main.gd tem instancia da torre")
	game.use_speed_potion()
	check(game.speed_potions == 0 and game.speed_boost_t == 0.0, "508 sem pocao de velocidade nao ativa boost")
	game.speed_potions = 2
	game.use_speed_potion()
	check(game.speed_potions == 1 and game.speed_boost_t == 20.0, "508 pocao de velocidade: +40% por 20 s (tecla Y)")
	# --- 509 Torre jogavel: entrada no mundo, arena, pisos, chefe, buff, bau ---
	var ids509: Array = []
	for it in game.interactables:
		ids509.append(String(it["id"]))
	check(ids509.has("tower100_enter") and ids509.has("tower100_next") and ids509.has("tower100_exit") and ids509.has("tower100_chest"), "509 entrada e interacoes da Torre existem")
	var door509: Vector3 = game._wpos(game.TOWER100_ENTRANCE)
	var ray509 := PhysicsRayQueryParameters3D.create(door509 + Vector3(0, 60, 6.5), door509 + Vector3(0, -5, 6.5))
	var hit509: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray509)
	check(not hit509.is_empty() and float((hit509["position"] as Vector3).y) < 4.0, "509 porta da Torre em chao livre (%s)" % str(hit509.get("position", "sem chao")))
	game.tower = TowerSystem.new()
	game.tower_inside = false
	check(game.tower_start_options() == [1], "509 sem chefe vencido so da para comecar no piso 1")
	check(game.tower_enter(1) and game.tower_inside and game.player.position.y < -400.0, "509 entrar leva o jogador para a arena da Torre")
	var horde509 := 0
	for e in game.enemies:
		if String(e["kind"]) == "tower_horde":
			horde509 += 1
	check(horde509 == game.tower.horde_size(1), "509 piso 1 tem a horda inteira (%d)" % horde509)
	var ruins_kills509: int = game.skeleton_kills
	check(not game.tower_next_floor(), "509 escada travada com inimigos vivos")
	for e in game.enemies.duplicate():
		if String(e["kind"]).begins_with("tower_"):
			game.kill_enemy(e)
	check(game.tower_floor_cleared and game.tower_stairs_node.visible and game.skeleton_kills == ruins_kills509, "509 piso limpo libera a escada (sem contar na missao das ruinas)")
	check(game.tower_next_floor() and game.tower.floor == 2 and game._tower_alive() > 0, "509 escada leva ao piso 2 com horda nova")
	game._tower_begin_floor(5)
	var boss509: Array = []
	for e in game.enemies:
		if String(e["kind"]) == "tower_boss":
			boss509.append(e)
	check(boss509.size() == 1 and game.tower_floor_label.text.contains("CHEFE"), "509 piso 5 tem o chefe e o aviso de chefe")
	game.kill_enemy(boss509[0])
	check(game.tower.bosses_defeated.has(5) and game.tower.buff_pending and game.tower_buff_panel.visible, "509 vencer o chefe salva checkpoint e abre o painel de buff")
	check(not game.tower_next_floor() and game.tower_buff_panel.visible, "509 com buff pendente a escada abre o painel")
	check(game.tower_choose_buff("atk_up") and game.tower.atk_bonus() > 0.0 and not game.tower_buff_panel.visible, "509 escolher buff fecha o painel")
	var coins509: int = game.coins
	var speed509: int = game.speed_potions
	game.tower_open_boss_chest(5)
	check(game.coins > coins509 and game.speed_potions > speed509, "509 bau do chefe da moedas e pocoes")
	var coins509b: int = game.coins
	game.tower_open_boss_chest(5)
	check(game.coins == coins509b, "509 bau do chefe so abre uma vez")
	check(game.tower_next_floor() and game.tower.floor == 6, "509 depois do chefe sobe para o piso 6")
	var target509: Dictionary = {}
	for e in game.enemies:
		if String(e["kind"]) == "tower_horde":
			target509 = e
			break
	var hp509: float = float(target509["hp"])
	game.damage_enemy(target509, 10.0)
	check(absf((hp509 - float(target509["hp"])) - 11.0) < 0.01, "509 buff de ataque aumenta o dano na Torre (+10%%)")
	check(game.tower_start_options().has(6), "509 checkpoint do chefe libera comecar no piso 6")
	game.open_tower_floor_panel()
	check(game.tower_floor_panel.visible and game.tower_floor_list.get_child_count() == 3, "509 painel de pisos: piso 1, checkpoint 6 e farm do chefe 5")
	game._player_defeated()
	check(not game.tower_inside and game.player.position.y > -50.0 and game._tower_alive() == 0 and game.tower.bosses_defeated.has(5), "509 cair na Torre volta para a entrada e mantem o checkpoint")
	# 509b ligacao dos GLBs: arquivo-fonte no ZIP -> id -> caminho do pack
	check(TowerSystem.BOSS_SOURCE_FILES.size() == 49, "509b 49 arquivos-fonte de GLB mapeados (zip Sketchfab -> id)")
	var ids509b := {}
	for b509b in TowerSystem.BOSS_MODELS:
		ids509b[String(b509b["id"])] = true
		check(TowerSystem.boss_glb_path(String(b509b["id"])) == "res://assets/library/tower-bosses/%s.glb" % String(b509b["id"]), "509b GLB do boss %s no caminho do pack" % String(b509b["id"]))
		check(TowerSystem.BOSS_SOURCE_FILES.has(String(b509b["id"])), "509b arquivo-fonte do %s registrado" % String(b509b["id"]))
	check(ids509b.size() == 49, "509b 49 ids de boss unicos (2 MALDRAVEN distintos)")
	var st509b: Dictionary = TowerSystem.boss_model_status()
	check(int(st509b["total"]) == 49 and int(st509b["available"]) + int(st509b["missing"]) == 49, "509b status dos GLBs soma 49 (pack fora do repo: %d presentes)" % int(st509b["available"]))
	game.speed_potions = 2
	game.speed_boost_t = 0.0
	game.pad_blocking = true
	game.handle_gamepad_button(JOY_BUTTON_DPAD_RIGHT, true)
	game.pad_blocking = false
	check(game.speed_potions == 1 and game.speed_boost_t > 0.0, "509 LB + direcional direita usa a pocao de velocidade no controle")

	# --- 510: personagens KayKit trocados pelos modelos AAA Hunt do pack do Muse ---
	var rt510 = load("res://scripts/char_retarget.gd")
	check(rt510.profile_for("Lyra, maga") == "f" and rt510.profile_for("Rurik, guerreiro") == "m" and rt510.profile_for("Guarda da Ronda") == "n", "510 nome do NPC escolhe o perfil do modelo (feminino/masculino/neutro)")
	var cls510: String = game.player_class
	game.player_class = ""
	game._apply_class_model()
	var hero510: Node = game.player_visual.get_node_or_null("ProtagonistModel")
	check(hero510 != null and String(hero510.scene_file_path).begins_with("res://assets/packs_muse/aaa-hunt/"), "510 heroi jogavel e um modelo AAA Hunt")
	var need510 := ["Idle", "Walking_A", "Running_A", "1H_Melee_Attack_Chop", "Dodge_Forward", "Blocking", "PickUp", "Sit_Chair_Idle", "Death_A", "Spellcast_Shoot"]
	var miss510: Array = []
	for nm in need510:
		if game.player_anim == null or not game.player_anim.has_animation(nm):
			miss510.append(nm)
	check(miss510.is_empty(), "510 heroi novo tem as animacoes do jogo (faltam: %s)" % str(miss510))
	var sk510: Skeleton3D = hero510.find_child("Skeleton3D", true, false) if hero510 != null else null
	var hand510 := -1 if sk510 == null else sk510.find_bone("Hand_R")
	var poses510 := {}
	for nm in ["T-Pose", "1H_Melee_Attack_Chop"]:
		if game.player_anim != null and game.player_anim.has_animation(nm) and hand510 >= 0:
			game.player_anim.play(nm)
			game.player_anim.seek(0.3, true)
			await process_frame
			poses510[nm] = sk510.get_bone_global_pose(hand510).origin
	check(poses510.size() == 2 and (poses510["T-Pose"] as Vector3).distance_to(poses510["1H_Melee_Attack_Chop"]) > 0.15, "510 animacao do KayKit move o esqueleto do modelo novo (retarget)")
	game._play_anim(game.player_anim, "Idle")
	game.player_class = "mago"
	game._apply_class_model()
	hero510 = game.player_visual.get_node_or_null("ProtagonistModel")
	check(hero510 != null and String(hero510.scene_file_path).ends_with("/battlemage.glb"), "510 classe mago troca o heroi pelo mago de batalha")
	game.player_class = cls510
	game._apply_class_model()
	var old510 := 0
	var new510 := 0
	var stack510: Array = [game]
	while not stack510.is_empty():
		var n510: Node = stack510.pop_back()
		var sf510 := String(n510.scene_file_path)
		if sf510.begins_with("res://assets/models/kaykit/") and (sf510.ends_with("/Knight.glb") or sf510.ends_with("/Mage.glb") or sf510.ends_with("/Rogue.glb") or sf510.ends_with("/Barbarian.glb")):
			old510 += 1
		elif sf510.begins_with("res://assets/packs_muse/aaa-hunt/"):
			new510 += 1
		for c in n510.get_children():
			stack510.append(c)
	check(old510 == 0, "510 nenhum boneco KayKit humano sobrou no mundo (%d)" % old510)
	check(new510 >= 20, "510 personagens AAA Hunt espalhados pelo mundo (%d)" % new510)

	# --- 511: packs da Torre do Muse (49 modelos Atahan3D + armas convertidas) ---
	var have511 := 0
	var miss511: Array = []
	for m511 in TowerSystem.BOSS_MODELS:
		if ResourceLoader.exists(String(m511["glb"])):
			have511 += 1
		else:
			miss511.append(String(m511["id"]))
	check(have511 == TowerSystem.BOSS_MODELS.size(), "511 os %d modelos da Torre estao no projeto (%d/%d; faltam %s)" % [TowerSystem.BOSS_MODELS.size(), have511, TowerSystem.BOSS_MODELS.size(), str(miss511.slice(0, 5))])
	game.tower = TowerSystem.new()
	game.tower_inside = false
	game.tower_enter(1)
	var elite511: Dictionary = {}
	for e in game.enemies:
		if String(e.get("tower_elite", "")) != "":
			elite511 = e
	check(not elite511.is_empty() and String(elite511["name"]).begins_with("⭐") and float(elite511["max_hp"]) > game.tower.horde_hp(1), "511 cada horda da Torre tem um elite mais forte")
	check(String(elite511.get("tower_elite_model", "")).begins_with("res://assets/library/tower-bosses/"), "511 elite usa o modelo Atahan3D do pack")
	game._tower_begin_floor(5)
	var boss511: Dictionary = {}
	for e in game.enemies:
		if String(e["kind"]) == "tower_boss":
			boss511 = e
	var swap511: Node = (boss511["node"] as Node).get_node_or_null("SwapVisual") if not boss511.is_empty() else null
	check(swap511 != null and String(swap511.scene_file_path).ends_with("/razekrith.glb"), "511 chefe do piso 5 e o RAZEKRITH do pack")
	game.tower_exit()
	var glb511ok := true
	for m511b in TowerSystem.BOSS_MODELS:
		if String(m511b["glb"]) != TowerSystem.boss_glb_path(String(m511b["id"])):
			glb511ok = false
	check(glb511ok, "511 caminho glb de cada chefe bate com boss_glb_path do Muse")
	# --- 512: armas 3DAssets convertidas (sem quantização) no lugar das KayKit ---
	var conv512: String = game.weapon_model_path({"cls": "guerreiro", "stars": 3})
	check(conv512.ends_with("longsword-39b030d0.glb"), "512 guerreiro usa a espada longa convertida do pack (%s)" % conv512)
	check(load(conv512) is PackedScene, "512 arma convertida carrega no Godot 4.7")
	check(game.weapon_model_path({"cls": "assassino", "stars": 5}).ends_with("katana-dc914408.glb"), "512 assassino 5 estrelas usa a katana convertida")
	check(game.weapon_model_path({"cls": "mago", "stars": 1}).ends_with("staff_A.gltf"), "512 mago segue com cajado (o pack so tem armas brancas)")
	check(game.shield_model_path(5).ends_with("tower-shield-6b5d5cec.glb"), "512 escudo 5 estrelas e o escudo-torre convertido")
	var holder512 := Node3D.new()
	game._build_weapon_visual(holder512, {"cls": "guerreiro", "stars": 3})
	var bb512: AABB = game._aabb_in_parent(holder512.get_child(0) as Node3D) if holder512.get_child_count() > 0 else AABB()
	check(bb512.size.y > bb512.size.x and bb512.size.y > bb512.size.z and bb512.size.y > 0.6, "512 espada convertida fica em pe e no tamanho da mao (%s)" % str(bb512.size))
	holder512.free()
	# --- 513: abertura no estilo dos jogos de mundo aberto no celular ---
	# (download do pacote inicial + resto em segundo plano + regiões montadas ao chegar perto)
	check(game.regioes_adiadas.is_empty(), "513 nos testes (headless) o mundo inteiro é montado na abertura")
	var reg513: Array = game._regioes_streaming()
	check(reg513.size() == 2, "513 duas regiões grandes e afastadas entram por streaming (Odyron e Capital)")
	var ok513 := true
	for r in reg513:
		ok513 = ok513 and (r["passo"] as Callable).is_valid() and float(r["raio"]) > 50.0
	check(ok513, "513 cada região adiada aponta para a etapa da abertura e tem raio")
	check(game.conteudo_completo(), "513 sem baixador em segundo plano o conteúdo conta como completo")
	var antes513 := int(game._model_cache.size())
	var vazio513: Node3D = game._model_instance("res://assets/nao_baixado_ainda_513.glb")
	check(vazio513 != null and not game._model_cache.has("res://assets/nao_baixado_ainda_513.glb") and int(game._model_cache.size()) == antes513, "513 modelo ainda não baixado não fica preso no cache")
	vazio513.free()
	# região de teste: montada só quando o jogador chega perto
	var guard513 = game.regioes_adiadas
	var passo513 := func() -> void:
		var mi := MeshInstance3D.new()
		mi.name = "RegiaoTeste513"
		mi.mesh = BoxMesh.new()
		mi.position = Vector3(5000, 0, 5000)
		var om := OmniLight3D.new()
		mi.add_child(om)
		game.add_child(mi)
	var fake513 := {"nome": "Teste 513", "passo": passo513, "centro": Vector3(5000, 0, 5000), "raio": 30.0, "montada": false}
	game.regioes_adiadas = [fake513]
	check(game.regiao_pendente_perto(Vector3(0, 0, 0)).is_empty(), "513 região longe do jogador não é montada")
	check(not game.regiao_pendente_perto(Vector3(5100, 0, 5000)).is_empty(), "513 região perto do jogador fica pendente")
	var luzes513 := int(game.night_lights.size())
	var cull513 := int(game.cull_entries.size())
	game.montar_regiao(fake513, false)
	var no513: Node = game.get_node_or_null("RegiaoTeste513")
	check(no513 != null and bool(fake513["montada"]) and game.regioes_montadas_depois >= 1, "513 região montada ao chegar perto")
	check(int(game.cull_entries.size()) == cull513 + 1 and int(game.night_lights.size()) == luzes513 + 1, "513 região montada depois entra no culling e nas luzes da noite")
	check(game.regiao_pendente_perto(Vector3(5100, 0, 5000)).is_empty(), "513 região já montada não monta de novo")
	if no513 != null:
		game.cull_entries.pop_back()
		game.night_lights.pop_back()
		no513.free()
	game.regioes_adiadas = guard513
	# baixador: pacote inexistente não conta como pronto; fila vazia = completo
	var Baix513 = load("res://delivery/baixador.gd")
	check(not Baix513.pronto({"arquivo": "nao_existe_513.zip", "tamanho": 1, "sha256": "x"}), "513 pacote que não está no aparelho não conta como pronto")
	var b513: Node = Baix513.new()
	root.add_child(b513)
	b513.iniciar([], "http://exemplo.invalid/")
	check(bool(b513.completo) and b513.texto_status() == "", "513 baixador sem fila fica completo e sem aviso na tela")
	b513.free()
	print("RESULTADO: %d verificacoes, %d falhas" % [checks, failures])
	quit(1 if failures > 0 else 0)
