# Bugs e pendências — Projeto NOVA

> **Atualização 07/12/2026 (0.3.48, em validação):** a suíte completa segue sem validação conclusiva. Falhas conhecidas da rodada ampla: orçamento do lobby (142 malhas e 218.594 triângulos, acima das metas de 110 e 175.000), orçamento do protagonista, iluminação e divergências antigas de validação; a rodada também atingiu o limite de 600 s. Os workflows de CI ainda não incluem a branch `atelier/nova-0.3.48-gravidade` nem a do PR #1, que não tem check runs. Os números antigos de lobby citados abaixo (101 objetos, 147 mil triângulos) estão desatualizados.

> Atualizado pelo coordenador a cada integração. Estados: **Aberto**, **Em correção**, **Mitigado**, **Corrigido (aguarda aparelho)**, **Corrigido**, **Decisão do dono**. Prioridade: P1 (bloqueia jogar) · P2 (atrapalha) · P3 (acabamento).

## 1. Dependem de teste físico no RedMagic 11 Pro Plus
| # | Item | Prioridade | Estado | O que já foi feito / como testar |
|---|---|---|---|---|
| F1 | Cursor/captura do mouse no monitor externo | P1 | Corrigido (aguarda aparelho) | Ponte Android (`core/input/android_input_bridge.gd`) lê `hasPointerCapture` real, pede foco+captura de novo, ícone nulo. Teste: F9 → linhas "hasPointerCapture", "perdas detectadas", "travadas na borda". Se o Android recusar sempre: ligar "Escuta bruta Android" (experimental) no F9 |
| F2 | Machenike G5 Pro: nenhum botão respondia | P1 | Corrigido (aguarda aparelho) | Tabela única + conversão das teclas de controle que o motor descartava. Teste: F9 (ou Select+Start 1 s), apertar cada botão USB e Bluetooth, "Copiar relatório" |
| F3 | DeskPad não lista o NOVA | P2 | Decisão do dono | Entrada do launcher é `activity-alias` (padrão do Godot 4.7). Correção exige build Gradle (manifesto editável) |
| F4 | FPS, calor, visual na Adreno, som no alto-falante | P2 | Aberto | Medir com F10 nos presets Médio/Alto; capturas aqui usam renderização por software |
| F5 | Lobby L2 no aparelho: FPS/calor (147 mil tri, 101 objetos, ~295 draw calls no computador), volume da ambiência, leitura do céu/névoa na Adreno | P2 | Aberto | `docs/ESPECIFICACOES/hub.md` (orçamento e o que cortar primeiro: figurantes, halo do feixe/clarão no preset baixo) |

## 2. Bugs e problemas técnicos conhecidos
| # | Item | Prioridade | Estado | Notas |
|---|---|---|---|---|
| B1 | Runner de testes contava `SCRIPT ERROR` dentro de teste como sucesso | P1 | Corrigido (`c3ed1ae`) | Coletor de erros do motor reprova o teste; autoteste em `tests/runner_self_check/`; suíte 309/0/2831 com o runner novo |
| B2 | Validador estático varre `.claude/worktrees/` e dá falsos erros | P3 | Corrigido (`c3ed1ae`) | Ignora pastas ocultas; classes do motor que faltavam acrescentadas |
| B3 | Mão esquerda a 17 cm da `GripLeft` em 3ª pessoa | P3 | Em correção (arte, A3) | Braço alcança 0,54 m; pose/`GripLeft` serão ajustadas |
| B4 | Rastro do tiro em 3ª pessoa nasce ao lado do ombro (arma no centro do peito) | P3 | Aberto | Dano vai à mira (correto); visual a revisar com a pose v2 |
| B5 | Jogador atravessa inimigos (máscara só WORLD) | P2 | Decisão do dono | Tiro com o cano dentro do inimigo já conta (corrigido na 02.4) |
| B6 | LB/RB também atiram/miram (rede de segurança) | P3 | Mitigado | `GamepadMapping.SHOULDER_FIRE_AIM_FALLBACK = true`; desligar quando as habilidades entrarem (onda B) e ajustar `test_input_real_world` |
| B7 | No Vulkan Mobile por software, superfícies com ≥ 2 luzes do mesmo tipo perdem o sol | P2 | Mitigado | Regra: no máximo 1 omni + 1 spot por superfície (camadas de luz). Não se sabe se a Adreno faz o mesmo |
| B8 | Capturas sem `mesa-vulkan-drivers` caem em OpenGL sem aviso | P2 | Mitigado | Comando com `VK_ICD_FILENAMES` no `CLAUDE.md`; conferir "Forward Mobile" no log |
| B9 | Barramento SFX sem limitador; disparo novo ~4 dB mais baixo que o antigo | P3 | Aberto | Avaliar limitador no barramento e volume no aparelho |
| B10 | `*.import` ignorados pelo git; alguns forçados (`git add -f`) para fixar compressão | P3 | Decisão do dono | Proposta: exceção no `.gitignore` para `assets/**/*.import` |
| B11 | "2 ObjectDB instances leaked at exit" ao fim da suíte | P3 | Aberto | Já existia na linha de base; não quebra testes |
| B12 | Material `weapon_metal` (Pulso Zéfiro) escuro demais (metallic 1 sem reflexo) | P3 | Aberto | Pedido da iluminação: metallic 1,0→0,7 e albedo mais claro |
| B14 | 1ª pessoa: arma sem mãos/braços ("flutuando") | P2 | Em correção (A3 entrega os braços; B1 integra) | Visto nas capturas finais da 02.4 |
| B15 | Carcaça da Nêmesis quase branca em 1ª pessoa, destoa da arena | P3 | Aberto (arte) | Não estoura, mas falta contraste |
| B16 | Capa lisa vermelha/dourada parece placa nas costas | P2 | Em correção (A3, capa rasgada da ref.) | |
| B17 | 3ª pessoa mirando para cima: arma some atrás do corpo | P3 | Aberto (gameplay) | Mira continua livre |
| B18 | Folga de só ~1 dB contra clipping no pior caso de sons | P3 | Aberto | Limitador no barramento SFX (ver B9) |
| B19 | Lobby: faixa amarronzada no lado noturno do planeta (terminador + luzes noturnas sob o AgX) | P3 | Mitigado (L2) | Luzes noturnas raras e terminador mais fraco; ainda visível nas capturas |
| B20 | Lobby: naves em voo e estacionada com silhueta simples (peça antiga) | P3 | Aberto (arte) | Ganharam rastro e voam em 5 rotas; modelo novo é pedido ao agente de arte |
| B13 | Mira pode ficar sobre a capa quando a câmera está exatamente atrás | P3 | Aberto | Visto em captura "costas"; na câmera de ombro normal a mira fica livre |

## 3. Funcionalidades incompletas (ver `docs/FASE3_PLANO.md`)
Habilidades, glaive/corpo a corpo, biblioteca de VFX GPU com níveis de qualidade, braços em 1ª pessoa integrados, novos inimigos, chefe, navegação por malha, missões, hub/NPCs (modelos próprios de NPC/figurante), inventário/equipamento/progressão/loot, pacote HD, tela de entrada, HUD mobile completo, música (a ambiência do lobby existe desde L2), LOD.

## 4. Tentativas e soluções descartadas (com motivo)
| Tentativa | Resultado | Motivo |
|---|---|---|
| Baixar sons de kenney.nl / opengameart / freesound | Descartada | Rede do ambiente bloqueia; liberação recusada pelo dono. Usado o Kenney Starter Kit FPS (CC0) pelo GitHub |
| Captura do mouse só com `Input.mouse_mode` | Insuficiente | O motor grava "capturado" sem confirmação do Android; substituída pela ponte Android |
| `SoftBody3D` para a capa | Descartada | Caro no Android; usado `SpringBoneSimulator3D` (12 juntas) |
| Modo rajada na Nêmesis | Adiado | Mudaria "um toque = um disparo" protegido pelos testes de entrada |
| `SkeletonModifier3D` para a correção de mira | Adiado | O validador não conhecia a classe (correção em andamento); usado `mixer_applied` |
| Sombra com 4 divisões no Alto | Descartada | +30% de primitivas no preset do RedMagic; 2 divisões/60 m |
| Plugin Android próprio (Gradle) para mouse/controle/DeskPad | Proposta | Mudança de pipeline: exige aprovação do dono |


## Resultado da entrega — 29/11/2026

Responsável: ChatGPT. Commit de código: ce1d428b74c7bdd5b455201b88e2803f438b2932. Integração com dois pais: 8f1730e8fe52d3bf22c5e798e7daa5fe0bd34735, preservando c16b945 e a linha anterior.

Build Android 46293344445 concluído com sucesso. Suíte no job do APK: 386 testes aprovados, 0 falhas, 4.451 verificações. Importação, exportação e verificação do APK aprovadas. Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-ce1d428b74c7 . APK: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-ce1d428b74c7/projeto-nova-debug.apk (89.606.634 bytes).

Conteúdo restaurado: base completa c16b945 (1.322 entradas da árvore, nenhuma ausente), lobby/entrada/protagonista v3.1, Nêmesis e Zéfiro, progressão e Assalto. Correções de toque: tiro contínuo opcional; arrasto no botão Fogo gira mira; corrida travada mantém movimento após soltar e cancela com novo toque no analógico ou limpeza de entrada. Imagem enviada pelo usuário aplicada ao ícone do projeto e presets Android. Validado em computador/CI; teste físico no RedMagic pendente.

Próxima tarefa: instalar esta Release no aparelho, verificar entrada/lobby/protagonista/troca das armas, ícone e gestos de toque. Não usar o APK regressivo 4098d7ac como base. Conteúdo não publicado dos worktrees do Claude permanece fora desta recuperação.
