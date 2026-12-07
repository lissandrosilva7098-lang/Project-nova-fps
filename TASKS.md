## Atual · NOVA 0.3.48 (em validação) — 07/12/2026

- [ ] Rodar a suíte completa em blocos na branch `atelier/nova-0.3.48-gravidade` e no PR #1, isolando as falhas de orçamento do lobby/protagonista, iluminação e divergências antigas de validação.
- [ ] Incluir `atelier/nova-0.3.48-gravidade` e `chatgpt/enquadramento-armas-fps` nos gatilhos dos workflows de CI (hoje o PR #1 não tem check runs).
- [ ] Revisar e integrar o PR #1 (enquadramento das 18 armas de fogo), ainda em rascunho.
- [ ] Teste físico no RedMagic 11 Pro+: FPS sustentado, aquecimento, toque, Machenike G5 Pro e mouse/DeskPad com monitor externo.
- [ ] Definir a integração da 0.3.48 na branch padrão, que ainda está na 0.3.36.

---

## Próximos testes no RedMagic · NOVA 0.3.35

- [x] Publicar o [APK cumulativo assinado](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-d6cc34c7d357/projeto-nova-debug.apk) com editor de HUD, Coletor, ajustes de monitor/Ultra e correções de controle, arte e terreno.
- [x] Validar importação, comportamento e geração Android no Godot 4.7 ([validação](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47684823001), [exportação](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47684851134)).
- [ ] Com o DeskPad e monitor conectados, confirmar se entra em Órion. Se travar, registrar última porcentagem e aviso de nova tentativa.
- [ ] Em Órion, comparar FPS, VSync e render com Ultra desligado/ligado no mesmo local. Conferir desempenho sustentado e aquecimento.
- [ ] Conferir no aparelho toque/pressão longa de Trocar com lâmina e pesada equipadas, impulso aéreo, Soco, Granada, analógico sem desenho e o Machenike G5 Pro.

Consulte [HANDOFF.md](HANDOFF.md) e a [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-d6cc34c7d357).

## Histórico · Fidelidade Android 0.3.24

- [x] Mouse com HUD de toque, braços e HUD.
- [x] Estruturas do Órion, vendedores, viagem e casco metálico.
- [x] Distância de visão, densidade da Terra e texturas de arma.
- [x] Validar com Godot exato e publicar APK assinado.
- [ ] Testar conexão do mouse/DeskPad, FPS e aquecimento no RedMagic físico.

[Auditoria, causas e roteiro no celular](docs/auditoria/FIDELIDADE_DEZ_2026.md)

## Refinamento 06/12/2026

- [x] Primeira pessoa, braços, vegetação, visual, colisões, arsenal e controles em sete entregas testadas.
- [x] Publicar APKs por etapa e manter o histórico da branch principal.
- [ ] Medir FPS e aquecimento no RedMagic; checar layout por toque e resposta L3/R3 no Machenike.
- [ ] Avaliar estabilidade específica por arma e mods, ainda sem mecânica aplicada.

[Auditoria do refinamento](docs/auditoria/REFINAMENTO_NOVA_ANDROID.md) · [Perfil e roteiro móvel](docs/auditoria/REFINAMENTO_PERFIL.md).

## Histórico · Expansão NOVA 0.3.13 a 0.3.15

- [x] Auditar os ZIPs, FBXs, branch e sistemas.
- [x] Publicar Farol, Síntese, vista e locomoção.
- [x] Publicar Terra, nave, mapa, patrulhas, campanha e melhorias de inimigos e áudio.
- [x] Publicar Katana e loot persistente.
- [ ] Verificar controles, visual, desempenho e aquecimento no RedMagic.

- **0.3.13**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-bed795111322) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-bed795111322/projeto-nova-debug.apk)
- **0.3.14**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-09d77340ec1a) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-09d77340ec1a/projeto-nova-debug.apk)
- **0.3.15**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-bbb6485f7b07) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-bbb6485f7b07/projeto-nova-debug.apk)

Pendente no RedMagic 11 Pro+: aprovação visual, verificação física do Machenike G5 Pro, FPS sustentados e aquecimento com texturas normais/Ultra. Planícies de Vidro é a primeira região, não o planeta inteiro.

## Remoção da plataforma abaixo do Farol

A superfície LowerCity foi removida da cena e do gerador a pedido do usuário. Teste visual no RedMagic pendente. Os problemas de dois sóis e dos inimigos continuam registrados.

## Revisão da praça e do piso do Farol

Removida a malha das faixas luminosas azuis da praça. O piso distante sob o Farol passou a usar o material de placas da praça, com projeção em metros, em lugar da textura excessivamente repetida. Verificação no Android e aprovação visual pendentes. Permanecem abertas as pendências dos dois sóis e dos inimigos.

## Revisão do ícone e horizonte

- [ ] Revisar os dois sóis reportados no APK 0.3.7.
- [ ] Melhorar a qualidade dos inimigos e corrigir texturas e animações dos dois FBXs no aparelho.
- [ ] Aprovar enquadramento do ícone e paisagem no RedMagic.

## APK 0.3.7 publicado · 30/11/2026

396 testes aprovados e exportação Android assinada verificada. [Download do APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-cc5baafdd7a3/projeto-nova-debug.apk). Referência de código cc5baafdd7a37b46dc0f70dcfe40d0567bd56131. Validação no aparelho e aprovação visual pendentes.

## NOVA 0.3.7 · 30/11/2026

- [x] Integrar lobby e arena diurnos, nuvens e materiais.
- [x] Integrar radar, colimadores, armas, builds, inimigos e Véu.
- [x] Confirmar publicação do APK e registrar evidências.
- [ ] Validar instalação, controles, FPS e aquecimento no RedMagic.
- [ ] Obter aprovação visual do usuário.

## Entrega visual 0.3.6 publicada · 30/11/2026

- [x] Confirmar o APK no GitHub Releases e arquivar capturas padrão e Ultra da mesma vista.
- [ ] Comparar as duas configurações no RedMagic 11 Pro Plus na chegada e ao caminhar pela praça. Registrar desempenho sustentado e avaliação visual do usuário.

## Bastião Órion 0.3.6 — revisão visual

Responsável anterior: ChatGPT. Base de referência: 019fedec30b2f533fdcd7fa48d24ddd6b27d9618, branch ccr-8c2eba1e-5sc3c5.

Última tarefa concluída: seis ZIPs localizados na release de auditoria, identificados pelo SHA-256 e inventariados. O pacote de estação, o APOLLO e o céu ambientCG foram extraídos e adaptados. Detalhes e licenças em ASSET_CREDITS.md.

Estado atual: praça, fachadas, naves, Farol, cúpulas, terminal e carga usam a nova seleção de materiais. Luz principal quente, névoa reduzida, arma guardada no lobby, céu fotográfico com camada volumétrica opcional no lobby e na arena. Configurações → Gráficos → Texturas Ultra HD troca a resolução durante a sessão.

Arquivos alterados: geradores do hub e arena, cenas, materiais e shaders de ambiente, controle de qualidade, apresentação da arma, esquema de configurações, teste do lobby, presets de exportação e workflow Android.

Próxima tarefa: avaliar a composição no RedMagic, registrar desempenho padrão/Ultra e obter aprovação visual. Após esta etapa, retomar as referências do HUD e das armas. A fila inclui mapa funcional no canto superior direito, slots abaixo do mapa, ADS pela mira física em primeira pessoa, menu de personagem/builds, duas moedas (cristal roxo e moeda básica amarela), tela de entrada única, inimigos, animações e munição derrubada.

Problemas pendentes: percepção de escala, iluminação e custo térmico precisam de teste físico. Licenças dos dois FBXs ainda não identificadas.

# Entrega validada em CI — NOVA 0.3.5 — 29/11/2026

Responsável: ChatGPT. Commit de código/build: a57462a4dbe0a2305ea4a21bf6217f3413a36b0d. Branch: ccr-8c2eba1e-5sc3c5.

Implementado: curadoria dos materiais PBR já existentes (estruturas, naves e armas), concreto CC0 Poly Haven em hub_stone/hub_wet_stone; mira holográfica por arma (anel violeta Nêmesis / chevron ciano Zéfiro); opção persistente Controles > Atirar e mirar junto (padrão desligado); mira oculta em recarga/troca/morte, ao esvaziar permanece oculta até novo disparo. Ícone corrigido para PNG verdadeiro 512 px com blob/hash conferido. Build Android agora falha caso a importação registre erro de recurso.

Testes reais em CI: 391 passaram, 0 falhas, 4.478 verificações. APK/exportação/assinatura aprovados; log sem erro de imagem ou script. Validação Godot completa 46297103436: success. Build Android 46297103437: concluído, Release publicada.

APK (94.498.116 bytes): https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-a57462a4dbe0/projeto-nova-debug.apk
Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-a57462a4dbe0

Falhas intermediárias corrigidas: exports dos perfis estavam antes de script nos .tres; teste da última bala precisava aguardar a cadência e usar ticks físicos; ícone tinha extensão PNG com conteúdo WebP e depois transferência truncada, substituído por PNG 512 com SHA de blob validado. Texturas de concreto também tiveram hashes de blob conferidos.

O usuário informou que a versão anterior funciona. Esta 0.3.5 ainda precisa de avaliação visual e teste no RedMagic: mira manual e tiro+mira, trocar armas, esvaziar/recarregar/voltar a atirar, materiais no lobby/Assalto. Nenhum novo modelo 3D foi integrado; nenhum gasto. Créditos em ASSET_CREDITS.md e guia em NOVA_MATERIALS.md. Próxima tarefa: feedback do teste físico desta Release; continuar desta base completa.

---

# Entrega em validação — 29/11/2026: materiais e mira por arma

Responsável: ChatGPT. Base confirmada: 4a9cca5 (conteúdo completo restaurado). O usuário confirmou funcionamento do APK ce1d428b no aparelho, sem detalhar medições.

Aplicação dos PBR existentes a estruturas, naves e armas; concreto adicional CC0 Concrete/Rob Tuytel/Poly Haven em hub_stone e hub_wet_stone (3 mapas 1024 px, origem e hashes registrados). Nenhum modelo novo; nenhum gasto. Guia NOVA_MATERIALS.md.

Mira holográfica por arma: Nêmesis anel violeta, Zéfiro chevron ciano. Visível durante mira, oculta ao recarregar/trocar/morrer e com pente vazio; após esvaziar, volta só ao novo disparo real. Opção Controles > Atirar e mirar junto, desligada por padrão; funciona com toque, mouse e gatilho, mantendo mira manual. Implementação não altera trajetória/cadência/dano e não faz mira automática em inimigos.

Novos testes de integração: tiro+mira ligado/desligado, pente vazio/reabastecimento/disparo, perfil do HUD ao trocar, lobby/recarga e material concreto. CI e APK serão conferidos após este commit. Visual final e conforto dependem do RedMagic.

---

# Correção de continuidade — 29/11/2026

A auditoria anterior examinou a branch antiga e produziu um APK regressivo. O conteúdo completo existia no commit c16b9459ed4e68ff3946e65332b8a21c0f4d02fd (ccr-0ef3c016-6p3xap), incluindo lobby Bastião Órion, entrada animada, protagonista v3.1, Vórtice Nêmesis/Pulso Zéfiro, inventário/progressão e Assalto. A integração restaura a árvore completa desse commit e preserva o histórico das duas linhas com commit de integração de dois pais.

Correções: opção persistida de disparo contínuo; arrasto no próprio botão de tiro gira a câmera com sensibilidade de toque; arrastar além do topo do analógico trava movimento para frente e corrida após soltar, novo toque no analógico cancela; pausa, perda de foco e saída limpam a trava. Ícone do usuário em assets/ui/app/nova_app_icon.png, usado no projeto e nos presets Android (Godot ajusta os tamanhos na exportação).

Arquivos de continuidade antigos abaixo foram superados por esta correção. STATUS_ATUAL.md preserva os checkpoints do Claude; trabalho que existia apenas nos worktrees dele não pode ser recuperado do GitHub.

Próxima tarefa: CI completo e APK em Releases; depois testar no RedMagic. Nenhuma aprovação física presumida. Não retomar pelo APK regressivo nova-android-4098d7acc8c4.


---

## Registro anterior (histórico, não usar como estado atual)

# NOVA FPS — Tarefas pendentes

> Atualizado em 29/11/2026 após auditoria. Prioridade não significa autorização para gastar ou alterar escopo.

## P0 — bloqueadores de validação

- [ ] **Teste físico da Fase 02.3** — usuário — APK debug do CI; registrar aparelho, versão, resultado e evidências.
- [ ] **Diagnóstico do Machenike G5 Pro** — usuário — F9/Opções > Depuração; salvar o veredito por camada.
- [ ] **Teste de cursor/captura e mira** — usuário — mouse/monitor externo; verificar bordas, clique direito e voltar.
- [ ] **Teste do DeskPad** — usuário — confirmar se o launcher aparece e se o atalho/intent funciona.
- [ ] **Medição no aparelho** — usuário — FPS, calor, memória, som, aparência e preset gráfico.

## P1 — documentação e direção visual

- [ ] Criar `TEST_REPORT.md` com os resultados físicos reais.
- [ ] Criar `NOVA_VISUAL_BIBLE.md` após definir/aprovar a direção visual.
- [ ] Revisar `ASSET_CREDITS.md` e registrar claramente cada asset/ licença.
- [ ] Consolidar decisões em `DECISIONS.md` sem substituir `docs/DECISOES_TECNICAS.md`.
- [ ] Atualizar `CHANGELOG.md` e manter resumo por entrega.
- [ ] Atualizar `PROJECT_OVERVIEW.md` com a visão oficial do projeto.

## P2 — engenharia após validação física

- [ ] Corrigir falhas confirmadas de entrada, cursor, controle ou launcher.
- [ ] Investigar limite de 60 FPS e medir o comportamento atual no dispositivo.
- [ ] Auditar sincronização corrida, câmera, animação e possível recuo visual.
- [ ] Definir orçamento de LOD, polígonos, texturas e memória.
- [ ] Implementar LOD de forma incremental e medir resultado.
- [ ] Melhorar a qualidade dos materiais e dos modelos sem descaracterizar a direção aprovada.
- [ ] Integrar o protagonista oficial aprovado pelo usuário.

## P3 — sistemas de jogo

- [ ] Segunda arma e categorias adicionais.
- [ ] Recuo e zoom.
- [ ] Habilidades/poderes.
- [ ] Variações de inimigos e chefes.
- [ ] Loot, raridades, inventário, equipamento e progressão.
- [ ] Contrato de missão e primeiro modo Assalto.
- [ ] Campanha em sequência de entregas testáveis.
- [ ] Novas regiões e mundos exploráveis.

## Regras de execução

- Não marcar como concluída sem evidência.
- Não apagar sistemas funcionais.
- Não consumir créditos Tripo/Meshy, comprar assets ou usar serviços pagos sem autorização.
- Um responsável por arquivo/sistema; consultar `docs/EQUIPE/RESPONSABILIDADES.md`.
- Atualizar `HANDOFF.md`, `CURRENT_STATUS.md`, `TASKS.md` e `CHANGELOG.md` ao concluir uma entrega.


## Resultado da entrega — 29/11/2026

Responsável: ChatGPT. Commit de código: ce1d428b74c7bdd5b455201b88e2803f438b2932. Integração com dois pais: 8f1730e8fe52d3bf22c5e798e7daa5fe0bd34735, preservando c16b945 e a linha anterior.

Build Android 46293344445 concluído com sucesso. Suíte no job do APK: 386 testes aprovados, 0 falhas, 4.451 verificações. Importação, exportação e verificação do APK aprovadas. Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-ce1d428b74c7 . APK: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-ce1d428b74c7/projeto-nova-debug.apk (89.606.634 bytes).

Conteúdo restaurado: base completa c16b945 (1.322 entradas da árvore, nenhuma ausente), lobby/entrada/protagonista v3.1, Nêmesis e Zéfiro, progressão e Assalto. Correções de toque: tiro contínuo opcional; arrasto no botão Fogo gira mira; corrida travada mantém movimento após soltar e cancela com novo toque no analógico ou limpeza de entrada. Imagem enviada pelo usuário aplicada ao ícone do projeto e presets Android. Validado em computador/CI; teste físico no RedMagic pendente.

Próxima tarefa: instalar esta Release no aparelho, verificar entrada/lobby/protagonista/troca das armas, ícone e gestos de toque. Não usar o APK regressivo 4098d7ac como base. Conteúdo não publicado dos worktrees do Claude permanece fora desta recuperação.
