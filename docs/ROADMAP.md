# Roadmap — pendências para a Fase 02

A Fase 02 **não foi iniciada**. A lista abaixo é apenas o que a Fase 01 deixa pronto para receber e o que ficou em aberto.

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
