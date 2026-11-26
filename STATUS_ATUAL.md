# STATUS ATUAL — Projeto NOVA

> Leia este arquivo logo depois do `CLAUDE.md` ao iniciar uma sessão. Curto por regra: detalhes em `docs/FASE3_PLANO.md`, `BUGS_E_PENDENCIAS.md`, `docs/ESPECIFICACOES/` e `docs/HISTORICO_SESSOES/`.
> Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado. "Testado" nunca significa testado no Android físico.

**Fase atual:** 3 (início: 2026-11-26). **Branch:** `claude/nova-fase-02-4-540dd9`. **Última fase fechada:** 02.4 (controles, protagonista, arma, áudio, luz).

## Estado por sistema
| Sistema | Estado | Onde |
|---|---|---|
| Movimentação, câmera FPS/TPS | Testado | `player/`, `camera/` |
| Entrada toque/teclado-mouse/controle | Testado em simulação; físico pendente (F1, F2) | `core/input/` |
| Protagonista v1 (lobo, capa com molas, 10 animações) | Testado | `assets/models/characters/nova_protagonist.glb` |
| Protagonista v2 (fiel à ref. 2/3) + braços 1ª pessoa | Em desenvolvimento (A3) | — |
| Armas Vórtice Nêmesis / Pulso Zéfiro | Testado | `weapons/`, `resources/definitions/weapons/` |
| Sons por arma | Testado | `assets/audio/sfx/weapons/` |
| Inimigo Rastreador | Testado | `enemies/` |
| Arena Zênite + iluminação por zonas | Testado | `world/arena/`, `tools/generate_arena.py` |
| Tela de entrada animada + menu | Em desenvolvimento (A1) | — |
| HUD mobile, troca de arma, interação | Em desenvolvimento (A2) | — |
| Itens, inventário, loadout, progressão, loot, save | Em desenvolvimento (A4) | — |
| Missões + "Assalto: Núcleo de Zênite" | Em desenvolvimento (A5) | — |
| Habilidades, glaive, biblioteca VFX GPU | Planejado (onda B) | `docs/FASE3_PLANO.md` §3 |
| Novos inimigos, chefe, navegação | Planejado (onda B) | |
| Hub "Bastião Órion" + NPCs + telas | Planejado (ondas B/C) | |
| Pacote de texturas HD opcional | Planejado (onda C) | |
| Tripo (700 moedas) | Planejado — nada gasto; sem conector nesta sessão | `docs/FASE3_PLANO.md` §6 |

## Testes (último resultado real)
Suíte completa no branch integrado da 02.4: **299 testes, 0 falhas, 2748 verificações** (antes da correção do runner B1). CI: validação e APK verdes no branch.

## Agentes
6 definidos e acionáveis (`.claude/agents/`): coordenador (sessão principal), arte-3d-assets, gameplay-combate, mundo-mapas-missoes, inimigos-ia-progressao, qualidade-otimizacao. 4 novos (pesquisa-visual, animacao, vfx-efeitos, otimizacao-android) definidos para a PRÓXIMA sessão (só carregam no início de uma sessão). Mapa de papéis: `docs/EQUIPE/RESPONSABILIDADES.md`.

## Próxima tarefa exata
Integrar a onda A (A1–A5) e a validação final da 02.4; depois lançar a onda B (habilidades+glaive+VFX; modelos de inimigos/chefe/glaive; IA dos arquétipos e chefe; hub). Ver `docs/FASE3_PLANO.md` §5.
