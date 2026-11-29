# NOVA FPS — Estado atual

> Auditoria realizada em 29/11/2026. Fonte: branch `ccr-8c2eba1e-5sc3c5`, commit `e9865d4d9edb73f8023aecf3a374471ac5564dbd`. Este documento distingue evidência registrada no repositório de itens ainda não testados fisicamente.

## Resumo executivo

O repositório contém um projeto Godot 4.7 jogável em nível de fundação/protótipo avançado de gameplay: fluxo de boot/menu/arena, câmera FPS/TPS, movimentação, controles de toque, teclado/mouse e suporte inicial a controle, arma provisória, inimigo provisório, HUD, pausa, configurações, áudio, save, CI e exportação de APK debug.

A Fase 02.3 está registrada como implementada e validada em computador/CI, mas ainda depende de teste físico no RedMagic 11 Pro Plus para cursor/captura, controle Machenike G5 Pro, DeskPad, FPS, calor, aparência e áudio. Não há evidência de campanha, modo Assalto, loot, inventário funcional, habilidades, chefes, mundos exploráveis ou protagonista oficial 3D integrado.

## Estado real por área

| Área | Estado | Evidência |
|---|---|---|
| Fundação e arquitetura | Implementada e preservada | histórico desde `0711c33`, arquitetura em `docs/ARQUITETURA.md` |
| Fase 02 de gameplay | Implementada | `docs/FASE02.md`, scripts/cenas e testes |
| Fase 02.1 | Implementada em código/CI; novo teste físico pendente | `docs/FASE02_1.md` |
| Fase 02.2 | Implementada em código/CI; novo teste físico pendente | `docs/FASE02_2.md` |
| Fase 02.3 | Implementada em código/CI; teste físico pendente | `docs/FASE02_3.md` |
| Validação estática | Registrada como 0 erros/0 avisos | `tools/validate_project.py` e relatórios do repositório |
| Testes Godot headless | Última execução registrada como aprovada | documentação registra 230 testes/1.650 verificações |
| CI Godot | Último run da branch atual: sucesso | run `44867274408`, commit `e9865d4` |
| APK Android debug | Run de exportação aprovado no commit `4b3767c` | run `44865789687`; não equivale a teste no aparelho |
| Visual final | Ainda não consolidado | não existe `NOVA_VISUAL_BIBLE.md`; qualidade atual é intermediária |
| Modos Assalto/Campanha | Não implementados como modos completos | pastas/contratos existem, conteúdo ainda é futuro |
| Protagonista oficial | Não integrado como asset final | existe personagem/robô provisório e pipeline 3D |
| HD opcional | Não implementado | apenas requisito de planejamento |
| Tripo/Meshy | Não consumido nesta auditoria | nenhuma autorização de gasto foi dada |

## Estrutura observada

O projeto possui 94 árvores e 452 arquivos versionados na árvore auditada, incluindo:

- `core/`: boot, estado, serviços, entrada, configurações e cenas.
- `player/`, `camera/`, `combat/`, `weapons/`, `enemies/`: gameplay atual.
- `world/`: Arena Zênite, sandbox e adaptação de qualidade.
- `ui/`: menu, pausa, HUD, toque, depuração e configurações.
- `resources/definitions/`: definições orientadas a dados.
- `tests/`: executor e casos de comportamento.
- `.github/workflows/`: `godot-validate.yml` e `android-debug.yml`.
- `.claude/agents/` e `docs/EQUIPE/`: organização de trabalho do Claude.
- `assets/thirdparty/tps_demo/`: licença registrada para o material presente.

## Limitações confirmadas

1. Cursor e captura reais no Android não são comprovados apenas pelo CI.
2. O Machenike G5 Pro continua sem compatibilidade declarada; o diagnóstico F9 deve ser executado no aparelho.
3. O DeskPad pode não listar o jogo por causa do `activity-alias` do launcher Godot 4.7; correção via Gradle exige decisão do usuário.
4. FPS, calor, memória, aparência na GPU Adreno e áudio precisam de teste físico.
5. Não há LOD consolidado para os assets.
6. O ambiente remoto é efêmero; ferramentas em `/tmp` podem precisar ser reinstaladas.
7. A documentação antiga ainda contém trechos históricos dizendo que o Godot não havia sido executado; esses trechos devem ser interpretados como registro da Fase 01, não como estado atual.

## Última tarefa identificada

A última tarefa do Claude foi configurar a equipe de agentes e a documentação central, sem alterar funcionalidades do jogo. Commit: `e9865d4`.

## Próxima tarefa recomendada

Executar o teste físico da Fase 02.3 no RedMagic 11 Pro Plus usando o APK gerado pelo CI e registrar os resultados. Depois, corrigir somente os problemas confirmados. Em paralelo, consolidar a documentação raiz e aprovar o escopo visual da Fase 03 antes de iniciar sistemas grandes.

## Evidência e nível de confiança

Esta auditoria consultou a árvore, commits, branches, documentos, workflows e histórico de Actions do GitHub. Não executou novamente o Godot, não instalou o APK e não realizou teste físico. Portanto, os números de testes e os resultados de CI acima são evidências registradas no GitHub, não uma nova execução feita nesta auditoria.
