# Progressão, loot, recompensas e save (Fase 3 · A4)

Dono: inimigos-ia-progressao. Testes: `tests/cases/test_fase3_progression.gd`. Regras do dono: sem gacha, sem energia/limite diário, sem progressão por login — xp e itens só vêm de jogar (inimigos e missões).

## Autoload agregador `PlayerData`
Script `progression/player_data.gd` (`class_name PlayerDataService`). **Linha a registrar em `project.godot`, `[autoload]`, depois de `GameManager`:**
```
PlayerData="*res://progression/player_data.gd"
```
Agrega `ItemCatalog`, `Inventory`, `Loadout`, `PlayerProgression` e `LootService`. No `_ready`: carrega o catálogo, monta o jogo novo (kit inicial), registra as seções no `SaveManager`, escuta `enemy_defeated` e `mission_completed`. Repassa ao `EventBus`: `item_acquired(item_id, rarity, amount)`, `xp_gained(amount, total)`, `level_up(new_level)`, `loadout_changed(slot, item_id)` (silenciado no jogo novo/carregamento). Sinais próprios: `loot_granted(grants, position)`, `rewards_applied(mission_id, xp, item_ids)`, `data_restored`. Testes instanciam `PlayerDataService.new()` com `register_save_sections`/`listen_global_events`/`emit_global_events = false`.

Kit inicial: Vórtice Nêmesis (cinética), Pulso Zéfiro (energia) e a série Vigia equipados (`STARTER_LOADOUT`).

## Curva de nível (1–20) — `progression/player_progression.gd`
xp para ir de N a N+1: `150 + 60·(N−1) + 6·(N−1)²`. O save guarda só `total_xp`; o nível é derivado.

| Nível | xp do passo | xp total para alcançar |
|---|---|---|
| 2 | 150 | 150 |
| 3 | 216 | 366 |
| 4 | 294 | 660 |
| 5 | 384 | 1.044 |
| 6 | 486 | 1.530 |
| 10 | 1.014 | 4.734 |
| 11 | 1.176 | 5.910 |
| 15 | 1.944 | 12.474 |
| 20 | 3.174 | 25.764 |

Fontes: Rastreador 10 xp (`EnemyDefinition.xp_reward`; chefe sem definição: 250); missão: `rewards.xp`. Ex.: missão de 500 xp + 20 Rastreadores ≈ 700 xp → nível 4 na primeira, nível 20 em ~37 execuções.

## Loot — `progression/loot_service.gd` + `LootTable`
`EnemyDefinition.loot_table_id` (padrão `enemy_common`; chefe sem definição: `boss_common`). Por derrota: `rolls` sorteios com chance `drop_chance`; a raridade sai pelos pesos (os da tabela ou `RarityDefinition.drop_weight`) **só entre raridades com item elegível**; depois um item dessa raridade com chance igual. Elegível: no `item_pool` (vazio = `droppable`), não obtido (equipamento não repete), `required_level ≤ nível + level_margin`. Sem elegível: `fallback_item_id` (Fragmentos Iônicos). Itens vão direto ao inventário (sem coleta no mundo).
- `enemy_common`: 1 sorteio, 15%, folga 2, 1–2 fragmentos.
- `boss_common`: 2 sorteios garantidos, pesos rara 40 / lendária 50 / exótica 10, folga 4, 5–10 fragmentos.
- Determinismo: `LootService.set_seed(n)` → mesma sequência (testado, inclusive por mutação); no jogo a semente é aleatória.

## Recompensa de missão
`EventBus.mission_completed(mission_id, {"xp": int, "items": Array[StringName]})` → `PlayerData.apply_mission_rewards`: itens válidos entram (repetido vira fragmentos pela raridade), ids inexistentes/malformados são ignorados com aviso, xp aplicada, `rewards_applied` emitido e o slot ativo é gravado. Sugestão para o mundo: `assault_zenith_core` dá `eclipse_glaive` (não cai de inimigos).

## Save (`save_system/sections/`)
| Seção | Versão | Formato |
|---|---|---|
| `progression` | 1 | `{"total_xp": int}` |
| `inventory` | 1 | `{"items": [{"id": str, "amount": int}]}` |
| `loadout` | 1 | `{"slots": {"espaço": "id"}}` |

- Save antigo sem as seções → `reset_to_defaults()` (kit inicial, nível 1); o perfil carrega normalmente.
- Corrupção isolada: seção com `data` de tipo errado → padrão da seção; valores ruins dentro dela são descartados um a um (`SaveValues`); as demais seções não são afetadas.
- Depois de `slot_loaded`, `PlayerData.reconcile()`: item inexistente ou no espaço errado sai; equipado fora do inventário volta para ele; nível insuficiente desequipa; sem arma cinética, equipa a inicial.
- Migração: `migrate(data, version)` estático em cada seção (v1 é a primeira; versão futura acrescenta passos; versão mais nova é lida no que for compatível).
