extends TestCase
## Keep logic checks independent from heavy, procedurally constructed worlds.

func test_world_score_combat_state_and_range() -> void:
	check(not WorldScore.is_combat_contact(Enemy.State.IDLE, 4.0), "hostil ocioso não dispara combate")
	check(not WorldScore.is_combat_contact(Enemy.State.PATROL, 4.0), "patrulha inativa não dispara combate")
	check(WorldScore.is_combat_contact(Enemy.State.CHASE, 29.0 * 29.0), "perseguição próxima sobe a trilha")
	check(not WorldScore.is_combat_contact(Enemy.State.CHASE, 31.0 * 31.0), "perseguição distante não soa como luta")
	check(WorldScore.is_combat_contact(Enemy.State.ATTACK, 49.0 * 49.0), "conjuradores e franco-atiradores entram de longe")
	check(not WorldScore.is_combat_contact(Enemy.State.DEAD, 1.0), "mortos não mantêm luta")


func test_world_score_regions_and_hostile_recovery() -> void:
	var score := WorldScore.new()
	score.profile = WorldScore.Profile.EARTH
	add_node(score)
	score.set_process(false)
	check_eq(score._choose_band(), MissionScore.Band.QUIET, "não toca em cenas sem jogador")
	check_eq(score._choose_world_band(Vector3.ZERO, false), MissionScore.Band.EXPLORATION, "terra começa no tema de exploração")
	check_eq(score._choose_world_band(Vector3(50, 0, 60), false), MissionScore.Band.CITY, "zona urbana usa tema tranquilo próprio")
	check_eq(score._choose_world_band(Vector3(50, 0, 83.5), false), MissionScore.Band.CITY, "borda de cidade tem histerese")
	check_eq(score._choose_world_band(Vector3(50, 0, 87), false), MissionScore.Band.EXPLORATION, "saída de cidade volta ao tema do mundo")
	check_eq(score._choose_world_band(Vector3.ZERO, true), MissionScore.Band.COMBAT, "engajamento de hostil do mundo usa tema de combate")
	check_eq(score._choose_world_band(Vector3.ZERO, false), MissionScore.Band.COMBAT, "perda de contato não corta trilha abruptamente")
	score._contact_left = 0.0
	check_eq(score._choose_world_band(Vector3.ZERO, false), MissionScore.Band.EXPLORATION, "fim da janela de combate retorna à exploração")
	score._band = MissionScore.Band.EXPLORATION
	score._on_game_state_changed(GameState.Id.GAMEPLAY, GameState.Id.CINEMATIC)
	check_eq(score.get_band(), MissionScore.Band.QUIET, "música de mundo cede à trilha da viagem")


func test_world_score_audio_assets() -> void:
	for p: String in [WorldScore.ARGYRE, WorldScore.LUMIAR, MissionScore.EXPLORE, MissionScore.BATTLE]:
		var stream := load(p) as AudioStreamOggVorbis
		check(stream != null and stream.get_length() > 20.0, "arquivo de áudio de região: " + p)
