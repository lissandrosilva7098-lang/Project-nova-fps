# Créditos de recursos externos — Projeto NOVA

Registro obrigatório de todo recurso de terceiros usado no projeto (ver `docs/DIRETRIZES_PERMANENTES.md`).

**Estado atual:** nenhum recurso de terceiros foi incorporado. O projeto contém apenas arquivos originais: sons sintetizados por código, texturas originais da Arena Zênite geradas por script (`tools/generate_arena.py`, em `assets/textures/`) e, desde a Fase 02.1, os efeitos sonoros de combate gerados por `tools/generate_audio.py` (tabela abaixo). Nenhum asset de jogo comercial, pirateado ou de licença incerta foi usado.

## Modelo de entrada

| Recurso | Autor | Origem (URL) | Licença | Data | Usado em |
|---|---|---|---|---|---|
| _exemplo: Rocha 01_ | _autor_ | _https://..._ | _CC0_ | _AAAA-MM-DD_ | _res://assets/models/..._ |

## Recursos de terceiros registrados

_(vazio — nenhum recurso de terceiros até agora)_

Quando houver, registrar nome, autor, URL da página, licença e data (modelo acima). Prioridade: CC0/domínio público e licenças que permitam uso comercial; verificar a licença antes de baixar.

## Recursos originais do projeto

Gerados por código neste repositório (sem material de terceiros). Direitos do próprio projeto.

| Recurso | Origem | Licença | Usado em |
|---|---|---|---|
| `weapon_pulse_fire_1`, `weapon_pulse_fire_2`, `weapon_pulse_fire_3` (disparo de pulso, 3 variações) | `tools/generate_audio.py` (síntese: varredura senoidal, ruído filtrado, graves) | Original do projeto | `res://assets/audio/sfx/` — cue `weapon_pulse_fire` |
| `weapon_reload_start`, `weapon_reload_end`, `weapon_dry_fire` (recarga e gatilho vazio) | `tools/generate_audio.py` | Original do projeto | cues `weapon_reload_start`, `weapon_reload_end`, `weapon_dry_fire` |
| `impact_world_1`, `impact_world_2` (impacto em superfícies) | `tools/generate_audio.py` | Original do projeto | cue `impact_world` |
| `impact_enemy_1`, `impact_enemy_2` (impacto em inimigos) | `tools/generate_audio.py` | Original do projeto | cue `impact_enemy` |
| `hit_marker` (aviso de acerto) | `tools/generate_audio.py` | Original do projeto | cue `hit_marker` |
| `enemy_hurt`, `enemy_kill` (inimigo atingido e eliminado) | `tools/generate_audio.py` | Original do projeto | cues `enemy_hurt`, `enemy_kill` |
| `player_hurt` (jogador atingido) | `tools/generate_audio.py` | Original do projeto | cue `player_hurt` |
| Sons de interface (clique, confirmar, voltar) | `audio/ui_tone_factory.gd` (síntese em tempo de execução) | Original do projeto | `AudioManager.play_ui` |
| Texturas da Arena Zênite | `tools/generate_arena.py` | Original do projeto | `res://assets/textures/` |

Para regenerar os sons: `python3 tools/generate_audio.py` (semente fixa; resultado idêntico).
