# NOVA — Auditoria de licenças e procedência dos 8 anexos do Release em rascunho

Data: 2026-11-28 · Etapa de **auditoria**: nada foi integrado, importado nem commitado. **Não é parecer jurídico**: só registra o que os textos dizem e o que foi possível verificar.

## 0. Método e limitações

- Arquivos: os 8 anexos em `scratchpad/audit_dl/`, com SHA-256 conferido contra `docs/manifesto_release_rascunho.txt` (`resultado.txt`: 8/8 OK).
- **Textos de licença lidos por mim:** `License_Standard.txt` do MegaKit e `LICENSE.md`, `LICENSE_MIT.txt`, `THIRD_PARTY_NOTICES.md` e `README.md` do APOLLO. Atenção: o APOLLO extraído está em `scratchpad/draft_dl/ex/Godot_Edition/`, **e não** em `$W/extraidos/APOLLO_...` como indicado; essa pasta não existe. Não conferi se `draft_dl/asset.zip` é byte a byte o anexo do Release.
- **Textos que NÃO pude reler:** `LICENSE.txt` do Scifi Starter Kit e o do Vefects estão dentro de ZIPs comprimidos (confirmei pelo diretório central do ZIP que os arquivos existem: `Scifi_Starter_Kit - Godot/Creepy_Cat/Sci-Fi_Starter_Kit/LICENSE.txt` e `Vefects/Invisible VFX/LICENSE.txt`). Não tenho Bash para extrair. Para esses dois, valem os **achados do coordenador** (texto lido por ele), marcados como tal.
- **Web:** o `WebFetch` falhou (DNS bloqueado na sessão) em `store.godotengine.org`, `quaternius.com` e `rbgamedesign.itch.io`; parei de tentar outros sites. Para abrir as páginas, esses domínios precisam ser liberados nas configurações de rede da sessão. Tudo que vem da web abaixo saiu de **resumos do `WebSearch`** e está marcado como "(resumo de busca)". Nenhuma página oficial foi lida na íntegra.
- **Metadados internos:** li cadeias de texto dentro dos binários com busca de padrões (cabeçalho EXR, metadados de JPG, cabeçalho FBX). É indicativo, não é uma leitura completa do formato.

## 1. Tabela-resumo

| # | Anexo | Autor | Licença | Uso comercial | Modificação | Redistribuição | Guardar em repositório/serviço externo (Release privado) | Atribuição obrigatória | STATUS |
|---|---|---|---|---|---|---|---|---|---|
| 1 | `Modular_SciFi_MegaKitStandard.zip` | Quaternius | CC0 1.0 | Sim | Sim | Sim | Sim (CC0 não restringe) | Não (cortesia sugerida) | **LIBERADO** |
| 2 | `APOLLO_Collection01_1.0_Godot.zip` | RBGamedesign (2026) | Arte: CC BY 4.0 · Scripts: MIT | Sim | Sim (indicar mudanças) | Sim, com atribuição e aviso de licença; scripts mantêm o aviso MIT | Sim, mantendo os arquivos de licença no pacote | **Sim** (texto abaixo) | **LIBERADO COM CONDIÇÕES** |
| 3 | `Scifi_Starter_Kit_-_Godot-3.zip` | Creepy Cat | Licença própria (texto no ZIP) | (pelo coordenador) uso em jogo; ler o texto completo | idem | **Proibida** | **Proibido** "upload ... to any repository or file-sharing service" (achado do coordenador) | a confirmar | **BLOQUEADO** |
| 4 | `Vefects_Invisible_VFX_Godot_v1.0.3_GodotAssetStore.zip` | Vefects | EULA/LICENSE.txt próprio | Sim (resumo de busca da loja) | Sim (resumo) | **Proibida**, mesmo modificada ou embutida em outro pacote ou template (resumo) | **Proibido** em repositório público (coordenador); privado: texto não confirmado | a confirmar | **BLOQUEADO** |
| 5 | `DaySkyHDRI054A_4K.zip` | ambientCG (indícios fortes) | CC0 1.0 (licença do site) | Sim | Sim | Sim | Sim | Não | **BLOQUEADO (pendente de confirmação da página)** |
| 6 | `5_free_sci-fi_spaceship_station_textures_godot.zip` | desconhecido | **nenhuma encontrada** | ? | ? | ? | ? | ? | **BLOQUEADO** (sem licença e sem procedência) |
| 7 | `WW.fbx` | desconhecido (exportado do Cinema 4D) | **nenhuma** | ? | ? | ? | ? | ? | **BLOQUEADO** |
| 8 | `Knighty.fbx` | desconhecido (mesma máquina de origem do WW) | **nenhuma** | ? | ? | ? | ? | ? | **BLOQUEADO** |

"Gratuito" não foi tratado como autorização em nenhum caso.

---

## 2. Detalhe por anexo

### 2.1 Modular Sci-Fi MegaKit — Standard (Quaternius) — LIBERADO
- **Fonte original:** https://quaternius.itch.io/modular-sci-fi-megakit · https://quaternius.com/packs/modularscifimegakit.html (site bloqueado aqui) · https://store.godotengine.org/asset/quaternius/modular-sci-fi-megakit/ (bloqueado) · espelho https://opengameart.org/content/modular-sci-fi-megakit
- **Licença:** CC0 1.0 — https://creativecommons.org/publicdomain/zero/1.0/
- **Evidência:** `License_Standard.txt` (lido): "CC0 1.0 Universal (CC0 1.0) Public Domain Dedication", "Models by @Quaternius". Diz que é a versão FREE Standard e que Pro/Source são vendidas à parte. Resumo de busca do itch.io: "Asset license: Creative Commons Zero v1.0 Universal"; Standard de 46 MB gratuito (o ZIP tem 48,6 MB ≈ 46 MiB, compatível).
- **Condições práticas:** usar só o conteúdo Standard; não misturar arquivos Pro/Source de outra origem. Crédito opcional.
- **Release privado:** sem conflito.

### 2.2 APOLLO — Modular Space Station Collection 01 (RBGamedesign) — LIBERADO COM CONDIÇÕES
- **Fonte original declarada:** https://rbgamedesign.itch.io/ (domínio bloqueado aqui). **A página do produto não apareceu em nenhuma busca**, nem o nome "RBGamedesign".
- **Licença:** arte, texturas, imagens e documentação em CC BY 4.0 — https://creativecommons.org/licenses/by/4.0/ (texto completo em `LICENSE_CC_BY_4.0.txt`); scripts GDScript em MIT (`LICENSE_MIT.txt`, "Copyright (c) 2026 RBGamedesign"). O `LICENSE.md` avisa que modelos e texturas **não** estão sob MIT.
- **Atribuição sugerida pelo autor (texto exato, `LICENSE.md`):**
  > APOLLO — Modular Space Station Collection, Collection 01, by RBGamedesign (2026), CC BY 4.0. https://rbgamedesign.itch.io/ · https://creativecommons.org/licenses/by/4.0/ · Changes: [describe your modifications, if any].
- **Outras condições do texto:** manter o aviso MIT ao redistribuir os scripts; "No exclusive rights or endorsement are granted"; não sugerir endosso de RBGamedesign às adaptações.
- **Pontos de atenção (fatos dos arquivos, sem juízo jurídico):**
  1. `README.md`: "Public release links are announced on the publisher's product pages. **No public release is implied by a local preview archive.**" Pode ser uma prévia ainda não publicada. Como a página pública não foi verificada, o dono deve confirmar onde e como obteve o pacote.
  2. `LICENSE.md`: "RBGamedesign expressly confirmed ownership ... on 25 November 2026. Development used ChatGPT and Work, including assistance with models, textures, code and documentation." O uso de IA é declarado. Registrar isso no ASSET_CREDITS.
  3. `THIRD_PARTY_NOTICES.md`: sem modelos, texturas, bibliotecas ou sons de terceiros. Arial só rasterizada em palavras completas (sem arquivo de fonte). Bfont do Blender usada em letreiros de malha.
  4. Técnico: "Tested with Godot 4.7.2, Compatibility renderer, on Windows x64 ... mobile devices ... were not certified"; UV2 não garantida. Isso afeta a integração, não a licença.
- **Release privado:** CC BY 4.0 e MIT permitem redistribuir com aviso. Sem conflito, desde que o ZIP mantenha `LICENSE*.txt` e `LICENSE.md`. O original mantém.

### 2.3 Scifi Starter Kit — Godot (Creepy Cat) — BLOQUEADO
- **Fonte provável:** https://store.godotengine.org/asset/creepy-cat/scifi-starter-kit/ (existe segundo a busca; resumo: sistema modular de interiores com paredes, pisos, tetos, corredores, portas e props; "More informations: https://www.creepycat.fr/#webgl"). Domínio bloqueado aqui. Há outro pacote do mesmo autor no itch.io (https://blackcreepycat.itch.io/3d-scifi-starter-kit-free, 247 MB, 125 FBX, feito para Unity). É **outro produto**, e a licença dele não vale para este.
- **Licença:** própria, em `Creepy_Cat/Sci-Fi_Starter_Kit/LICENSE.txt` (existência confirmada; texto **não relido por mim**). Achado do coordenador: proíbe redistribuir e proíbe "upload ... to any repository or file-sharing service".
- **Release privado:** um Release do GitHub é, pelo texto citado, um "repository or file-sharing service". **O simples armazenamento atual já pode contrariar o texto.** Recomendo remover o anexo do Release e guardar só fora de serviços de terceiros (ou baixar da loja no momento do uso), depois de reler o texto completo.
- **Confusão de nome:** não confundir com o **Kenney Starter Kit FPS** (CC0/MIT), já registrado no ASSET_CREDITS (6 sons).
- **O que mudaria:** só uma permissão escrita do autor para guardar em repositório privado e distribuir dentro do APK desbloquearia.

### 2.4 Vefects — Invisible VFX v1.0.3 (Godot Asset Store) — BLOQUEADO
- **Fonte:** https://store.godotengine.org/asset/vefects/invisible-vfx/ (existe segundo a busca; bloqueado aqui). Resumo: gratuito; Godot 4.7+ (Forward+ recomendado); 5 materiais (Chromatic Aberration, Rainbow, Custom Colors, Almost Invisible, Fresnel) e 7 sons de camuflagem; versão 1.0.3.
- **Licença (resumo de busca da página da loja):** permite uso comercial e não comercial (jogos, apps, filmes) e modificação, incluindo uso dentro de produtos próprios. **Proíbe revender ou compartilhar os efeitos**, alterados ou não, mesmo dentro de outro pacote, template ou biblioteca. O texto completo está no `LICENSE.txt`. Achado do coordenador: o EULA proíbe subir a repositórios públicos.
- **Release privado:** o texto (segundo o coordenador) fala em repositório **público**; não confirmei como trata repositório privado. **Se o repositório do NOVA for público, ou ficar público, o conflito é direto.** Manter fora do Git e do Release até reler o `LICENSE.txt`.
- **Técnico:** o NOVA usa o renderizador Mobile; o pacote recomenda Forward+. Sem teste.

### 2.5 DaySkyHDRI054A_4K — BLOQUEADO (pendente), com indícios fortes de ser ambientCG oficial
- **Fonte provável:** https://ambientcg.com/view?id=DaySkyHDRI054A (página **não aberta**; ambientCG fora do alcance nesta sessão). A série existe: um post do itch.io cita https://ambientcg.com/view?id=DaySkyHDRI020A como CC0.
- **Indícios dentro do ZIP (lidos por busca de cadeias):**
  - Cabeçalho do `DaySkyHDRI054A_4K_HDR.exr`: atributo `copyright` = **"ambientCG (ambientCG.com)"**.
  - Metadados do `DaySkyHDRI054A_4K_TONEMAPPED.jpg`: `Blender:File:E:\Git\ambientCG-tools\thumbnail-hdri\Tonemapper.blend`, `Blender:Date:2025/02/17`.
  - `DaySkyHDRI054A_4K.tres` com `uid://acg_...` e uma prévia `DaySkyHDRI054A.png`. Bate com o aviso oficial de out/2025: HDRIs passaram a vir com `.tres` (https://docs.ambientcg.com/updates/2025/10/18/repackaging-of-nearly-all-assets-on-ambientcg/).
- **Licença do site:** CC0 1.0 — https://docs.ambientcg.com/license (resumo: todos os assets, inclusive prévias; crédito opcional; uso comercial e redistribuição permitidos).
- **O que mudaria:** basta abrir a página do asset, confirmar ID, autor e licença e anotar a URL. Daí passa a **LIBERADO** (CC0). Crédito sugerido pela ambientCG (resumo): "Created using DaySkyHDRI054A from ambientCG.com, licensed under the Creative Commons CC0 1.0 Universal License."
- **Observação de uso:** é um céu **diurno**; o lobby é noturno. Utilidade visual limitada (reflexos e luz ambiente da arena diurna).

### 2.6 "5 free sci-fi spaceship station textures" (Godot) — BLOQUEADO
- **Conteúdo (extraído em `$W/extraidos/5_free_sci-fi_spaceship_station_textures_godot/`):** 5 materiais `.tres` (StandardMaterial3D com albedo, normal GL, AO, rugosidade, altura; um com metálico, outro com emissão): `01_painted_hull_panels`, `11_corridor_wall_panels`, `21_metal_floor_plates`, `32_glowing_circuits`, `45_red_mars_dust`. A textura que abri tem 2048x2048 e aspecto pintado à mão/estilizado.
- **Procedência:** nenhum arquivo de licença, README ou metadado (sem tEXt/iTXt/Software nos PNG, sem autor no `.tres`). A numeração (01, 11, 21, 32, 45) sugere uma seleção de um conjunto maior. Candidatos vistos na busca, **nenhum compatível comprovado**: Lumyx "Free Sci-Fi PBR Texture Pack Vol. 3" (5 materiais, mas 773 MB e 4K, tamanho incompatível); Fireboltstudios "Sci-Fi Texture Pack 1" (5 texturas; um comentarista pergunta se há licença CC). Confiança: **baixa**.
- **O que o dono precisa confirmar:** a URL de onde baixou e a licença da página. Sem isso fica bloqueado para integração. A análise técnica local pode continuar.

### 2.7 WW.fbx — BLOQUEADO
- **Metadados internos (cadeias no cabeçalho FBX binário 7500):** `Cinema 4D R19`; `FBX SDK/FBX Plugins version 2017.1 build=20161007`; caminho original **`F:\New folder\CINEMA4D\2018\4-8\WW.fbx`**. 493,6 MB.
- **Conteúdo (indicativo):** não aparecem os marcadores `Material`, `Deformer`, `LimbNode` nem `LayerElementUV`. Parece **só geometria, sem materiais, sem esqueleto e sem UV**. Há 1 `AnimStack` (padrão). As ocorrências de "Meshy" e "Daz" são falsos positivos (por exemplo, `FbxMesh` seguido de bytes; trechos binários), **não** indicam Meshy AI nem DAZ.
- **Origem:** nenhuma página encontrada com o nome "WW.fbx".
- **Implicação técnica:** 493 MB de malha sem rig nem UV é inviável como inimigo mobile sem retopologia, UV, rig e texturas próprias. Na prática viraria só referência de forma, e mesmo isso exige licença.

### 2.8 Knighty.fbx — BLOQUEADO
- **Metadados internos:** `Cinema 4D R20`; `FBX SDK/FBX Plugins version 2018.1.1 build=20170505`; caminho original **`F:\New folder\CINEMA4D\2019\2-4\Knighty.fbx`**; o nome "Knighty" aparece como nome de objeto. 40,9 MB.
- **Conteúdo (indicativo):** 2 `LayerElementUV`, nenhum `Material`/`Deformer`/`LimbNode`, 1 `AnimStack`. Aparentemente malhas estáticas sem rig e sem materiais.
- **Mesma origem que o WW:** os dois foram exportados da mesma pasta `F:\New folder\CINEMA4D\` (2018 e 2019). Isso é forte indício de **um mesmo autor/máquina**, não necessariamente de uma loja.

#### Candidatos de origem investigados (WW e Knighty)
| Candidato | URL | O que a busca mostrou | Compatibilidade | Confiança |
|---|---|---|---|---|
| McSteeg — "Sci-Fi Soldier Character" | https://mcsteeg.itch.io/sci-fi-soldier-character | Pago (mínimo US$ 2,50; também US$ 5), arquivo único "Scifi Soldier.zip" de 4,1 MB, personagem animado; licença não apareceu no resumo | Tamanho (4,1 MB contra 40,9/493 MB), nome e presença de animação/rig **não batem** | **Muito baixa** |
| CGTrader — "Sci-fi Knight - A futuristic armoured character" | https://cgtrader.com/products/sci-fi-knight-a-futuristic-armoured-character | US$ 10, Royalty Free, obj/fbx/blend, rigado e animado | Só o tema "knight" coincide; o Knighty não tem rig | **Muito baixa** |
| CGTrader — busca "Scifi character / Modelos 3D" | ex.: https://www.cgtrader.com/free-3d-models/character/sci-fi-character/sci-fi-charcetr-08-renegade (gratuito, "Royalty Free License (no AI)") | Nenhum nome de arquivo compatível | Nenhuma evidência | **Nenhuma** |
| "Knighty" / "WW.fbx" literais | — | Nenhuma página com esses nomes | — | — |

**Conclusão: origem não comprovada. Não afirmo nenhuma origem.**

**O que o dono precisa fornecer para desbloquear:** (1) a URL exata da página de onde baixou cada FBX; (2) o arquivo original do download (ZIP com README/licença) ou um recibo/print da página com nome, autor e licença; (3) se for CGTrader "Royalty Free": a licença permite usar o modelo **incorporado** ao jogo, mas proíbe redistribuir o arquivo isolado (resumo da ajuda do CGTrader: https://help.cgtrader.com/hc/en-us/sections/360004404438-Licenses-and-rights). Guardar o FBX cru num Release pode ser questionável. Se for CGTrader gratuito sob Creative Commons, exige ao menos atribuição; (4) se o dono for o autor, uma declaração dele e então a licença do próprio projeto.

---

## 3. Armazenamento no Release privado do GitHub — o que os textos dizem

| Anexo | Conflito potencial com o armazenamento atual? |
|---|---|
| MegaKit (CC0) | Não |
| APOLLO (CC BY 4.0 / MIT) | Não, se os arquivos de licença ficarem no ZIP (ficam) |
| Scifi Starter Kit (Creepy Cat) | **Sim, potencial direto**: o texto citado proíbe upload a "any repository or file-sharing service" |
| Vefects | **Possível**: proíbe redistribuir/compartilhar; o coordenador leu "repositórios públicos". Privado não confirmado |
| DaySky HDRI (ambientCG, se confirmado) | Não (CC0) |
| Texturas de estação | Desconhecido (sem licença) |
| WW.fbx / Knighty.fbx | Desconhecido. Se forem de loja com licença "Royalty Free", guardar o arquivo isolado num serviço de terceiros pode contrariar a proibição de redistribuição |

Sugestão operacional (decisão do dono): retirar do Release o Starter Kit e o Vefects até reler os textos completos. Manter WW/Knighty/texturas de estação só como cópia local de auditoria até a procedência ser comprovada.

## 4. Fontes consultadas (resumos de busca)
- Quaternius MegaKit: https://quaternius.itch.io/modular-sci-fi-megakit · https://opengameart.org/content/modular-sci-fi-megakit · https://80.lv/articles/a-free-modular-asset-pack-with-over-270-game-ready-models/
- Creepy Cat: https://store.godotengine.org/asset/creepy-cat/scifi-starter-kit/ · https://blackcreepycat.itch.io/3d-scifi-starter-kit-free
- Vefects: https://store.godotengine.org/asset/vefects/invisible-vfx/
- ambientCG: https://docs.ambientcg.com/license · https://itch.io/post/9787211 · https://docs.ambientcg.com/updates/2025/10/18/repackaging-of-nearly-all-assets-on-ambientcg/
- McSteeg: https://mcsteeg.itch.io/sci-fi-soldier-character · https://mcsteeg.itch.io/sci-fi-soldier-character/purchase
- CGTrader: https://help.cgtrader.com/hc/en-us/sections/360004404438-Licenses-and-rights · https://cgtrader.com/products/sci-fi-knight-a-futuristic-armoured-character
- Texturas (candidatos): https://lumyx.itch.io/free-sci-fi-pbr-texture-pack-volume-3-4k-seamless-materials · https://fireboltstudios.itch.io/sci-fi-texture-pack-1
- Licenças-padrão: https://creativecommons.org/publicdomain/zero/1.0/ · https://creativecommons.org/licenses/by/4.0/ · https://opensource.org/license/mit
