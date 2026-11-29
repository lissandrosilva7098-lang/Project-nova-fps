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
