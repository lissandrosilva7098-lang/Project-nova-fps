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
