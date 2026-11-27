# STATUS ATUAL — Projeto NOVA

> Leia este arquivo logo depois do `CLAUDE.md` ao iniciar uma sessão. Curto por regra: detalhes em `docs/FASE3_PLANO.md`, `BUGS_E_PENDENCIAS.md`, `docs/ESPECIFICACOES/` e `docs/HISTORICO_SESSOES/`.
> Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado. "Testado" nunca significa testado no Android físico.

**Fase atual:** 3 (início: 2026-11-26). **Branch:** `ccr-0ef3c016-6p3xap` (contém todo o `claude/nova-fase-02-4-540dd9` por fast-forward). **Última fase fechada:** 02.4 (controles, protagonista, arma, áudio, luz).

## Estado por sistema
| Sistema | Estado | Onde |
|---|---|---|
| Movimentação, câmera FPS/TPS | Testado | `player/`, `camera/` |
| Entrada toque/teclado-mouse/controle | Testado em simulação; físico pendente (F1, F2) | `core/input/` |
| Protagonista v1 (lobo, capa com molas, 10 animações) | Testado | `assets/models/characters/nova_protagonist.glb` |
| Protagonista v2 (ref. 2/3) + braços 1ª pessoa | Testado (computador), integrado `6e91c59` — dono achou "robotizado" | `assets/models/characters/` |
| Protagonista v3 (ref. 4, rosto à mostra) | Em desenvolvimento (A3b, arte-3d-assets) | `docs/referencias/imagens/ref4_protagonista_rosto.jpg` |
| Entrada direta no lobby + lobby 3D "Bastião Órion" (substitui o menu Continuar/Novo/Config.) | Em desenvolvimento (L1, mundo-mapas-missoes) | `world/hub/`, `core/game/` |
| Armas Vórtice Nêmesis / Pulso Zéfiro | Testado | `weapons/`, `resources/definitions/weapons/` |
| Sons por arma | Testado | `assets/audio/sfx/weapons/` |
| Inimigo Rastreador | Testado | `enemies/` |
| Arena Zênite + iluminação por zonas | Testado | `world/arena/`, `tools/generate_arena.py` |
| Tela de entrada animada + menu (botão do Assalto) | Testado (computador) — integrado `5496d7a`; publicado em `nova-v0.3.1-entrada-assalto` | `ui/title/`, `ui/main_menu/` |
| HUD mobile, troca de arma, interação | Testado (computador) — integrado em `0d3225d` | `ui/hud/`, `player/components/player_interaction.gd` |
| Itens, inventário, loadout, progressão, loot, save | Testado (computador) — integrado; autoload `PlayerData` | `inventory/`, `equipment/`, `progression/` |
| Missões + "Assalto: Núcleo de Zênite" | Testado (computador) — integrado `a859c73`; falta entrada no menu (A1) | `missions/`, `world/missions/` |
| Habilidades, glaive, biblioteca VFX GPU | Planejado (onda B) | `docs/FASE3_PLANO.md` §3 |
| Novos inimigos, chefe, navegação | Planejado (onda B) | |
| Hub "Bastião Órion" + NPCs + telas | Planejado (ondas B/C) | |
| Pacote de texturas HD opcional | Planejado (onda C) | |
| Tripo (700 moedas) | Bloqueado pela rede — dono autorizou e enviou a chave (guardada só fora do repositório, `/tmp/claude-0/tripo/secret/key`, 600); `openapi.tripo3d.ai` bloqueado pelo proxy (`fetch failed`); a liberação do host foi recusada no aviso de permissão. Nada gasto | `docs/FASE3_PLANO.md` §6 |

## Testes (último resultado real)
Suíte completa em `a859c73` (02.4 + A4 + A2 + A5), runner que reprova erro do motor: **352 testes, 0 falhas, 3808 verificações**. Pré-lançamentos: `docs/releases/` (`nova-v0.3.0-bloco2`, `nova-v0.3.1-entrada-assalto` — suíte 359/0/3907). CI: validação #44 verde; **APK #26 verde** (`0d3225d`): https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/45923515619

## Agentes
6 definidos e acionáveis (`.claude/agents/`): coordenador (sessão principal), arte-3d-assets, gameplay-combate, mundo-mapas-missoes, inimigos-ia-progressao, qualidade-otimizacao. +4 especializados carregados nesta sessão (2026-11-27): pesquisa-visual, animacao, vfx-efeitos, otimizacao-android (10 no total). Mapa de papéis: `docs/EQUIPE/RESPONSABILIDADES.md`.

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

## Próxima tarefa exata (checkpoint 2026-11-27 16:45 UTC)
Os agentes L1 e A3b foram interrompidos pelo limite de uso (~12h UTC) e **retomados às 16:42 UTC** (SendMessage), cada um no seu worktree:
1. **L1** (mundo-mapas-missoes, `.claude/worktrees/agent-a5f95ac74d6eea891`, branch `worktree-agent-a5f95ac74d6eea891`): commit `124455a` (ENTRAR → lobby 3D Bastião Órion, menu intermediário removido) + ajustes não commitados (peças do hub, HUD do lobby, NPCs, testes `test_fase3_lobby.gd`, capturas `lobby_*.jpg`). Falta: fechar ajustes, suíte completa, commits.
2. **A3b** (arte-3d-assets, `.claude/worktrees/agent-ab89aff590bdd00ee`): protagonista v3 com rosto humano (`tools/blender/nova_human.py`, `nova_face.py`, materiais de pele/cabelo/capuz, GLB novo) ainda NÃO commitado. Falta: checkpoint WIP, iterar com capturas, corrigir o teste que esperava as texturas HD (agora fora do git) preservando a intenção, suíte completa.
Depois: integrar por cherry-pick (L1 primeiro, depois A3b), reimportar, suíte completa numa cópia limpa, pré-lançamento `nova-v0.3.2-lobby` (workflow_dispatch). Em seguida: painéis completos do hub (C1, gameplay-combate) e bloco 4 (G1/G2) — `docs/FASE3_PLANO.md` §5. Máx. 2 agentes.
Se a sessão cair: NÃO apague os worktrees; retome cada agente com SendMessage ou integre os commits existentes.
