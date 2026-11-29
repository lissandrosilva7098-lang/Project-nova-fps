# Correção de continuidade — 29/11/2026

A auditoria anterior examinou a branch antiga e produziu um APK regressivo. O conteúdo completo existia no commit c16b9459ed4e68ff3946e65332b8a21c0f4d02fd (ccr-0ef3c016-6p3xap), incluindo lobby Bastião Órion, entrada animada, protagonista v3.1, Vórtice Nêmesis/Pulso Zéfiro, inventário/progressão e Assalto. A integração restaura a árvore completa desse commit e preserva o histórico das duas linhas com commit de integração de dois pais.

Correções: opção persistida de disparo contínuo; arrasto no próprio botão de tiro gira a câmera com sensibilidade de toque; arrastar além do topo do analógico trava movimento para frente e corrida após soltar, novo toque no analógico cancela; pausa, perda de foco e saída limpam a trava. Ícone do usuário em assets/ui/app/nova_app_icon.png, usado no projeto e nos presets Android (Godot ajusta os tamanhos na exportação).

Arquivos de continuidade antigos abaixo foram superados por esta correção. STATUS_ATUAL.md preserva os checkpoints do Claude; trabalho que existia apenas nos worktrees dele não pode ser recuperado do GitHub.

Próxima tarefa: CI completo e APK em Releases; depois testar no RedMagic. Nenhuma aprovação física presumida. Não retomar pelo APK regressivo nova-android-4098d7acc8c4.


---

## Registro anterior (histórico, não usar como estado atual)

# NOVA FPS — Handoff compartilhado

> Atualizado em 29/11/2026 após auditoria do repositório oficial.

## APK DISPONÍVEL — 29/11/2026

O workflow Android foi ajustado para publicar o APK debug verificado em GitHub Releases, sem usar o armazenamento de artefatos do Actions. Build do commit `4098d7acc8c4` concluído com sucesso: release `nova-android-4098d7acc8c4`, APK de 66.071.518 bytes em `https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-4098d7acc8c4/projeto-nova-debug.apk`. O workflow de validação deixou de publicar artefatos; os testes continuam intactos. Ainda falta teste físico no RedMagic.

## ENTREGA EM VALIDAÇÃO — 29/11/2026

ChatGPT adicionou em Controles a opção persistida de disparo contínuo ao segurar para armas semiautomáticas, mantendo cadência, projéteis, dano e munição; também adicionou trava de corrida ao arrastar o analógico acima do círculo. Arquivos: `core/settings/setting_keys.gd`, `core/settings/settings_schema.gd`, `weapons/weapon_controller.gd`, `ui/hud/touch/virtual_stick.gd`, `tests/cases/test_weapon.gd`, `tests/cases/test_touch_controls.gd`. CI do commit `1e89895`: validador, importação, carregamento e testes de comportamento aprovados (231 testes, 1.656 verificações, 0 falhas); workflow geral vermelho porque o armazenamento de artefatos do GitHub atingiu a cota. Teste físico Android ainda pendente. Próximo responsável: validar toque real no aparelho e resolver a cota de artefatos antes do próximo APK.

## ÚLTIMA TAREFA CONCLUÍDA

O último desenvolvedor, Claude, configurou a equipe de agentes especializados, as responsabilidades por área e o protocolo de continuidade. Nenhuma funcionalidade do jogo foi alterada nessa última entrega.

Commit: `e9865d4d9edb73f8023aecf3a374471ac5564dbd`  
Branch: `ccr-8c2eba1e-5sc3c5`

## ESTADO ATUAL

- Projeto Godot 4.7 / GDScript para Android, offline, com renderizador Mobile.
- Fase 02.3 implementada em código e aprovada nos workflows registrados.
- Gameplay atual: boot, menu, arena, movimentação, FPS/TPS, toque, teclado/mouse, arma Pulso Zéfiro, inimigo Rastreador, HUD, pausa, configurações, áudio e save.
- CI Godot mais recente da branch atual: sucesso no run `44867274408`.
- APK debug mais recente aprovado: commit `4b3767c`, run `44865789687`.
- Documentação central existente em `docs/EQUIPE/`; os arquivos raiz de continuidade foram criados nesta entrega.
- Não há comprovação física atual para RedMagic, Machenike G5 Pro, DeskPad, FPS, calor, memória, áudio ou visual final.

## PRÓXIMA TAREFA

1. Obter/instalar o APK debug aprovado no RedMagic 11 Pro Plus.
2. Testar, nesta ordem: abertura, arena, cursor/captura, mira, controle Machenike pelo diagnóstico F9, DeskPad, FPS com F10, calor/memória, áudio e aparência.
3. Registrar evidências e resultados em `TEST_REPORT.md`.
4. Corrigir apenas falhas confirmadas.
5. Só depois decidir o primeiro escopo executável da Fase 03 visual.

## RESPONSÁVEL ANTERIOR

Claude — último commit funcional/documental: `e9865d4`.

## ARQUIVOS ALTERADOS

Nesta auditoria:

- `CURRENT_STATUS.md`
- `HANDOFF.md`
- `ROADMAP.md`
- `TASKS.md`

Na entrega anterior do Claude: documentação em `CLAUDE.md`, `.claude/agents/` e `docs/EQUIPE/`.

## COMMIT DE REFERÊNCIA

- Cabeça da branch: `e9865d4`
- Fundação: `0711c33`
- Fase 02: `42e4a46`
- Fase 02.3: cadeia de commits iniciada em `d6ae81e`, `477111c` e `4b3767c`
- Organização da equipe: `e9865d4`

## PROBLEMAS PENDENTES

- Teste físico de cursor/captura no Android.
- Machenike G5 Pro sem compatibilidade declarada.
- DeskPad sem listagem confirmada/corrigida.
- FPS, calor, memória, áudio e visual no RedMagic.
- Sincronização corrida/câmera/animação ainda sem auditoria específica.
- Ausência de protagonista oficial final.
- Ausência de campanha, Assalto, loot, habilidades, chefes e progressão completa.
- Ausência de `NOVA_VISUAL_BIBLE.md`.
- Não gastar créditos Tripo/Meshy nem comprar assets sem autorização do usuário.

## REGRA DE CONTINUIDADE

Antes de qualquer alteração, consultar este arquivo, `CURRENT_STATUS.md`, `ROADMAP.md`, `TASKS.md`, `docs/EQUIPE/ESTADO_DO_PROJETO.md` e os commits recentes. Ao finalizar, atualizar o handoff e registrar testes reais.
