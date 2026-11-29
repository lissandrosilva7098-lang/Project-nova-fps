extends Node
## Autoload `EventBus` — eventos globais do jogo.
##
## Regra de uso:
## - Vão para o EventBus os eventos de fluxo/domínio que interessam a vários
##   módulos que não devem se conhecer (estado do jogo, cena pronta, jogador
##   criado, perspectiva de câmera e, nas próximas fases, eventos de combate,
##   missão e progressão).
## - Eventos internos de um serviço ficam no próprio serviço
##   (ex.: `GameSettings.setting_changed`, `SaveManager.slot_saved`).
##
## Este script só declara sinais; não guarda estado nem lógica.

## Emitido por `GameManager` quando o estado do jogo muda.
## Os parâmetros são valores de `GameState.Id`.
@warning_ignore("unused_signal")
signal game_state_changed(previous_state: int, new_state: int)

## Emitido por `SceneManager` ao iniciar uma troca de cena.
@warning_ignore("unused_signal")
signal scene_change_started(scene_id: StringName)

## Emitido por `SceneManager` quando a nova cena já está ativa e visível.
@warning_ignore("unused_signal")
signal scene_change_finished(scene_id: StringName)

## Emitido por `WorldRoot` depois que o jogador é criado e posicionado.
@warning_ignore("unused_signal")
signal player_spawned(player: Node3D)

## Emitido por `WorldRoot` quando a cena jogável está sendo descarregada.
@warning_ignore("unused_signal")
signal player_despawned

## Emitido por `CameraRig` ao alternar a perspectiva.
## O parâmetro é um valor de `CameraRig.Perspective`.
@warning_ignore("unused_signal")
signal camera_perspective_changed(perspective: int)

## Emitido por `Player` quando a vida chega a zero.
@warning_ignore("unused_signal")
signal player_died

## Emitido por `Player` ao reaparecer depois de morrer.
@warning_ignore("unused_signal")
signal player_respawned

## Emitido por `Enemy` ao morrer. `enemy_id` é o id da `EnemyDefinition`.
@warning_ignore("unused_signal")
signal enemy_killed(enemy_id: StringName)

## Emitido por `WeaponController` quando um disparo acerta um alvo com vida.
## `killed` é verdadeiro quando o disparo derrubou o alvo.
@warning_ignore("unused_signal")
signal target_hit(target: Node, damage: float, killed: bool)

# --- Fase 3: contrato de eventos (escrito pelo coordenador; ver docs/FASE3_PLANO.md §4) ---
# Quem emite cada sinal está indicado; os demais só escutam. Parâmetros com ids de
# definições (`StringName`), nunca caminhos de arquivo.

## `Enemy` ao morrer, com a posição (para loot, missões e efeitos). Complementa `enemy_killed`.
@warning_ignore("unused_signal")
signal enemy_defeated(enemy_id: StringName, position: Vector3, is_boss: bool)
## `Boss` ao trocar de fase de combate (0 = primeira). `health_ratio` em 0..1.
@warning_ignore("unused_signal")
signal boss_phase_changed(boss_id: StringName, phase: int, health_ratio: float)
## `Boss` quando a vida muda (para a barra de vida do chefe no HUD).
@warning_ignore("unused_signal")
signal boss_health_changed(boss_id: StringName, current: float, maximum: float)
## `Boss` ao entrar em combate e ao sair dele (morte ou fim do encontro).
@warning_ignore("unused_signal")
signal boss_encounter_started(boss_id: StringName, display_name: String)
@warning_ignore("unused_signal")
signal boss_encounter_ended(boss_id: StringName, defeated: bool)

## `MissionRunner`: ciclo de vida de uma missão.
@warning_ignore("unused_signal")
signal mission_started(mission_id: StringName)
## `MissionRunner`: objetivo atual mudou ou progrediu. `progress`/`goal` para contadores (0/0 se não houver).
@warning_ignore("unused_signal")
signal mission_objective_updated(mission_id: StringName, objective_index: int, text: String, progress: int, goal: int)
@warning_ignore("unused_signal")
signal mission_completed(mission_id: StringName, rewards: Dictionary)
@warning_ignore("unused_signal")
signal mission_failed(mission_id: StringName, reason: String)

## Qualquer objeto interativo (`Interactable`) quando o jogador interage. `target_id` estável.
@warning_ignore("unused_signal")
signal interacted(target_id: StringName, kind: StringName)
## Área de gatilho de missão (`MissionTrigger`) quando o jogador entra.
@warning_ignore("unused_signal")
signal area_reached(area_id: StringName)

## `AbilityController` ao usar uma habilidade e quando ela volta a ficar pronta.
@warning_ignore("unused_signal")
signal ability_used(ability_id: StringName, slot: int)
@warning_ignore("unused_signal")
signal ability_ready(ability_id: StringName, slot: int)
## `WeaponController`/`Loadout` quando a arma em mãos muda.
@warning_ignore("unused_signal")
signal weapon_switched(weapon_id: StringName, slot: int)

## `Inventory` quando o jogador recebe um item. `rarity` = id da raridade.
@warning_ignore("unused_signal")
signal item_acquired(item_id: StringName, rarity: StringName, amount: int)
## `PlayerProgression`.
@warning_ignore("unused_signal")
signal xp_gained(amount: int, total: int)
@warning_ignore("unused_signal")
signal level_up(new_level: int)
## `Loadout` quando um equipamento é trocado.
@warning_ignore("unused_signal")
signal loadout_changed(slot: StringName, item_id: StringName)
