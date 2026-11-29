# Armas e arsenal

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado (Testado)
| id | Nome | Categoria | Notas |
|---|---|---|---|
| `nemesis_vortex` | Vórtice Nêmesis | fuzil de pulso exótico (inicial) | 20 dano, 330 rpm, 24/144, recarga 1,8 s; modelo 8,2 mil tri; sons próprios |
| `zephyr_pulse` | Pulso Zéfiro | fuzil de pulso | 12 dano, 450 rpm, 30/180 |

Arquitetura: `WeaponDefinition` (.tres) + `WeaponSoundSet` (pasta por arma) + modelo com `Muzzle`/`GripRight`/`GripLeft`/`Core`/`Magazine`; `WeaponController` (sinais `fired`, `reload_*`, `weapon_equipped`); modelo da câmera (1ª) e da mão (3ª).

## Planejado
`eclipse_glaive` (Glaive Eclipse, lendária: corpo a corpo + disparo de energia), troca de arma (`weapon_swap`), mais categorias (precisão, curta distância, pesada) como dados.
