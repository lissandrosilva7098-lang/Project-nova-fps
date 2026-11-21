# Créditos de recursos externos — Projeto NOVA

Registro obrigatório de todo recurso de terceiros usado no projeto (ver `docs/DIRETRIZES_PERMANENTES.md`).

**Estado atual (Fase 02.3):** recursos de terceiros da Godot TPS Demo (CC-BY 3.0) foram incorporados — ver tabela abaixo. Antes disso, o projeto contém apenas arquivos originais: sons sintetizados por código, texturas originais da Arena Zênite geradas por script (`tools/generate_arena.py`, em `assets/textures/`) os efeitos sonoros de combate gerados por `tools/generate_audio.py` e, desde a Fase 02.2, as texturas PBR, os materiais e os modelos 3D (arma, inimigo e coberturas) gerados por `tools/generate_visuals.py` (tabelas abaixo). Nenhum asset de jogo comercial, pirateado ou de licença incerta foi usado.

## Modelo de entrada

| Recurso | Autor | Origem (URL) | Licença | Data | Usado em |
|---|---|---|---|---|---|
| _exemplo: Rocha 01_ | _autor_ | _https://..._ | _CC0_ | _AAAA-MM-DD_ | _res://assets/models/..._ |

## Recursos de terceiros registrados

| Recurso | Autor | Origem (URL) | Licença | Data | Usado em |
|---|---|---|---|---|---|
| Texturas de superfície `tile_simple_floor`, `tile_scifi_floor_panel`, `floor_grate_wholes`, `tile_tech_panels`, `tile_rivet_panels`, `tile_painted_gun_metal`, `tile_steel`, `tile_metal_pillars`, `trim_misc_1`, `trim_misc_2` (albedo, normal, ORM; reduzidas para 1024 px) | Juan Linietsky, Fernando Miguel Calabró (Godot Third Person Shooter Demo) | https://github.com/godotengine/tps-demo (`level/textures/structure/`) | CC-BY 3.0 — https://creativecommons.org/licenses/by/3.0/ | 2026-11-21 | `res://assets/thirdparty/tps_demo/surfaces/`, materiais `arena_*`, `arch_*`, `weapon_*` |
| Robô inimigo "red robot" (malha, esqueleto, animações idle/walk/attack/hurt; texturas reduzidas para 1024 px; malha reduzida de 12,9 mil para 6,5 mil triângulos no Blender) | Juan Linietsky, Fernando Miguel Calabró (Godot TPS Demo) | https://github.com/godotengine/tps-demo (`enemies/red_robot/`) | CC-BY 3.0 | 2026-11-21 | `res://assets/models/characters/red_robot.glb`, `res://enemies/enemy.tscn` (Rastreador) |
| Robô do jogador (malha, esqueleto, animações idle/run/jump/air/fall; texturas 1024 px; malha de 19,6 mil para 10,8 mil triângulos) | Juan Linietsky, Fernando Miguel Calabró (Godot TPS Demo) | https://github.com/godotengine/tps-demo (`player/`) | CC-BY 3.0 | 2026-11-21 | `res://assets/models/characters/player_robot.glb`, `res://player/player.tscn` |

Observações de licença:
- O texto completo da licença dos assets da TPS Demo está em `assets/thirdparty/tps_demo/LICENSE_tps-demo.md` (copiado do repositório de origem).
- A própria TPS Demo informa que parte dos materiais de origem foi criada a partir de materiais do Substance Painter cedidos por GameTextures.com, e distribui o resultado sob CC-BY 3.0. O NOVA usa as texturas finais distribuídas pela TPS Demo, com atribuição.
- CC-BY 3.0 permite uso comercial e modificação, exigindo atribuição (esta tabela e a tela de créditos futura).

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
| Texturas PBR `nova_floor`, `nova_wall`, `nova_crate`, `nova_metal` (albedo, normal, ORM, emissão; 512x512) | `tools/generate_visuals.py` (ruído fractal, placas chanfradas, parafusos, ventilações, faixas de perigo) | Original do projeto | `res://assets/textures/pbr/`, materiais em `res://assets/materials/nova_*.tres` |
| Materiais emissivos `nova_glow_cyan`, `nova_glow_violet`, `nova_glow_red` | `tools/generate_visuals.py` | Original do projeto | linhas de energia, olhos do inimigo, acentos da arma |
| Modelo da arma Pulso Zéfiro (7 peças, ~1,2 mil triângulos) | `tools/generate_visuals.py` | Original do projeto | `res://assets/models/weapons/*.obj`, `res://weapons/models/zephyr_pulse_model.tscn` |
| Modelo do inimigo Rastreador (~0,9 mil triângulos) | `tools/generate_visuals.py` | Original do projeto | `res://assets/models/enemies/*.obj`, `res://enemies/enemy.tscn` |
| Coberturas chanfradas (caixas, pilares, portal, contrafortes, degraus) | `tools/generate_visuals.py` via `tools/generate_arena.py` | Original do projeto | `res://assets/models/arena/*.obj` |
| Texturas antigas da Arena (grade, painel) da Fase 02 | `tools/generate_arena.py` | Original do projeto — substituídas na Fase 02.2 | removidas |

Para regenerar os sons: `python3 tools/generate_audio.py`. Para regenerar texturas, materiais e modelos: `python3 tools/generate_visuals.py` (ou `python3 tools/generate_arena.py`, que também regenera a arena). Semente fixa: resultado idêntico.

## Recursos de terceiros avaliados na Fase 02.2 e não incorporados

| Recurso | Origem | Licença verificada | Decisão |
|---|---|---|---|
| Starter Kit FPS (modelos de blaster e drone voador, sons, sprites) | https://github.com/KenneyNL/Starter-Kit-FPS (Kenney) | Código e pacote: licença MIT (`LICENSE.md`); modelos e sprites declarados CC0 no `README.md` do kit | **Não usado.** O estilo é caricato e colorido (cores chapadas, ~600 triângulos), incoerente com a direção sci-fi escura do NOVA; recolorir o atlas não resolveria a forma |
| Material Testers (texturas de rocha, alumínio, tijolo) | https://github.com/godotengine/godot-demo-projects (`3d/material_testers`) | Repositório sob MIT, mas **sem a origem de cada textura registrada** | **Não usado.** Origem das texturas não verificável |
| Poly Haven, ambientCG, Kenney.nl, Quaternius, OpenGameArt | sites oficiais | CC0 (em geral) | **Inacessíveis a partir do ambiente de desenvolvimento** (bloqueados pela rede); nada foi baixado |

Quando um recurso de terceiros for adequado e acessível, ele entra na tabela "Recursos de terceiros registrados" com nome, autor, URL, licença e data.


## Modelos feitos no Blender (Fase 02.3)

Gerados por script no Blender 5.2 (pacote oficial `bpy`, modo headless): `tools/blender/build_weapon.py` (Pulso Zéfiro, 7 peças, ~6,7 mil triângulos) e `tools/blender/build_architecture.py` (pilar, contraforte, portal, poste, barreiras, caixas e blocos, ~12 mil triângulos ao todo). Originais do projeto; texturizados com os materiais acima.
