## Radar auxiliar do Relé Tangente

**Roof Radar**, de **Quaternius**, do [Ultimate Space Kit listado no Sketchfab](https://sketchfab.com/3d-models/ultimate-space-kit-84c108ff2bcf4d4cbf2adff74a942822). Licença [CC0](https://quaternius.com/packs/ultimatespacekit.html), corroborada na [página do modelo do autor](https://poly.pizza/m/V7XQDxF8JC). O modelo foi obtido na [edição GLB do OpenGameArt](https://opengameart.org/content/ultimate-space-kit-by-quaternius) e posicionado no Relé Tangente com pedestal e colisões próprios; ver [procedência](assets/thirdparty/quaternius_space/README.md). Esse kit é distinto da coleção MotionStreamStudios.

## APOLLO · estação de manutenção do Bastião Órion

**APOLLO — Modular Space Station Collection, Collection 01**, de **RBGamedesign (2026)**. [Godot Asset Store](https://store.godotengine.org/asset/rbgamedesign/apollo-collection-01/) · [página do autor](https://rbgamedesign.itch.io/apollo-collection-01) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Peças selecionadas da edição Godot foram reposicionadas e importadas com texturas otimizadas para o cenário do NOVA. Colisões, integração de iluminação e terminal são do projeto; não foram adicionados os scripts de demonstração do pacote. O ZIP oficial de origem corresponde byte a byte ao anexo verificado do repositório. [Crédito completo, alterações e licença](assets/thirdparty/apollo_orion/ATTRIBUTION.md).

## Rampas do Zênite e do Assalto

**Metal Plate**, de **Rob Tuytel**, via [Poly Haven](https://polyhaven.com/a/metal_plate), [CC0 1.0](https://polyhaven.com/license). Albedo ajustado para o grafite do NOVA, normal OpenGL e ARM em 1K, com escala física e mipmaps. As grelhas decorativas e as colisões não foram alteradas.

## Trilha da Estação Aurora

**Electric City**, partes 1 e 2 (exploração e combate), de **Tsorthan Grove**: [arte original e downloads no OpenGameArt](https://opengameart.org/content/electric-city). O projeto conserva o crédito do autor e o [aviso CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) indicado na descrição original; a ficha atual também indica CC0. As gravações foram convertidas para Ogg Vorbis, com redução de volume na faixa de combate e transições feitas no Godot. Não usamos o pacote Medieval Fantasy Combat 1 como arquivo redistribuível.

### Trilha dos mundos

- A Estação Limiar e a zona urbana Helix recebem **Limiar Lights**. A Fronteira usa **Electric City** (exploração); a Bacia de Argyre, em Marte, usa **Red Horizon**. **Limiar Lights** e **Red Horizon** são composições sonoras originais da NOVA, sintetizadas localmente sem amostras externas. A fonte reproduzível está em `tools/assets/compose_world_ambient.py`. O trecho de Theodore Kerr continua reservado ao trânsito orbital.
- A faixa de combate autorizada é **Electric City**, parte 2, já usada nas missões. As cenas de missão continuam com a própria mixagem. A transição é feita no jogo; as gravações não são distribuídas como biblioteca.

## Estação Aurora · peças modulares

A Estação Aurora usa peças selecionadas do [Modular Sci-Fi MegaKit Standard](https://quaternius.com/packs/modularscifimegakit.html), de Quaternius, sob **CC0 1.0**. O arquivo de origem foi obtido no [upload do autor no OpenGameArt](https://opengameart.org/content/modular-sci-fi-megakit), com License_Standard.txt confirmado no ZIP. A montagem das salas, colisões, iluminação, placas da NOVA, acesso e missão são adaptações do projeto; o ZIP inteiro, as edições pagas e o APOLLO não foram incorporados nesta etapa. Ver [procedência do subset](assets/thirdparty/quaternius_megakit/ATTRIBUTION.md).

## Mix de armas e ambiência da estação

Amostras de disparo da [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), de Ben Jaszczak, Brian Nelson, Kevin Heras e Matthew Nanney, sob CC0 1.0. Os 18 cortes foram editados e normalizados para o jogo; ver [créditos e download do pacote](assets/audio/ordnance/README.md). Órion usa agora um laço tonal original discreto, sem ruído de vento/mar; o zumbido localizado da esfera não foi alterado.

## Katana Carmesim · NOVA 0.3.15

Adaptação para Godot do modelo [Crimson Katana](https://sketchfab.com/3d-models/crimson-katana-28eeda0e118744f2bcd0e320a2330ce8), de Dari (@dariiiii), com a identificação [CC BY 4.0](https://api.sketchfab.com/v3/models/28eeda0e118744f2bcd0e320a2330ce8) na API do distribuidor. Preservadas malha e UV; feitas normalização da escala, orientação e redução dos mapas para Android. Som de corte e impacto original do NOVA. O GLB derivado é incorporado ao jogo e não segue como ativo avulso no ZIP de fontes.

## Movimento inimigo e materiais · 0.3.14

O Lobo Ceifador preserva a geometria original adaptada. Material triplanar usa Metal Plate 02 de Rob Tuytel ([Poly Haven, CC0](https://polyhaven.com/a/metal_plate_02)), com albedo, normal, rugosidade e metal. Cíclope e Scolitex preservam os clipes licenciados de repouso; ciclos adicionais nos esqueletos são originais do NOVA.

## Planícies de Vidro · 0.3.14

Derivados de vegetação e pedras dos ZIPs fornecidos, com créditos e licenças em [assets/earth/ATTRIBUTION.md](assets/earth/ATTRIBUTION.md). Perfis de áudio da NOVA usam o pacote Sci-fi Sounds do Kenney (CC0) com a licença original em [assets/audio/kenney/LICENSE.txt](assets/audio/kenney/LICENSE.txt).

## Panorâmica do Observatório · 0.3.13

Textura original do NOVA, criada com geração de imagem para este projeto, reamostrada para 2048 × 1024 e corrigida no encontro horizontal. O horizonte anterior foi preservado no repositório, mas não é mais carregado no Bastião. Não usa mapas, modelos ou arte copiados de Destiny.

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
| Figurante do lobby (derivado do robô do jogador acima: 7 malhas unidas em uma, sem material, simplificada de 10,8 mil para 3,2 mil triângulos no Blender; esqueleto e animações iguais) | Juan Linietsky, Fernando Miguel Calabró (Godot TPS Demo) | https://github.com/godotengine/tps-demo (`player/`) | CC-BY 3.0 | 2026-11-27 | `res://assets/models/hub/hub_figurant.glb` (`tools/blender/build_hub_figurant.py`), `world/hub/hub_figurant.gd` |
| Amostras de som `blaster.ogg`, `blaster_repeater.ogg`, `enemy_hurt.ogg`, `enemy_destroy.ogg`, `weapon_change.ogg`, `land.ogg` (cópias sem alteração em `tools/audio/sources/kenney_starter_kit_fps/`, com o README e o LICENSE originais; SHA-256 registrados em `docs/referencias/audio_armas.md`) | Kenney (kenney.nl) — Starter Kit FPS | https://github.com/KenneyNL/Starter-Kit-FPS (baixado de `https://raw.githubusercontent.com/KenneyNL/Starter-Kit-FPS/main/sounds/<arquivo>`; ramo `main` em 2026-11-21 — o hash do commit não pôde ser lido: API e páginas do GitHub bloqueadas pelo proxy) | **CC0 1.0** para os assets ("Assets included in this package (2D sprites, 3D models and sound effects) are CC0 licensed", `README.md` do kit); código do kit sob MIT (não usado) | 2026-11-21 | Matéria-prima (transientes, estalos, mecânica, impactos) do pacote `res://assets/audio/sfx/weapons/nemesis_vortex/` — transformações: mixagem a mono, reamostragem 48 kHz, recortes, mudança de altura, filtros, envoltórias, saturação, reverb, mistura com camadas sintetizadas |
| Malha base humana MakeHuman hm08 (`3dobjs/base.obj`) e 31 alvos de forma (`targets/macrodetails/*` homem jovem/musculoso/proporções; rosto: `head-square`, `chin-*`, `cheek-*`, `eyebrows-*`, `nose-*`, `mouth-*`, `neck-*`, `eye-height2`) — cópias sem alteração, comprimidas com gzip, em `tools/blender/data/makehuman/` (com `LICENSE.ASSETS.md` e `LEIA-ME.md`); só DADOS, nenhum código do MakeHuman (AGPL) | MakeHuman Team / Data Collection AB, Joel Palmius, Jonas Hauquier (alvos originais de Manuel Bastioni) | https://github.com/makehumancommunity/makehuman (`makehuman/data/...`, ramo `master`, via raw.githubusercontent.com) | **CC0 1.0** — cabeçalho de cada arquivo ("explicitly released as CC0 in september 2020") e `LICENSE.md` do repositório (malha base, alvos, texturas e roupas = CC0) | 2026-11-27 | Base do protagonista v3 (`tools/blender/nova_human.py` → `build_protagonist.py`): cabeça, traje e luvas de `res://assets/models/characters/nova_protagonist.glb`, depois de moldada, reposicionada, reduzida e pintada por código (pele, olhos, cabelo e barba são originais do NOVA, `tools/blender/nova_face.py`) |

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
| `hub_orion_ambience`, `hub_sphere_hum` (ambiência do lobby: cidade/vento/naves ao longe/sinos; zumbido da esfera) | `tools/generate_hub_audio.py` (síntese: drones, ruído marrom filtrado, varreduras, sinos; laço sem emenda) | Original do projeto | `res://assets/audio/ambience/` — `world/hub/hub_ambience.gd` |
| Texturas do lobby `planet_disc`, `city_profile`, `foliage_cards`, `sky_nebula`, `puddle_mask`, `banner_nova` | `tools/generate_hub_textures.py` (ruído procedural, numpy) | Original do projeto | `res://assets/textures/hub/` — céu, folhagem, piso e estandartes do Bastião Órion |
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
| Starter Kit FPS (modelos de blaster e drone voador, sons, sprites) | https://github.com/KenneyNL/Starter-Kit-FPS (Kenney) | Código e pacote: licença MIT (`LICENSE.md`); modelos e sprites declarados CC0 no `README.md` do kit | **Não usado.** O estilo é caricato e colorido (cores chapadas, ~600 triângulos), incoerente com a direção sci-fi escura do NOVA; recolorir o atlas não resolveria a forma. **Fase 02.4:** os modelos continuam fora; só 6 **sons** (CC0) passaram a ser usados como matéria-prima do pacote da Vórtice Nêmesis (ver tabela de terceiros) |
| Material Testers (texturas de rocha, alumínio, tijolo) | https://github.com/godotengine/godot-demo-projects (`3d/material_testers`) | Repositório sob MIT, mas **sem a origem de cada textura registrada** | **Não usado.** Origem das texturas não verificável |
| Poly Haven, ambientCG, Kenney.nl, Quaternius, OpenGameArt | sites oficiais | CC0 (em geral) | **Inacessíveis a partir do ambiente de desenvolvimento** (bloqueados pela rede); nada foi baixado |

Quando um recurso de terceiros for adequado e acessível, ele entra na tabela "Recursos de terceiros registrados" com nome, autor, URL, licença e data.


## Modelos feitos no Blender (Fase 02.3)

Gerados por script no Blender 5.2 (pacote oficial `bpy`, modo headless): `tools/blender/build_weapon.py` (Pulso Zéfiro, 7 peças, ~6,7 mil triângulos) e `tools/blender/build_architecture.py` (pilar, contraforte, portal, poste, barreiras, caixas e blocos, ~12 mil triângulos ao todo). Originais do projeto; texturizados com os materiais acima.


## Arma Vórtice Nêmesis e pacote de áudio de armas (Fase 02.4)

| Recurso | Origem | Licença | Usado em |
|---|---|---|---|
| Modelo da arma **Vórtice Nêmesis** (`nemesis_vortex`), 10 peças OBJ (~8,2 mil triângulos): corpo, estrutura, cano/acelerador, coronha, empunhadura, mira, filetes, núcleo, cartucho e janela do cartucho | `tools/blender/build_weapon_nemesis.py` (Blender 5.2 headless). Desenho ORIGINAL do NOVA; inspiração só de "sensação" (arma exótica cósmica), sem copiar silhueta, malha, textura ou imagem de jogo algum — ver `docs/referencias/arma_nemesis.md` | Original do projeto | `res://assets/models/weapons/nemesis_*.obj`, `res://weapons/models/nemesis_vortex_model.tscn` |
| Materiais `weapon_nemesis_shell`, `weapon_nemesis_frame`, `weapon_nemesis_steel` (PBR) | gerados pelo mesmo script. `shell`: albedo perolado ORIGINAL (`assets/materials/weapon_nemesis_shell_albedo.png`, procedural, numpy, semente fixa) com normal/ORM `tile_painted_gun_metal`; `frame` e `steel`: texturas `tile_steel`/`tile_painted_gun_metal` da Godot TPS Demo (CC-BY 3.0, tabela de terceiros acima) | Original + CC-BY 3.0 (texturas) | `res://assets/materials/weapon_nemesis_*.tres` |
| Materiais emissivos `weapon_nemesis_glow`, `weapon_nemesis_core`, `weapon_nemesis_cell` (violeta, violeta-núcleo, ciano; sem textura, cor saturada) | `tools/blender/build_weapon_nemesis.py` | Original do projeto | filetes, núcleo e cartucho da Nêmesis |
| Pacote de som da Nêmesis em `res://assets/audio/sfx/weapons/nemesis_vortex/`: `fire_1`..`fire_4`, `fire_energy_1`..`fire_energy_2`, `impact_projectile_1`..`impact_projectile_2`, `impact_metal_1`..`impact_metal_3`, `impact_enemy_1`..`impact_enemy_3`, `reload_start`, `reload_mid`, `reload_end`, `equip`, `dry_fire` (WAV mono 16 bit 48 kHz; QOA no Godot) | `tools/audio/build_weapon_sounds.py`: **obra derivada** — design sonoro em camadas que combina as amostras CC0 do Kenney Starter Kit FPS (tabela de terceiros) com camadas sintetizadas originais (sub/thump, corpo de ruído saturado, estalo, energia com harmônicos, ressonâncias metálicas, cauda de reverb). Semente fixa | Original do projeto (com material CC0, que não exige atribuição; creditado mesmo assim) | conjunto de sons da arma `nemesis_vortex` (integração na onda 2) |
| Script de captura `tools/capture_weapon.gd` e imagens `docs/capturas/fase02_4/arma_*.jpg`, `antes_zefiro_*.jpg`; espectrograma `docs/capturas/fase02_4/audio_espectrograma.png` | capturas reais do Godot 4.7 (renderizador mobile, lavapipe) e gráfico do matplotlib | Original do projeto | documentação |

## Protagonista do NOVA (Fase 02.4)
- **Modelo, rig, animações e texturas**: original do Projeto NOVA, gerado por script em `tools/blender/build_protagonist.py` (Blender 5.2.4 via `bpy`), 2026-11-21. Texturas procedurais próprias (`assets/textures/protagonist/`, criadas com numpy no mesmo script). Nenhum recurso de terceiros.
- **Uso**: `assets/models/characters/nova_protagonist.glb`, materiais `assets/materials/protagonist_*.tres`. Licença: a do projeto.
- **Referências**: pesquisadas só como inspiração temática, sem cópia de modelo, textura ou imagem (ver `docs/referencias/protagonista.md`).

## Tela de entrada e menu (Fase 3, A1)
- **Montserrat (fonte variável, subconjunto latino)** — The Montserrat Project Authors, https://github.com/JulietaUla/Montserrat, obtida de https://raw.githubusercontent.com/google/fonts/main/ofl/montserrat/Montserrat%5Bwght%5D.ttf em 2026-11-26. Licença: **SIL Open Font License 1.1** (uso comercial e modificação permitidos; sem nome reservado). Arquivos: `assets/ui/title/fonts/Montserrat-Latin.ttf` e `OFL.txt`. Uso: tela de entrada e menu.
- **Arte de fundo da tela de entrada** — derivada da arte do próprio dono do projeto (`docs/referencias/imagens/ref1_tela_entrada.png`): textos gravados removidos por inpainting, ampliação, recortes e máscaras por `tools/ui/build_title_assets.py`. Logotipo NOVA, estrela, órbita, emblema e ruído: originais, gerados por script.


### Refinamento Android: acabamento de personagens e armas (CC0)

- [ambientCG Fabric036](https://ambientcg.com/view?id=Fabric036) e [Leather001](https://ambientcg.com/view?id=Leather001), Lennart Demes: mapas reduzidos para as roupas, o couro e a armadura dos vendedores/Guarda. [Proveniência e hashes](assets/thirdparty/nova_people/ATTRIBUTION.md).
- [ambientCG Metal012](https://ambientcg.com/view?id=Metal012), Lennart Demes: mapas normais e de rugosidade no catálogo Aurora. [Proveniência e hashes](assets/materials/refinamento_aurora/ATTRIBUTION.md).
- Os mapas foram distribuídos pela ambientCG sob [Creative Commons CC0 1.0](https://docs.ambientcg.com/license/).


### NOVA · feedback de disparo e recarga · dezembro de 2026

- [Kenney Particle Pack](assets/vfx/kenney_particle_pack/ATTRIBUTION.md): quatro texturas de efeitos de disparo e impacto, CC0.
- [Quaternius Universal Animation Library](assets/animations/quaternius_reload/ATTRIBUTION.md): amostras de movimento de recarga portadas do clipe `Pistol_Reload`, CC0.

### NOVA · couro e trama das luvas

- [Leather 001](https://ambientcg.com/view?id=Leather001) e [Fabric 038](https://ambientcg.com/view?id=Fabric038) da ambientCG, [CC0 1.0](https://docs.ambientcg.com/license/): albedo, normal OpenGL e rugosidade. [Proveniência e hashes dos arquivos](assets/thirdparty/nova_gloves/ATTRIBUTION.md).

### Acabamento NOVA em primeira pessoa

- **Luvas:** [Leather001](https://ambientcg.com/view?id=Leather001) e
  [Fabric038](https://ambientcg.com/view?id=Fabric038), ambientCG, CC0. Mapas,
  alterações e licença em `assets/thirdparty/nova_gloves/ATTRIBUTION.md`.
  A base humana MakeHuman continua a mesma; costuras, reforços, poses e rig do
  equipamento são do NOVA.
- **Armas:** [Metal037](https://ambientcg.com/view?id=Metal037) para Lúmen e
  Vórtice, [PaintedMetal001](https://ambientcg.com/view?id=PaintedMetal001)
  para os outros cinco modelos e o acabamento da Íon Vestígio. São materiais
  CC0 com adaptação, não modelos de terceiros. Ver
  `assets/materials/nova_field_forge/ATTRIBUTION.md` e
  `assets/materials/atelier_finish/ATTRIBUTION.md`.
- **Partículas:** [Smoke Particles](https://kenney.nl/assets/smoke-particles)
  e [Particle Pack](https://kenney.nl/assets/particle-pack), Kenney, CC0. As
  licenças e as origens acompanham as pastas
  `assets/vfx/kenney_smoke_particles/` e `assets/vfx/kenney_shot_profiles/`.

**Segunda revisão das luvas FPS:** [Leather038](https://ambientcg.com/view?id=Leather038)
escaneado e [Fabric038](https://ambientcg.com/view?id=Fabric038) da ambientCG
([CC0](https://docs.ambientcg.com/license/)), extraídos dos pacotes 2K oficiais
para mapas 1K. [SHA-256 e processo](assets/thirdparty/nova_gloves/ATTRIBUTION.md).

### Vista orbital da Terra

- **Blue Marble: Next Generation / Equirectangular Projected Earth for “LARGEST”** (`assets/textures/travel/earth_blue_marble.webp`). Mapa do [NASA Scientific Visualization Studio](https://science.nasa.gov/svs/equirectangular-projected-earth-for-largest-2/), visualização de Greg Shirah (NASA/GSFC), dados Blue Marble de Reto Stöckli (NASA/GSFC) e composição de nuvens do Climate Prediction Center. A imagem original `flat_earth03.jpg` (2048 × 1024) foi convertida para WebP. Uso segundo as [orientações do NASA SVS](https://science.nasa.gov/svs/svs-help/); sem logotipos ou sugestão de endosso. Projeção esférica, iluminação e movimento feitos no NOVA.

### Óculo companheiro

O companheiro reaproveita o GLB Óculo Explorador e o ciclo de repouso que já
estavam no projeto. A base da malha vem do Sci‑Fi Essentials Kit de Quaternius
([licença CC0 incluída](assets/models/enemies/terra_oculo/LICENSE.txt)); montagem,
aparência adaptada e lógica de voo seguem a identidade do NOVA. Não importa um
novo modelo nem usa arte de Destiny.

### Paletas exclusivas de áudio das armas

As paletas usam seleções de [Interface Sounds](https://kenney.nl/assets/interface-sounds) e [Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds) de Kenney (CC0 1.0), gravações CC0 da The Free Firearm Sound Library e efeitos originais do NOVA. Os disparos do Pulso Zéfiro e da Vórtice Nêmesis têm lasers do pacote Sci-Fi Sounds (CC0) e varreduras do NOVA; as cinco armas balísticas usam tomadas reais sem camada eletrônica. As [fontes, downloads, hashes, licenças e receita de montagem estão registrados](assets/audio/sfx/weapons/README.md).

### Reconstrução espacial Snapdragon GSR 1
Adaptação do shader oficial Qualcomm Innovation Center, Inc. para o pipeline
Godot, com licença BSD-3-Clause reproduzida em
[assets/thirdparty/snapdragon_gsr/LICENSE.txt](assets/thirdparty/snapdragon_gsr/LICENSE.txt).

### Adereços e vegetação da Bastilha e da Terra

- **Lowpoly Cupboard – Game Ready**, de **Rashad Ibrahimli** ([modelo original](https://sketchfab.com/3d-models/lowpoly-cupboard-game-ready-d7eaf8b1135a4c17a41953b093f9bb93)), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Usado como armário de serviço na Bastilha 17. Escala, pivô, colisão e texturas PBR ajustados para o NOVA.
- **Coniferous Shrub**, de **Dari**, extraído do [Coniferous Forest Assets Pack](https://sketchfab.com/3d-models/coniferous-forest-assets-pack-240ce9cf0ad3474f809a59f9446e63cd), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Sub-bosque na Terra. Seleção de malhas, pivô, texturas e recorte alfa adaptados ao Godot.

### Batedor da Bastilha e afloramentos da Crista Leste

- **City Soldier (outdated)**, de **buh** ([Sketchfab](https://sketchfab.com/3d-models/city-soldier-outdated-636b5a7c7e0c400abda269ba382f3252)), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Malha e texturas do Batedor da Bastilha. O NOVA removeu o armamento incorporado e objetos auxiliares, adaptou os materiais para Android e criou os ciclos de patrulha e combate no esqueleto do modelo. O protagonista não usa este modelo.
- **Stone Pack**, de **ashkan.fancy** ([Sketchfab](https://sketchfab.com/3d-models/stone-pack-f3e0a67b9ca243b09119177649f21e17)), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Duas rochas selecionadas, com geometria, atlas de texturas, escala e colisão ajustados para a Crista Leste.

### Samambaias da Trilha da Neblina

- **Fern 02**, de **Rico Cilliers** (modelagem) e **Rob Tuytel** (escaneamento), [Poly Haven](https://polyhaven.com/a/fern_02), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Variante A, com seleção de malha, atlas de materiais e recorte de folhas adaptados para a distribuição em lotes do NOVA.

### Fio Boreal

- **Sci-Fi Energy Sword**, da **Mint**, [modelo original](https://mint.gg/free-3d-models/sci-fi-energy-sword), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Escala, orientação, materiais, emissão e encaixe de câmera adaptados no NOVA; ícone renderizado do modelo. Não substitui a Katana ou a adaga.

### Distrito Hélix — arquitetura urbana

**low poly futuristic city assets**, de **niko-3d-models (Guillaume Bolis)**, [página oficial](https://niko-3d-models.itch.io/low-poly-futuristic-city-assets). O autor autorizou o uso em jogos, inclusive comerciais, na [resposta original](https://itch.io/post/609466). Seis malhas arquitetônicas foram selecionadas do Blender original; escala, materiais PBR/emissivos, composição, rua e colisões adaptadas no NOVA. Os arquivos-fonte do pack não são redistribuídos.

### Feedback de interface, Estação Aurora e trânsito orbital

- **Free SCI-FI UI Sound Effects Pack**, de **Hove Audio** ([página e permissão de uso comercial](https://hoveaudio.itch.io/free-sci-fi-ui-sound-effects-pack#comments)). Os sons `Click_2`, `Click_Combo_2_High` e `Click_Pitched_Down_High_Pass` foram recortados e ajustados para o NOVA; o pack original não é redistribuído.
- **Free Cinematic Sound Effects / Designed Series**, de **Gregor Quendel** ([página oficial](https://gregor-quendel.itch.io/free-cinematic-sound-effects), [confirmação do autor](https://itch.io/post/12827983)). A EULA incluída permite adaptar sons individuais e usá-los incorporados em jogos, não como biblioteca avulsa. `Designed Mecha – Elements – Mechanism 01` e `Designed Sci-Fi – Science_07` foram convertidos para Ogg mono, com filtros, fades e volume adaptados para os dispositivos da Estação Aurora.
- **Space Stations / Station 02**, de **Viktor Hahn** ([página oficial](https://v-ktor.itch.io/space-stations)), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Estação de fundo do trânsito orbital; geometria e texturas originais reduzidas e convertidas para GLB PBR.
- **Texture Pack: Scifi 01 / Scifi_Panels_05**, de **Julio Sillet (JulioVII)** ([página oficial](https://juliovii.itch.io/scifipk01)), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Quadrante B‑32 recortado, redimensionado e com AO/rugosidade/metálico agrupados; acabamento da placa do reator.
- **Status FX – Godot 3D Effects**, de **Binbun** ([página oficial](https://binbun3d.itch.io/status-fx)), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). A matemática do shader de listras da edição Free foi adaptada para o halo e as faixas do Véu. Não foram instalados scripts executáveis do pacote.
- **Sci-Fi Weapon Shots SFX [Free/CC0]**, de **lentikula** ([página oficial](https://lentikula.itch.io/sci-fi-weapon-shots-sfx-freecc0)), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). `Laser Pistol 4` foi recortado e misturado a uma tomada do Pulso Zéfiro; `Laser Rifle 5` foi adaptado como camada curta de energia da Vórtice Nêmesis. Gravações balísticas e vozes do mix foram preservadas.

- **Space Station Kit 1.0**, de **Kenney** ([página oficial](https://kenney.nl/assets/space-station-kit), [arquivo publicado pelo autor](https://opengameart.org/content/space-station-kit)), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Três peças e um mapa de cores originais compõem os dutos de alimentação e retorno na galeria de serviço da Estação Aurora.

- **Space Ambient Theme** (`ScifiAmbient.wav`), de **Theodore Kerr** ([fonte](https://theodore-kerr.itch.io/sci-fi-space-ambient-theme), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). Trecho adaptado para o trânsito orbital: recorte, fades e compressão Ogg.

### Marte — guarnição da Fenda Rubra

- **3D Aliens Pack**, de **Polyy.AI** ([fonte oficial](https://polyyai.itch.io/3d-aliens-pack), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)). Modelos *Alien Scout* e *Alien Soldier* adaptados para o Vigia de Hélio e o Semeador de Sílex. Geometria, pesos e esqueleto originais; cinco clipes por modelo, mapas PBR redimensionados e anexos/animações de combate feitos no NOVA. O pacote original não é redistribuído.

- **20 CC0 Planets / 14.png**, de **Wisedawn** ([página oficial](https://wisedawn.itch.io/20-cc0-planets), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)). Recorte, saturação e WebP de 256 px para o ícone marciano na carta orbital. A animação de voo usa o shader próprio do NOVA.


### Arsenal A1MERCet e céu fotográfico Ultra

- **A1MERCet**: [Challenger](https://a1mercet.itch.io/sci-fi-challenger), [HitPoints](https://a1mercet.itch.io/sci-fi-weapon-hitpoints), [Point](https://a1mercet.itch.io/sci-fi-weapon-point) e [Codreanu](https://a1mercet.itch.io/sci-fi-weapon-codreanu), cada modelo sob [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) conforme as páginas oficiais. Adaptamos escala, orientação, materiais PBR, carregadores, encaixes, poses de câmera, ícones e fotos de bancada. As cenas de estúdio e arquivos Blender originais não são redistribuídos. Sons são reutilizações das bibliotecas do próprio NOVA.
- **AllSky Free Godot Edition — Overcast Low**, de **Richard Whitelock / Distant Lantern** ([página oficial](https://distantlantern.itch.io/allsky-free-godot-edition), [licença MIT dos autores](https://github.com/rpgwhitelock/AllSkyFree_Godot/blob/634f1481a8c72451c818b983c6964b9267c70e59/LICENSE)). Panorama 4096 × 2048 convertido para WebP sem perdas, usado em Céu fotográfico + Ultra na Terra. A licença e a atribuição acompanham o jogo.

### Instalações marcianas

- **Texture Pack: Scifi 02**, de **Julio Sillet (JulioVII)** ([fonte e licença CC-BY declarada pelo autor](https://juliovii.itch.io/ftp-scifi-02)). Os painéis 07 e 14 foram adaptados de 4K para o acabamento da rampa, das soleiras e das escotilhas de Marte, com mapas de cor, normal OpenGL e canais de oclusão/rugosidade/metallic agrupados. Não inclui o pacote original.
- **Free CC0 3D Sci-fi Props / Control Panel**, de **3dmodelscc0** ([fonte oficial](https://3dmodelscc0.itch.io/free-cc0-scifi-props), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)). Console de pressão do Habitat Argyre, com geometria original, mapas PBR e normal convertida para OpenGL. Elemento visual, não um terminal de missão. O conjunto nativo já incluído no Convés de Apoio também fornece o gerador térmico do Relé 17, o banco de descontaminação do Habitat Argyre e o cilindro de reserva do Abrigo 06, com as texturas nativas compartilhadas e colisões simples NOVA.

- **Polyy.AI / Alien Enforcer**, do [3D Aliens Pack](https://polyyai.itch.io/3d-aliens-pack), CC0 1.0. Terceiro modelo usado em Marte: o Tecelão da Poeira preserva esqueleto, malha e mapas originais adaptados; a animação Hand Over foi aproveitada no gesto de conjuração. O campo violeta e as regras de combate são originais do NOVA.

### Equipamento dos inimigos marcianos

O Projetor de Hélio reutiliza o **Codreanu**, de **A1MERCet** ([página original](https://a1mercet.itch.io/sci-fi-weapon-codreanu), CC0 1.0); a Lâmina de Sílex reutiliza a malha **Sci-Fi Energy Sword**, da **Mint** ([página original](https://mint.gg/free-3d-models/sci-fi-energy-sword), CC0 1.0). As variantes marcianas ajustam escala, encaixe na mão e cor emissiva mantendo as malhas, UV e mapas texturizados existentes. A emissão do Vigia e o projétil nascem no marcador da arma. Nenhum arquivo visual duplicado no APK; variantes NPC não alteram as armas do jogador.

## Biblioteca nativa para instalações de missão

- **APOLLO Collection 01**, RBGamedesign (2026), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Originais obtidos na [Godot Asset Store](https://store.godotengine.org/asset/rbgamedesign/apollo-collection-01/), com SHA-256 idêntico ao anexo do projeto. Dos 66 GLBs, o NOVA separou a geometria e as imagens em glTF sem reduzir resolução nem alterar pixels. Imagens iguais por SHA-256 são compartilhadas e nenhum script original foi executado ou incorporado. Licença no APK e originais identificados em `assets/thirdparty/apollo_native/MANIFEST_NATIVE.json`.
- **Modular Sci‑Fi MegaKit — Standard**, Quaternius, [CC0](https://creativecommons.org/publicdomain/zero/1.0/). [Arquivo original Standard](https://opengameart.org/content/modular-sci-fi-megakit), 191 modelos glTF únicos. Os 21 PNGs nativos (20 de 2048² e um de 2000²) substituem atlas reduzidos. A variante gratuita não equivale às edições Pro ou Source. Um URI de buffer de decal foi corrigido sem alterar bytes de geometria.
- **3D Aliens Pack**, Polyy.AI, [CC0](https://creativecommons.org/publicdomain/zero/1.0/). [Pacote oficial](https://polyyai.itch.io/3d-aliens-pack), 16 GLBs originais, com 20 clipes nativos cada, preservados byte a byte em `assets/thirdparty/polyy_native`. Clipes originais incluem repouso, gestos e flutuação. Papéis/combates de missão são do NOVA.
- **Kenney Space Station Kit 1.0**, [Kenney](https://kenney.nl/assets/space-station-kit), CC0. Originais oficiais de [OpenGameArt](https://opengameart.org/content/space-station-kit). 97 GLBs copiados byte a byte com o arquivo de licença original. Layouts físicos, montagem e objetivos pertencem ao NOVA.
- **Day Sky HDRI 054 A**, [ambientCG](https://ambientcg.com/view?id=DaySkyHDRI054A), CC0. Par EXR HDR e JPEG tonemapeado original em 4K recuperado do ZIP oficial, idêntico ao anexo (SHA-256 `19fd33660839a003263ae35b808011d39982be43207a24a30d3dc309547bb3de`).
- **Fern 02**, Rico Cilliers e Rob Tuytel via [Poly Haven](https://polyhaven.com/a/fern_02), CC0. Quatro malhas originais separadas por nó; cor e recorte alfa unidos sem reduzir as dimensões originais de 4096 px desta edição. Normal OpenGL e ARM mantidos.

### Fronteiras da Terra e de Marte

- **Modular Sci-Fi MegaKit Standard**, Quaternius, CC0 1.0. Quatro modelos nativos recuperados do ZIP verificado para o Estuário, Estufa e Espinha Norte: Column Metal Support Curve, Prop Fan Small, Prop Rail Round Big, Short Wall Dark Metal 2 Straight. Os buffers de malha são os originais; os materiais usam os atlas compartilhados da seleção Standard. Consulte o [manifesto e licença](assets/thirdparty/quaternius_megakit/ATTRIBUTION.md).
- **3D Aliens Pack**, Polyy.AI, CC0 1.0. O GLB nativo de caçador e o de saqueador do conjunto já presente foram integrados aos grupos de Argyre. Lógica de proximidade, efeitos e combate pertencem ao NOVA.
