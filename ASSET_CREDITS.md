## Guarda do Farol · 0.3.12

A inspeção do FBX confirmou 129 malhas, 754.636 vértices, uma malha com UV e zero materiais, imagens, ações ou armaduras. O modelo do jogo preserva a geometria simplificada de Megalord. A nova versão reúne as peças em três superfícies, projeta UVs e aplica uma redução de Metal Plate 02 de Rob Tuytel (Poly Haven, CC0), tecido e bronze. O rig e as seis animações são do projeto. O FBX original permanece na entrega privada.

## Horizonte natural de Órion

Qwantani Noon, fotografia Greg Zaal e processamento Jarod Guest, Poly Haven, CC0. Panorama estático reamostrado para 2048 × 1024, usado apenas na faixa do horizonte do lobby com mistura atmosférica. [Fonte](https://polyhaven.com/a/qwantani_noon) · [Licença](https://polyhaven.com/license).

## NOVA 0.3.7 · Arsenal, Véu e inimigos de Zênite

| Recurso e autor | Uso e adaptações | Licença e origem |
| --- | --- | --- |
| Knight in armor, Megalord | O sentinela usa o FBX enviado como Knighty. Malha simplificada e materiais ajustados para o jogo. | [Modelo e condições no CGTrader](https://www.cgtrader.com/free-3d-models/character/man/knighty-knight), licença Royalty Free. Distribuição no jogo. |
| WOLF REAPER, Megalord | O Lobo Ceifador usa uma das variantes de WW.fbx. Placas simplificadas e agrupadas por pata, metal e animação adaptados para o Android. | [Modelo e condições no CGTrader](https://www.cgtrader.com/free-3d-models/character/sci-fi-character/metal-wolf-fenrir), licença Royalty Free. Distribuição no jogo. |
| Fox, caminhada | Movimento de quatro articulações da animação Walk reaplicado às patas mecânicas. Rig e animação por Tomkranis, conversão por AsoboStudio e scurest. | [Fonte e créditos](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). |
| Modular Sci-Fi MegaKit, Quaternius | Cyclop e Scolitex extraídos dos FBXs do pacote, adaptados para surgirem na arena e no assalto. | [Quaternius](https://quaternius.com/packs/modularscifimegakit.html), CC0. |
| Invisible VFX for Godot, Vefects | Shader, material e ruído do envio utilizados no Véu espectral de dez segundos. | EULA original em `Vefects/Invisible VFX/LICENSE.txt`. Uso comercial integrado ao jogo, sem distribuição avulsa no ZIP de fontes. |
| Arsenal NOVA | Vésper S9, Lúmen P4, Meridiano R7, Caldeira M6 e Relé A3. Cinco malhas originais inspiradas na referência fornecida, com materiais e colimadores próprios. | Produção do projeto. |

O ZIP de fontes da release omite as malhas derivadas de Megalord e os recursos Vefects. A equipe encontra os arquivos integrados no repositório privado.

## Bastião Órion 0.3.6

| Origem | Aplicação no jogo | Adaptação e licença |
| --- | --- | --- |
| AssetSmithy, [5 Free Sci-Fi Spaceship & Station Textures](https://assetsmithy.itch.io/5-free-sci-fi-spaceship-station-textures-stylized-seamless-pbr-sampler) | Painted Hull Panels nas naves, Corridor Wall Panels nas fachadas, Metal Floor Plates na praça, hangar e pedestal | Mapas OpenGL, cor e ORM em JPG 1K/2K. Arte assistida por IA segundo o autor. A licença permite uso comercial no jogo e veda compartilhar os mapas avulsos. O ZIP de fontes da Release omite a pasta station. |
| RBGamedesign (2026), APOLLO — Modular Space Station Collection, Collection 01, [autor](https://rbgamedesign.itch.io/) | Cúpulas dos observatórios, terminal de navegação e contêiner do cais | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Originais da edição Godot. Geometria reunida, simplificada e redimensionada para metros, com materiais próprios da cena. Licença em assets/thirdparty/orion/apollo/LICENSE.txt. |
| ambientCG, [Day Sky HDRI 054 A](https://ambientcg.com/view?id=DaySkyHDRI054A) | Céu do lobby e da Arena Zênite | CC0. Panorama tonemapped do ZIP 4K, reamostrado para duas resoluções. O shader combina luz, nuvens e, no Ultra, integração em oito amostras de densidade. |
| Rob Tuytel / Poly Haven, [Metal Plate 02](https://polyhaven.com/a/metal_plate_02) | Aço do Farol, armação das cúpulas e carga | [CC0](https://polyhaven.com/license). Download externo dos mapas 1K de cor, normal GL e ARM. |

Os três primeiros vieram dos anexos 803042912, 803016889 e 803042345 da release em rascunho 461264983. A auditoria verificou SHA-256 dos seis ZIPs. Para restaurar o ZIP de fontes da Release, instale Pillow e rode `python tools/restore_station_maps.py caminho/do/pacote-godot.zip`. O checkout da equipe já contém os derivados. A versão Android inclui os recursos importados no jogo.

Modular SciFi MegaKit, Sci-Fi Starter Kit e Vefects foram inventariados e reservados para curadoria posterior. Knighty.fbx e WW.fbx foram localizados nos anexos e aguardam identificação de autoria, licença e adequação.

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


## Ícone NOVA — 29/11/2026

Imagem fornecida pelo dono no chat (1000115461.png); integrada a pedido dele em assets/ui/app/nova_app_icon.png. Uso como ícone Android e do projeto; dimensões de exportação ajustadas pelo Godot. Não é um asset obtido de biblioteca externa.


## Curadoria de materiais — 29/11/2026

Concrete (diffuse, normal OpenGL e ARM, 1024 px JPEG), Rob Tuytel / Poly Haven, https://polyhaven.com/a/concrete . CC0 1.0, conferida em https://polyhaven.com/license . Originais sem alteração em assets/thirdparty/polyhaven/concrete/ (hashes no README). Usado em world/hub/materials/hub_stone.tres e hub_wet_stone.tres. Metais da TPS Demo já registrados acima reaplicados com rugosidade e relevo moderados em estruturas/naves/armas. Sem novos modelos 3D ou gastos nesta entrega.
