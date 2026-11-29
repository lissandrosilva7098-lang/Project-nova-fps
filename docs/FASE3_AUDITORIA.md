# Auditoria do início da Fase 3 (2026-11-26)

Feita pelo coordenador sobre o branch `claude/nova-fase-02-4-540dd9` (HEAD `e83ec26` ao começar). Método: leitura da estrutura, do `project.godot`, dos testes e dos relatórios das fases; nenhuma funcionalidade foi considerada pronta só por existir arquivo.

## Repositório e Git
- Branch de trabalho desta sessão: `claude/nova-fase-02-4-540dd9` (criado a partir de `ccr-8c2eba1e-5sc3c5`, último commit da Fase 02.3 `4b3767c` + equipe `e9865d4`).
- Commits citados nos prompts (`0711c33` Fase 01, `42e4a46` Fase 02) pertencem à história anterior e não aparecem neste clone raso (67 commits visíveis); não foram usados como base.
- CI: `godot-validate.yml` e `android-debug.yml` passaram a rodar neste branch (estavam presos ao branch antigo). Todas as execuções da Fase 02.4 concluídas com sucesso.
- Tamanho: `assets/` 34 MB, `.git` 48 MB. Sem segredos versionados (o CI verifica keystore/.env no ZIP).

## Configuração do Godot
Godot 4.7-stable, renderizador Mobile, cena inicial `core/boot/boot.tscn`, 11 autoloads (EventBus, DataRegistry, GameSettings, SaveManager, InputService, AudioManager, SceneManager, GameManager, LoadingScreen, PerformanceOverlay, InputDiagnostics). Export Android exclui `tests/`, `tools/`, `docs/`.

## Sistemas — estado real
| Sistema | Estado | Evidência / observação |
|---|---|---|
| Personagem (protagonista v1) | Implementado e testado (computador) | `nova_protagonist.glb` 13,2 mil tri, 32 ossos, 10 animações, capa com `SpringBoneSimulator3D`; não segue a paleta da ref. 2/3 (v2 em produção) |
| Movimentação/câmera FPS/TPS | Implementado e testado | `player/`, `camera/`; testes de movimento e câmera |
| Entrada (toque, teclado/mouse, controle) | Implementado e testado em simulação | ponte Android de captura do mouse e tabela única do controle (Fase 02.4); **físico pendente** |
| Armas | Implementado e testado | Vórtice Nêmesis (inicial) e Pulso Zéfiro; sons por arma; VFX com pool; arma na mão em TPS |
| Corpo a corpo / glaive | Não existe | — |
| Habilidades | Não existe | pasta `abilities/` vazia; ações `ability_1/2` existem |
| Inimigos/IA | Parcial | só o Rastreador; máquina de estados simples; sem navegação por malha |
| Chefes | Não existe | — |
| Arena Zênite | Implementado e testado | luz por zonas, adaptador de qualidade ativo |
| Missões | Não existe | pasta vazia |
| Hub/NPCs | Não existe | — |
| Inventário/equipamento/progressão/loot | Não existe | pastas vazias |
| Save | Implementado e testado | seções com migração (perfil) |
| Interface | Parcial | HUD funcional sem painel de objetivo/habilidades; toque sem mira/habilidades/troca; menu funcional com visual genérico; sem tela de entrada |
| Áudio | Implementado (som de arma, UI); sem música/ambiência | |
| Efeitos (VFX) | Parcial | clarão/rastro/faíscas com pool (CPU); sem biblioteca, sem GPUParticles, sem níveis de qualidade dos efeitos |
| Pacote HD | Não existe | |
| Otimização | Parcial | presets baixo→ultra reais (sombra, glow, distância); sem LOD; FPS no aparelho não medido |
| Testes | 299 testes / 2748 verificações / 0 falhas (02.4) | runner não contava `SCRIPT ERROR` como falha (correção em integração) |

## Provisórios, duplicados e não usados
- `assets/models/characters/player_robot.glb` (robô da TPS Demo): não usado pelo jogador desde a 02.4; mantido para reverter — remover só com aprovação.
- `weapons/models/zephyr_pulse_model.tscn` e definição da Zéfiro: em uso como arma secundária.
- Onda de elite de `crawler` no lugar do chefe na missão: provisório marcado (até a onda B).
- `tools/audio/sources/` (amostras CC0 do Kenney): fonte do design sonoro, ignoradas pelo Godot (`.gdignore`).

## O que não deve ser alterado sem aprovação
Arquitetura orientada a dados (`GameDefinition`/`DataRegistry`), autoloads, `EventBus` como canal entre módulos, `SaveSection` com migração, pipeline Blender por script, proteções de entrada (captura/cursor/"voltar"), workflows de CI (só extensões), licenças registradas.
