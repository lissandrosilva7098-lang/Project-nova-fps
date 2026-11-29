# Inimigos e IA

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado
- `crawler` (Rastreador): Testado — IDLE/PATROL/CHASE/ATTACK/DEAD, visão por raios (peito e cabeça), golpe no peito, frenagem a ~1,6 m, `hit_received`, animações por estado, spawner com reaparecimento.

## Planejado (onda B)
`EnemyDefinition.archetype` + parâmetros; `stalker_blade` (rápido, corpo a corpo, flanqueia), `sentinel_gunner` (distância, projétil visível, procura cobertura simples); `NavigationAgent3D` com navmesh da arena; `enemy_defeated` com posição para loot/missões; tabela de loot por inimigo (IA).
