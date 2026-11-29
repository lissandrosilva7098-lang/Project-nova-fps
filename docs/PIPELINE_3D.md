# Pipeline 3D do Projeto NOVA (Blender headless → Godot 4.7)

Desde a Fase 02.3 os modelos do NOVA são gerados por **script** no Blender, sem interface gráfica, e validados com **capturas reais do Godot**. Tudo é reproduzível: apagar os modelos e rodar os scripts recria os mesmos arquivos.

## Ferramentas (todas gratuitas)

| Ferramenta | Versão | Papel |
|---|---|---|
| Blender como módulo Python (`pip install bpy`) | 5.2.4 LTS, Python 3.13 | modelagem, booleanos, chanfros, UV, redução de malha, exportação |
| Godot | 4.7-stable | importação, materiais, render de validação (`--rendering-method mobile`) |
| xvfb + Mesa (lavapipe, Vulkan por software) | do sistema | render real do Godot sem GPU/monitor, para capturas |
| Python 3 + Pillow | do sistema | preparo das texturas (redução a 1024 px) e folhas de comparação |

Também funciona com o Blender instalado normalmente: `blender --background --python tools/blender/build_assets.py`.

## Passo a passo

```bash
# 1. Ambiente do Blender (uma vez)
python3.13 -m venv blenv && blenv/bin/pip install bpy==5.2.4

# 2. Modelos: arma Pulso Zéfiro + arquitetura da arena (OBJ em assets/models/)
blenv/bin/python tools/blender/build_assets.py
#    com os robôs (precisa de um clone de github.com/godotengine/tps-demo):
blenv/bin/python tools/blender/build_assets.py --characters /caminho/tps-demo

# 3. Texturas de terceiros (reduz a 1024 px e copia a licença)
python3 tools/prepare_thirdparty_assets.py /caminho/tps-demo

# 4. Materiais PBR (.tres) e cena da arena (.tscn)
python3 -I tools/generate_materials.py
python3 -I tools/generate_arena.py

# 5. Importar no Godot e testar
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd

# 6. Validação visual REAL (Godot, não Blender)
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
    --resolution 1280x720 --script res://tools/capture_arena.gd -- capturas/ depois_
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
    --resolution 1280x720 --script res://tools/measure_arena.gd
```

## Scripts

| Arquivo | O que faz |
|---|---|
| `tools/blender/nova_bpy.py` | biblioteca: caixas/cilindros/cunhas com chanfro, booleanos exatos, arrays, união, UV por projeção em caixa (1 m = 1 UV, texel uniforme), sombreamento suave com arestas vivas, exportação OBJ (−Z à frente, Y para cima) |
| `tools/blender/build_weapon.py` | Pulso Zéfiro em 7 peças (corpo, cano, coronha, empunhadura, carregador, mira, faixa de brilho) |
| `tools/blender/build_architecture.py` | pilar, contraforte, portal, poste, barreiras, caixas, blocos (cada um com malha de brilho separada) |
| `tools/blender/convert_tps_characters.py` | importa os robôs da TPS Demo, reduz a malha (Decimate), renomeia e organiza as animações (NLA) e exporta GLB |
| `tools/blender/build_assets.py` | roda tudo e imprime os triângulos de cada malha |
| `tools/generate_materials.py` | cria os materiais PBR (albedo, normal, ORM, emissão com cor preta) e os `.import` das texturas |
| `tools/generate_arena.py` | monta a arena (geometria, colisões, luzes, céu, sonda de reflexo) |
| `tools/capture_arena.gd` / `tools/capture_diagnostics.gd` | capturas reais do jogo em enquadramentos fixos |
| `tools/measure_arena.gd` | draw calls, objetos, primitivas e memória de vídeo nos mesmos enquadramentos |

## Orçamento e otimização (Android)

| Item | Limite usado | Atual |
|---|---|---|
| Arma em primeira pessoa | 4–9 mil triângulos | ~6,7 mil |
| Inimigo | 2–9 mil | ~6,5 mil |
| Jogador | ≤ 14 mil | ~10,8 mil |
| Arena (malhas únicas, testado) | ≤ 60 mil | dentro (teste `test_visuals`) |
| Texturas | 1024 px, compressão VRAM (ETC2/ASTC no Android) | ~34 MB em VRAM |
| Sombras do sol | 2 divisões, até 50 m | — |

- Peças repetidas compartilham malha e material; o `StaticMeshBatcher` agrupa por material.
- Brilhos ficam em malhas separadas, sem sombra.
- **LOD:** ainda não há níveis de detalhe. O caminho é gerar no Blender versões reduzidas (Decimate, como nos robôs) e usar `visibility_range` do Godot. Fica para quando o FPS no aparelho pedir.
- **Rig e animação:** os robôs usam o esqueleto e as animações originais da TPS Demo (reduzidas e reorganizadas no Blender). Rig próprio só faz sentido com um personagem próprio.

## Regras

- Validar no Godot, nunca no Blender: as capturas do jogo são feitas pelo `capture_arena.gd`.
- Asset de terceiros só com licença verificada e registro em `ASSET_CREDITS.md`.
- Nada de serviço pago.

## Blender Skills (arjun988/blender-skills)

Avaliado na Fase 02.3 (clone local, versão 1.3.0, licença MIT, 94 skills em Markdown para Claude Code/Cursor/Kiro/Codex, incluindo `hard-surface`, `godot-export`, `lod-pipeline`, `materials`, `uv-workflow`, `rigging`, `genre-shooter`, `sci-fi-punk-worlds`, `asset-optimization`). As skills **executam pelo Blender MCP** (addon `blender-mcp` dentro de um Blender **com interface** ouvindo em `localhost:9876`; o `.mcp.json` de exemplo é para Windows). Neste pipeline sem interface o MCP não se aplica, então as skills servem só como **referência de boas práticas** — nada foi instalado no projeto. Ver o relatório da Fase 02.3.

## Protagonista v3 (Fase 3, A3b) — ref. 4 do dono, rosto humano à mostra

Substitui o v2 ("meio robotizado": elmo com orelhas, blocos). Mesmo GLB
(`assets/models/characters/nova_protagonist.glb`), mesmos 32 ossos e nomes de animação.

```bash
/tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_protagonist.py            # tudo (~3 min)
/tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_protagonist.py --no-textures
/tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_protagonist.py --preview x.blend [--tex]  # só o modelo (iterar)
/tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_fp_arms.py
VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . \
    --rendering-method mobile --resolution 1280x720 --script res://tools/capture_protagonist.gd -- docs/capturas/fase3 [corpo|fp|tudo] [filtro]
```

Como é feito:
1. **Base humana** (`tools/blender/nova_human.py`): malha MakeHuman hm08 + alvos oficiais (CC0,
   `tools/blender/data/makehuman/`, ver `ASSET_CREDITS.md`) — homem jovem musculoso, proporções
   ideais, rosto com mandíbula quadrada, queixo forte, maçãs altas, sobrancelha saliente. Só dados;
   nenhum código do MakeHuman.
2. **Esqueleto ajustado ao corpo** (`build_armature`): os ossos do contrato nascem nas juntas do
   MakeHuman (pose A), a malha é ligada por pesos de calor do Blender, braços/pernas vão para a pose
   de descanso do contrato e os dedos (ossos temporários) fecham as luvas; tudo é assado como o
   novo descanso e os dedos somem (peso para `hand.*`). `weapon.R` fica no centro do punho fechado.
3. **Peças**: cabeça (`Helmet` = cabeça à mostra; o espaço "capacete" do loadout), luvas e traje
   são recortes do corpo (decimados, com os pesos de calor). As placas (`slab`) são superfícies
   **projetadas no corpo** (raio do eixo do osso até uma cópia suavizada da pele), com contorno
   chanfrado (`plate_fn`: cantos cortados, pontas em V, afunilamento), borda inclinada + parede, e
   atributo `edge` → cor de desgaste no chanfro e sujeira no vão (`wear_edges`). Placas longe do
   corpo (ombreiras) são fechadas por baixo. Pesos das placas = pesos do traje mais próximo,
   "endurecidos" (potência 3).
4. **Rosto** (`tools/blender/nova_face.py`): UV próprio (smart project) e a pele é pintada pela
   POSIÇÃO 3D de cada texel (rasterização do UV): tom bronzeado, rubor, lábios, sombra e fios da
   barba, sobrancelhas, couro cabeludo, poros/linhas no normal, rugosidade por zona. Olhos =
   esferas com UV no quadrado da íris (canto do atlas). Cabelo = calota (casca do couro cabeludo,
   mais alta no topo) + 150 mechas em cartões (penteado para trás/para cima na frente, para baixo
   nos lados) com atlas de fios de borda suave; barba = casca rente ao rosto com fios curtos.
5. **Capa** da ref. 4: tecido quase preto com tom vinho, barra vermelha gasta subindo pelas
   laterais, farrapos/furos/fios por alfa; molas nas cadeias cape.L/C/R (inalteradas).
6. **Animações** (11): as 10 do contrato revisadas + `idle_lobby` (ver `docs/ESPECIFICACOES/animacoes.md`).

Materiais: `protagonist_skin`, `protagonist_hair` (alfa com mistura + profundidade: o recorte
sai preto no llvmpipe com malha com pele; a malha `Hair` não projeta sombra —
`CharacterVisual.no_shadow_parts`), `protagonist_hood` (lã), `protagonist_torso/pauldron/arms/legs/
belt` (tinta lascada), `protagonist_undersuit` (couro sintético em células), `protagonist_cape`,
`protagonist_core` (frisos vermelhos, emissão 2,2). Os v2 `protagonist_helmet`/`protagonist_visor`
saíram (os braços FP usam `protagonist_core` nas luzes).

### v3.1 (A3c) — o que mudou
Pele: albedo claro/oliva, `diffuse_mode` Lambert Wrap, rim 0,18 (tinta 0,85), backlight
(0,28; 0,15; 0,11), sem emissão. Rosto: `nova_human.open_eyes` (pálpebras escaladas em volta do
olho), alvos com nariz reto e mandíbula/maçãs mais fortes. Cabelo/barba: `_fade_alpha` (alfa por
vértice no contorno das cascas; o material multiplica a cor do vértice). Armadura: `_panel_layout`
(sulcos de painéis, rebites, degraus) no normal/ORM/albedo `armor_*`. Capa: 5 nós até z = 0,13 m.
Braços FP: `human_hand()` em `build_fp_arms.py` leva a mão do MakeHuman ao espaço da câmera.
Orçamento medido: Helmet 2046 · Hair 2120 · Hood 464 · Torso 1722 · Pauldron 772 + 772 · Arms
~2140 · Legs ~2730 · Belt ~900 · Undersuit 831 · Cape 504 · Core ~170 = **15 173** (teto 16 000,
acordado com o coordenador; LOD automático do importador ligado). FP: **5 739** (teto 6 000).
Texturas: mesmos nomes e tamanhos (1024/512 no APK; HD 2048 fora do git).

### Orçamento v3 (medido)
| Malha | Triângulos |
|---|---|
| Helmet (cabeça + olhos) 2046 · Hair 1634 · Hood ~390 · Torso 1722 · Pauldron_L/R 604 + 604 | |
| Arms 2046 · Legs ~2730 · Belt 812 · Undersuit 831 · Cape 504 · Core 76 | **13 985** (limite 14 000) |
| Braços FP: Armor 2632 · Suit 2840 · Lights 104 | **5 576** (limite 6 000) |

LOD: o importador do Godot gera os níveis automaticamente (`meshes/generate_lods=true` no
`.glb.import`; várias reduções por malha, trocadas pela distância). Texturas do jogo: 12 × 1024 px
(armadura, capa, pele, cabelo) + 6 × 512 px (traje, capuz), todas com compressão VRAM (estimativa
~13 MB em VRAM com mipmaps; 16 MB de PNG no repositório). As HD (18 × 2048 px, ~83 MB) são
geradas pelo script em `assets/textures/protagonist/hd/` (com `.gdignore`), ficam fora do git e
do APK. 12 malhas = 12 chamadas de desenho (2 com transparência: capa e cabelo).

Limitações honestas: as capturas são do llvmpipe (Vulkan Mobile em CPU), não do aparelho; o
cabelo em cartões e a capa transparentes precisam ser vistos no RedMagic (ordem de desenho,
custo de transparência); o rosto ainda é mais "jogo mobile" que a ilustração da ref. 4.

## Protagonista v2 (Fase 3) — SUBSTITUÍDO pelo v3 (histórico) — refs. 2/3 do dono, mesmo contrato da Fase 02.4

Scripts: `tools/blender/build_protagonist.py` (corpo; evoluiu a v1 — mesmos 32 ossos, nomes de
malhas e 10 animações) e `tools/blender/build_fp_arms.py` (braços em 1ª pessoa; reaproveita
paleta, placas, pesos, montagem e materiais do corpo). Acréscimos ao `nova_bpy.py` (sem mudar as
funções antigas): `shell` (placa sólida que acompanha uma superfície paramétrica), `limb_surface`,
`axis_inside`, `star_outline`/`extrude_outline` (estrela do NOVA), `finish_keep_uv`.

```bash
/tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_protagonist.py   # ~25 s (texturas HD incluídas)
/tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_protagonist.py --no-textures   # ~12 s
/tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_fp_arms.py       # ~6 s
godot --headless --path . --import
VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . \
    --rendering-method mobile --resolution 1280x720 --script res://tools/capture_protagonist.gd -- docs/capturas/fase3 [corpo|fp|tudo]
```

| Arquivo | Conteúdo |
|---|---|
| `assets/models/characters/nova_protagonist.glb` (+ `.import` versionado à força) | 11 malhas com pele, 32 ossos, 10 animações |
| `assets/models/characters/nova_fp_arms.glb` (+ `.import`) | braços FP: malhas Armor/Suit/Lights, 28 ossos, 6 animações |
| `assets/materials/protagonist_*.tres` | 10 materiais por peça (os braços FP usam arms/undersuit/visor) |
| `assets/textures/protagonist/*.png` | armadura e tecido 512 px (repetem), capa 1024 px (UV próprio, RGBA); compressão VRAM |
| `assets/textures/protagonist/hd/*.png` | as MESMAS texturas em 2048 px para o pacote HD; a pasta tem `.gdignore` (fora da importação e do APK; nenhum material as referencia) |

Como é feito (v2):
- **Placas que acompanham o corpo**: o tronco é uma superelipse por altura (`TORSO_PROFILE`), os
  membros são seções em volta dos ossos e o capacete é um elipsoide deformado (queixo em V, nuca
  reta); cada placa é um `shell` sobre essa superfície (chanfro por ângulo só no contorno).
- **Paleta da ref.** por cor de vértice (lida como sRGB): placas brancas/cinza-claro, macacão preto,
  vermelho (ombreira ESQUERDA com a estrela, joelhos, cintura, antebraços, recortes do capacete),
  luzes azuis (malha Visor: viseira horizontal, LEDs) e vermelhas (malha Core: peito e nuca).
- **Capacete**: fechado, viseira horizontal azul, placa do rosto estreita em V, recortes vermelhos
  laterais e **orelhas angulares** (identidade de lobo da ref. 1); sem focinho (FASE3_PLANO §2).
- **Capa**: 14 × 18 quadriláteros com dobras e barra em pontas + capuz enrolado na gola; textura
  própria com faixa diagonal branca/vermelha, emblema-estrela, sujeira avermelhada e rasgos/furos
  no alfa. Material com **mistura por alfa** (`transparency = 1`, `depth_draw_mode = 1`): no
  renderizador Mobile (llvmpipe) o recorte/hash deixava o pano com pele todo preto — conferir
  no Adreno se o recorte volta a funcionar (seria mais barato). Retroiluminação de tecido fino
  (`backlight`) para a capa não virar uma mancha preta de costas (vista da 3ª pessoa). Mesmas
  cadeias `cape.L/C/R.1..4` e molas do `CharacterVisual`.
- **Armadura fosca**: metálico 0 sem mapa de metal (a máscara esparsa das lascas, comprimida em
  VRAM, virava blocos metálicos manchando o branco); desgaste leve no albedo/rugosidade/normal.
- **Mão esquerda na arma**: `hold_gun` põe a palma esquerda exatamente na `GripLeft` da Vórtice
  Nêmesis (movida de z = −0,335 para −0,30, ainda sobre o trilho −0,26…−0,41; o braço v2 tem
  proporção humana 0,305 + 0,27 m). Distância medida: 0 cm em aim/shoot/run, ≤ 3,4 cm nas outras.
  A recarga da 3ª pessoa segue a linha do tempo do carregador do `weapon_model_animator.gd`.
- **Prévia** `characters/preview/protagonist_preview.tscn`: ambiente e sol iguais aos da arena (o
  estúdio antigo, sem cor ambiente, deixava o branco cinza-azulado — enganava a avaliação).

### Braços em 1ª pessoa (`nova_fp_arms.glb`) — contrato para a integração (gameplay, onda B)
- **Raiz = olho da câmera**: instanciar como filho da `Camera3D` (ou do `Pivot` em 1ª pessoa) com
  transformação identidade; −Z = frente, +Y = cima.
- **Arma**: `BoneAttachment3D` no osso `fp_weapon` (filho de `hand.R`; +Y do osso = cima da arma,
  −Z = cano, igual ao `weapon.R`), com o modelo em `position = -GripRight` (mesma regra da 3ª pessoa).
- Em `fp_idle` a `GripRight` fica em (0,205; −0,255; −0,44) no espaço da câmera do Godot, ou seja a
  origem do modelo da arma em (0,205; −0,15; −0,506) — perto do `view_socket_offset` atual
  (0,21; −0,215; −0,56). O `ViewSocket` deixa de posicionar a arma (quem posiciona é o osso); o
  balanço/recuo do `ViewmodelFeedback` pode ir no nó raiz dos braços.
- Animações: `fp_idle` (2 s, ciclo), `fp_fire` (0,2 s), `fp_reload` (1,8 s; tirar 10–30 %, encaixe
  em 68 % na curva `WeaponModelAnimator.magazine_pose` — a arma continua animando o `Magazine`),
  `fp_equip` (0,6 s), `fp_sprint` (0,67 s, ciclo), `fp_melee` (0,7 s, soco com a esquerda). O
  importador não marca ciclos: pôr `loop_mode = LOOP_LINEAR` em `fp_idle`/`fp_sprint` (a prévia faz).
- Desligar sombra das malhas dos braços (`cast_shadow = OFF`), como a arma de 1ª pessoa.
- Prévia: `characters/preview/fp_arms_preview.tscn` (+ `.gd`).

### Orçamento (medido no Godot)
| Malha | Triângulos |
|---|---|
| Helmet 2420 · Torso 1928 · Legs 3072 · Arms 1872 · Pauldron_L/R 780 + 780 | |
| Belt 720 · Undersuit 924 · Cape 676 · Visor 176 · Core 72 | **13 420** (limite 14 000) |
| Braços FP: Armor 2632 · Suit 2840 · Lights 104 | **5 576** (limite 6 000) |

11 malhas = 11 chamadas de desenho no corpo (3 nos braços FP). Texturas do jogo: 3 × 512 px
(armadura) + 3 × 512 px (tecido) + 3 × 1024 px (capa) ≈ 1,6 MB de PNG; em VRAM ≈ 5 MB com mipmaps.
As HD (9 × 2048 px) somam ~45 MB de PNG no repositório.

### Observações
- O `.gitignore` ignora `*.import`; os `.import` do protagonista, dos braços e das texturas são
  versionados com `git add -f` (materiais externos e compressão VRAM). O gerador preserva o `uid`.
- `tools/blender/build_weapon_nemesis.py` ainda tem `GRIP_LEFT` em 0,335 e a carcaça com albedo
  0,90: regerar a arma desfaz a GripLeft (−0,30) e o contraste da carcaça (0,64/0,66/0,73) — o
  script precisa ser atualizado antes da próxima regeração.
