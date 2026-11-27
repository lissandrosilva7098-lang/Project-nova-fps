# Inventário, itens, raridades e loadout (Fase 3 · A4)

Dono: inimigos-ia-progressao. Testes: `tests/cases/test_fase3_progression.gd`.

## Dados (`GameDefinition`, indexados pelo `DataRegistry`)
| Classe | Categoria | Script | `.tres` |
|---|---|---|---|
| `ItemDefinition` | `item` | `inventory/data/item_definition.gd` | `resources/definitions/items/{weapons,armor,materials}/` |
| `RarityDefinition` | `rarity` | `inventory/data/rarity_definition.gd` | `resources/definitions/items/rarities/` |
| `LootTable` | `loot_table` | `progression/data/loot_table.gd` | `resources/definitions/items/loot_tables/` |

`rarity` e `loot_table` são categorias novas (além das do §4 do plano); ficam dentro de `items/` porque só descrevem itens.

**Item:** `rarity`, `slot` (vazio = material), `weapon_id` (arma; item e arma podem ter o mesmo id), `stats` (`Dictionary[StringName, int]`), `required_level`, `max_stack` (equipamento = 1), `droppable`, `visual_part` + `material_variant` (personalização futura do protagonista; o visual escolhe a peça pelo id). Marca `pending_weapon` = a `WeaponDefinition` ainda não existe (glaive até a onda B; remova a marca quando existir).

**Raridades:** `common` (cinza, peso 60, armadura 4–8 pts), `uncommon` (verde, 25, 8–14), `rare` (azul, 11, 12–20), `legendary` (violeta, 3,5, 18–28), `exotic` (dourado, 0,5, 24–34). `duplicate_salvage`: Fragmentos Iônicos por cópia repetida (1/2/4/8/15).

**Conteúdo inicial (24 itens):** armas `nemesis_vortex` (exótica, cinética, inicial), `zephyr_pulse` (comum, energia, inicial), `eclipse_glaive` (lendária, glaive, recompensa, não cai de inimigos); séries de armadura (capacete, manoplas/braços, couraça/peito, grevas/pernas, capa/item de classe): **Vigia** (comum, nível 1, kit inicial), **Lobo Estelar** (rara, nível 3), **Eclipse** (lendária, nível 10); material `ion_shard` (Fragmento Iônico, pilha 999).

## Espaços (`equipment/loadout_slots.gd`)
Armas: `kinetic` (troca 1), `energy` (2), `glaive` (3). Armadura: `helmet`, `arms`, `chest`, `legs`, `class_item`.

## Atributos (`equipment/equipment_stats.gd`)
`get_stat_modifier(stat)` devolve um multiplicador (1,0 = neutro) que a gameplay aplica ao valor base. Teto: 50 pontos por atributo no loadout; 20 por peça.

| Atributo | id | Multiplica | Por ponto | No teto |
|---|---|---|---|---|
| Resistência | `resilience` | dano recebido | −0,3% | −15% |
| Mobilidade | `mobility` | velocidade de movimento | +0,2% | +10% |
| Recuperação | `recovery` | ritmo de regeneração de vida | +1% | +50% |
| Foco | `focus` | recarga das habilidades | −0,4% | −20% |
| Força | `strength` | dano corpo a corpo | +0,4% | +20% |

Kit inicial (Vigia): Res 9, Mob 7, Rec 7, Foc 3, For 4 (ex.: +1,4% velocidade, −2,7% dano recebido).

## Serviços
- `Inventory` (`inventory/inventory.gd`): quantidade por id; uma entrada por id; `capacity` = 80 entradas; materiais empilham até `max_stack`; equipamento não duplica. Ids desconhecidos no save são preservados e regravados.
- `Loadout` (`equipment/loadout.gd`): `equip`/`equip_in_slot` → `Result` (`OK`, `UNKNOWN_SLOT`, `UNKNOWN_ITEM`, `WRONG_SLOT`, `NOT_OWNED`, `LEVEL_TOO_LOW`); `get_weapon_ids()` = [cinética, energia, glaive]; `get_stat_totals()`/`get_stat_modifier()`.
- `ItemCatalog` (`inventory/item_catalog.gd`): visão ordenada do registro; `validate_all()` cruza raridade, faixa de atributos, arma existente e itens das tabelas.

## Ponte para a gameplay (não implementada no jogador)
O autoload `PlayerData` (ver `progressao.md`) expõe:
- `PlayerData.get_weapon_loadout()` → `Array[StringName]` de ids de `WeaponDefinition` na ordem da troca; o `WeaponController` faz `equip_by_id(ids[i])` para a arma `i` (pule `&""`; `equip_by_id` devolve `false` se a arma ainda não existir, caso do glaive pendente). `PlayerData.get_equipped_weapon_id(LoadoutSlots.KINETIC)` para uma só.
- Reequipar ao ouvir `EventBus.loadout_changed(slot, item_id)` (só espaços de arma importam: `LoadoutSlots.is_weapon_slot(slot)`) e `PlayerData.data_restored` (jogo novo/save carregado). No `player_spawned`, leia o loadout em vez de `starting_weapon_id`.
- Atributos: `move_speed * PlayerData.get_stat_modifier(&"mobility")`; dano recebido `* get_stat_modifier(&"resilience")`; regeneração `* get_stat_modifier(&"recovery")` (o jogador ainda não regenera); recarga de habilidade `* get_stat_modifier(&"focus")`; dano corpo a corpo `* get_stat_modifier(&"strength")`.
- Telas (onda C): `PlayerData.inventory.get_item_ids_for_slot(slot)`, `PlayerData.equip_item(id)` + `Loadout.result_to_text(result)`, `catalog.get_rarity_color(rarity)`, `EquipmentStats.describe_effect(stat, pontos)`.
