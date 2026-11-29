# Especificação — ambientes e mapas (dono: mundo-mapas-missoes)

## Gerador
`tools/generate_arena.py` escreve, numa execução: `world/arena/nova_arena.tscn` (Arena Zênite livre, inalterada), `world/missions/assault_zenith_core.tscn` (mesma arena + camada `Mission`) e as duas `SceneDefinition`. Não edite os `.tscn` gerados à mão; edite o gerador e rode `python3 tools/generate_arena.py`.

## Regras que valem para toda cena
- Piso com topo em y = 0; jogador surge em +Z olhando para -Z; colisões em caixa, uma por `StaticBody3D`, camada world.
- Malhas estáticas em `Props`/`Decor` (o `StaticMeshBatcher` une por material). O que muda de estado (brilhos, terminais, feixes) fica fora delas.
- Luzes: no máximo 1 omni + 1 spot por superfície (zonas por camada visual 11..18), sem sombra nas luzes decorativas; o assalto não acrescenta luz — a sinalização é por emissão/aditivo.
- Peças e materiais só do kit (`assets/models/arena`, `assets/materials`); modelos novos são pedidos à arte.

## Arena Zênite / Assalto
64 x 64 m, paredes de 8 m, plataforma central (12 x 12 x 1,2) com rampa sul, plataforma oeste (mirante, 1,5 m) com rampa, degraus e saliência leste, coberturas, pilares, portal norte (z = -27) com nicho atrás. No assalto: Núcleo de Zênite em (0, 0, -18) (base `block_3x0.5x3`, coluna `arch_pillar` 0,75, 4 condutores `arch_pylon` 0,5), zona de defesa 15 x 15 m, terminais em (14, -27) e (27, -8), extração atrás do portal, 16 marcadores de onda em 5 grupos (`patrol`, `terminals`, `defense_flank`, `gate`, `boss`), 3 pontos de reaparecimento. Orçamento conferido no teste: 8 luzes (as da arena), ≤ 60 objetos de malha com todas as sinalizações acesas depois do batcher.
