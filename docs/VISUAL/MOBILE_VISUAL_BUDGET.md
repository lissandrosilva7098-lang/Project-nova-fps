# MOBILE_VISUAL_BUDGET — orçamento visual para Android (Projeto NOVA)

> Fase de identidade visual. **Auditoria**: nada foi alterado no repositório. Medições feitas numa cópia temporária (`nova_visual/proto_base`, sem `.git`), Godot 4.7-stable oficial, renderizador **Mobile** (Vulkan). Autor: agente de otimização Android. Data: 2026-11-28.

## 0. O que é medido aqui e o que só o aparelho confirma

| Tipo de número | Onde vale | Como foi obtido |
|---|---|---|
| Contagens do motor (draw calls, objetos, primitivas, triângulos, luzes, materiais, texturas) | Valem também no aparelho (mesma cena, mesmo enquadramento; a resolução não muda as contagens) | `Performance.get_monitor` e varredura da cena, Vulkan **lavapipe/llvmpipe** ("Forward Mobile" confirmado no log), 1280×720 |
| Formato, resolução, mipmaps e **bytes exatos** de cada textura no Android | Exatos (são os arquivos `.etc2/.astc.ctex` que vão no APK) | Cabeçalho GST2 de cada `.ctex` importado |
| Composição do APK | Exata para o APK publicado `nova-v0.3.3-lobby-visual` (SHA-256 conferido com o `SHA256SUMS.txt` da Release) | `unzip`/`zipfile` do APK real |
| VRAM total (render targets, atlas de reflexo, sombras) | **Aproximada.** O PC não aplica os valores `.mobile` do projeto e roda em 1280×720; emulei os `.mobile` por `override.cfg` | Monitor `RENDER_TEXTURE_MEM_USED` |
| Tempo de carregamento | Só **ordem de grandeza** (CPU x86 de 4 núcleos, disco quente) | `Time.get_ticks_usec` |
| FPS, tempo de GPU, calor, throttling, consumo, VRAM real no Adreno | **Só o aparelho** (painel F10) | Não medido. Nenhum FPS é prometido aqui |

Aparelho-alvo: RedMagic 11 Pro Plus (Snapdragon 8 Elite Gen 5, GPU Adreno 840). Nesta sessão **não houve acesso à web** para confirmar as especificações; tomo como hipótese de trabalho, a confirmar: tela ~2688×1216 até 144 Hz, 12–24 GB de RAM LPDDR5X, ventoinha ativa. "Intermediário" = classe Snapdragon 7 Gen 3 / Dimensity 7300 (Adreno 720 / Mali-G615), 6–8 GB, 1080p 120 Hz.

## 1. Linha de base medida (proto_base)

### 1.1 Contagens por enquadramento (por quadro, incluindo as passadas de sombra)

Lobby "Bastião Órion" (`world/hub/hub_orion.tscn`, `tools/measure_hub.gd`):

| Vista | Alto: draw calls / primitivas | Médio | Baixo |
|---|---|---|---|
| praça | **292 / 309 mil** | 295 / 257 mil | 230 / 158 mil |
| intendente | 265 / 294 mil | 264 / 242 mil | 202 / 145 mil |
| terraço | 201 / 236 mil | 222 / 194 mil | 175 / 118 mil |
| mirante sul | 117 / 103 mil | 142 / 98 mil | 116 / 62 mil |

Arena Zênite (`world/arena/nova_arena.tscn`, `tools/measure_arena.gd`; inimigos parados):

| Vista | Alto | Médio | Baixo | Alto sem o jogador |
|---|---|---|---|---|
| entrada 3ª pessoa | **150 / 197 mil** | 154 / 148 mil | 110 / 84 mil | 125 / 148 mil |
| centro 1ª pessoa | 107 / 124 mil | 107 / 95 mil | 81 / 52 mil | 97 / 116 mil |
| canto 1ª pessoa | 74 / 79 mil | 74 / 56 mil | 65 / 33 mil | 64 / 71 mil |

Observação: o preset **Médio quase não reduz draw calls** em relação ao Alto (só primitivas, pela sombra mais curta). O custo de CPU no intermediário com Médio fica praticamente o do Alto.

### 1.2 Conteúdo da cena (`tools/measure_visual_budget.gd`, preset Alto)

| Item | Lobby | Arena |
|---|---|---|
| Malhas visíveis / superfícies | 123 / 139 | 68 / 73 |
| Triângulos carregados na cena | 172 mil (148,6 mil sem o jogador) | 85,6 mil |
| Malhas que projetam sombra | 69 | 60 |
| Luzes | 1 direcional com sombra + 3 omni sem sombra | 1 direcional com sombra + 4 omni + 3 spot, todas sem sombra |
| ReflectionProbe | 1 (UPDATE_ONCE, caixa 56×22×84) | 1 (UPDATE_ONCE) |
| Partículas | 9 emissores (6 CPU, 3 GPU), 250 partículas | 6 emissores CPU, 60 partículas |
| Materiais únicos | **86** (58 Standard, 25 ShaderMaterial de 12 shaders, 3 de partícula) | 42 (41 Standard + céu procedural) |
| Recursos de material: normal map / triplanar / detail | 22 / 4 / 0 | 29 / 6 / 0 |
| Texturas únicas de material | 43 | 47 |
| Ambiente | céu por shader, fog, glow, tonemap 4, radiância 128 | céu procedural, fog, glow, radiância 256 |
| Nós | 563 | 473 |

### 1.3 Texturas (76 importadas; exatas para Android)

Todas as texturas 3D estão com `compress/mode=2` (VRAM), `high_quality=false` → **ETC2** no Android (`import_etc2_astc=true` no projeto). Mipmaps ligados nas 3D comuns.

| Formato no aparelho | Qtde | VRAM | Uso |
|---|---|---|---|
| ETC2_RGB8 (4 bpp) | 38 | 22,4 MB | albedo e ORM 1024/512 |
| ETC2_RG11 (8 bpp) | 18 | 22,0 MB | normal maps (`normal_map=1`) |
| ETC2_RGBA8 (8 bpp) | 2 | 2,7 MB | capa e cabelo (com alfa) |
| ASTC 4×4 (8 bpp) | 1 | 3,0 MB | `title_bg` 2048×1152 (`high_quality=true`) |
| **Sem compressão (RGBA8/L8)** | 17 | 14,8 MB | UI (correto) **e 6 texturas 3D do lobby** (problema, abaixo) |
| **Total** | 76 | **64,8 MB** | |

VRAM de texturas de material **por cena** (soma exata dos `.ctex` usados): **lobby 38,0 MB, arena 38,2 MB**. Resoluções: todas ≤ 1024 (regra atual cumprida), 512 em tecidos/arma.

Achados:
1. **6 texturas 3D do lobby sem compressão e sem mipmaps** (`planet_disc` 1024² RGBA8 4 MB, `sky_nebula` 2 MB, `foliage_cards`, `puddle_mask`, `banner_nova`, `city_profile`): 8,5 MB de VRAM, que cairiam para ~2,3 MB com ETC2 + mipmaps (cálculo). Sem mipmaps a folhagem e as poças cintilam ao longe e gastam mais banda. Causa: `compress/mode=0` com `detect_3d/compress_to=1`; a detecção de uso 3D só acontece no editor, não na importação headless do pipeline. **Correção:** o gerador grava o `.import` com `compress/mode=2` e `mipmaps/generate=true`.
2. **6 texturas no APK sem uso** (`trim_misc_2_*`, `tile_metal_pillars_*`; nenhum `.tres`/`.tscn` as referencia): 5,3 MB de APK.
3. Um `.import` órfão (`assets/textures/hub/planet_albedo.png.import`, sem a imagem).

### 1.4 VRAM total (o maior achado)

PC/lavapipe, 1280×720, preset Alto:

| Configuração | Texturas (MB) | VRAM total (MB) |
|---|---|---|
| Lobby como está | 347,0 | 451,9 |
| Lobby sem a ReflectionProbe | 105,1 | 188,9 |
| Arena como está | 359,2 | 404,7 |
| Arena sem a ReflectionProbe | 117,3 | 150,4 |
| Lobby, emulando os valores `.mobile` do Android (`reflection_size=128`, `texture_array_reflections=false`, `ggx_samples=16`) | 209,6 | 312,3 |
| Idem + `reflections/reflection_atlas/reflection_count=8` | **116,2** | **218,9** |
| Arena, emulando `.mobile` | 211,0 | 253,0 |
| Idem + `reflection_count=8` | **117,7** | **159,6** |

- O **atlas de reflexo** é alocado para 64 sondas (padrão do Godot) e cada cena usa 1. Isso custa ~242 MB no PC e, emulando o Android, ~93 MB, que não servem para nada. Com `reflection_count=8` a economia estimada é de **~93 MB (−44% das texturas)** em cada cena.
- Impacto visual (captura da arena, mesma câmera): diferença média de 0,81/255 contra um ruído de 0,27/255 entre duas capturas iguais; 1% dos pixels mudou mais de 8/255, em reflexos de metal. Imperceptível na captura, mas **não é idêntico**: precisa de confirmação no aparelho.
- O aparelho já tinha informado ~171 MB de VRAM na arena (fase 02.x). A emulação dá 253 MB em 720p com a sonda e a cena atuais. As duas medidas não são comparáveis diretamente (cena e versão diferentes); só o F10 dirá o valor real.
- Custos fixos medidos: cena vazia 31,3 MB (Alto) / 21,7 MB (Baixo); ambiente/céu do lobby ~20,6 MB. Na resolução nativa (~3,5× os pixels de 720p) os render targets crescem. Estimo +40 a 80 MB, **não medido**.

### 1.5 APK (real, `nova-v0.3.3-lobby-visual`, 85,35 MB)

| Categoria | Arquivos | Bruto | Dentro do APK |
|---|---|---|---|
| Texturas `.ctex` (o Godot as guarda **sem compressão zip**) | 76 | 52,02 MB | **52,02 MB (61%)** |
| Bibliotecas nativas (`libgodot_android.so`, `libc++_shared.so`) | 2 | 74,00 MB | 24,70 MB |
| Modelos/malhas importados | 107 | 6,32 MB | 4,60 MB |
| Android (dex, res, manifesto, assinatura) | 96 | 6,49 MB | 2,45 MB |
| Scripts | 131 | 0,45 MB | 0,45 MB |
| Áudio (`.sample`) | 35 | 0,39 MB | 0,34 MB |
| Cenas/recursos convertidos | 147 | 0,44 MB | 0,30 MB |

Texturas por origem: `thirdparty/tps_demo` 33,3 MB (38 arquivos), `textures/protagonist` 13,3 MB, `ui/title` 3,9 MB, `textures/hub` 1,2 MB. O PCK exportado da proto_base (`--export-pack "Android Debug"`) bate com o APK: 59,9 MB, 1012 arquivos, texturas 52,02 MB.

### 1.6 Carregamento (PC, só ordem de grandeza)

| Cena | `load()` | instanciar | `add_child` + 1º quadro | Total até o 1º quadro |
|---|---|---|---|---|
| Lobby | 655 ms | 111 ms | 259 ms | **1,03 s** |
| Arena | 325 ms | 75 ms | 208 ms | **0,61 s** |

Os 5 quadros seguintes levaram 27 s (lobby) e 18 s (arena) porque o llvmpipe compila os pipelines na CPU, e isso não representa o aparelho. No aparelho a primeira entrada em cada cena também compila shaders (travadas); `shader_baker/enabled=false` está no `export_presets.cfg`.

## 2. Orçamento-alvo

As contagens são por quadro e incluem as passadas de sombra. São **tetos de planejamento, não garantias de FPS**. Cada teto é validado no aparelho com F10 quando o conteúdo chegar perto dele.

### 2.1 Por ambiente e preset

| Métrica | RedMagic Ultra (120 FPS) | RedMagic Alto (60) | Intermediário Médio (60) | Intermediário Baixo (30–60) | Medido hoje (Alto) |
|---|---|---|---|---|---|
| Draw calls, lobby (pior vista) | 300 | 400 | 250 | 160 | 292 |
| Draw calls, arena/missão em combate* | 220 | 300 | 180 | 120 | 150 |
| Primitivas/quadro, lobby | 450 mil | 600 mil | 300 mil | 160 mil | 309 mil |
| Primitivas/quadro, arena* | 350 mil | 450 mil | 220 mil | 120 mil | 197 mil |
| Triângulos carregados por cena | 600 mil | 600 mil | 400 mil | 400 mil (LOD) | 172 mil / 86 mil |
| VRAM de texturas de material/cena (base) | 96 MB | 96 MB | 64 MB | 48 MB | 38 MB |
| Idem com Pacote HD | 256 MB | 256 MB | não oferecido | não oferecido | — |
| VRAM total do processo | ≤ 700 MB (HD) | ≤ 450 MB | ≤ 300 MB | ≤ 220 MB | 312 MB (lobby, 720p, emulado); 219 MB com a ação 1 |
| Materiais únicos/cena | 90 | 90 | 60 | 60 | 86 / 42 |
| ShaderMaterial/cena | 30 | 30 | 20 | 12 | 25 / 0 |
| Luz direcional | 1, sombra 2 divisões | 1, 2 divisões | 1, 1 divisão (ortogonal) | sem sombra | 1 |
| Omni/spot visíveis (sem sombra) | ≤ 8 por objeto (limite do Mobile), planejar ≤ 6 | ≤ 6 | ≤ 4 | ≤ 2 | 3–7 |
| Luzes pontuais com sombra | ≤ 1 | 0 | 0 | 0 | 0 |
| ReflectionProbe | ≤ 2, UPDATE_ONCE | ≤ 2 | ≤ 1 | 0–1 | 1 |
| Partículas vivas (soma) | 3000 | 2000 | 800 | 300 | 250 / 60 |
| Camadas transparentes em tela cheia | ≤ 4 | ≤ 4 | ≤ 3 | ≤ 2 | não medido |

\* Inclui de 10 a 20 draw calls de reserva por inimigo visível (corpo + sombra) e VFX. Os inimigos estavam parados na medição. O jogador custa ~25 draw calls e ~49 mil primitivas em 3ª pessoa, contando as sombras.

### 2.2 Resolução máxima por tipo de textura

| Uso | Albedo base / HD | Normal base / HD | ORM base / HD |
|---|---|---|---|
| Protagonista (corpo, armadura) | 1024 / 2048 | 1024 / 2048 | 1024 / 1024 |
| Arma em 1ª pessoa | 1024 / 2048 | 1024 / 2048 | 512 / 1024 |
| Chefes | 1024 / 2048 | 1024 / 2048 | 512 / 1024 |
| Inimigos comuns, NPCs | 1024 / 1024 | 512 / 1024 | 512 / 512 |
| Superfícies repetidas do ambiente (piso, parede) | 1024 / 2048 | 1024 / 2048 | 512 / 1024 |
| Props pequenos | 512 / 1024 | 512 / 512 | 256 / 512 |
| Céu, planeta, painéis distantes | 1024 / 2048 (VRAM + mipmaps) | — | — |
| Detail maps (repetição ×4–×8) | 256–512 / 512 | 256–512 / 512 | — |
| UI | sem perdas, sem mipmaps, 1× para 1280×720 lógico; fora do pacote HD | | |

### 2.3 Compressão e mipmaps

- Manter `rendering/textures/vram_compression/import_etc2_astc=true`. O APK leva **só** `etc2/astc` (confirmado no APK real).
- **Base:** ETC2 (`high_quality=false`). Albedo/ORM em ETC2_RGB8 (4 bpp: 0,67 MB por 1024² com mipmaps), normais em ETC2_RG11 (8 bpp: 1,33 MB), alfa em ETC2_RGBA8 (8 bpp).
- **ASTC 4×4** (`high_quality=true`, 8 bpp) só onde o ETC2 mostra blocos: degradês do céu, branco/vermelho da armadura, tela de entrada. Custa o dobro do ETC2 RGB. Todo aparelho Vulkan Android moderno tem ASTC LDR, mas é recurso opcional do Vulkan: o pacote HD confere o suporte antes de se oferecer.
- **Mipmaps:** obrigatórios em toda textura 3D (inclusive folhagem, poças, céu e planeta); desligados na UI. `normal_map=1` explícito em todo normal map. Considerar `roughness/mode` + `src_normal` no HD (menos brilho cintilante).
- **Uma fonte só:** o master sai em 2048 (o pipeline do protagonista já gera `assets/textures/protagonist/hd/`, ignorado pelo git) e o `.import` base usa `process/size_limit=1024`. A variante HD reimporta com `size_limit=0`.
- **ORM empacotado** (oclusão R, rugosidade G, metal B) sempre: são 3 amostragens a menos por pixel e ⅓ da memória. Pode ter metade da resolução do albedo.
- **Triplanar:** em `StandardMaterial3D` são 3 amostragens por textura (9 com albedo+normal+ORM), sem mip por UV. Teto de 4–6 materiais por cena, só opacos e grandes. Hoje: 4 no lobby, 6 na arena. Preferir UV feita no Blender.
- **Detail maps** (+2 amostragens) dão microdetalhe de perto mais barato que subir para 2048. É o caminho recomendado para a base.
- **Shaders no Mobile:** sem SSAO/SSR/SDFGI/fog volumétrica. Cada shader + estado de render vira pipeline (variantes). `discard`/alpha scissor (folhagem) desliga o early-Z nas GPUs por blocos, então a folhagem deve ser pouca e opaca no Baixo. Testar `shader_baker/enabled=true` para tirar as travadas da primeira compilação (custa tempo de export e um pouco de APK; medir).

### 2.4 Ações imediatas sugeridas (para aprovação; nada aplicado)

| # | Ação | Ganho medido/estimado | Risco |
|---|---|---|---|
| 1 | `reflections/reflection_atlas/reflection_count=8` no `project.godot` | −93 MB de VRAM por cena (emulado) | Mínimo: diferença de 0,8/255; confirmar no aparelho |
| 2 | `.import` das 6 texturas 3D do lobby com VRAM + mipmaps | −6,2 MB de VRAM (cálculo), menos cintilação | Nenhum (conferir a aparência da folhagem) |
| 3 | Tirar do export as 6 texturas sem uso | −5,3 MB de APK | Nenhum |
| 4 | Preset Médio cortar draw calls (sombra ortogonal de 1 divisão, ou menos projetores de sombra pequenos) | Médio hoje = Alto em draw calls | Visual do Médio; medir |
| 5 | `shader_baker` no export | Menos travadas na 1ª entrada (não medido) | Tempo de CI e tamanho; medir |

## 3. Pacote de Texturas HD Avançadas

### 3.1 Opções avaliadas no Godot 4.7

| Opção | Como funciona | Prós | Contras | Veredito |
|---|---|---|---|---|
| **A. PCK de sobreposição** com `ProjectSettings.load_resource_pack(pck, replace_files=true)` | O PCK só leva os `.ctex` HD (e o `.import` quando a chave muda), **nos mesmos caminhos** do APK; toda carga seguinte lê a HD | Sem mudar cenas, materiais nem código de conteúdo; o APK base não cresce; removível; testado aqui | O 4.7 **não desmonta** pacotes (conferi no ClassDB: só existe `load_resource_pack`), então desligar vale no próximo boot; o pacote fica preso à versão do build | **Recomendada** |
| B. Remaps por feature tag (`path.<feature>` / remaps do projeto) | O export escolhe o recurso pela tag | Nativo | As tags são fixadas na exportação, então seriam **dois APKs** (normal e HD): não é instalável à parte | Rejeitada |
| C. Pasta paralela `res://hd/...` + troca de material por código | O serviço troca as texturas dos materiais | Liga e desliga sem reiniciar | Todo asset novo precisa de código; risco de ter as duas versões na memória; mais testes | Rejeitada |
| D. Play Asset Delivery (on-demand/fast-follow) | O Play entrega o pacote; o jogo monta o caminho com a opção A | Canal oficial na Play Store; remoção pelo sistema | Exige AAB + build Gradle + plugin (o 4.7 não tem API de PAD própria); os limites do Play precisam ser conferidos na publicação | **Canal futuro** da opção A |
| E. HD dentro do APK, escolhido no carregamento | — | Simples | Todos os aparelhos baixam o HD (APK +145–180 MB) | Rejeitada |

### 3.2 Desenho recomendado (opção A)

**Conteúdo:** só texturas, ou seja `.godot/imported/*.astc.ctex` e `*.etc2.ctex` HD + o `.import` remapeado + entradas de remoção. Nenhum script, cena ou `project.binary`; o CI falha se aparecer outra coisa. Albedo em ASTC 4×4 2048, normal em ETC2_RG11 2048 (o mesmo 8 bpp, já com ótima qualidade), ORM fica 1024 (ou ETC2 2048 no Ultra).

**Tamanho estimado (conteúdo atual, calculado pelos bytes dos `.ctex`):**

| Variante | Texturas | PCK no disco | VRAM extra lobby / arena |
|---|---|---|---|
| Albedo + normal em 2048, ORM 1024 | 31 | **~145 MB** | +91 / +117 MB |
| Com ORM 2048 | 46 | ~181 MB | +112 / +144 MB |

O PCK não tem compressão. Num `.zip` para download o ETC2/ASTC cai para cerca de 50% (deflate medido: 52 → 25,5 MB nas texturas base). O pacote cresce junto com o conteúdo, o que vale para o teto de 256 MB/cena da seção 2.

**Ciclo de vida (serviço `HdTexturePack`, dono `core/platform/`):**
1. **Detectar e oferecer** em Opções → Gráficos → "Texturas HD Avançadas": só aparece com renderizador Mobile (Vulkan), ASTC suportado (`RenderingDevice.texture_is_format_supported_for_usage`), RAM ≥ 8 GB (`PlatformInfo`) e preset Alto/Ultra. Estados: Não instalado (mostra o tamanho) / Instalado e desligado / Ativo / Incompatível com esta versão / Corrompido.
2. **Instalar:** copiar para `user://packs/nova_hd_textures.pck` depois de conferir **tamanho + SHA-256** contra o manifesto embutido no APK base, checando antes o espaço livre (`DirAccess.get_space_left`).
3. **Boot:** antes da primeira cena com textura (`boot.gd` ou o primeiro autoload), aplicar a remoção pendente e montar só se estiver ativo e o SHA-256 gravado bater com o manifesto **deste** build. No boot confere tamanho + hash gravado; o SHA-256 completo roda só na instalação e no botão "Verificar".
4. **Ligar durante a sessão:** montar e trocar no lugar as texturas já em uso (`CompressedTexture2D.load(<ctex do pacote>)`). Os materiais continuam com o mesmo objeto e passam a desenhar a HD sem recarregar a cena (testado na arena). Mostrar "aplicando…", porque há leitura e upload de ~150 MB.
5. **Desligar/remover:** vale na próxima abertura ("Reiniciar para aplicar"). A remoção é feita **no boot, antes de montar**: apagar o arquivo de um pacote montado quebraria as leituras dele nesta sessão.
6. **Save:** nada muda. O estado do pacote fica em `user://packs/nova_hd_textures.cfg` (configuração, não save), e o pacote não tem lógica de jogo, então saves com ou sem HD são idênticos.
7. **Versão:** o manifesto (`versao_pacote`, motor, lista, bytes, SHA-256) sai do mesmo commit do APK. Pacote de outro build = "Incompatível" (testado), nunca montado. Isso evita arte HD velha sobrepondo arte nova.

**Canais de entrega:**
- Agora: asset da Release no GitHub (o dono baixa no navegador) + "Importar pacote" pelo seletor de arquivos nativo do Android (`DisplayServer.file_dialog_show`). **Validar no aparelho** se o caminho devolvido pelo seletor é legível por `FileAccess` no 4.7.
- Alternativa: download dentro do jogo (`HTTPRequest`). Exige a permissão `INTERNET` (o CI hoje avisa se ela aparece; o jogo é offline), então precisa de **aprovação do dono**.
- Futuro (Play Store): PAD on-demand com AAB/Gradle + plugin, montado pela mesma opção A.

**CI (passos propostos para `android-debug.yml`, num job ou workspace separado):**
1. Importar o projeto base e `godot --headless --export-pack "Android Debug" base.pck` (referência; ~5 s local).
2. Numa cópia: colocar os masters 2048 nos mesmos caminhos (gerados pelo pipeline Blender/scripts ou baixados das fontes originais com checksum; **não** versionar 2048 no git), com `size_limit=0` e `high_quality=true` no albedo, e então `--import`.
3. `godot --headless --export-patch "Android Debug" nova_hd_textures.pck --patches base.pck`. **Testado aqui:** gera só os `.ctex` alterados, o `.import` remapeado e uma entrada de remoção do `.etc2` antigo. `project.binary` só entrou porque meu `project.godot` de teste diferia; no CI ele é o mesmo.
4. Conferir o conteúdo com `pck_list.py` (falhar com `.gd`, `.tscn`, `.scn` ou `.res`), calcular o SHA-256 e gravar `res://resources/hd_pack/manifest.json` **no base antes** de exportar o APK.
5. Publicar o PCK + manifesto como artefato e asset da Release.
Plano B testado: `tools/build_hd_pack.gd` (PCKPacker) monta o mesmo pacote a partir dos `.ctex`.

### 3.3 Protótipo FUNCIONANDO (proto_base; repositório intocado)

Arquivos do protótipo:
- `proto_base/core/platform/hd_texture_pack.gd`: serviço (instalar com SHA-256, boot, montar, troca no lugar, desligar, remover no boot).
- `proto_base/tools/build_hd_pack.gd`: gera PCK + manifesto com PCKPacker.
- `proto_base/tools/test_hd_pack.gd`: 8 fases, cada uma num processo novo.
- `otimizacao_android/run_hd_test.sh`: roda as 7 fases sequenciais.

Pacote de teste: `otimizacao_android/hd_out/nova_hd_textures_teste.pck`, 22,4 MB, com 2 texturas 2048 (`tile_painted_gun_metal` albedo em ASTC/BPTC e normal em RG11/RGTC). Elas são **ampliações Lanczos de teste, não arte HD real**. A versão só Android tem 10,7 MB (`nova_hd_textures_android.pck`), e a do `--export-patch` também (`patch_android.pck`).

Comando (todas as fases, headless):
```
/tmp/claude-0/-home-user-Project-nova-fps/faf194b4-7139-5305-8158-e9bdb0352aa2/scratchpad/nova_visual/otimizacao_android/run_hd_test.sh
```
Resultado: **TODAS AS FASES PASSARAM**.
- Pacote com 1 byte alterado é recusado pelo SHA-256.
- Instala, monta e as texturas em uso passam de 1024 para 2048 **no mesmo objeto** (o material não muda). Uma carga nova do caminho também vem HD, e o ORM fora do pacote continua 1024.
- A remoção agendada é aplicada no boot seguinte: o arquivo é apagado e as texturas voltam a 1024.
- Reinstalar e dar boot com HD: já nasce 2048.
- Desligado: não monta e o pacote continua instalado.
- Manifesto de outro build: não monta.

Com Vulkan (lavapipe), fase `cena`: na Arena Zênite rodando, **11 superfícies** trocaram para 2048 sem recarregar a cena. Texturas +8,7 MB, igual ao cálculo (BPTC 2048 5,33 MB − 0,67 MB; RGTC 2048 5,33 MB − 1,33 MB). Isso confirma a calculadora de VRAM usada na seção 3.2.

Tempos no PC: copiar + SHA-256 de 22 MB = 74–84 ms; montar + trocar 2 texturas = 11–18 ms; boot com SHA-256 completo = 81–89 ms. Por proporção, o SHA-256 de 150 MB leva ~0,5 s no PC. No celular **não foi medido**, por isso o hash completo fica só na instalação.

Não testado: o pacote ETC2/ASTC num Android real (aqui o PC carrega a variante BPTC/RGTC do mesmo pacote), `user://` no Android, o seletor de arquivos e PAD.

## 4. Riscos e mitigação

| Risco | Efeito | Mitigação |
|---|---|---|
| Memória (VRAM é RAM compartilhada no Android) | O Android mata o app em segundo plano ou trava ao voltar | Atlas de reflexo em 8 sondas (−93 MB); HD só com RAM ≥ 8 GB e Alto/Ultra; teto de 256 MB/cena com HD; F10 mostra VRAM/RAM; o `NOTIFICATION_OS_MEMORY_WARNING` do Godot é documentado só para iOS, então no Android não contar com ele |
| Calor e throttling (sessões longas, 120 FPS, monitor externo) | O FPS cai depois de 10–20 min e o aparelho esquenta | Padrão de 60 FPS (Ultra/120 é opcional e avisado); limitar render scale e partículas por preset; roteiro no aparelho: 20 min no lobby e 20 min em combate anotando o F10 no início e no fim; o estado térmico do Android não é exposto no Godot 4.7 sem plugin |
| HD aumenta a banda de memória, não só a VRAM | Mais calor em telas cheias de textura de perto | O HD vale principalmente para o herói, a arma e o piso; mipmaps sempre; não subir ORM sem necessidade |
| Carregamento e travadas | Primeira entrada em cada cena com compilação de shader; ligar o HD faz upload de ~150 MB | Carregamento em thread (já existe no `SceneManager`); testar o `shader_baker`; aplicar o HD na tela de opções com aviso; menos variantes de shader (teto de ShaderMaterial) |
| Pacote HD incompatível ou corrompido | Arte errada ou falha de leitura | SHA-256 na instalação, hash do build no manifesto, recusa automática (testado), "Verificar integridade" nas opções |
| Remover com o pacote montado | Leituras quebradas na sessão | Remoção só no próximo boot (testado) |
| Ultra/120 FPS no Médio do intermediário | O Médio não corta CPU (draw calls iguais ao Alto) | Ação 4 da seção 2.4; medir no aparelho intermediário quando houver um |
| Diferença PC × aparelho | Números de VRAM e tempo não batem | Este documento separa medido, emulado e estimado; validar com F10 antes de fixar os tetos |

## 5. Reproduzir as medições

(`VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" godot --path proto_base --rendering-method mobile --resolution 1280x720 --script …`)
- `res://tools/measure_hub.gd` e `res://tools/measure_arena.gd`: contagens por vista. O preset é o salvo no `user://`; a proto_base usa o diretório próprio `nova_budget_audit`.
- `res://tools/measure_visual_budget.gd -- <cena> <saida.json>`: luzes, materiais, texturas, tempos.
- `res://tools/probe_texture_usage.gd -- <cena|vazio> <preset> <sem_probe> <sem_env>`: experimentos de VRAM. `otimizacao_android/run_override.sh` repete com os `override.cfg` (emulação `.mobile` e `reflection_count=8`).
- `python3 -I tools/ctex_scan.py <proj> <saida.json> <image_formats.txt>`: bytes exatos dos `.ctex` Android. `pck_list.py` / `pck_deflate.py`: conteúdo de um PCK.
- Dados brutos: `nova_visual/otimizacao_android/` (`vb_*.json`, `measure_*_{high,medium}.log`, `measure_low.txt`, `ctex_base.json`, `cap/`).
