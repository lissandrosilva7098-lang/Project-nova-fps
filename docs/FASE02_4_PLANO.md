# Fase 02.4 — plano e contrato da equipe (coordenador)

Ponto de partida: commit `e9865d4` (equipe configurada). Branch: `claude/nova-fase-02-4-540dd9`.
Objetivo: mouse e controle corretos, protagonista novo (capacete de lobo, capa), arma nova no lugar da Pulso Zéfiro, áudio de arma de qualidade e iluminação melhor — sem iniciar a próxima fase de conteúdo.

## Ondas (dependências)
| Onda | Tarefa | Agente | Pode editar (dono nesta tarefa) |
|---|---|---|---|
| 1A | Mouse (captura real, cursor, foco, mira) + controle (Android → ações, diagnóstico em tempo real) | `gameplay-combate` | `core/input/**`, `ui/debug/**`, `ui/pause/**`, `ui/settings/**` (só o necessário para entrada), `ui/main_menu/**` (só cursor/foco), `docs/ENTRADA.md`, `tests/cases/test_fase02_4_input.gd` |
| 1B | Protagonista original (pesquisa, Blender, rig, capa, animações) | `arte-3d-assets` | `tools/blender/build_protagonist.py` (novo), `tools/blender/nova_bpy.py` (só acréscimos), `assets/models/characters/nova_protagonist*`, `assets/materials/protagonist_*.tres`, `characters/**`, `docs/PIPELINE_3D.md` (seção própria), `docs/referencias/protagonista.md`, `tests/cases/test_fase02_4_protagonist.gd` |
| 1C | Arma nova (pesquisa, Blender) + pacote de áudio | `arte-3d-assets` | `tools/blender/build_weapon_nemesis.py` (novo), `assets/models/weapons/nemesis_*`, `assets/materials/weapon_nemesis_*.tres`, `weapons/models/nemesis_vortex_model.tscn`, `tools/audio/**` (novo), `assets/audio/sfx/weapons/**` (novo), `ASSET_CREDITS.md`, `docs/referencias/arma_nemesis.md`, `tests/cases/test_fase02_4_weapon_assets.gd` |
| 1D | Iluminação e apresentação | `mundo-mapas-missoes` | `tools/generate_arena.py`, `world/**`, `resources/definitions/graphics_presets/**`, `docs/capturas/fase02_4/luz_*`, `tests/cases/test_fase02_4_lighting.gd` |
| 2A | Integração: arma nova como inicial, conjunto de sons por arma, VFX, arma nas mãos (FPS e TPS), animações do protagonista ligadas ao jogador | `gameplay-combate` | `weapons/*.gd`, `weapons/data/**`, `weapons/effects/**`, `resources/definitions/weapons/**`, `audio/**`, `player/**`, `camera/**`, `combat/**`, `ui/hud/**`, `tests/cases/test_fase02_4_weapon.gd` |
| 2B | Compatibilidade: inimigos × novo jogador (alvo, altura, colisão), impacto em inimigo com o conjunto de sons da arma | `inimigos-ia-progressao` | `enemies/**` (lógica), `resources/definitions/enemies/**`, `tests/cases/test_fase02_4_enemies.gd` |
| 3 | Validação completa, capturas, desempenho, CI | `qualidade-otimizacao` | `tests/**` (revisão), `tools/capture_*.gd`, `tools/measure_arena.gd`, `.github/workflows/**`, `docs/RELATORIO_VALIDACAO.md` |

Ondas 1A–1D rodam em paralelo (worktrees separados, donos e arquivos diferentes). A onda 2 só começa com os modelos/sons da 1B/1C integrados. Só o coordenador faz commit no branch da sessão e push.

## Contrato de nomes
### Protagonista (1B entrega, 2A usa)
- Arquivo: `res://assets/models/characters/nova_protagonist.glb` (o `player_robot.glb` fica no repositório para reverter).
- Altura ~1,85 m em pé, pés na origem, olhando para **-Z** do Godot (mesma convenção do modelo atual, que hoje usa escala -0,92 no `BodyMesh`: o novo deve dispensar a escala negativa — documentar a transformação certa).
- Malhas separadas e nomeadas para personalização: `Helmet`, `Torso`, `Pauldron_L`, `Pauldron_R`, `Arms`, `Legs`, `Cape`, `Core` (núcleo de energia do peito, emissivo). Materiais próprios por peça (não um material único).
- Esqueleto `Skeleton3D` com ossos de mão `hand.R` e `hand.L` e um osso `weapon.R` (filho de `hand.R`) cuja orientação é a da arma: +Y do osso = para cima da arma, -Z = direção do cano (para `BoneAttachment3D`).
- Capa: cadeia de ossos `cape.<coluna>.<n>` (ex.: `cape.L.1..4`, `cape.C.1..4`, `cape.R.1..4`) pesada na malha `Cape`, para `SpringBoneSimulator3D` (Godot 4.4+) ou balanço procedural barato; nada de SoftBody.
- Animações (nomes exatos): `idle`, `idle_combat`, `walk`, `run`, `jump`, `air`, `fall`, `aim`, `shoot`, `reload`. Ciclos: `idle`, `idle_combat`, `walk`, `run`, `air`, `fall`, `aim`. `shoot` e `reload` podem ser de parte superior (ossos do tronco/braços apenas) para misturar com a locomoção.
- Orçamento: ≤ 14 mil triângulos, texturas ≤ 1024 px.

### Arma nova (1C entrega, 2A usa)
- Nome no jogo: **Vórtice Nêmesis** — id `nemesis_vortex` (original do NOVA; inspiração na sensação de "arma exótica cósmica", sem copiar silhueta/arquivos da Graviton Lance).
- Cena: `res://weapons/models/nemesis_vortex_model.tscn` com, na raiz `Node3D`, os nós: `Muzzle` (Marker3D na boca do cano, -Z = direção do tiro), `GripRight` e `GripLeft` (Marker3D onde as mãos seguram), `Core` (MeshInstance3D do núcleo emissivo, para pulsar no disparo), `Magazine` (peça que sai na recarga). Mesmas convenções da `zephyr_pulse_model.tscn` atual (conferir escala/orientação nela).
- Orçamento: ≤ 9 mil triângulos (1ª pessoa).
- Sons em `res://assets/audio/sfx/weapons/nemesis_vortex/` (WAV mono 16 bit, 44,1 ou 48 kHz, importados com compressão adequada a Android): `fire_1..fire_4` (disparo principal com variações), `fire_energy_1..2` (camada de energia/cauda), `impact_projectile_1..2`, `impact_metal_1..3`, `impact_enemy_1..3`, `reload_start`, `reload_mid`, `reload_end`, `equip`, `dry_fire`.
- O Pulso Zéfiro continua existindo como definição (não excluir sistemas); só deixa de ser a arma inicial.

## Restrições do ambiente (conferidas pelo coordenador)
- Rede: kenney.nl, opengameart.org, freesound.org, polyhaven.com e sonniss.com estão **bloqueados** pelo proxy (pedido de liberação recusado). Funcionam: `raw.githubusercontent.com`, `codeload.github.com`, PyPI e npm. Assets externos só por esses caminhos e com licença conferida no próprio pacote.
- Godot 4.7-stable: `/usr/local/bin/godot` (checksum conferido). Blender: `/tmp/claude-0/tools/blenv/bin/python` (bpy 5.2.4).
- Linha de base: suíte completa rodada pelo coordenador antes das mudanças (ver relatório final).
