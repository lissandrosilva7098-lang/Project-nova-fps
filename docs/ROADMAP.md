# Roadmap — pendências para a Fase 02

> **Atualização:** a Fase 02 foi implementada; veja a seção "Estado depois da Fase 02" no fim deste arquivo. O texto abaixo é o registro da Fase 01.

A lista abaixo é o que a Fase 01 deixou pronto para receber e o que ficou em aberto (histórico).

## Primeiro passo obrigatório
- Abrir o projeto no Godot 4.7 e corrigir o que o editor apontar. Nada foi executado no motor até agora.
- Rodar no celular real: medir FPS, calor e memória por preset; ajustar `PlatformInfo.get_device_tier()`.

## Já preparado (pastas e contratos)
- Combate, armas, habilidades, inimigos, missões, inventário, equipamento e progressão: pastas reservadas, `GameDefinition`, `SaveSection` e `EventBus` prontos para uso.
- Câmera: perfis de dados e troca de perspectiva funcionando em estrutura básica.

## Em aberto
1. Personagem: modelo, animações e personalização do protagonista.
2. Câmera: mira, recuo, modo ombro, camada `first_person_viewmodel` para armas em 1ª pessoa.
3. Combate e armas: definições, projéteis, dano, munição.
4. Inimigos e IA; habilidades.
5. Missões e mundo (hub e áreas).
6. Inventário, equipamento, progressão, raridades.
7. Áudio real (música e efeitos) e pacote de assets, conforme `DIRETRIZES_PERMANENTES.md`.
8. Tela de seleção de slots de save (o `SaveManager` já suporta 3).
9. Remapeamento de controles; vibração.
10. Exportação automatizada por CI no GitHub (ver `EXPORTACAO_ANDROID.md`), necessária porque o trabalho é feito pelo celular.
11. Testes automatizados em GDScript (ex.: GUT) e validação no CI.
12. Revisar `min_sdk`/`target_sdk` e as regras da loja antes de publicar.

---

## Estado depois da Fase 02
Feito: personagem, câmera 1ª/3ª pessoa, controles de toque, Arena Zênite, uma arma, um inimigo, HUD, testes automatizados e pacote do projeto no CI (ver `FASE02.md`).

Pendências imediatas (nenhuma exige um computador):
1. **Jogar no aparelho Android** e registrar: conforto dos controles, sensibilidade, FPS, calor e memória por preset gráfico.
2. ~~Gerar um APK pelo CI~~ — feito: workflow `android-debug.yml` (ver `EXPORTACAO_ANDROID.md`). Falta instalar e testar no aparelho.
3. Áudio do combate (disparo, acerto, passos, dano) e música.
4. Modelos e animações reais do personagem, da arma e do inimigo (seguindo `DIRETRIZES_PERMANENTES.md`).
5. Navegação por malha para os inimigos e mais comportamentos/classes.
6. Mais armas e categorias (os dados e o controlador já comportam), mira por zoom e recuo.
7. Salvar vida, munição e progresso de combate.
8. Tela para personalizar posição, tamanho e opacidade dos controles de toque (o `apply_layout()` e as configurações já existem).
9. Remapeamento de controles; vibração.

Fases seguintes (campanha, loot, inventário, habilidades) continuam sem planejamento próprio.

## Depois da Fase 02.1

Aguardando o novo teste físico (controle real, captura do cursor, FPS no RedMagic e no monitor, som). Pendências conhecidas para as próximas fases: tela de remapeamento de controles, botão de mira no toque, ícones de botões por família de controle, música e ambiência, recursos visuais gratuitos de maior qualidade (seguindo a seção 4 de `docs/DIRETRIZES_PERMANENTES.md`), medir e ajustar presets com os dados do aparelho.
