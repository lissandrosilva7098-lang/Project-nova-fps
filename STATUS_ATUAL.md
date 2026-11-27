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
| HUD mobile, troca de arma, interação | Testado (computador) — integrado em `0d3225d` | `ui/hud/`, `player/components/player_interaction.gd` |
| Itens, inventário, loadout, progressão, loot, save | Testado (computador) — integrado; autoload `PlayerData` | `inventory/`, `equipment/`, `progression/` |
| Missões + "Assalto: Núcleo de Zênite" | Em desenvolvimento (A5) | — |
| Habilidades, glaive, biblioteca VFX GPU | Planejado (onda B) | `docs/FASE3_PLANO.md` §3 |
| Novos inimigos, chefe, navegação | Planejado (onda B) | |
| Hub "Bastião Órion" + NPCs + telas | Planejado (ondas B/C) | |
| Pacote de texturas HD opcional | Planejado (onda C) | |
| Tripo (700 moedas) | Bloqueado — `tripo-cli` 0.11.4 instalado e testado (`tripo doctor`), falta a chave: o dono recusou o formulário de credencial em 2026-11-27; nada gasto | `docs/FASE3_PLANO.md` §6 |

## Testes (último resultado real)
Suíte completa em `0d3225d` (02.4 fechada + A4 + A2), runner novo que reprova erro do motor: **336 testes, 0 falhas, 3468 verificações**. CI: validação #44 verde; **APK #26 verde** (`0d3225d`): https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/45923515619

## Agentes
6 definidos e acionáveis (`.claude/agents/`): coordenador (sessão principal), arte-3d-assets, gameplay-combate, mundo-mapas-missoes, inimigos-ia-progressao, qualidade-otimizacao. 4 novos (pesquisa-visual, animacao, vfx-efeitos, otimizacao-android) definidos para a PRÓXIMA sessão (só carregam no início de uma sessão). Mapa de papéis: `docs/EQUIPE/RESPONSABILIDADES.md`.

## Retomada (checkpoint 2026-11-27 01:10 UTC)
Interrupção de 2026-11-26: TODOS os agentes pararam por limite de uso da API ("monthly spend limit · 5-hour limit"), não por erro técnico. O trabalho ficou nos worktrees (`.claude/worktrees/`, locais — não estão no GitHub até a integração):
| Tarefa | Estado | Worktree |
|---|---|---|
| Fechamento 02.4 (qualidade) | Parcial: 2 commits (runner conta erro do motor; validador ignora ocultas; fumaça no CI) + capturas finais | `agent-a389938c0f25c1200` |
| A4 progressão | Quase concluída (testes 16/329 passando) | `agent-a67662abf9c595119` |
| A2 HUD mobile | Parcial (HUD, toque, interação, habilidades) | `agent-addec5ccc2c9495fc` |
| A5 missões | Parcial (definições, runner, spawner, interação, cena) | `agent-a7f3c49f283c46e6c` |
| A1 tela de entrada | Mal iniciada (script de preparo da imagem) | `agent-ab81eeb5757474584` |
| A3 protagonista v2 | Mal iniciada (acréscimos ao nova_bpy.py) | `agent-afe54a94db1de94d4` |
Estratégia nova (pedido do dono): no máximo 2 agentes ao mesmo tempo, integrar e commitar cada bloco antes do próximo, checkpoint neste arquivo a cada bloco.

## Próxima tarefa exata
Bloco 1 concluído (02.4 + A4). Bloco 2: A2 integrado; A5 em andamento. Bloco 3: A1 em andamento; A3 começa quando A5 terminar (máx. 2 agentes). Depois a onda B (habilidades+glaive+VFX; modelos de inimigos/chefe/glaive; IA dos arquétipos e chefe; hub). Ver `docs/FASE3_PLANO.md` §5.
