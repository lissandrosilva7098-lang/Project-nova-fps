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
| Protagonista v2 (ref. 2/3) | Substituído pelo v3 (dono achou "robotizado") | — |
| Protagonista v3 (ref. 4: rosto humano, MakeHuman CC0) + braços 1ª pessoa | Testado (computador) — integrado; aparelho pendente | `assets/models/characters/nova_protagonist.glb`, `tools/blender/build_protagonist.py` |
| Entrada direta no lobby + lobby 3D "Bastião Órion" (menu intermediário excluído) | Testado (computador) — integrado `068bbe7`..`9a8dfc5`. Visual ainda abaixo dos conceitos → L2 em andamento | `world/hub/`, `ui/lobby/`, `core/game/` |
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

## Próxima tarefa exata (checkpoint 2026-11-27 ~20h UTC)
- **Integrado no branch:** L1 (lobby + entrada direta) e A3b (protagonista v3). Suíte completa local: **383 testes, 0 falhas, 4415 verificações**.
- **Bloqueios do CI corrigidos nesta etapa:** (1) verificação do APK exigia `protagonist_helmet` (removido no v3) → lista atualizada + cenas do lobby exigidas no APK; (2) "1 resources still in use at exit" (StyleBox do tema preso por `PackedScene.pack()` em tempo de execução no teste do lobby) → teste usa `tests/fixtures/lobby_custom_panel.tscn`; (3) `--only` agora filtra também pelo nome do teste; (4) falha intermitente de RID ao reentrar no lobby (modelo do NPC carregado na thread principal durante o carregamento com sub-threads) → `NpcDefinition` carrega o modelo no boot e o mantém residente.
- **Pré-lançamento `nova-v0.3.2-lobby`:** notas em `docs/releases/nova-v0.3.2-lobby.md`; a 1ª tentativa (execução 46040752599) falhou na verificação do APK (corrigido). Disparar de novo (workflow_dispatch `android-debug.yml`, versao=nova-v0.3.2-lobby) quando o CI do último commit estiver verde e o lobby passar 5 repetições seguidas.
- **Agentes pausados pelo limite de uso (volta 21:40 UTC), trabalho salvo nos worktrees — retomar com SendMessage:**
  - L2 acabamento do lobby (mundo-mapas-missoes) — `.claude/worktrees/agent-a709c38df9d50c287`; parou em "atualizar o gerador: materiais, flancos, torre, passarela, árvores, horizonte".
  - A3c protagonista v3.1 (arte-3d-assets) — `.claude/worktrees/agent-abd845bdd594593c5`; parou em "montar os braços FP e capturar tudo".
- Depois: integrar L2 e A3c → suíte → próximo pré-lançamento; C1 painéis completos do hub (gameplay-combate); bloco 4 (G1/G2).
