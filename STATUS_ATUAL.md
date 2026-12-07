# STATUS ATUAL — Projeto NOVA · 0.3.48 (em validação) — 07/12/2026

**Branch de trabalho:** `atelier/nova-0.3.48-gravidade` (commit `dd9c048`). A branch padrão do repositório (`ccr-8c2eba1e-5sc3c5`) ainda está na 0.3.36; não use o README dela como referência de estado.

**O que entrou desde a 0.3.46:** Poço Gravitacional (slot 2, HUD/toque, dano periódico, cobertura, trava de movimento e VFX), escala de combatentes com o jogador, menu Atividades em tela cheia com cenários reais e fundo Entre Mundos, carregamento de texturas da Estação Limiar em segundo plano e preparação de Terra/Marte durante o voo orbital. Detalhes em `CHANGELOG.md`, `HANDOFF.md` e `TEST_REPORT.md`.

**Em rascunho, fora desta branch:** PR #1 ajusta o enquadramento dos punhos e a recarga das 18 armas de fogo. Testes dedicados locais: 28 aprovados, 1.490 verificações. Ainda não foi integrado.

**Validação — não declarar verde:**
- A suíte completa segue sem validação conclusiva. Na rodada ampla da 0.3.46 ela atingiu o limite de 600 s e apontou orçamento do lobby e do protagonista, iluminação e divergências antigas de validação. O lobby segue em 142 malhas e 218.594 triângulos, acima das metas de 110 e 175.000 (limites não alterados).
- Os workflows de CI ainda não incluem esta branch nem a branch do PR #1 nos gatilhos, e vários commits recentes foram `[skip ci]`; o PR #1 não tem check runs. Sem CI conclusivo, o estado é **em validação**, não validado.
- Teste físico pendente no RedMagic 11 Pro+: FPS sustentado, aquecimento, toque, visual, Machenike G5 Pro e mouse/DeskPad com monitor externo. Simulação em computador não substitui o aparelho.

**Próxima tarefa exata:** rodar a suíte completa em blocos na base 0.3.48 e no PR #1 para isolar as falhas restantes, incluir as branches atuais nos gatilhos de CI e executar o roteiro físico do RedMagic registrado em `TEST_REPORT.md`.

---

> As seções abaixo são históricas (entrega 0.3.5 e início da Fase 3) e não descrevem o estado atual.

# Entrega validada em CI — NOVA 0.3.5 — 29/11/2026

Responsável: ChatGPT. Commit de código/build: a57462a4dbe0a2305ea4a21bf6217f3413a36b0d. Branch: ccr-8c2eba1e-5sc3c5.

Implementado: curadoria dos materiais PBR já existentes (estruturas, naves e armas), concreto CC0 Poly Haven em hub_stone/hub_wet_stone; mira holográfica por arma (anel violeta Nêmesis / chevron ciano Zéfiro); opção persistente Controles > Atirar e mirar junto (padrão desligado); mira oculta em recarga/troca/morte, ao esvaziar permanece oculta até novo disparo. Ícone corrigido para PNG verdadeiro 512 px com blob/hash conferido. Build Android agora falha caso a importação registre erro de recurso.

Testes reais em CI: 391 passaram, 0 falhas, 4.478 verificações. APK/exportação/assinatura aprovados; log sem erro de imagem ou script. Validação Godot completa 46297103436: success. Build Android 46297103437: concluído, Release publicada.

APK (94.498.116 bytes): https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-a57462a4dbe0/projeto-nova-debug.apk
Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-a57462a4dbe0

Falhas intermediárias corrigidas: exports dos perfis estavam antes de script nos .tres; teste da última bala precisava aguardar a cadência e usar ticks físicos; ícone tinha extensão PNG com conteúdo WebP e depois transferência truncada, substituído por PNG 512 com SHA de blob validado. Texturas de concreto também tiveram hashes de blob conferidos.

O usuário informou que a versão anterior funciona. Esta 0.3.5 ainda precisa de avaliação visual e teste no RedMagic: mira manual e tiro+mira, trocar armas, esvaziar/recarregar/voltar a atirar, materiais no lobby/Assalto. Nenhum novo modelo 3D foi integrado; nenhum gasto. Créditos em ASSET_CREDITS.md e guia em NOVA_MATERIALS.md. Próxima tarefa: feedback do teste físico desta Release; continuar desta base completa.

---

> 29/11/2026: conteúdo desta branch integrado em ccr-8c2eba1e-5sc3c5 com correções de toque e ícone; consultar HANDOFF.md para esta entrega.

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
| Protagonista v3.1 (ref. 4: rosto humano, MakeHuman CC0) + braços 1ª pessoa com mão humana | Testado (computador) — integrado `dd4754f`..`17c54ef`, 15 173 tri; ainda distante da ilustração (cabelo, armadura em blocos, capa estreita); aparelho pendente | `assets/models/characters/nova_protagonist.glb`, `tools/blender/build_protagonist.py` |
| Entrada direta no lobby + lobby 3D "Bastião Órion" (menu intermediário excluído) | Testado (computador) — integrado `068bbe7`..`9a8dfc5`. L2 (acabamento visual) integrado `b2a3cfc`..`64d0043`: céu/planeta, fachadas, Farol, folhagem, figurantes, naves, ambiência, `idle_lobby`; ainda abaixo dos conceitos (B19, B20) | `world/hub/`, `ui/lobby/`, `core/game/` |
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
Suíte completa em `a859c73` (02.4 + A4 + A2 + A5), runner que reprova erro do motor: **352 testes, 0 falhas, 3808 verificações**. Pré-lançamentos: `docs/releases/` (`nova-v0.3.0-bloco2`, `nova-v0.3.1-entrada-assalto`, `nova-v0.3.2-lobby` — suíte 359/0/3907). CI: validação #44 verde; **APK #26 verde** (`0d3225d`): https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/45923515619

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
- **Pré-lançamento `nova-v0.3.2-lobby` PUBLICADO** (Pre-release, commit `3c67758`, APK 84 MB + SHA256SUMS): https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-v0.3.2-lobby — validação Godot #67 verde; suíte 383/0/4415 sem erros do motor. Não testado no aparelho.
- **Pré-lançamento `nova-v0.3.3-lobby-visual` PUBLICADO** (Pre-release, commit `ebb322a`, APK 85 MB + SHA256SUMS; L2 + protagonista v3.1): https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-v0.3.3-lobby-visual — validação #72 verde; suíte 383/0/4439 sem erros do motor. Não testado no aparelho.
- **Em andamento (2 agentes):** C1 painéis completos do lobby (gameplay-combate, `.claude/worktrees/agent-a73422afa1cf1f3b4`) · A6 modelos próprios de NPCs (Iara Vex, Brann-7, Oren Sael), figurantes e naves (arte-3d-assets, worktree próprio).
- Depois: integrar A3c e C1 → suíte → pré-lançamento `nova-v0.3.3-*`; pedidos à arte: modelos de NPC/figurantes e naves (B20); bloco 4 (G1/G2).


## Resultado da entrega — 29/11/2026

Responsável: ChatGPT. Commit de código: ce1d428b74c7bdd5b455201b88e2803f438b2932. Integração com dois pais: 8f1730e8fe52d3bf22c5e798e7daa5fe0bd34735, preservando c16b945 e a linha anterior.

Build Android 46293344445 concluído com sucesso. Suíte no job do APK: 386 testes aprovados, 0 falhas, 4.451 verificações. Importação, exportação e verificação do APK aprovadas. Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-ce1d428b74c7 . APK: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-ce1d428b74c7/projeto-nova-debug.apk (89.606.634 bytes).

Conteúdo restaurado: base completa c16b945 (1.322 entradas da árvore, nenhuma ausente), lobby/entrada/protagonista v3.1, Nêmesis e Zéfiro, progressão e Assalto. Correções de toque: tiro contínuo opcional; arrasto no botão Fogo gira mira; corrida travada mantém movimento após soltar e cancela com novo toque no analógico ou limpeza de entrada. Imagem enviada pelo usuário aplicada ao ícone do projeto e presets Android. Validado em computador/CI; teste físico no RedMagic pendente.

Próxima tarefa: instalar esta Release no aparelho, verificar entrada/lobby/protagonista/troca das armas, ícone e gestos de toque. Não usar o APK regressivo 4098d7ac como base. Conteúdo não publicado dos worktrees do Claude permanece fora desta recuperação.
