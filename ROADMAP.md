## Expansão planetária · 07/12/2026

1. **Marte / Fenda Rubra:** primeira região conectada, dois alienígenas exclusivos, viagem real e carta local. Testar no RedMagic antes de ampliar a malha exterior.
2. **Campanha de Marte:** transformar os marcos em objetivos encadeados; cada etapa precisa de regras claras, checkpoint e recompensa persistente. Separar a exploração livre da progressão narrativa.
3. **Primeiro assalto marciano:** usar uma instalação com encontros próprios, inimigo de elite e recompensa final. Testar do ponto de partida à conclusão sem depender do fluxo da Terra.
4. **Poderes por facção:** reservar ataques especiais para variantes distintas; sinalizar visualmente a área e a janela de esquiva. Validar em combate real antes de replicar em outro mapa.
5. **Terceiro mundo:** só abrir novo destino quando houver rota, região navegável, atividade, identidade ambiental e pelo menos uma facção própria. Selecionar formatos Godot/GLB e licença comercial por arquivo no catálogo do itch.io, sem copiar conteúdo de Destiny.

## NOVA 0.3.7 · 30/11/2026

A etapa atual inclui a revisão visual de Órion e Zênite, HUD, armas, personagem e primeira habilidade. A sequência é validar a entrega no Android e consolidar Assalto e Campanha.

## Entrega visual 0.3.6 publicada · 30/11/2026

A etapa visual do Bastião Órion chegou ao APK 0.3.6. O próximo marco é a avaliação da composição e do desempenho no RedMagic. O planejamento de HUD, ADS, moedas e equipamentos continua registrado em TASKS.md.

# Correção de continuidade — 29/11/2026

A auditoria anterior examinou a branch antiga e produziu um APK regressivo. O conteúdo completo existia no commit c16b9459ed4e68ff3946e65332b8a21c0f4d02fd (ccr-0ef3c016-6p3xap), incluindo lobby Bastião Órion, entrada animada, protagonista v3.1, Vórtice Nêmesis/Pulso Zéfiro, inventário/progressão e Assalto. A integração restaura a árvore completa desse commit e preserva o histórico das duas linhas com commit de integração de dois pais.

Correções: opção persistida de disparo contínuo; arrasto no próprio botão de tiro gira a câmera com sensibilidade de toque; arrastar além do topo do analógico trava movimento para frente e corrida após soltar, novo toque no analógico cancela; pausa, perda de foco e saída limpam a trava. Ícone do usuário em assets/ui/app/nova_app_icon.png, usado no projeto e nos presets Android (Godot ajusta os tamanhos na exportação).

Arquivos de continuidade antigos abaixo foram superados por esta correção. STATUS_ATUAL.md preserva os checkpoints do Claude; trabalho que existia apenas nos worktrees dele não pode ser recuperado do GitHub.

Próxima tarefa: CI completo e APK em Releases; depois testar no RedMagic. Nenhuma aprovação física presumida. Não retomar pelo APK regressivo nova-android-4098d7acc8c4.


---

## Registro anterior (histórico, não usar como estado atual)

# NOVA FPS — Roadmap de continuidade

> Atualizado em 29/11/2026 com base na auditoria da branch `ccr-8c2eba1e-5sc3c5`.

## Princípios

- Continuar o projeto existente; não reiniciar fases.
- Priorizar qualidade, evidência e compatibilidade com o RedMagic 11 Pro Plus.
- Não iniciar exploração ampla antes de consolidar visual e modos principais.
- Não consumir créditos, comprar assets ou mudar a direção visual sem autorização do usuário.
- Toda tarefa concluída precisa de implementação, integração, teste, documentação e commit.

## Fase 02.3 — fechamento e validação física

**Estado:** implementada em código/CI; ainda não validada fisicamente.

- [ ] Instalar e abrir o APK debug no RedMagic.
- [ ] Testar boot, menu, entrada na Arena Zênite e retorno.
- [ ] Testar cursor e captura com mouse/monitor externo.
- [ ] Testar mira, clique direito e comportamento de voltar.
- [ ] Testar Machenike G5 Pro pelo diagnóstico F9.
- [ ] Testar DeskPad e registrar se o launcher aparece.
- [ ] Medir FPS, calor, memória e áudio por preset.
- [ ] Registrar evidências em `TEST_REPORT.md`.

## Fase 03 — padronização visual

**Estado:** planejada; não considerar concluída.

- [ ] Criar `NOVA_VISUAL_BIBLE.md`.
- [ ] Aprovar com o usuário a paleta, materiais, iluminação, arquitetura, armas, inimigos e interface.
- [ ] Auditar os assets já presentes e suas licenças.
- [ ] Definir orçamento de polígonos, texturas, LOD e memória para Android.
- [ ] Integrar o protagonista oficial somente após aprovação visual do usuário.
- [ ] Criar uma entrega visual pequena, mensurável e testável.
- [ ] Comparar capturas antes/depois e medir custo.

## Gameplay prioritário após o fechamento da 02.3

- [ ] Consolidar a sincronização entre corrida, câmera e animação.
- [ ] Criar segunda arma usando os contratos existentes.
- [ ] Adicionar mira/zoom e recuo de forma testável.
- [ ] Planejar habilidades sem mudar a arquitetura sem aprovação.
- [ ] Melhorar inimigos e adicionar variações.
- [ ] Definir contrato de missão/Assalto antes de implementar ondas.
- [ ] Implementar Assalto com objetivos, encontros e recompensas.
- [ ] Implementar progressão, loot, inventário e equipamento.
- [ ] Implementar Campanha em entregas incrementais.

## Expansão posterior

- [ ] Novas regiões e mundos.
- [ ] Missões de mundo.
- [ ] Chefes.
- [ ] Novas armas, armaduras e habilidades.
- [ ] Pacote opcional de texturas HD, condicionado a orçamento de memória/armazenamento.
- [ ] Suporte progressivo a outros Androids.

## Dependências críticas

- Teste físico do usuário.
- Aprovação visual do protagonista e da identidade.
- Definição de contratos entre mundo, IA, gameplay, arte e qualidade.
- Ferramentas remotas/CI disponíveis no momento; ambiente local é efêmero.
