class_name TowerSystem
extends RefCounted
## Torre dos 100 Pisos (pedido do Lissandro, 2026-12-11).
## Regras: 100 pisos; boss a cada 5 pisos (20 bosses, pisos 5, 10, ..., 100);
## dificuldade sobe a cada 5 pisos; hordas antes de cada boss, mais fortes
## a cada 5 pisos; painel de buff apos cada boss; bau unico por boss;
## checkpoint por sala de boss vencida (farm por andar); drops de horda
## com chance menor de raro, drops de boss melhores; pocoes de cura/mana/
## velocidade; SEM regeneracao de vida sozinha dentro da torre (cura so
## por pocao/elixir ou aliado curandeiro); equipe solo com bots ou online
## (em sala de boss com equipe, hordas entram junto com o boss); visual
## muda a cada 5 pisos, combinando com o boss do piso.
## Modelos: 50 Atahan3D (Sketchfab, CC Attribution, sem franquia) —
## os 20 primeiros sao os chefes de piso; os outros 30 sao elites de
## horda. GLBs ficam em res://assets/library/tower-bosses/ (pack
## separado, fora do commit de texto). Sem o GLB, o jogo usa o modelo
## de chefe placeholder existente — nunca trava por arquivo ausente.

const TOTAL_FLOORS := 100
const BOSS_EVERY := 5
const BOSS_COUNT := 20
const MAX_PARTY_SIZE := 4
const SPEED_POTION_DURATION := 20.0
const SPEED_POTION_MULT := 1.4
const HEALER_TICK_HP := 12.0
const HEALER_TICK_SECONDS := 5.0

## 6 buffs do painel pos-boss (escolhe 1 por boss vencido; acumulam).
const BUFFS := [
	{"id": "heal_full", "name": "Cura total", "desc": "Recupera toda a vida na hora"},
	{"id": "atk_up", "name": "+10% de ataque", "desc": "+10% de dano (acumula a cada boss)"},
	{"id": "def_up", "name": "+10% de defesa", "desc": "+10% de defesa (acumula a cada boss)"},
	{"id": "agi_up", "name": "+8% de agilidade", "desc": "+8% de velocidade e esquiva (acumula)"},
	{"id": "mana_up", "name": "+50 de mana maxima", "desc": "+50 de mana maxima e enche a mana"},
	{"id": "hp_up", "name": "+10% de vida maxima", "desc": "+10% de vida maxima e cura esse tanto"},
]

## Visual por faixa de 5 pisos (20 faixas, combinando com o boss).
const THEMES := [
	{"name": "Pedra Cinzenta", "wall": Color(0.55, 0.55, 0.58), "floor": Color(0.42, 0.42, 0.46), "fog": Color(0.45, 0.45, 0.5), "light": Color(0.9, 0.9, 0.95)},
	{"name": "Carmesim Sangrento", "wall": Color(0.45, 0.08, 0.1), "floor": Color(0.3, 0.05, 0.07), "fog": Color(0.35, 0.05, 0.08), "light": Color(1.0, 0.35, 0.3)},
	{"name": "Eclipse Dourado", "wall": Color(0.5, 0.38, 0.08), "floor": Color(0.32, 0.25, 0.06), "fog": Color(0.4, 0.3, 0.08), "light": Color(1.0, 0.85, 0.4)},
	{"name": "Alma Eterna", "wall": Color(0.1, 0.45, 0.5), "floor": Color(0.06, 0.3, 0.34), "fog": Color(0.08, 0.35, 0.4), "light": Color(0.4, 0.95, 1.0)},
	{"name": "Veu Carmesim", "wall": Color(0.5, 0.1, 0.25), "floor": Color(0.33, 0.07, 0.17), "fog": Color(0.4, 0.08, 0.2), "light": Color(1.0, 0.4, 0.6)},
	{"name": "Ossario", "wall": Color(0.75, 0.72, 0.62), "floor": Color(0.5, 0.47, 0.4), "fog": Color(0.6, 0.57, 0.5), "light": Color(0.95, 0.92, 0.8)},
	{"name": "Esporos Estelares", "wall": Color(0.2, 0.35, 0.55), "floor": Color(0.12, 0.22, 0.38), "fog": Color(0.15, 0.28, 0.45), "light": Color(0.5, 0.7, 1.0)},
	{"name": "Oraculo Amaldicoado", "wall": Color(0.35, 0.2, 0.5), "floor": Color(0.22, 0.12, 0.33), "fog": Color(0.28, 0.15, 0.42), "light": Color(0.7, 0.5, 1.0)},
	{"name": "Magia Oca", "wall": Color(0.25, 0.3, 0.4), "floor": Color(0.16, 0.19, 0.26), "fog": Color(0.2, 0.24, 0.32), "light": Color(0.7, 0.75, 0.9)},
	{"name": "Oraculo de Prata", "wall": Color(0.7, 0.72, 0.78), "floor": Color(0.45, 0.47, 0.52), "fog": Color(0.58, 0.6, 0.65), "light": Color(0.95, 0.95, 1.0)},
	{"name": "Abismo Dourado", "wall": Color(0.45, 0.32, 0.05), "floor": Color(0.28, 0.2, 0.04), "fog": Color(0.36, 0.26, 0.05), "light": Color(1.0, 0.8, 0.35)},
	{"name": "Centauro de Espinhos", "wall": Color(0.3, 0.4, 0.15), "floor": Color(0.19, 0.26, 0.09), "fog": Color(0.24, 0.32, 0.12), "light": Color(0.6, 0.9, 0.4)},
	{"name": "Renegado do Halo", "wall": Color(0.5, 0.45, 0.3), "floor": Color(0.32, 0.29, 0.19), "fog": Color(0.4, 0.36, 0.24), "light": Color(1.0, 0.9, 0.6)},
	{"name": "Carrasco Cinzento", "wall": Color(0.4, 0.38, 0.36), "floor": Color(0.26, 0.24, 0.23), "fog": Color(0.32, 0.3, 0.29), "light": Color(0.85, 0.82, 0.78)},
	{"name": "Inquisidor de Obsidiana", "wall": Color(0.12, 0.1, 0.16), "floor": Color(0.08, 0.07, 0.1), "fog": Color(0.1, 0.09, 0.13), "light": Color(0.6, 0.55, 0.75)},
	{"name": "Acougueiro de Cranios", "wall": Color(0.5, 0.12, 0.08), "floor": Color(0.32, 0.08, 0.05), "fog": Color(0.4, 0.1, 0.07), "light": Color(1.0, 0.4, 0.3)},
	{"name": "Ceifador Dourado", "wall": Color(0.55, 0.42, 0.1), "floor": Color(0.35, 0.27, 0.07), "fog": Color(0.44, 0.34, 0.09), "light": Color(1.0, 0.85, 0.45)},
	{"name": "Guardia do Outono", "wall": Color(0.5, 0.3, 0.1), "floor": Color(0.32, 0.19, 0.07), "fog": Color(0.4, 0.24, 0.09), "light": Color(1.0, 0.7, 0.4)},
	{"name": "Donzela Celestial", "wall": Color(0.75, 0.8, 0.9), "floor": Color(0.48, 0.52, 0.6), "fog": Color(0.6, 0.65, 0.75), "light": Color(0.9, 0.95, 1.0)},
	{"name": "Herdeira Ametista", "wall": Color(0.45, 0.25, 0.6), "floor": Color(0.29, 0.16, 0.39), "fog": Color(0.36, 0.2, 0.48), "light": Color(0.8, 0.6, 1.0)},
]

const BOSS_MODELS := [
	{"id": "razekrith", "name": "RAZEKRITH // The Crimson Nemesis", "uid": "d9f0b13e26314c20b0b21206f6d31020", "size_mb": 111.3, "triangles": 1944196, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/razekrith.glb"},
	{"id": "vexarith", "name": "VEXARITH // The Obsidian Scorpion", "uid": "ec3af367ba414cb395f2906509afd7f2", "size_mb": 129.9, "triangles": 2132860, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/vexarith.glb"},
	{"id": "eclipse_nemesis", "name": "ECLIPSE NEMESIS // The Solvarion", "uid": "dca314c275e84a6789f1e13db12b4907", "size_mb": 106.7, "triangles": 1983078, "category": "NEMESIS & ANGELS", "glb": "res://assets/library/tower-bosses/eclipse_nemesis.glb"},
	{"id": "thalvaris", "name": "THALVARIS // The Eternal Soulblade", "uid": "7859d90c07054bfcb0e106e19c967098", "size_mb": 74.8, "triangles": 755050, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/thalvaris.glb"},
	{"id": "vantheryn", "name": "VANTHERYN // The Crimson Veil", "uid": "405998a014eb41d2b019ca311a071929", "size_mb": 171.6, "triangles": 3112104, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/vantheryn.glb"},
	{"id": "bone_butcher", "name": "BONE BUTCHER // The Flesh Harvester", "uid": "53b55689f8b640adbe550f8353ba7691", "size_mb": 154.6, "triangles": 2543774, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/bone_butcher.glb"},
	{"id": "mycelune", "name": "MYCELUNE // The Starlight Sporeling", "uid": "5a27c0c1b3e9419b9e87c6e2d20225e2", "size_mb": 142.1, "triangles": 2523645, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/mycelune.glb"},
	{"id": "dread_oracle", "name": "DREAD ORACLE // The Cursed Prophet", "uid": "177688056c5c48938f1e2a6d90129a6e", "size_mb": 156.3, "triangles": 2434942, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/dread_oracle.glb"},
	{"id": "undead_wizard", "name": "UNDEAD WIZARD // The Hollow Magus", "uid": "670e9693185845019c341142e25e1380", "size_mb": 80.0, "triangles": 2408689, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/undead_wizard.glb"},
	{"id": "aelthira", "name": "AELTHIRA // The Silver Oracle", "uid": "ea9b4323bf77441caf9e53f209c2c251", "size_mb": 135.5, "triangles": 2391062, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/aelthira.glb"},
	{"id": "auric_nemesis", "name": "AURIC NEMESIS // The Gilded Abyss", "uid": "4159d069f80e4d12964f3e08dfd655d5", "size_mb": 158.3, "triangles": 2386630, "category": "NEMESIS & ANGELS", "glb": "res://assets/library/tower-bosses/auric_nemesis.glb"},
	{"id": "zarakhul", "name": "ZARAKHUL // The Bloodthorn Centaur", "uid": "82f742c6fdd04e2f8f6ac6bdf10f9dbb", "size_mb": 128.0, "triangles": 2280306, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/zarakhul.glb"},
	{"id": "haldreon", "name": "HALDREON // The Halo Of The Forsworn", "uid": "9b5c78e5153541c1b6e2d4b6166daf87", "size_mb": 144.6, "triangles": 2265246, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/haldreon.glb"},
	{"id": "vormak", "name": "VORMAK // The Ashen Headsman", "uid": "5c131cae29c143cd9fddd3f9a7142753", "size_mb": 125.6, "triangles": 2211342, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/vormak.glb"},
	{"id": "vesperaxis", "name": "VESPERAXIS // The Obsidian Inquisitor", "uid": "48afa6410eaf43f585447aace376ec9e", "size_mb": 121.9, "triangles": 2159642, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/vesperaxis.glb"},
	{"id": "morgraz", "name": "MORGRAZ // The Skullrender Butcher", "uid": "08c64110dc9c417c8ee79066191b8814", "size_mb": 121.5, "triangles": 2129566, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/morgraz.glb"},
	{"id": "zarvethis", "name": "ZARVETHIS // The Gilded Soulreaper", "uid": "6657017dbf5b4e18995a1cd8d3c4af00", "size_mb": 129.3, "triangles": 2024538, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/zarvethis.glb"},
	{"id": "sylveraeth", "name": "SYLVERAETH // The Autumn Soulkeeper", "uid": "a5c21d098a46468381c8218df3e18ca8", "size_mb": 126.8, "triangles": 2005134, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/sylveraeth.glb"},
	{"id": "seraphielle", "name": "SERAPHIELLE // The Celestial Oathmaiden", "uid": "df7d19701854432abbed87fce92d49bc", "size_mb": 119.6, "triangles": 1997030, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/seraphielle.glb"},
	{"id": "vixella", "name": "VIXELLA // The Wicked Temptress", "uid": "bc9ea2e1cfe542ae939cb90945733eb2", "size_mb": 85.9, "triangles": 1245256, "category": "ROGUES & OUTLAWS", "glb": "res://assets/library/tower-bosses/vixella.glb"},
	{"id": "ravenyth", "name": "RAVENYTH // The Gilded Night Empress", "uid": "706cfa7b57e34536852930ac79facf07", "size_mb": 140.4, "triangles": 1990386, "category": "KINGS & SOVEREIGNS", "glb": "res://assets/library/tower-bosses/ravenyth.glb"},
	{"id": "void_nemesis", "name": "VOID NEMESIS // The Abyssal Angel", "uid": "612077d82bb64bd6a113142c496cdc89", "size_mb": 108.5, "triangles": 1988790, "category": "NEMESIS & ANGELS", "glb": "res://assets/library/tower-bosses/void_nemesis.glb"},
	{"id": "vorthagan", "name": "VORTHAGAN // The Blackthorn Inquisitor", "uid": "0e78722607974792a58c729a471d284f", "size_mb": 105.4, "triangles": 1982344, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/vorthagan.glb"},
	{"id": "khaivor", "name": "KHAIVOR // The Riftbound", "uid": "9aaeffdccdc347a6bfe3c8bca51dd588", "size_mb": 130.8, "triangles": 1975190, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/khaivor.glb"},
	{"id": "lilith_velora", "name": "LILITH VELORA // The Forbidden Temptress", "uid": "98499d331e664092a0a7d1c91da0ceb6", "size_mb": 101.8, "triangles": 1974520, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/lilith_velora.glb"},
	{"id": "nyxarion_nemesis", "name": "NYXARION NEMESIS // The Violet Eclipse", "uid": "e6c60be90b8c48b9b8d45b38aa71f9cf", "size_mb": 108.0, "triangles": 1974514, "category": "NEMESIS ANGELS", "glb": "res://assets/library/tower-bosses/nyxarion_nemesis.glb"},
	{"id": "maldraven", "name": "MALDRAVEN // The Forsaken Oathkeeper", "uid": "3ee02adfeb0247d49723b0181974c0a5", "size_mb": 131.2, "triangles": 1969728, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/maldraven.glb"},
	{"id": "noxariel", "name": "NOXARIEL // The Sanctified Deathbringer", "uid": "be5e75eee7ff470189ba6a0035c67c79", "size_mb": 110.7, "triangles": 1960340, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/noxariel.glb"},
	{"id": "varkessa", "name": "VARKESSA // The Infernal Emberblade", "uid": "13c07cff4b884037a08b7463df5bc996", "size_mb": 103.4, "triangles": 1952526, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/varkessa.glb"},
	{"id": "aelorinne", "name": "AELORINNE // The Ivory Starfleet Admiral", "uid": "8db52f539de5455987f0b6c1259c1918", "size_mb": 112.0, "triangles": 1952280, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/aelorinne.glb"},
	{"id": "albreyna", "name": "ALBREYNA // The Porcelain Sentinel", "uid": "2179bdb06b7f40eeadb5046bd0f160d6", "size_mb": 110.9, "triangles": 1943846, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/albreyna.glb"},
	{"id": "bramzik", "name": "BRAMZIK // The Infernal Goat Rider", "uid": "db95e91db8fb4bdd9a9ac8f29d25c36c", "size_mb": 129.7, "triangles": 1937284, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/bramzik.glb"},
	{"id": "the_holy_rider", "name": "THE HOLY RIDER // Mounted Crusader", "uid": "5211aa7a71c343f0aa11c8cc8c5daf1b", "size_mb": 139.3, "triangles": 1935411, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/the_holy_rider.glb"},
	{"id": "thalvoris", "name": "THALVORIS // The Hollowcore Revenant", "uid": "7d186d6f2476411ba08c6bf42f376076", "size_mb": 118.3, "triangles": 1926796, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/thalvoris.glb"},
	{"id": "ordeval", "name": "ORDEVAL // The Gilded Lionheart", "uid": "f13b4ac4767a4904b52566391e4699a1", "size_mb": 102.2, "triangles": 1925246, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/ordeval.glb"},
	{"id": "seraphyne", "name": "SERAPHYNE // The Scarlet Valkyrie", "uid": "c7ab522eb03f416591054f42a7e2c493", "size_mb": 116.6, "triangles": 1920410, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/seraphyne.glb"},
	{"id": "thragmor", "name": "THRAGMOR // The Ironfang Berserker", "uid": "3ac9465fb7bc45129bac69da61f6ea58", "size_mb": 108.7, "triangles": 1899583, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/thragmor.glb"},
	{"id": "hell_nemesis", "name": "HELL NEMESIS // Infernal Warrior Of Hell", "uid": "6b8e0d2111ff455b9873f329ed6eb526", "size_mb": 99.9, "triangles": 1861500, "category": "NEMESIS & ANGELS", "glb": "res://assets/library/tower-bosses/hell_nemesis.glb"},
	{"id": "shirovana", "name": "SHIROVANA // The Pale Ronin", "uid": "666bc975a87644fab6e2feb9b2d5cc88", "size_mb": 114.9, "triangles": 1852032, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/shirovana.glb"},
	{"id": "osskaroth", "name": "OSSKAROTH // The Boneheap Revenant", "uid": "df15aa5a369d4b709b0e3b186462d1fc", "size_mb": 107.0, "triangles": 1773352, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/osskaroth.glb"},
	{"id": "xelqoris", "name": "XELQORIS // The Prismatic Abyss Sovereign", "uid": "e8aa1cb173cf4097ae3cf0218d5ee0d0", "size_mb": 101.9, "triangles": 1773104, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/xelqoris.glb"},
	{"id": "maldraven_thornbound", "name": "MALDRAVEN // The Thornbound Warlord", "uid": "b3e4daae48ef4d818c8444c7dbccab54", "size_mb": 101.4, "triangles": 1760324, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/maldraven_thornbound.glb"},
	{"id": "vorgulth", "name": "VORGULTH // The Plaguebelly Devourer", "uid": "4d807577ae614fcdab8402a0607d9509", "size_mb": 98.9, "triangles": 1712968, "category": "CREATURES & ABOMINATIONS", "glb": "res://assets/library/tower-bosses/vorgulth.glb"},
	{"id": "isolvane", "name": "ISOLVANE // The Porcelain Duelist", "uid": "416609d761ce4e0f807e0c7d3b502268", "size_mb": 101.8, "triangles": 1706850, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/isolvane.glb"},
	{"id": "drakforge", "name": "DRAKFORGE // The Cinderhammer Warlord", "uid": "4caca83c64fa4407bdab872d00e626a9", "size_mb": 97.7, "triangles": 1702329, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/drakforge.glb"},
	{"id": "drakvald", "name": "DRAKVALD // The Ivory Dreadmarshal", "uid": "6b40c280c5a4412eb7d472de0fc9b670", "size_mb": 104.8, "triangles": 1685786, "category": "DARK KNIGHTS & WARLORDS", "glb": "res://assets/library/tower-bosses/drakvald.glb"},
	{"id": "morzhak", "name": "MORZHAK // The Graveborn Hexcaller", "uid": "45551c557b85409db07a8ce5fe3521f8", "size_mb": 95.7, "triangles": 1627385, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/morzhak.glb"},
	{"id": "murkzel", "name": "MURKZEL // The Abyssal Tidecaller", "uid": "47da8196778f4ee3a140c02bb4a31df0", "size_mb": 106.8, "triangles": 1625734, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/murkzel.glb"},
	{"id": "aurakhen", "name": "AURAKHEN // The Suncrest Champion", "uid": "9662c39e91164b4b9bf6d52468b792e6", "size_mb": 115.8, "triangles": 1623878, "category": "WARRIORS & GUARDIANS", "glb": "res://assets/library/tower-bosses/aurakhen.glb"},
	{"id": "isolvera", "name": "ISOLVÉRA // The Amethyst Heiress", "uid": "84ffa86f6a7346a8b7273a704017294e", "size_mb": 127.2, "triangles": 1996464, "category": "ARCANE & OCCULT", "glb": "res://assets/library/tower-bosses/isolvera.glb"}]

## --- ligacao dos GLBs baixados (rodada 509, 2026-12-11) ---
## Nome do arquivo GLB original dentro do ZIP do Sketchfab, por id.
## O GLB extraido vai para res://assets/library/tower-bosses/<id>.glb
## (pack separado, fora do commit de texto; ver tower-bosses-MANIFEST.md
## com SHA-256 de cada GLB). Sem o GLB, o boss usa o placeholder.
const BOSS_SOURCE_FILES := {
	"razekrith": "source/RAZEKRITH  The Crimson Dreadguard.glb",
	"vexarith": "source/VEXARITH  The Obsidian Scorpion.glb",
	"eclipse_nemesis": "source/SOLVARION  The Eclipse Nemesis.glb",
	"thalvaris": "source/THALVARIS  The Eternal Soulblade.glb",
	"vantheryn": "source/VANTHERYN  The Crimson Veil.glb",
	"bone_butcher": "source/THE_BONE_BUTCHERX.glb",
	"mycelune": "source/MYCELUNE  The Starlight Sporeling.glb",
	"dread_oracle": "source/NECROMANCER_WRAITH.glb",
	"undead_wizard": "source/UNDEAD_WIZARD.glb",
	"aelthira": "source/AELTHIRA — The Silver Oracle.glb",
	"auric_nemesis": "source/AURIC_NEMESIS.glb",
	"zarakhul": "source/ZARAKHUL  The Bloodthorn Centaur.glb",
	"haldreon": "source/HALDREON  The Halo of the Forsworn.glb",
	"vormak": "source/VORMAK  The Ashen Headsman.glb",
	"vesperaxis": "source/VESPERAXIS  The Obsidian Inquisitor.glb",
	"morgraz": "source/MORGRAZ  The Skullrender Butcher.glb",
	"zarvethis": "source/ZARVETHIS  The Gilded Soulreaper.glb",
	"sylveraeth": "source/SYLVERAETH  The Autumn Soulkeeper.glb",
	"seraphielle": "source/SERAPHIELLE  The Celestial Oathmaiden.glb",
	"vixella": "source/VIXELLA  The Wicked Temptress.glb",
	"ravenyth": "source/RAVENYTH  The Gilded Night Empress.glb",
	"void_nemesis": "source/VOID_NEMESIS.glb",
	"vorthagan": "source/VORTHAGAN  The Blackthorn Inquisitor.glb",
	"khaivor": "source/KHAIVOR — The Riftbound.glb",
	"lilith_velora": "source/LILITH VELORA  The Forbidden Temptress.glb",
	"nyxarion_nemesis": "source/NYXARION NEMESIS  The Violet Eclipse.glb",
	"maldraven": "source/MALDRAVEN  The Forsaken Oathkeeper.glb",
	"noxariel": "source/NOXARIEL  The Sanctified Deathbringer.glb",
	"varkessa": "source/VARKESSA  The Infernal Emberblade.glb",
	"aelorinne": "source/AELORINNE  The Ivory Starfleet Admiral.glb",
	"albreyna": "source/ALBREYNA  The Ivory Sentinel.glb",
	"bramzik": "source/BRAMZIK  The Infernal Goat Rider.glb",
	"the_holy_rider": "source/CRUSADER_ON_HORSE.glb",
	"thalvoris": "source/THALVORIS  The Hollowcore Revenant.glb",
	"ordeval": "source/ORDEVAL  The Gilded Lionheart.glb",
	"seraphyne": "source/SERAPHYNE  The Scarlet Valkyrie.glb",
	"thragmor": "source/THRAGMOR  The Ironfang Berserker.glb",
	"hell_nemesis": "source/HELL_NEMESIS.glb",
	"shirovana": "source/SHIROVANA  The Pale Ronin.glb",
	"osskaroth": "source/OSSKAROTH  The Boneheap Revenant.glb",
	"xelqoris": "source/XELQORIS  The Prismatic Abyss Sovereign.glb",
	"maldraven_thornbound": "source/MALDRAVEN  The Thornbound Warlord.glb",
	"vorgulth": "source/VORGULTH  The Plaguebelly Devourer.glb",
	"isolvane": "source/ISOLVANE  The Porcelain Duelist.glb",
	"drakforge": "source/DRAKFORGE  The Cinderhammer Warlord.glb",
	"drakvald": "source/DRAKVALD  The Ivory Dreadmarshal.glb",
	"morzhak": "source/MORZHAK  The Graveborn Hexcaller.glb",
	"murkzel": "source/MURKZEL  The Abyssal Tidecaller.glb",
	"aurakhen": "source/AURAKHEN  The Suncrest Champion.glb",
	"isolvera": "source/ISOLVÉRA  The Amethyst Heiress.glb",
}

static func boss_glb_path(boss_id: String) -> String:
	return "res://assets/library/tower-bosses/%s.glb" % boss_id

static func boss_glb_available(boss_id: String) -> bool:
	return ResourceLoader.exists(boss_glb_path(boss_id))

static func boss_model_status() -> Dictionary:
	# quantos dos 50 GLBs ja estao no projeto (pack extraido); sem o
	# GLB o boss usa o modelo placeholder e o jogo nao trava.
	var have := 0
	for b in BOSS_MODELS:
		if boss_glb_available(String(b["id"])):
			have += 1
	return {"total": BOSS_MODELS.size(), "available": have, "missing": BOSS_MODELS.size() - have}

## --- estado da corrida (salvo) ---
var inside := false
var floor := 0
var party_mode := "solo" # solo | bots | online
var party_size := 1
var bot_allies: Array = [] # classes dos bots, ex: ["guerreiro", "curandeiro", "mago"]
var buffs_taken: Array = [] # ids de buffs escolhidos, na ordem
var bosses_defeated: Array = [] # pisos de boss vencidos (5, 10, ...)
var chests_opened: Array = [] # pisos de boss cujo bau unico ja foi aberto
var boss_farm_kills := {} # piso -> vezes que o boss foi farmado de novo
var horde_kills := 0
var boss_kills := 0
var buff_pending := false # painel de buff esperando escolha apos boss
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 20261211

static func is_boss_floor(f: int) -> bool:
	return f >= BOSS_EVERY and f % BOSS_EVERY == 0

static func band_of(f: int) -> int:
	return clampi((f - 1) / BOSS_EVERY, 0, BOSS_COUNT - 1)

static func boss_index_of(f: int) -> int:
	return f / BOSS_EVERY - 1

func boss_for_floor(f: int) -> Dictionary:
	if not is_boss_floor(f):
		return {}
	return BOSS_MODELS[boss_index_of(f)]

func elite_for_floor(f: int) -> Dictionary:
	# elites de horda: os 30 modelos restantes, em rotacao por faixa
	var idx := BOSS_COUNT + (band_of(f) * 3 + (f % 3)) % (BOSS_MODELS.size() - BOSS_COUNT)
	return BOSS_MODELS[idx]

func theme_for_floor(f: int) -> Dictionary:
	return THEMES[band_of(f)]

## Escala de dificuldade: sobe a cada 5 pisos (por faixa).
func hp_mult(f: int) -> float:
	return 1.0 + 0.35 * float(band_of(f))

func dmg_mult(f: int) -> float:
	return 1.0 + 0.28 * float(band_of(f))

func speed_mult(f: int) -> float:
	return 1.0 + 0.03 * float(band_of(f))

func boss_hp(f: int) -> float:
	return 340.0 * hp_mult(f) * 2.5

func boss_dmg(f: int) -> float:
	return 15.0 * dmg_mult(f) * 1.6

func horde_size(f: int) -> int:
	var n := 4 + band_of(f)
	if party_mode != "solo":
		n += 2 + (party_size - 1)
	return n

func horde_hp(f: int) -> float:
	return 72.0 * hp_mult(f)

func horde_dmg(f: int) -> float:
	return 12.0 * dmg_mult(f)

func boss_room_horde(f: int) -> int:
	# em equipe, hordas entram junto com o boss na sala dele
	if party_mode == "solo":
		return 0
	return 3 + band_of(f) / 2

func party_mult() -> float:
	if party_mode == "solo":
		return 1.0
	if party_mode == "bots":
		return 1.35
	return 1.0 + 0.5 * float(maxi(party_size - 1, 0))

func set_party(mode: String, size: int, bots: Array = []) -> void:
	party_mode = mode if mode in ["solo", "bots", "online"] else "solo"
	party_size = clampi(size, 1, MAX_PARTY_SIZE)
	if party_mode == "bots":
		party_size = 1 + bots.size()
		bot_allies = bots.duplicate()
	elif party_mode == "online":
		bot_allies = []
	else:
		party_size = 1
		bot_allies = []

func has_healer_ally() -> bool:
	return bot_allies.has("curandeiro")

func healer_tick_hp(delta_seconds: float) -> float:
	# aliado curandeiro cura; NAO e regeneracao passiva do jogador.
	if not has_healer_ally():
		return 0.0
	return HEALER_TICK_HP * (delta_seconds / HEALER_TICK_SECONDS)

static func hp_regen_allowed() -> bool:
	# dentro da torre a vida NAO enche sozinha. Fora dela, o jogo segue
	# o comportamento normal (que ja nao tem regen passiva de vida).
	return false

func enter(f: int = 1) -> bool:
	if not can_enter_floor(f):
		return false
	inside = true
	floor = f
	buff_pending = false
	return true

func exit() -> void:
	inside = false
	floor = 0
	buff_pending = false

func can_enter_floor(f: int) -> bool:
	if f < 1 or f > TOTAL_FLOORS:
		return false
	if f == 1:
		return true
	# pode avancar 1 piso alem do maior checkpoint, ou voltar a qualquer
	# piso de boss ja vencido (farm) / piso ja alcancado
	var max_cp := max_checkpoint_floor()
	if f <= max_cp + 1:
		return true
	if is_boss_floor(f) and bosses_defeated.has(f):
		return true
	return false

func max_checkpoint_floor() -> int:
	var m := 0
	for f in bosses_defeated:
		m = maxi(m, int(f))
	return m

func checkpoints() -> Array:
	return bosses_defeated.duplicate()

func defeat_boss(f: int) -> Dictionary:
	if not is_boss_floor(f):
		return {}
	boss_kills += 1
	if not bosses_defeated.has(f):
		bosses_defeated.append(f)
		buff_pending = true
	else:
		boss_farm_kills[f] = int(boss_farm_kills.get(f, 0)) + 1
	return {"floor": f, "boss": boss_for_floor(f), "buff_pending": buff_pending, "chest": boss_chest(f)}

func choose_buff(buff_id: String) -> bool:
	if not buff_pending:
		return false
	for b in BUFFS:
		if String(b["id"]) == buff_id:
			buffs_taken.append(buff_id)
			buff_pending = false
			return true
	return false

func buff_counts() -> Dictionary:
	var c := {}
	for b in buffs_taken:
		c[b] = int(c.get(b, 0)) + 1
	return c

func atk_bonus() -> float:
	return 0.10 * float(buff_counts().get("atk_up", 0))

func def_bonus() -> float:
	return 0.10 * float(buff_counts().get("def_up", 0))

func agi_bonus() -> float:
	return 0.08 * float(buff_counts().get("agi_up", 0))

func boss_chest(f: int) -> Dictionary:
	var band := band_of(f)
	var tier := band + 1
	var stars := mini(5, 1 + band / 4)
	return {
		"floor": f, "tier": tier, "unique": true,
		"coins": 100 * tier,
		"equipment_stars": stars,
		"potions": 1 + band / 5,
		"mana_potions": 1 + band / 5,
		"speed_potions": 1 + band / 10,
		"relic": "Reliquia do Piso %d — %s" % [f, String(boss_for_floor(f).get("name", ""))],
	}

func open_boss_chest(f: int) -> Dictionary:
	if not bosses_defeated.has(f):
		return {}
	if chests_opened.has(f):
		return {"floor": f, "already_open": true}
	chests_opened.append(f)
	return boss_chest(f)

func roll_horde_drop(f: int) -> String:
	# horda dropa, mas raro e bem menos provavel que no boss
	var r := rng.randf()
	var rare_boost := 0.01 * float(band_of(f))
	if r < 0.02 + rare_boost:
		return "epic"
	if r < 0.10 + rare_boost:
		return "rare"
	if r < 0.40:
		return "uncommon"
	return "common"

func roll_boss_drop(f: int) -> String:
	var r := rng.randf()
	if r < 0.15:
		return "legendary"
	if r < 0.50:
		return "epic"
	return "rare"

func horde_cleared(f: int, kills: int) -> Dictionary:
	horde_kills += kills
	var drops: Array = []
	for i in kills:
		drops.append(roll_horde_drop(f))
	return {"floor": f, "kills": kills, "drops": drops, "boss_floor": is_boss_floor(f)}

func to_save() -> Dictionary:
	return {
		"inside": inside, "floor": floor, "party_mode": party_mode,
		"party_size": party_size, "bot_allies": bot_allies,
		"buffs_taken": buffs_taken, "bosses_defeated": bosses_defeated,
		"chests_opened": chests_opened, "boss_farm_kills": boss_farm_kills,
		"horde_kills": horde_kills, "boss_kills": boss_kills,
		"buff_pending": buff_pending,
	}

func from_save(d: Dictionary) -> void:
	inside = bool(d.get("inside", false))
	floor = int(d.get("floor", 0))
	party_mode = String(d.get("party_mode", "solo"))
	party_size = int(d.get("party_size", 1))
	bot_allies = (d.get("bot_allies", []) as Array).duplicate()
	buffs_taken = (d.get("buffs_taken", []) as Array).duplicate()
	bosses_defeated = (d.get("bosses_defeated", []) as Array).duplicate()
	chests_opened = (d.get("chests_opened", []) as Array).duplicate()
	boss_farm_kills = d.get("boss_farm_kills", {})
	horde_kills = int(d.get("horde_kills", 0))
	boss_kills = int(d.get("boss_kills", 0))
	buff_pending = bool(d.get("buff_pending", false))
