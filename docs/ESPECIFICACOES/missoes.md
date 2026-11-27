# Especificação — missões, interação e encontros (dono: mundo-mapas-missoes)

Contrato: `docs/FASE3_PLANO.md` §3/§4. Testes: `tests/cases/test_fase3_missions.gd`.

## Dados
| Classe | Arquivo | Papel |
|---|---|---|
| `MissionDefinition` (categoria `mission`) | `missions/data/mission_definition.gd` | id, nome, descrição, `scene_id` (SceneDefinition MISSION), `return_scene_id`, `recommended_level`, `objectives` (ordem), `reward_xp`, `reward_items`, `max_alive_enemies` (padrão 6, celular), `objective_transition_seconds` |
| `ObjectiveDefinition` (embutido) | `missions/data/objective_definition.gd` | `type` (`kill_count`, `kill_boss`, `reach_area`, `activate`, `defend`, `interact`), `text`/`alt_text`, `target_id`/`target_ids`, `count`, `duration_seconds`, `waves`, `beacon_ids`, `checkpoint_id` |
| `WaveDefinition` (embutido) | `missions/data/wave_definition.gd` | `enemy_id`, `enabled`, `count`, `delay_seconds`, `repeat_interval_seconds`/`max_repeats`, `marker_group`, multiplicadores (vida/dano/velocidade), `aggro_range`, `eye_color`, `elite`, `is_boss`, `provisional`, `scene_path` (cena alternativa, ex. chefe), `note` |

Regras dos tipos: `kill_count` conta `enemy_defeated` (vazio = qualquer id); `kill_boss` termina com `enemy_defeated(chefe)` ou `boss_encounter_ended(chefe, true)` — se houver ondas ligadas `provisional` e nenhuma onda de chefe ligada, termina quando os provisórios caem (texto = `alt_text`); `reach_area` = `area_reached` (ou jogador já dentro do gatilho); `activate` = `interacted` de `count` ids distintos de `target_ids` (0 = todos); `defend` = `duration_seconds` com o jogador vivo dentro de `target_id` (fora, o tempo para e o texto vira `alt_text`); `interact` = `interacted(target_id)`.

## Execução
- `MissionRunner` (`missions/mission_runner.gd`, grupo `mission_runner`): na cena da missão; começa sozinho `start_delay_seconds` depois de carregar. Emite `mission_started`, `mission_objective_updated(id, índice, texto, progresso, meta)` (texto sem números; defesa: progresso/meta em segundos; `describe_progress()` dá "2/3" ou "0:42"), `mission_completed(id, {"xp", "items"})`, `mission_failed(id, motivo)`.
- Morte não falha: em `player_respawned` o jogador é levado ao `SpawnPoint` `checkpoint_id` do objetivo (via `place_at_spawn`). Abandonar falha: `abandon()` ou sair da cena com a missão rodando ("Missão abandonada").
- Abates: escuta `enemy_defeated`; `enemy_killed` é reserva (conta no fim do quadro e é ignorado depois do primeiro `enemy_defeated`, para não contar duas vezes).
- `EncounterSpawner` (`missions/encounter_spawner.gd`): ondas por objetivo (`start_run`/`stop_run`), fila com intervalo entre surgimentos, `max_alive` vivos, evita marcadores a menos de 8 m do jogador, repetições não acumulam fila, ignora ondas desligadas ou de inimigos inexistentes, aplica elite numa CÓPIA da `EnemyDefinition` (`apply_definition`). Não altera `enemies/**`. `EncounterMarker` (`group_id`) são filhos dele.
- `ObjectiveBeacon` (`missions/objective_beacon.gd`): feixe aditivo vertical (quad com textura gerada, sem luz) + placa de brilho do kit + brilhos de um dispositivo (DORMANT/ACTIVE/DONE). `linked_interactable_path` apaga o feixe quando o dispositivo é acionado.

## Interação (`world/interaction/`)
- `Interactable` (Area3D, grupo `interactable`, camada interactables): `interaction_id`, `prompt_text`, `kind`, `enabled`, `single_use`, `can_interact(by)`, `interact(by)` → `EventBus.interacted(id, kind)`. Opcional `proximity_activation_seconds`: aciona sozinho com o jogador perto (funciona em qualquer controle, antes do botão "Interagir").
- `MissionTrigger` (Area3D, camada triggers, só o jogador): `area_id` → `area_reached`; `is_player_inside()`.
- `MissionTerminal` + `mission_terminal.tscn`: console `crate_1_5` + mastro `arch_pylon` (0,4) + tela `block_3x0.5x3_glow`, materiais do kit; violeta bloqueado → âmbar pulsando pronto (acelera ao carregar) → ciano ativado. 2,5 s de proximidade.

## Assalto: Núcleo de Zênite (`assault_zenith_core`)
Cena `world/missions/assault_zenith_core.tscn` (gerada por `tools/generate_arena.py`), cena `resources/definitions/scenes/assault_zenith_core.tres` (MISSION). Menu/hub abre com `SceneManager.change_scene(&"assault_zenith_core")`; ao terminar, o painel de resultado volta para `return_scene_id` (`main_menu`; trocar para `hub_orion` na B4).

| # | Objetivo | Ondas (só `crawler` ligados) | Checkpoint |
|---|---|---|---|
| 1 | `reach_area overlook_west` "Infiltre-se: alcance o mirante oeste" | — | entrada |
| 2 | `kill_count 3 crawler` "Elimine a patrulha do setor oeste" | 3 (patrulha) | `cp_overlook` |
| 3 | `activate terminal_north, terminal_east` | 2 + 2 + 2 a cada 16 s (4x); B: `stalker_blade`, `sentinel_gunner` desligados | `cp_terminals` |
| 4 | `defend core_zone 60 s` "Defenda o Núcleo de Zênite" | 3, 3 (portal), 4, 5 crescentes; B: 2 desligados | `cp_core` |
| 5 | `kill_boss warden_colossus` | **PROVISÓRIO:** Guarda de Elite 3 `crawler` (vida x4, dano x1,35, olhos dourados) + apoio; B: onda `warden_colossus` desligada | `cp_core` |
| 6 | `reach_area extraction` "Extração: atravesse o portal norte" | — | `cp_core` |

Recompensa: 1500 xp + `eclipse_glaive` (aplicada pelo `PlayerData`). Limite: 6 inimigos vivos.

**Onda B (IA):** ligar `wave_boss` (`enabled = true`, `scene_path` se o chefe tiver cena própria) e desligar `wave_boss_stand_in`; ligar as ondas `stalker_blade`/`sentinel_gunner`. Nada de código muda.

## Pendências de outros donos
- Gameplay (HUD): painel de objetivo (texto + `describe_progress()`), aviso "Interagir" pelo grupo `interactable` (`prompt_text`, `get_hold_ratio()` para barra de carga), painel de resultado em `mission_completed`/`mission_failed`, botão de abandonar na pausa (`MissionRunner.abandon()`).
- Menu/hub: entrada "Assalto: Núcleo de Zênite" chamando `SceneManager.change_scene(&"assault_zenith_core")`.
- Arte: modelo próprio de terminal e de núcleo (hoje composição de peças do kit).
- Só o aparelho confirma: ritmo/diversão, leitura dos feixes na tela do celular, custo real das ondas (FPS/calor).
