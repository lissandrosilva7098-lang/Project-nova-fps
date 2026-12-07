# NOVA — Auditoria de texturas e materiais PBR

> Fase de identidade visual — AUDITORIA, sem integração. Nada foi alterado no repositório.
> Medições: Python/Pillow (resolução, formato, disco, média/desvio, costura, nitidez), leitura do
> JSON dos GLB do APOLLO (materiais e imagens embutidas), teste de convenção da normal, e capturas
> REAIS do Godot 4.7 (Vulkan **Forward Mobile** no llvmpipe, CPU) no projeto temporário
> `proto_nova`. Render no computador ≠ Android: brilho, banding de compressão, aliasing especular,
> custo e temperatura só o RedMagic 11 Pro Plus confirma.

## Licenças (decisão do coordenador)
| Pacote | Licença | Situação |
|---|---|---|
| Modular SciFi MegaKit [Standard] — Quaternius | CC0 1.0 (`License_Standard.txt`) | **LIBERADO** |
| APOLLO Collection 01 1.0 — RBGamedesign | arte CC BY 4.0, scripts MIT | **LIBERADO COM CONDIÇÕES**: atribuição exata + indicação de mudanças; procedência depende do dono. O pacote declara uso de ChatGPT (“KI” nos nomes = imagens geradas por IA) |
| 5 free sci-fi spaceship station textures | nenhuma licença no pacote, origem não encontrada | **BLOQUEADO — não integrável**. Só analisado tecnicamente e nos protótipos temporários, para comparar |
| TPS Demo (já no NOVA) | CC BY 3.0 | em uso (ASSET_CREDITS) |

## Método do teste de convenção da normal
Um mapa de normais é o gradiente de uma altura h, então o "rotacional" tem de ser nulo. Com x para a
direita e y da imagem para baixo: em **OpenGL (Y+)** ∂R/∂y = −∂G/∂x; em **DirectX (Y−)** ∂R/∂y = +∂G/∂x.
A correlação entre ∂R/∂y e ∂G/∂x dá o sinal (negativa = GL, positiva = DX). Calibrado com o pacote
bloqueado, que traz altura: G×∂h/∂y = +1,00 e correlação −0,62…−0,73 → GL (confere com o nome `_normal_gl`).
Resultado: **MegaKit (+0,40…+0,71) e APOLLO (+0,49…+0,81) estão em DX** — o glTF exige GL, então
no APOLLO é erro do pacote. No protótipo o canal G foi invertido no preparo (`prep_tex.py`).
Na TPS Demo em uso no NOVA o resultado é misto: `tile_tech_panels` (+0,35), `tile_scifi_floor_panel`
(+0,39), `floor_grate_wholes` (+0,52), `tile_painted_gun_metal` (+0,52) dão DX, mas são importados
sem inversão (o `.import` do próprio tps-demo também usa `normal_map_invert_y=false`). A prova A/B
com luz rasante (`capturas/prova/prova_arena_g0_teste_normal.png`) favorece o Y invertido no
`arena_wall` (o rebaixo octogonal acende na borda de baixo), mas a diferença é sutil: **suspeita
de relevo invertido, confiança média** — confirmar com o artista/assando a altura antes de mudar.

## 1. Materiais ATUAIS do NOVA (repositório, só leitura)
Todas 1024 px PNG, VRAM (ETC2 no Android; S3TC no PC), mipmaps, filtro anisotrópico.

| Conjunto (TPS Demo, CC BY 3.0) | Mapas | Disco (A/N/ORM KB) | Normal | Uso | Observações | Nota |
|---|---|---|---|---|---|---|
| tile_simple_floor | A, N, ORM | 174/611/988 | GL | `arena_floor`, `hub_wet_floor` | albedo quase liso (desvio 5) e **`albedo_color` 1,25–1,34** → o "piso bege repetido": sem variação, junta do ladrilho visível a cada 3 m | 2 |
| tile_tech_panels | A, N, ORM | 290/680/961 | DX? | `arena_wall` (albedo 1,45–1,58), `hub_stone`, `hub_tower_metal` | padrão de painel legível, mas repetição óbvia a cada 4 m; costura vertical alta (16,5); albedo > 1 | 3 |
| tile_rivet_panels | A, N, ORM | 209/291/1067 | GL | `arena_platform`, `arena_wall_rivet` (torres), `arch_rivet`, `hub_facade_metal` | albedo liso (desvio 2): nas torres vira "bloco liso" | 2 |
| tile_scifi_floor_panel | A, N, ORM | 1941/716/166 | DX? | `arena_floor_panel`, `hub_wet_stone` | melhor detalhe do kit (nitidez 27), bom em faixas | 4 |
| floor_grate_wholes | A, N, ORM | 434/498/824 | DX? | `arena_grate` | correto como grade; normal quase plana | 3 |
| tile_painted_gun_metal | A, N, ORM | 392/555/906 | DX? | casco/armação da arma, `arch_dark_metal`, `hub_painted_metal`, `hub_ship_hull` | **quase uniforme** (desvio 2, normal desvio 0): 3 × 1024 para uma cor lisa → aspecto de plástico; dá para 256 px sem perda | 2 |
| tile_steel | A, N, ORM | 297/163/524 | ~plana | `arch_steel`, `weapon_steel` | metálico 1 + albedo escuro + céu escuro = espelho preto na prova | 2 |
| trim_misc_1 | A, N, ORM | 682/637/609 | GL | `arch_trim` | trim sheet útil | 3 |
| trim_misc_2 / tile_metal_pillars | A, N, ORM | — | — | **nenhum material usa** | exportados mesmo assim (`export_filter = all_resources`): ~6 MB de PNG mortos no APK; `tile_metal_pillars` é cor lisa | — |
| Protagonista (próprias, Blender) | A/N/ORM 1024 + 512 | 0,2–1,7 MB cada | GL | personagem | geradas por script, com desgaste de borda; HD 2048 fora do APK | 4 |
| Hub (próprias): sky_nebula 1024×512, planet_disc 1024 RGBA, puddle_mask 512, banner 256×512, foliage 512 | — | 61 KB–1,7 MB | — | lobby | `planet_disc` RGBA 1024 (1,7 MB) é o maior; ok | 4 |
| `weapon_nemesis_shell_albedo.png` 512 | A | — | — | casco da Vórtice | albedo claro, rugosidade efetiva ~0,36 (0,7 × ORM 0,52) e normal a 0,5 de um mapa plano → "plástico liso" em 1ª pessoa | 2 |

Outros achados do NOVA: `albedo_color` > 1 em `arena_floor`, `arena_wall`, `arch_dark_metal`,
`weapon_metal`, `arena_platform`, `arena_wall_rivet`, `hub_painted_metal` (contraria a regra
"albedo ≤ 1" de `docs/ESPECIFICACOES/texturas.md`). `StandardMaterial3D` lê a mesma ORM em três
espaços, com triplanar (9 leituras por textura de ORM): `ORMMaterial3D` faria 3.

## 2. MegaKit Standard (Quaternius, CC0) — LIBERADO
24 PNG, todos 2048² (exceto `T_Decals` 2000² RGBA), PNG 8 bits. ORM = R AO, G rugosidade, B metal
(igual ao Godot). Normais **DX**. São **trim sheets** (pensados para UV dos modelos do kit), mas
repetem bem na horizontal e funcionam em triplanar de parede.

| Textura | Mapas | Res. | Disco | Repetição/costura | Qualidade | Mobile | Nota |
|---|---|---|---|---|---|---|---|
| **T_Trim_02** (faixa técnica: grade, parafusos, X de reforço, aberturas) | BaseColor (+Red, +Blue), Normal, ORM, DetailMask | 2048 | 1,1/0,7/3,9 MB | horizontal sem costura (0,31); vertical tem faixa (2,1) — alinhar com a altura da parede | nítida, desenho limpo, realista, metal 1 na ORM (baixar com o multiplicador) | 1024 basta a 2–4 m | **5** |
| **T_Trim_03** (painel liso grande + riscos finos) | BaseColor, Normal, ORM, Cables | 2048 | 1,3/0,4/2,9 MB | sem costura (0,7/1,0) | riscos ótimos na ORM; rugosidade 0,36 → "plástico" se não remapear; com G remapeado ("fosco") fica tinta industrial | 1024 (512 para props) | **4** |
| **T_Trim_01** (painel grande com rasgo de luz) | BaseColor (+Red), Normal, ORM, Emissive, DetailMask | 2048 | 1,0/0,6/3,3 MB | sem costura (0,1/0,45) | bom para fachada/torre e portas | 1024; 512 para torres distantes | **4** |
| T_Decals | RGBA (números, setas, avisos, logotipo "ASTRANOVA") | 2000 | 158 KB | — | útil para sinalização; evitar o logotipo | 1024 RGBA | 3 |
| T_PaddedWall (acolchoado laranja) | BaseColor, Normal, ORM, Emissive | 2048 | 2,1/3,4/2,8 MB | costura H 1,5 | bom, mas cor/uso pouco NOVA | 1024 | 2 |
| Emissive / DetailMask | máscaras quase pretas | 2048 | 12–14 KB | — | servem de máscara de emissão/tinta | 256–512 (R8) | — |

## 3. APOLLO Collection 01 (RBGamedesign, CC BY 4.0) — LIBERADO COM CONDIÇÕES
66 GLB (texturas **embutidas**, não há PNG solto): 187 imagens únicas, ~22,9 MB de PNG. Os GLB
duplicam a mesma imagem (cor + emissão) e repetem os conjuntos 256 px em cada arquivo: os salões
chegam a 15–30 MB e 160–217 mil triângulos (Energieraum) — inviáveis no celular sem refazer.
A riqueza do APOLLO está na **geometria**; as texturas são quase todas lisas. Normais **DX** (erro
no glTF). Materiais glTF MR (G = rugosidade, B = metal), sem AO.

| Textura (nome no GLB) | Mapas | Res. | Disco | Repetição | Qualidade | Mobile | Nota |
|---|---|---|---|---|---|---|---|
| **Boden_Waben_KI** (piso em favo) | só cor | 1254² | 2,0 MB | costura V 5,6 (aparece em repetição vertical) | favo legível, bom caráter de estação; precisa normal/ORM (derivados do albedo no protótipo) | 1024 | **4** |
| **Anzeige_KI_Grafik** (tela radar/nave) | cor = emissão | 1536×1024 | 1,2 MB | — | ótima tela de interface | 1024×683 | **4** |
| Medizin_Anzeige_KI (tela médica) | cor = emissão | 1672×941 | 1,4 MB | — | boa | 1024×576 | 4 |
| HUD_* (12 placas 512×256 RGBA), Wall_Sign, Nameplate | cor | 512×256 | 8–9 KB | — | placas com texto em inglês (APOLLO/…); trocar texto para o NOVA | 512×256 | 3 |
| Lackiertes_Metall_KI / Metall_bestehende_Textur (metal pintado) | só cor | 1254² | 1,4–1,6 MB | costura H 2,9 | manchas e riscos sutis, cinza-azulado; serve como macro/sujeira | 1024 | 3 |
| HUB01_HEX_* (cúpula: SHIELD, ALLOY, SEAL, GLASS, LIGHT) | cor, MR, normal | 512 | ~170 KB | — | favo hexagonal da cúpula; bom para escudo/holograma | 512 | 3 |
| AP_PREMIUM Graphite_02 / Titanium_03 / PowderCoat_01 | cor, MR, normal | 1024 | 0,4–0,7 MB | — | **lisas** (desvio ≈ 1): equivalem a constantes; o normal só tem grão finíssimo invisível a 720p | trocar por valores (0 VRAM) | 2 |
| V3_6_PBR_* e HUB01_V2_* (~60 conjuntos) | cor, MR, normal | 256 | 27–66 KB | — | micro-grão liso; valores de cor/rug./metal úteis como referência de paleta | 256 | 2 |

## 4. 5 free sci-fi spaceship station textures — **BLOQUEADO (não integrável)**
5 conjuntos 2048² PNG (cor, normal **GL** real, rugosidade, AO, altura; metal em 2; emissão em 1),
.tres prontos com **parallax 2,0 ligado** (caro no celular). A normal é derivada da altura (correlação
1,00): sem detalhe extra. Estilo **pintado à mão** (pinceladas visíveis), mais "cartoon" que o NOVA.

| Conjunto | Disco (cor) | Qualidade | Nota técnica |
|---|---|---|---|
| 21_metal_floor_plates | 4,0 MB | placas 3×3 legíveis, leitura boa no jogo | 3 |
| 11_corridor_wall_panels | 4,3 MB | painéis em relevo; muito claro e pinceladas visíveis | 3 |
| 01_painted_hull_panels | 4,0 MB | casco branco com rebites — combina com a armadura, mas cartunesco | 3 |
| 32_glowing_circuits | 3,7 MB | circuito ciano bom para emissivo | 3 |
| 45_red_mars_dust | 4,5 MB | areia marciana estilizada | 2 |

## 5. Melhores candidatos por categoria (só integráveis)
| Categoria | 1ª escolha | Alternativa | Se faltar |
|---|---|---|---|
| Painel de parede / tecnológico | MegaKit **T_Trim_02** | MegaKit T_Trim_01 | — |
| Metal pintado / desgaste fino | MegaKit **T_Trim_03** (ORM "fosco") | APOLLO Lackiertes_Metall (macro) | — |
| Fachada / torres distantes | MegaKit **T_Trim_01** em 6 m | — | janelas procedurais (`city_windows.gdshader` já existe) |
| Piso de estação | TPS tile_simple_floor recalibrado + sujeira macro própria | APOLLO **Boden_Waben** (favo) | concreto/asfalto industrial CC0: buscar "Concrete"/"Asphalt" no ambientCG ou Poly Haven (não baixado) |
| Telas / interface | APOLLO **Anzeige** / Medizin_Anzeige | APOLLO HUD_* (trocar texto) | telas próprias no `screen.gdshader` |
| Holograma / escudo | APOLLO HUB01_HEX_SHIELD (512) | `hologram.gdshader` existente | — |
| Sinalização / números | MegaKit T_Decals (sem o logotipo) | — | decalques próprios (gerador de UI) |
| Metal escovado | **procedural próprio** (riscos esticados) | TPS tile_steel com albedo mais claro | "Metal brushed" no ambientCG (CC0) |
| Sujeira macro / quebra de repetição | **procedural próprio** `macro_sujeira.png` (numpy, semente 7) | — | "Grunge"/"Leaking" CC0 no ambientCG |
| Circuitos emissivos | — (o único bom é do pacote bloqueado) | Trim_01_Emissive como máscara | **procedural próprio** (linhas em grade com nós) |
| Casco de nave branco | — (bloqueado) | Trim_03 branco fosco | painéis assados no Blender (`nova_bpy`) |

## 6. Prova de materiais e trechos aplicados (capturas reais, Vulkan Mobile/llvmpipe)
Tudo em `proto_nova` (cópia sem .git). Log de cada captura: "Vulkan 1.4.318 - Forward Mobile -
llvmpipe". Pasta base: `/tmp/claude-0/-home-user-Project-nova-fps/faf194b4-7139-5305-8158-e9bdb0352aa2/scratchpad/nova_visual/capturas/`.

**Cena de prova** (`proto_nova/tools/capture_prova_materiais.gd`): 5 placas + 5 esferas por grupo,
com a iluminação REAL da arena (crepúsculo, sol + céu) e do lobby (noite, piso molhado, sonda).
Arquivos `prova/prova_{arena,hub}_g{0..5}_*.png` (materiais originais do NOVA como referência);
`prova/cenario_com_A/` = mesmas provas com o piso/parede da versão A já aplicados.
- g0 teste da normal (luz rasante), g1 materiais atuais, g2 pisos, g3 paredes, g4 pintados, g5 emissivos.
- O que a prova mostrou: `arena_floor` = esfera bege fosca sem informação; `arch_steel` = espelho
  preto; `hub_painted_metal` = marrom liso; MegaKit Trim_02 lê como painel técnico real nas duas
  luzes; Trim_03 vermelho ficou plástico com a rugosidade original (0,36) e fosco/correto depois do
  remapeamento do canal G; APOLLO titânio/pintura a pó = cinza liso (texturas sem conteúdo);
  `nova_glow_cyan` com 2,2 numa placa grande estoura para branco; tela do APOLLO boa com 1,3.

**Trechos aplicados** (`scripts_texturas/apply_depois.py`, só integráveis):
| Material do NOVA | Antes | Depois (protótipo) |
|---|---|---|
| `arena_floor` | TPS simple_floor, albedo 1,25–1,34 (bege) | mesmo desenho, albedo frio 0,86/0,90/0,96, metal 0,45, **sujeira macro própria** (detail UV2, 9 m) — versão A; favo APOLLO — versão B |
| `arena_wall` | TPS tech_panels, albedo 1,45–1,58 | **MegaKit Trim_02**, 4 m, metal 0,35, sujeira macro 14 m |
| `arena_wall_rivet` (torres de fundo) | TPS rivet_panels liso | **MegaKit Trim_01** a ~6 m, escurecido |
| `weapon_nemesis_shell` | painted_gun_metal (rug. ~0,36, normal 0,5 de mapa plano) | mesmo albedo; ORM MegaKit Trim_03 "fosco" (riscos, rug. 0,5–0,85), normal de pintura a pó APOLLO, sem AO de terceiros |
| `hub_painted_metal` (quiosque, pedestal, plataforma de pouso) | painted_gun_metal (albedo 1,05) | **MegaKit Trim_03** grafite fosco |
| `hub_stone` (escadas, muros do terraço, jardineiras) | TPS tech_panels | **MegaKit Trim_02** frio + sujeira macro |

**Resultado das capturas ANTES × DEPOIS** (mesmo enquadramento, `capturas/comparativos/`):
- `arena_A2_01_entrada_3p.jpg`, `arena_A2_03_coberturas_3p.jpg`: o piso deixa de ser bege chapado;
  a sujeira macro quebra a repetição de 3 m (manchas grandes que não se repetem a cada ladrilho);
  as torres ganham faixas/painéis e deixam de ser "blocos lisos"; o conjunto fica mais frio e coerente
  com o céu violeta. Efeito colateral: a cena ficou mais escura no geral — a exposição/névoa é da onda
  de iluminação (fora deste escopo).
- `arena_A2_04_parede_norte_1p.jpg`, `arena_A2_08_canto_pilar_1p.jpg`: a parede troca o "papel de
  parede" de janelinhas por faixa técnica com grade, reforços em X e detalhes laranja; a repetição
  horizontal a cada 4 m continua visível (é triplanar no mundo, sem variação por módulo) — pede pilar
  a cada 2–3 módulos ou variação de `albedo_color` por segmento. 1ª iteração (`depois_A/`) tinha
  sujeira forte demais e parede metálica demais (escura); a A2 reduziu (alfa médio 0,14 → 0,09; metal 0,55 → 0,35).
- `capturas/folhas/arma_ab.png` (recorte da 02): o casco da Vórtice perde o reflexo especular
  "de plástico" no topo e fica fosco; a melhora é **pequena** — os riscos/grão são finos demais para
  720p. O casco precisa de desgaste de borda e linhas de painel ASSADOS no Blender (UV próprio), não
  de textura repetida.
- `arena_B_*.jpg` (piso em favo APOLLO): identidade de estação mais forte e menos repetição
  perceptível, porém o piso escurece e "vibra" à distância (favo pequeno = moiré em 720p, piora no
  celular sem MSAA). Fica como alternativa para hangar/salas internas; A é mais segura para a arena.
- Lobby (`lobby_A2_terraco.jpg`, `lobby_A2_npc.jpg`, `lobby_A2_intendente.jpg`): mudança discreta —
  a noite e os emissivos dominam. O pedestal da esfera ganha linhas de painel; as escadas ficam mais
  "técnicas" (talvez ocupadas demais: Trim_02 em degrau repete a faixa de máquina a cada 35 cm de
  altura — usar Trim_03 nos degraus). O quiosque do Intendente quase não muda.

**Contagens** (`tools/measure_arena.gd`, mesma máquina; no llvmpipe só as contagens e a diferença
valem — o total de memória não representa o Adreno):
| Enquadramento | ANTES draw calls / primitivas / texturas MB | DEPOIS A2 |
|---|---|---|
| entrada_3p | 150 / 196 781 / 359,2 | 150 / 196 825 / 364,2 |
| centro_1p | 102 / 123 417 / 359,2 | 107 / 117 755 / 364,2 |
| canto_1p | 74 / 78 911 / 359,2 | 74 / 78 911 / 364,2 |
Texturas: **+5,0 MB** (3 conjuntos MegaKit + macro + 2 da APOLLO; os conjuntos TPS substituídos
continuam carregados por outros materiais). Draw calls iguais (a variação no centro acompanha
objetos 402 → 407, inimigos/efeitos em posições diferentes, não material). Malhas: nenhuma mudou.

## Candidatos e custo (para a onda de otimização mobile)
Estimativas de VRAM **com mipmaps (×1,33)**. ETC2 RGB = 4 bpp; ETC2 RGBA/EAC = 8 bpp; normal no
Godot = RG (EAC RG11, 8 bpp); ASTC 4×4 = 8 bpp (melhor qualidade, mesmo custo do RGBA ETC2);
ASTC 6×6 ≈ 3,6 bpp. Os `.import` atuais do NOVA só geram `etc2` (sem `path.astc`): hoje o Android
recebe ETC2. Conjunto típico = albedo RGB + normal + ORM RGB.

| Tamanho | Albedo/ORM RGB ETC2 | Normal (RG) / RGBA | Conjunto A+N+ORM ETC2 | Conjunto ASTC 4×4 |
|---|---|---|---|---|
| 512² | 0,17 MiB | 0,33 MiB | 0,67 MiB | 1,0 MiB |
| 1024² | 0,67 MiB | 1,33 MiB | **2,67 MiB** | 4,0 MiB |
| 2048² (HD) | 2,67 MiB | 5,33 MiB | **10,7 MiB** | 16,0 MiB |

| # | Candidato | Fonte (licença) | Uso proposto | APK (normal) | HD (pacote .pck) | VRAM APK ETC2 | VRAM HD ETC2 |
|---|---|---|---|---|---|---|---|
| 1 | T_Trim_02 A+N+ORM | MegaKit (CC0) | paredes da arena, muros/escadas do lobby, consoles | 1024 | 2048 (nativo) | 2,67 | 10,7 |
| 2 | T_Trim_03 A+N+ORM (G remapeado) | MegaKit (CC0) | metal pintado (quiosque, pedestal, caixas), riscos do casco da arma | 1024 (props: 512) | 2048 | 2,67 | 10,7 |
| 3 | T_Trim_01 A+N+ORM | MegaKit (CC0) | torres de fundo, portas, painéis grandes | 512 nas torres / 1024 em portas | 2048 | 0,67–2,67 | 10,7 |
| 4 | T_Trim_01_Emissive + DetailMask | MegaKit (CC0) | luzes de painel na mesma malha | 512 (R8/RGB) | 1024 | 0,17 cada | 0,67 |
| 5 | T_Decals RGBA | MegaKit (CC0) | números, setas, avisos | 1024 RGBA | 2048 | 1,33 | 5,33 |
| 6 | Boden_Waben A + N/ORM derivados | APOLLO (CC BY; mudança: redimensionado, normal/ORM gerados do albedo) | piso alternativo (B) de arena/hangar | 1024 | não (fonte 1254: HD seria só ampliação) | 2,67 | — |
| 7 | Anzeige / Medizin_Anzeige (emissão) | APOLLO (CC BY) | telas de console | 1024×683 / 1024×576 RGB | 1536/1672 nativo | ~0,45 / ~0,39 | ~1,0 |
| 8 | HUD_* placas | APOLLO (CC BY; trocar texto) | placas de sala | 512×256 RGBA | — | 0,17 cada | — |
| 9 | HUB01_HEX_SHIELD/GLASS | APOLLO (CC BY) | escudo/holograma/cúpula | 512 | 1024 não existe (fonte 512) | 0,67 | — |
| 10 | Lackiertes_Metall (cor) | APOLLO (CC BY) | macro de metal pintado/sujeira | 1024 | não (fonte 1254) | 0,67 | — |
| 11 | macro_sujeira RGBA | **NOVA próprio** (procedural) | camada detail de piso/parede | 512 RGBA | — | 0,33 | — |
| 12 | AP_PREMIUM Graphite/Titanium/PowderCoat | APOLLO | **não importar**: só os valores (cor/rug./metal) | — | — | 0 (economia de 3 × 2,67) | — |
| 13 | TPS tile_painted_gun_metal / tile_steel | TPS (CC BY 3.0, em uso) | reduzir: quase uniformes | **256** | — | −2,5 MiB por conjunto | — |
| 14 | TPS trim_misc_2 / tile_metal_pillars | TPS (em uso, sem material) | remover do projeto/APK ou excluir no export | — | — | 0 VRAM; −~6 MB de PNG no APK | — |

Estimativa do protótipo aplicado (arena + lobby, versão A): +3 conjuntos 1024 MegaKit (Trim_01/02/03 =
8,0 MiB) + macro 512 (0,33) e saem do uso tile_tech_panels/tile_rivet_panels/tile_painted_gun_metal
**apenas nos trechos trocados** (os conjuntos antigos continuam carregados por outros materiais).
Saldo líquido estimado em VRAM: **+4 a +8 MiB** sobre os ~34 MB atuais, até a onda de otimização
consolidar os conjuntos (meta: ≤ 40 MiB de texturas na arena). Medir com `tools/measure_arena.gd`
no aparelho; o llvmpipe não reflete a memória do Adreno.

**Testes no projeto temporário com a versão A aplicada** (`xvfb-run -a godot --headless --script res://tests/test_runner.gd -- --only=…`):
`test_visuals` 10/10 (259 verificações) e `test_performance` 11/11 (94 verificações) passaram.
Logs: `capturas/teste_test_visuals.log`, `capturas/teste_test_performance.log`. Isto só prova que os
materiais carregam e respeitam as regras dos testes — não prova desempenho no aparelho.

## 7. Recomendação para a integração (onda seguinte, com aprovação)
1. Corrigir antes de trocar texturas (custo zero): `albedo_color` ≤ 1 nos 7 materiais citados;
   `metallic` 0 nas superfícies pintadas; esclarecer a convenção das normais da TPS Demo.
2. Trazer o MegaKit Trim_01/02/03 (CC0) a 1024 com normal convertida para GL no preparo
   (`tools/prepare_thirdparty_assets.py` ganharia um conjunto "megakit"), ORM direto
   (`ORMMaterial3D`), e o G do Trim_03 remapeado para fosco. HD 2048 no pacote opcional.
3. Sujeira macro procedural própria (512 RGBA) no `generate_materials.py`, como camada detail
   de piso/parede.
4. APOLLO (CC BY): só telas (`Anzeige`, `Medizin_Anzeige`), placas HUD (com texto do NOVA) e,
   opcionalmente, o favo para hangar — com a atribuição sugerida pelo pacote + "Mudanças:
   redimensionado para 1024 px, normal convertida para OpenGL, normal/ORM do favo gerados a partir
   do albedo". Os GLB inteiros não servem para o celular (15–30 MB, até 217 mil triângulos).
5. Casco da Vórtice Nêmesis: desgaste de borda + linhas de painel assados no `build_weapon_nemesis.py`
   (mesmo método `wear_edges` do protagonista), 1024 px; textura repetida não resolve.
6. Faltam fontes integráveis para: circuitos emissivos e casco de nave branco (fazer procedural/Blender),
   concreto/asfalto industrial e metal escovado (buscar "Concrete", "Asphalt", "Metal brushed",
   "Grunge" no ambientCG/Poly Haven, CC0 — não baixado).

## 8. O que só o aparelho confirma
- Banding/blocos do ETC2 nas normais e no favo; se ASTC 4×4 compensa (+50 % de VRAM no conjunto).
- Moiré/aliasing especular do Trim_02 e do favo sem MSAA, e o custo do triplanar + detail
  (9–12 leituras por pixel) no Adreno: medir FPS com o painel F10 na arena.
- Brilho geral: a versão A escureceu a arena no llvmpipe; a tela OLED do RedMagic e o tone mapping
  podem mudar a leitura.
- VRAM real (o llvmpipe mostra 359–364 MB porque não usa os formatos comprimidos do celular).

## Reprodução
Scripts em `nova_visual/scripts_texturas/`: `glb_inv.py`/`glb_extract.py` (inventário e extração das
imagens embutidas do APOLLO, sem executar nada dos pacotes), `inv_png.py`, `normal_conv.py` (teste
GL/DX), `sheet.py`/`ab.py` (folhas e comparativos), `prep_tex.py` (1024 px, ORM, G invertido; espera
`apollo_tex/` ao lado), `gen_proto_mats.py` (materiais de prova + `.import`), `gen_macro.py`
(sujeira procedural, semente 7), `apply_depois.py <proto> A|B`. Inventário completo dos GLB:
`scripts_texturas/apollo_inventario_glb.txt`. Folhas de contato: `capturas/folhas/`.
